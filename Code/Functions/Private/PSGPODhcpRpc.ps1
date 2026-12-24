<#
    The DHCP server of Windows Server from Linux: [MS-DHCPM] over DCE/RPC without dhcpsapi.dll.
    The requests are encoded and the answers decoded here (PSGPODhcpRpc, NDR20 as MIDL marshals
    the interfaces dhcpsrv and dhcpsrv2), sent by the RPC client of Samba (python3-samba), with the
    Kerberos ticket of the user: a python3 process kept by binding, which sends each request as it
    is (ClientConnection.request) and gives back its answer. The answers are those of dhcpsapi.dll
    (PSGPODhcpApi*), so that the rest of HGPM does not know which one read the server.
#>

# Compiled with $script:PSGPODhcpApiSource (its using directives and its answers).
$script:PSGPODhcpRpcSource = @'

// NDR20 (little-endian), as [MS-DHCPM] needs it:
// - a scalar aligned to its size, a structure to its largest member, from the start of the stub;
// - a [unique] pointer: its referent id (0 for null); its referent after the construct that holds
//   it, depth first (a referent and its own referents, then the next one);
// - an enum: 16 bits; a union (non-encapsulated, ms_union): its discriminant (16 bits), then its
//   arm aligned to its own type;
// - a [string] wchar_t*: its max count, offset 0, its actual count, its UTF-16 characters and null;
// - a conformant array ([size_is] BYTE*): its max count, then its elements.
public class PSGPONdrWriter {
    readonly System.IO.MemoryStream stream = new System.IO.MemoryStream();
    uint referent = 0x00020000;

    public void Align(int size) { while (stream.Length % size != 0) stream.WriteByte(0); }
    public void U8(byte value) { stream.WriteByte(value); }
    public void U16(ushort value) { Align(2); stream.WriteByte((byte)value); stream.WriteByte((byte)(value >> 8)); }
    public void U32(uint value) { Align(4); for (int i = 0; i < 4; i++) stream.WriteByte((byte)(value >> (8 * i))); }
    public void Pointer(bool present) { if (present) { referent += 4; U32(referent); } else U32(0); }
    public void WideString(string value) {
        byte[] chars = Encoding.Unicode.GetBytes((value ?? "") + "\0");
        U32((uint)(chars.Length / 2)); U32(0); U32((uint)(chars.Length / 2));
        stream.Write(chars, 0, chars.Length);
    }
    public void Bytes(byte[] value) { U32((uint)value.Length); stream.Write(value, 0, value.Length); }
    // Bytes whose count is written elsewhere (the tower of the endpoint mapper).
    public void Raw(byte[] value) { stream.Write(value, 0, value.Length); }
    public byte[] ToArray() { return stream.ToArray(); }
}

public class PSGPONdrReader {
    readonly byte[] data;
    int offset;

    public PSGPONdrReader(byte[] data) { this.data = data ?? new byte[0]; }

    void Need(long size) {
        if (size < 0 || offset + size > data.Length) throw new FormatException("The answer of the DHCP server ends at " + data.Length + " bytes, before what it holds (" + (offset + size) + ").");
    }

    public void Align(int size) { offset = (offset + size - 1) / size * size; }
    public byte U8() { Need(1); return data[offset++]; }
    public ushort U16() { Align(2); Need(2); ushort v = (ushort)(data[offset] | (data[offset + 1] << 8)); offset += 2; return v; }
    public uint U32() { Align(4); Need(4); uint v = (uint)(data[offset] | (data[offset + 1] << 8) | (data[offset + 2] << 16) | (data[offset + 3] << 24)); offset += 4; return v; }
    public bool Pointer() { return U32() != 0; }

    public string WideString() {
        U32(); U32();
        uint count = U32();
        Need((long)count * 2);
        string s = Encoding.Unicode.GetString(data, offset, (int)count * 2);
        offset += (int)count * 2;
        int end = s.IndexOf('\0');
        return end >= 0 ? s.Substring(0, end) : s;
    }

    public byte[] Bytes() { return Raw(U32()); }

    // Bytes whose count was read before.
    public byte[] Raw(uint count) {
        Need(count);
        var bytes = new byte[count];
        Array.Copy(data, offset, bytes, 0, (int)count);
        offset += (int)count;
        return bytes;
    }

    // All of the answer read: what is left can only be the padding of its end.
    public void End() {
        for (int i = offset; i < data.Length; i++) {
            if (data[i] != 0 || data.Length - offset >= 8) throw new FormatException("The answer of the DHCP server is not as HGPM reads it: " + data.Length + " bytes, " + offset + " read.");
        }
    }
}

public class PSGPODhcpRpc {
    const uint ERROR_MORE_DATA = 234, ERROR_NO_MORE_ITEMS = 259;
    // The interfaces of [MS-DHCPM]: dhcpsrv (1) and dhcpsrv2 (2).
    const int Srv = 1, Srv2 = 2;
    readonly string server;
    readonly Func<int, int, byte[], byte[]> transport;

    // The transport sends a request (the interface, the opnum, the stub) and gives its answer (the stub).
    public PSGPODhcpRpc(string server, Func<int, int, byte[], byte[]> transport) { this.server = server; this.transport = transport; }
    public PSGPODhcpRpc(string server, PSGPODhcpRpcHelper helper) : this(server, helper.Request) { }

    static readonly Dictionary<uint, string> Messages = new Dictionary<uint, string> {
        { 5, "Access is denied." },
        { 87, "The parameter is incorrect." },
        { 1168, "Element not found." },
        { 1722, "The RPC server is unavailable." },
        { 20004, "The scope already exists on the DHCP server (ERROR_DHCP_SUBNET_EXITS)." },
        { 20005, "The scope does not exist on the DHCP server (ERROR_DHCP_SUBNET_NOT_PRESENT)." },
        { 20006, "The primary host of the scope was not found (ERROR_DHCP_PRIMARY_NOT_FOUND)." },
        { 20007, "The element is used by a client and cannot be removed (ERROR_DHCP_ELEMENT_CANT_REMOVE)." },
        { 20009, "The option already exists (ERROR_DHCP_OPTION_EXITS)." },
        { 20010, "The option does not exist (ERROR_DHCP_OPTION_NOT_PRESENT)." },
        { 20011, "The address is not available (ERROR_DHCP_ADDRESS_NOT_AVAILABLE)." },
        { 20012, "The range of the scope is full (ERROR_DHCP_RANGE_FULL)." },
        { 20013, "An error of the database of the DHCP server (ERROR_DHCP_JET_ERROR)." },
        { 20014, "The client already exists in the database (ERROR_DHCP_CLIENT_EXISTS)." },
        { 20016, "The client is not valid (ERROR_DHCP_INVALID_DHCP_CLIENT)." },
        { 20017, "The DHCP service is paused (ERROR_DHCP_SERVICE_PAUSED)." },
        { 20018, "The client is not a reserved client (ERROR_DHCP_NOT_RESERVED_CLIENT)." },
        { 20019, "The client is a reserved client (ERROR_DHCP_RESERVED_CLIENT)." },
        { 20020, "The range is too small (ERROR_DHCP_RANGE_TOO_SMALL)." },
        { 20021, "The range already exists (ERROR_DHCP_IPRANGE_EXITS)." },
        { 20022, "The address is reserved for another client (ERROR_DHCP_RESERVEDIP_EXITS)." },
        { 20023, "The range overlaps another one or is not valid (ERROR_DHCP_INVALID_RANGE)." },
        { 20044, "The class does not exist (ERROR_DHCP_CLASS_NOT_FOUND)." },
        { 20045, "The class already exists (ERROR_DHCP_CLASS_ALREADY_EXISTS)." },
        { 20089, "A class of the server is not deleted (ERROR_DHCP_DELETE_BUILTIN_CLASS)." },
        { 20105, "The policy already exists (ERROR_DHCP_POLICY_EXISTS)." },
        { 20106, "The range is that of another policy (ERROR_DHCP_POLICY_RANGE_EXISTS)." },
        { 20107, "The range of the policy is not in the range of its scope (ERROR_DHCP_POLICY_RANGE_BAD)." },
        { 20108, "A policy of the server has no ranges (ERROR_DHCP_RANGE_INVALID_IN_SERVER_POLICY)." },
        { 20109, "The conditions of the policy are not valid (ERROR_DHCP_INVALID_POLICY_EXPRESSION)." },
        { 20110, "The processing order is not valid (ERROR_DHCP_INVALID_PROCESSING_ORDER)." },
        { 20111, "The policy does not exist (ERROR_DHCP_POLICY_NOT_FOUND)." },
        { 20112, "A range of a policy is out of the new range of the scope (ERROR_SCOPE_RANGE_POLICY_RANGE_CONFLICT)." },
    };

    static string Message(uint code) {
        string text;
        return Messages.TryGetValue(code, out text) ? text : "error 0x" + code.ToString("X8");
    }

    void Check(uint code, string what) {
        if (code != 0) throw new PSGPODhcpApiException(code, what + ": " + Message(code) + " (" + code + ")");
    }

    // A request: the server first, null (the one of the connection).
    static PSGPONdrWriter Request() {
        var w = new PSGPONdrWriter();
        w.Pointer(false);
        return w;
    }

    PSGPONdrReader Call(int iface, int opnum, PSGPONdrWriter request) {
        return new PSGPONdrReader(transport(iface, opnum, request.ToArray()));
    }

    // The status of a call, the last of its answer.
    static uint Status(PSGPONdrReader r) {
        uint code = r.U32();
        r.End();
        return code;
    }

    // An enumeration goes on while the server has more (ERROR_MORE_DATA).
    bool Next(uint code, string what) {
        if (code == ERROR_NO_MORE_ITEMS || code == 0) return false;
        if (code != ERROR_MORE_DATA) Check(code, what);
        return true;
    }

    static string Address(uint a) { return PSGPODhcpApi.Address(a); }

    // The endpoint mapper of the server (interface 0, port 135): ept_map (opnum 3) gives the TCP port
    // of dhcpsrv, which the DHCP server of Windows takes when it starts. The tower asked: dhcpsrv
    // 1.0, NDR 2.0, connection-oriented RPC, TCP, IP (the port and the address big-endian, the
    // rest little-endian); the port is the floor TCP of the first tower answered.
    const int Mapper = 0;
    const uint EPT_S_NOT_REGISTERED = 0x16C9A0D6;

    static void Floor(System.IO.MemoryStream tower, byte[] lhs, byte[] rhs) {
        tower.WriteByte((byte)lhs.Length); tower.WriteByte((byte)(lhs.Length >> 8)); tower.Write(lhs, 0, lhs.Length);
        tower.WriteByte((byte)rhs.Length); tower.WriteByte((byte)(rhs.Length >> 8)); tower.Write(rhs, 0, rhs.Length);
    }

    static byte[] Syntax(string uuid, ushort major) {
        var bytes = new byte[19];
        bytes[0] = 0x0D;
        Array.Copy(new Guid(uuid).ToByteArray(), 0, bytes, 1, 16);
        bytes[17] = (byte)major; bytes[18] = (byte)(major >> 8);
        return bytes;
    }

    // The TCP port of a tower; 0 when it has none.
    static ushort TowerPort(byte[] tower) {
        if (tower.Length < 2) return 0;
        int floors = tower[0] | (tower[1] << 8), at = 2;
        for (int i = 0; i < floors; i++) {
            if (at + 2 > tower.Length) return 0;
            int lhs = tower[at] | (tower[at + 1] << 8);
            int protocol = lhs > 0 && at + 2 < tower.Length ? tower[at + 2] : -1;
            at += 2 + lhs;
            if (at + 2 > tower.Length) return 0;
            int rhs = tower[at] | (tower[at + 1] << 8);
            if (protocol == 0x07 && rhs == 2 && at + 4 <= tower.Length) return (ushort)((tower[at + 2] << 8) | tower[at + 3]);
            at += 2 + rhs;
        }
        return 0;
    }

    public static ushort MapTcpPort(string server, Func<int, int, byte[], byte[]> transport) {
        var tower = new System.IO.MemoryStream();
        tower.WriteByte(5); tower.WriteByte(0);
        Floor(tower, Syntax("6bffd098-a112-3610-9833-46c3f874532d", 1), new byte[] { 0, 0 });
        Floor(tower, Syntax("8a885d04-1ceb-11c9-9fe8-08002b104860", 2), new byte[] { 0, 0 });
        Floor(tower, new byte[] { 0x0B }, new byte[] { 0, 0 });
        Floor(tower, new byte[] { 0x07 }, new byte[] { 0, 0 });
        Floor(tower, new byte[] { 0x09 }, new byte[] { 0, 0, 0, 0 });
        byte[] octets = tower.ToArray();

        var w = new PSGPONdrWriter();
        w.Pointer(false);
        w.Pointer(true);
        w.U32((uint)octets.Length); w.U32((uint)octets.Length); w.Raw(octets);
        for (int i = 0; i < 5; i++) w.U32(0);
        w.U32(4);

        var r = new PSGPONdrReader(transport(Mapper, 3, w.ToArray()));
        for (int i = 0; i < 5; i++) r.U32();
        r.U32();
        r.U32(); r.U32();
        uint count = r.U32();
        if (count > 4) throw new FormatException("The answer of the endpoint mapper of " + server + " is not as HGPM reads it: " + count + " towers for 4 asked.");
        var present = new bool[count];
        for (int i = 0; i < count; i++) present[i] = r.Pointer();
        ushort port = 0;
        for (int i = 0; i < count; i++) {
            if (!present[i]) continue;
            r.U32();
            byte[] answered = r.Raw(r.U32());
            if (port == 0) port = TowerPort(answered);
        }
        uint status = Status(r);
        if (status == EPT_S_NOT_REGISTERED || (status == 0 && port == 0)) throw new PSGPODhcpApiException(EPT_S_NOT_REGISTERED, "The DHCP server of " + server + " is not registered with its endpoint mapper: is its service (DHCPServer) started?");
        if (status != 0) throw new PSGPODhcpApiException(status, "The endpoint mapper of " + server + ": error 0x" + status.ToString("X8"));
        return port;
    }

    public static ushort MapTcpPort(string server, PSGPODhcpRpcHelper helper) { return MapTcpPort(server, helper.Request); }

    public string GetVersion() {
        var r = Call(Srv, 28, Request());
        uint major = r.U32(), minor = r.U32();
        Check(Status(r), "The version of the DHCP server " + server);
        return major + "." + minor;
    }

    public uint[] EnumSubnets() {
        var found = new List<uint>();
        uint resume = 0;
        do {
            var w = Request();
            w.U32(resume); w.U32(0xFFFFFFFF);
            var r = Call(Srv, 3, w);
            resume = r.U32();
            if (r.Pointer()) {
                r.U32();
                if (r.Pointer()) {
                    uint count = r.U32();
                    for (uint i = 0; i < count; i++) found.Add(r.U32());
                }
            }
            r.U32(); r.U32();
            if (!Next(Status(r), "The scopes of " + server)) break;
        } while (true);
        return found.ToArray();
    }

    // DHCP_SUBNET_INFO, its primary host (DHCP_HOST_INFO) kept as the server gives it.
    class SubnetInfo { public uint Address, Mask, HostAddress; public string Name, Comment, HostNetBiosName, HostName; public ushort State; }

    static SubnetInfo ReadSubnetInfo(PSGPONdrReader r) {
        var s = new SubnetInfo();
        r.Align(4);
        s.Address = r.U32(); s.Mask = r.U32();
        bool name = r.Pointer(), comment = r.Pointer();
        s.HostAddress = r.U32();
        bool netBios = r.Pointer(), host = r.Pointer();
        s.State = r.U16();
        if (name) s.Name = r.WideString();
        if (comment) s.Comment = r.WideString();
        if (netBios) s.HostNetBiosName = r.WideString();
        if (host) s.HostName = r.WideString();
        return s;
    }

    static void WriteSubnetInfo(PSGPONdrWriter w, SubnetInfo s) {
        w.Align(4);
        w.U32(s.Address); w.U32(s.Mask);
        w.Pointer(true); w.Pointer(true);
        w.U32(s.HostAddress);
        w.Pointer(s.HostNetBiosName != null); w.Pointer(s.HostName != null);
        w.U16(s.State);
        w.WideString(s.Name); w.WideString(s.Comment);
        if (s.HostNetBiosName != null) w.WideString(s.HostNetBiosName);
        if (s.HostName != null) w.WideString(s.HostName);
    }

    SubnetInfo ReadSubnet(uint subnet) {
        var w = Request();
        w.U32(subnet);
        var r = Call(Srv, 2, w);
        SubnetInfo s = r.Pointer() ? ReadSubnetInfo(r) : null;
        Check(Status(r), "The scope " + Address(subnet) + " of " + server);
        return s;
    }

    public PSGPODhcpApiSubnet GetSubnetInfo(uint subnet) {
        var s = ReadSubnet(subnet);
        return new PSGPODhcpApiSubnet { Address = s.Address, Mask = s.Mask, Name = s.Name ?? "", Comment = s.Comment ?? "", State = s.State };
    }

    // Creates a scope ($create), or changes its name, description and state: the rest of its info
    // (its mask, its primary host) kept.
    public void SetSubnetInfo(uint subnet, uint mask, string name, string comment, int state, bool create) {
        var s = create ? new SubnetInfo { Mask = mask } : ReadSubnet(subnet);
        s.Address = subnet;
        s.Name = name ?? "";
        s.Comment = comment ?? "";
        s.State = (ushort)state;
        var w = Request();
        w.U32(subnet);
        WriteSubnetInfo(w, s);
        var r = Call(Srv, create ? 0 : 1, w);
        Check(Status(r), (create ? "Creating the scope " : "Changing the scope ") + Address(subnet) + " on " + server);
    }

    public void DeleteSubnet(uint subnet, bool force) {
        var w = Request();
        w.U32(subnet);
        w.U16((ushort)(force ? 0 : 1));
        Check(Status(Call(Srv, 7, w)), "Deleting the scope " + Address(subnet) + " on " + server);
    }

    // The arm of DHCP_SUBNET_ELEMENT_UNION_V5 of a type (ELEMENT_MASK): the ranges of DHCP only,
    // of BOOTP only and of both are ranges (0).
    static ushort Mask(int type) { return (ushort)(type >= 5 && type <= 7 ? 0 : type); }

    class Element { public int Type; public uint Start, End; public byte[] Uid = new byte[0]; public byte Types; }

    List<Element> EnumElements(uint subnet, int type) {
        var found = new List<Element>();
        uint resume = 0;
        do {
            var w = Request();
            w.U32(subnet); w.U16((ushort)type); w.U32(resume); w.U32(0xFFFFFFFF);
            var r = Call(Srv2, 38, w);
            resume = r.U32();
            if (r.Pointer()) {
                r.U32();
                if (r.Pointer()) {
                    uint count = r.U32();
                    var items = new List<Element>();
                    var present = new List<bool>();
                    for (uint i = 0; i < count; i++) {
                        r.Align(4);
                        items.Add(new Element { Type = r.U16() });
                        r.U16();
                        present.Add(r.Pointer());
                    }
                    for (int i = 0; i < items.Count; i++) {
                        if (!present[i]) continue;
                        var e = items[i];
                        switch (Mask(e.Type)) {
                            case 0: e.Start = r.U32(); e.End = r.U32(); r.U32(); r.U32(); break;
                            case 1: {
                                r.U32();
                                bool netBios = r.Pointer(), host = r.Pointer();
                                if (netBios) r.WideString();
                                if (host) r.WideString();
                                break;
                            }
                            case 2: {
                                e.Start = r.U32();
                                bool uid = r.Pointer();
                                e.Types = r.U8();
                                if (uid) {
                                    r.Align(4);
                                    r.U32();
                                    if (r.Pointer()) e.Uid = r.Bytes();
                                }
                                break;
                            }
                            case 3: e.Start = r.U32(); e.End = r.U32(); break;
                            case 4: r.U32(); r.U32(); break;
                            default: throw new FormatException("The DHCP server gave an element of type " + e.Type + ", which HGPM does not read.");
                        }
                        found.Add(e);
                    }
                }
            }
            r.U32(); r.U32();
            if (!Next(Status(r), "The elements of the scope " + Address(subnet) + " of " + server)) break;
        } while (true);
        return found;
    }

    public PSGPODhcpApiRange[] EnumRanges(uint subnet, bool exclusions) {
        var found = new List<PSGPODhcpApiRange>();
        foreach (var e in EnumElements(subnet, exclusions ? 3 : 0)) found.Add(new PSGPODhcpApiRange { Start = e.Start, End = e.End });
        return found.ToArray();
    }

    public PSGPODhcpApiReservation[] EnumReservations(uint subnet) {
        var found = new List<PSGPODhcpApiReservation>();
        foreach (var e in EnumElements(subnet, 2)) found.Add(new PSGPODhcpApiReservation { Address = e.Start, ClientUid = e.Uid, Types = e.Types });
        return found.ToArray();
    }

    // Adds ($add) or removes an element of a scope (DHCP_SUBNET_ELEMENT_DATA_V5), its referent
    // written by $referent.
    void ChangeElement(uint subnet, int type, Action<PSGPONdrWriter> referent, bool add, string what) {
        var w = Request();
        w.U32(subnet);
        w.Align(4);
        w.U16((ushort)type); w.U16(Mask(type)); w.Pointer(true);
        referent(w);
        // DhcpNoForce: an element a client uses is not removed.
        if (!add) w.U16(1);
        Check(Status(Call(Srv2, add ? 37 : 39, w)), what + " on " + server);
    }

    public void ChangeRange(uint subnet, uint start, uint end, bool exclusion, bool add) {
        string what = (add ? "Adding " : "Removing ") + (exclusion ? "the exclusion " : "the range ") + Address(start) + " - " + Address(end);
        // A range of DHCP clients only (DhcpIpRangesDhcpOnly), as the console makes it.
        if (exclusion) ChangeElement(subnet, 3, w => { w.U32(start); w.U32(end); }, add, what);
        else ChangeElement(subnet, add ? 5 : 0, w => { w.U32(start); w.U32(end); w.U32(0); w.U32(0); }, add, what);
    }

    public void ChangeReservation(uint subnet, uint address, byte[] clientUid, byte types, bool add) {
        ChangeElement(subnet, 2, w => {
            w.U32(address); w.Pointer(true); w.U8(types);
            w.Align(4);
            w.U32((uint)clientUid.Length); w.Pointer(true);
            w.Bytes(clientUid);
        }, add, (add ? "Adding" : "Removing") + " the reservation " + Address(address));
    }

    public PSGPODhcpApiClient[] EnumClients(uint subnet) {
        var found = new List<PSGPODhcpApiClient>();
        uint resume = 0;
        do {
            var w = Request();
            w.U32(subnet); w.U32(resume); w.U32(0xFFFFFFFF);
            var r = Call(Srv2, 0, w);
            resume = r.U32();
            if (r.Pointer()) {
                r.U32();
                if (r.Pointer()) {
                    uint count = r.U32();
                    var present = new bool[count];
                    for (uint i = 0; i < count; i++) present[i] = r.Pointer();
                    for (uint i = 0; i < count; i++) {
                        if (!present[i]) continue;
                        var c = ReadClient(r, true);
                        found.Add(new PSGPODhcpApiClient {
                            Address = c.Address, Mask = c.Mask, HardwareAddress = c.HardwareAddress ?? new byte[0],
                            Name = c.Name ?? "", Comment = c.Comment ?? "", Expires = ((long)c.High << 32) | c.Low,
                            ClientType = c.ClientType, AddressState = c.AddressState });
                    }
                }
            }
            r.U32(); r.U32();
            if (!Next(Status(r), "The leases of the scope " + Address(subnet) + " of " + server)) break;
        } while (true);
        return found.ToArray();
    }

    // DHCP_CLIENT_INFO_V4 (and V5, its AddressState after), kept whole to be written back.
    class Client { public uint Address, Mask, Low, High, HostAddress; public byte[] HardwareAddress; public string Name, Comment, HostNetBiosName, HostName; public byte ClientType, AddressState; }

    static Client ReadClient(PSGPONdrReader r, bool v5) {
        var c = new Client();
        r.Align(4);
        c.Address = r.U32(); c.Mask = r.U32();
        r.U32();
        bool hardware = r.Pointer(), name = r.Pointer(), comment = r.Pointer();
        c.Low = r.U32(); c.High = r.U32();
        c.HostAddress = r.U32();
        bool netBios = r.Pointer(), host = r.Pointer();
        c.ClientType = r.U8();
        if (v5) c.AddressState = r.U8();
        if (hardware) c.HardwareAddress = r.Bytes();
        if (name) c.Name = r.WideString();
        if (comment) c.Comment = r.WideString();
        if (netBios) c.HostNetBiosName = r.WideString();
        if (host) c.HostName = r.WideString();
        return c;
    }

    static void WriteClientV4(PSGPONdrWriter w, Client c) {
        w.Align(4);
        w.U32(c.Address); w.U32(c.Mask);
        w.U32((uint)(c.HardwareAddress == null ? 0 : c.HardwareAddress.Length)); w.Pointer(c.HardwareAddress != null);
        w.Pointer(true); w.Pointer(true);
        w.U32(c.Low); w.U32(c.High);
        w.U32(c.HostAddress);
        w.Pointer(c.HostNetBiosName != null); w.Pointer(c.HostName != null);
        w.U8(c.ClientType);
        if (c.HardwareAddress != null) w.Bytes(c.HardwareAddress);
        w.WideString(c.Name); w.WideString(c.Comment);
        if (c.HostNetBiosName != null) w.WideString(c.HostNetBiosName);
        if (c.HostName != null) w.WideString(c.HostName);
    }

    // DHCP_SEARCH_INFO by address (DhcpClientIpAddress).
    static void WriteSearch(PSGPONdrWriter w, uint address) {
        w.Align(4);
        w.U16(0); w.U16(0); w.U32(address);
    }

    // The name and the description of a client (of a reservation): its record read, changed, written.
    public void SetClientName(uint address, string name, string comment) {
        var w = Request();
        WriteSearch(w, address);
        var r = Call(Srv, 34, w);
        Client c = r.Pointer() ? ReadClient(r, false) : null;
        Check(Status(r), "The client " + Address(address) + " of " + server);
        c.Name = name ?? "";
        c.Comment = comment ?? "";
        var change = Request();
        WriteClientV4(change, c);
        Check(Status(Call(Srv, 33, change)), "Changing the client " + Address(address) + " on " + server);
    }

    public void DeleteClient(uint address) {
        var w = Request();
        WriteSearch(w, address);
        Check(Status(Call(Srv, 19, w)), "Deleting the lease " + Address(address) + " on " + server);
    }

    // DHCP_OPTION_SCOPE_INFO of a level: 1 the server, 2 a scope, 3 a reservation of a scope.
    static void WriteLevel(PSGPONdrWriter w, int level, uint subnet, uint reserved) {
        w.Align(4);
        w.U16((ushort)level); w.U16((ushort)level);
        if (level == 2) w.U32(subnet);
        else if (level == 3) { w.U32(reserved); w.U32(subnet); }
    }

    // The elements of a DHCP_OPTION_DATA (its pointer read): their values as text, their type.
    static string[] ReadOptionElements(PSGPONdrReader r, out int type) {
        type = -1;
        uint count = r.U32();
        var kinds = new int[count];
        var values = new string[count];
        var deferred = new bool[count];
        for (uint i = 0; i < count; i++) {
            r.Align(4);
            int kind = r.U16();
            r.U16();
            kinds[i] = kind;
            type = kind;
            values[i] = "";
            switch (kind) {
                case 0: values[i] = r.U8().ToString(); break;
                case 1: values[i] = r.U16().ToString(); break;
                case 2: values[i] = r.U32().ToString(); break;
                case 3: { ulong high = r.U32(), low = r.U32(); values[i] = ((high << 32) | low).ToString(); break; }
                case 4: values[i] = Address(r.U32()); break;
                case 5: case 8: deferred[i] = r.Pointer(); break;
                case 6: case 7: r.U32(); deferred[i] = r.Pointer(); break;
                default: throw new FormatException("The DHCP server gave a value of type " + kind + ", which HGPM does not read.");
            }
        }
        for (uint i = 0; i < count; i++) {
            if (!deferred[i]) continue;
            if (kinds[i] == 5 || kinds[i] == 8) values[i] = r.WideString();
            else values[i] = BitConverter.ToString(r.Bytes());
        }
        return values;
    }

    public PSGPODhcpApiOption[] EnumOptionValues(int level, uint subnet, uint reserved) {
        var found = new List<PSGPODhcpApiOption>();
        uint resume = 0;
        do {
            var w = Request();
            WriteLevel(w, level, subnet, reserved);
            w.U32(resume); w.U32(0xFFFFFFFF);
            var r = Call(Srv, 14, w);
            resume = r.U32();
            if (r.Pointer()) {
                r.U32();
                if (r.Pointer()) {
                    uint count = r.U32();
                    var ids = new uint[count];
                    var present = new bool[count];
                    for (uint i = 0; i < count; i++) {
                        r.Align(4);
                        ids[i] = r.U32();
                        r.U32();
                        present[i] = r.Pointer();
                    }
                    for (uint i = 0; i < count; i++) {
                        int type = -1;
                        string[] values = present[i] ? ReadOptionElements(r, out type) : new string[0];
                        found.Add(new PSGPODhcpApiOption { Id = ids[i], Type = type, Values = values });
                    }
                }
            }
            r.U32(); r.U32();
            if (!Next(Status(r), "The options of " + server)) break;
        } while (true);
        return found.ToArray();
    }

    // The type of the values of an option the server defines (DHCP_OPTION_DATA_TYPE); -1 when it
    // does not define it.
    public int GetOptionType(uint option) {
        var w = Request();
        w.U32(option);
        var r = Call(Srv, 10, w);
        int type = -1;
        if (r.Pointer()) {
            r.U32();
            bool name = r.Pointer(), comment = r.Pointer();
            r.U32();
            bool values = r.Pointer();
            r.U16();
            if (name) r.WideString();
            if (comment) r.WideString();
            if (values) ReadOptionElements(r, out type);
        }
        return Status(r) == 0 ? type : -1;
    }

    // DHCP_OPTION_DATA: its count and the pointer to its elements, then (deferred) its elements of a
    // type (DHCP_OPTION_DATA_TYPE) and what they point to (strings, bytes).
    static void WriteDataFlat(PSGPONdrWriter w, string[] values) {
        w.Align(4);
        w.U32((uint)values.Length); w.Pointer(values.Length > 0);
    }

    static void WriteDataDeferred(PSGPONdrWriter w, int type, string[] values) {
        if (values.Length == 0) return;
        w.U32((uint)values.Length);
        var bytes = new byte[values.Length][];
        for (int i = 0; i < values.Length; i++) {
            string value = values[i] ?? "";
            w.Align(4);
            w.U16((ushort)type); w.U16((ushort)type);
            switch (type) {
                case 0: w.U8(byte.Parse(value)); break;
                case 1: w.U16(ushort.Parse(value)); break;
                case 2: w.U32(uint.Parse(value)); break;
                case 3: { uint high, low; PSGPODhcpApi.SplitLong(value, out high, out low); w.U32(high); w.U32(low); break; }
                case 4: w.U32(PSGPODhcpApi.ParseAddress(value)); break;
                case 5: case 8: w.Pointer(true); break;
                case 6: case 7: bytes[i] = PSGPODhcpApi.ParseHex(value); w.U32((uint)bytes[i].Length); w.Pointer(true); break;
                default: throw new NotSupportedException("HGPM does not write the values of type " + type + ".");
            }
        }
        for (int i = 0; i < values.Length; i++) {
            if (type == 5 || type == 8) w.WideString(values[i] ?? "");
            else if (type == 6 || type == 7) w.Bytes(bytes[i]);
        }
    }

    // A [string, unique] parameter: its pointer, its string after it.
    static void WriteText(PSGPONdrWriter w, string value) {
        w.Pointer(value != null);
        if (value != null) w.WideString(value);
    }

    public void SetOptionValue(uint option, int level, uint subnet, uint reserved, int type, string[] values) {
        var w = Request();
        w.U32(option);
        WriteLevel(w, level, subnet, reserved);
        WriteDataFlat(w, values);
        WriteDataDeferred(w, type, values);
        Check(Status(Call(Srv, 12, w)), "Setting the option " + option + " on " + server);
    }

    public void RemoveOptionValue(uint option, int level, uint subnet, uint reserved) {
        var w = Request();
        w.U32(option);
        WriteLevel(w, level, subnet, reserved);
        Check(Status(Call(Srv, 15, w)), "Deleting the option " + option + " on " + server);
    }

    static uint VendorFlags(string vendor) { return vendor == null ? 0u : 3u; }

    // DHCP_OPTION: what it holds, then (deferred) its name, description and default value.
    class OptionFlat { public uint Id; public bool Name, Comment, Elements; public ushort Kind; }

    static OptionFlat ReadOptionFlat(PSGPONdrReader r) {
        r.Align(4);
        var f = new OptionFlat { Id = r.U32() };
        f.Name = r.Pointer(); f.Comment = r.Pointer();
        r.U32();
        f.Elements = r.Pointer();
        f.Kind = r.U16();
        return f;
    }

    static PSGPODhcpApiOptionInfo ReadOptionDeferred(PSGPONdrReader r, OptionFlat f) {
        var o = new PSGPODhcpApiOptionInfo { Id = f.Id, IsArray = f.Kind == 1, Name = "", Comment = "", Type = -1, Default = new string[0] };
        if (f.Name) o.Name = r.WideString();
        if (f.Comment) o.Comment = r.WideString();
        if (f.Elements) { int type; o.Default = ReadOptionElements(r, out type); o.Type = type; }
        return o;
    }

    // R_DhcpGetAllOptions: the definitions of the options of the server, of its vendor classes.
    public PSGPODhcpApiOptionInfo[] GetAllOptions() {
        var w = Request();
        w.U32(0);
        var r = Call(Srv2, 29, w);
        var found = new List<PSGPODhcpApiOptionInfo>();
        if (r.Pointer()) {
            r.U32();
            bool plain = r.Pointer();
            uint vendorCount = r.U32();
            bool vendors = r.Pointer();
            if (plain) {
                uint count = r.U32();
                if (r.Pointer()) {
                    r.U32();
                    var flats = new List<OptionFlat>();
                    for (uint i = 0; i < count; i++) flats.Add(ReadOptionFlat(r));
                    foreach (var f in flats) found.Add(ReadOptionDeferred(r, f));
                }
            }
            if (vendors) {
                r.U32();
                var flats = new List<OptionFlat>();
                var names = new List<bool[]>();
                for (uint i = 0; i < vendorCount; i++) {
                    flats.Add(ReadOptionFlat(r));
                    bool vendor = r.Pointer(), className = r.Pointer();
                    names.Add(new[] { vendor, className });
                }
                for (int i = 0; i < flats.Count; i++) {
                    var o = ReadOptionDeferred(r, flats[i]);
                    if (names[i][0]) o.VendorName = r.WideString();
                    if (names[i][1]) o.ClassName = r.WideString();
                    found.Add(o);
                }
            }
        }
        Check(Status(r), "The options defined on " + server);
        return found.ToArray();
    }

    // R_DhcpCreateOptionV5 ($create) or R_DhcpSetOptionInfoV5: a DHCP_OPTION.
    public void SetOptionInfo(uint option, string vendor, string name, string comment, int type, bool isArray, string[] defaults, bool create) {
        vendor = PSGPODhcpApi.Null(vendor);
        defaults = defaults ?? new string[0];
        var w = Request();
        w.U32(VendorFlags(vendor)); w.U32(option);
        WriteText(w, null); WriteText(w, vendor);
        w.Align(4);
        w.U32(option); w.Pointer(true); w.Pointer(true);
        WriteDataFlat(w, defaults);
        w.U16((ushort)(isArray ? 1 : 0));
        w.WideString(name ?? ""); w.WideString(comment ?? "");
        WriteDataDeferred(w, type, defaults);
        Check(Status(Call(Srv2, create ? 14 : 15, w)), (create ? "Defining the option " : "Changing the definition of the option ") + option + " on " + server);
    }

    public void RemoveOption(uint option, string vendor) {
        vendor = PSGPODhcpApi.Null(vendor);
        var w = Request();
        w.U32(VendorFlags(vendor)); w.U32(option);
        WriteText(w, null); WriteText(w, vendor);
        Check(Status(Call(Srv2, 18, w)), "Deleting the definition of the option " + option + " on " + server);
    }

    // R_DhcpGetAllOptionValues (the classes) or R_DhcpV4GetAllOptionValues ($policies): the values
    // of the options of a level, by set (a class or a policy, a vendor class).
    public PSGPODhcpApiOption[] GetAllOptionValues(int level, uint subnet, uint reserved, bool policies) {
        var w = Request();
        w.U32(0);
        WriteLevel(w, level, subnet, reserved);
        var r = Call(Srv2, policies ? 105 : 30, w);
        var found = new List<PSGPODhcpApiOption>();
        if (r.Pointer()) {
            r.U32();
            uint count = r.U32();
            if (r.Pointer()) {
                r.U32();
                var sets = new List<bool[]>();
                for (uint i = 0; i < count; i++) {
                    r.Align(4);
                    bool first = r.Pointer(), vendor = r.Pointer();
                    r.U32();
                    bool array = r.Pointer();
                    sets.Add(new[] { first, vendor, array });
                }
                foreach (var set in sets) {
                    string first = set[0] ? r.WideString() : "", vendor = set[1] ? r.WideString() : "";
                    if (!set[2]) continue;
                    uint values = r.U32();
                    if (!r.Pointer()) continue;
                    r.U32();
                    var ids = new uint[values];
                    var present = new bool[values];
                    for (uint i = 0; i < values; i++) {
                        r.Align(4);
                        ids[i] = r.U32();
                        r.U32();
                        present[i] = r.Pointer();
                    }
                    for (uint i = 0; i < values; i++) {
                        int type = -1;
                        string[] texts = present[i] ? ReadOptionElements(r, out type) : new string[0];
                        found.Add(new PSGPODhcpApiOption { Id = ids[i], Type = type, Values = texts, ClassName = policies ? "" : first, PolicyName = policies ? first : "", VendorName = vendor });
                    }
                }
            }
        }
        Check(Status(r), "The options " + (policies ? "of the policies " : "") + "of " + server);
        return found.ToArray();
    }

    // R_DhcpV4SetOptionValue (a policy) or R_DhcpSetOptionValueV5 (a user class, a vendor class).
    public void SetOptionValueOf(uint option, int level, uint subnet, uint reserved, string policy, string userClass, string vendor, int type, string[] values) {
        policy = PSGPODhcpApi.Null(policy); userClass = PSGPODhcpApi.Null(userClass); vendor = PSGPODhcpApi.Null(vendor);
        values = values ?? new string[0];
        var w = Request();
        w.U32(VendorFlags(vendor)); w.U32(option);
        WriteText(w, policy ?? userClass); WriteText(w, vendor);
        WriteLevel(w, level, subnet, reserved);
        WriteDataFlat(w, values);
        WriteDataDeferred(w, type, values);
        Check(Status(Call(Srv2, policy != null ? 101 : 19, w)), "Setting the option " + option + (policy != null ? " of the policy " + policy : "") + " on " + server);
    }

    public void RemoveOptionValueOf(uint option, int level, uint subnet, uint reserved, string policy, string userClass, string vendor) {
        policy = PSGPODhcpApi.Null(policy); userClass = PSGPODhcpApi.Null(userClass); vendor = PSGPODhcpApi.Null(vendor);
        var w = Request();
        w.U32(VendorFlags(vendor)); w.U32(option);
        WriteText(w, policy ?? userClass); WriteText(w, vendor);
        WriteLevel(w, level, subnet, reserved);
        Check(Status(Call(Srv2, policy != null ? 104 : 23, w)), "Deleting the option " + option + (policy != null ? " of the policy " + policy : "") + " on " + server);
    }

    // R_DhcpEnumClasses: DHCP_CLASS_INFO, its name, description and data deferred.
    public PSGPODhcpApiClass[] EnumClasses() {
        var found = new List<PSGPODhcpApiClass>();
        uint resume = 0;
        do {
            var w = Request();
            w.U32(0); w.U32(resume); w.U32(0xFFFFFFFF);
            var r = Call(Srv2, 28, w);
            resume = r.U32();
            if (r.Pointer()) {
                uint count = r.U32();
                if (r.Pointer()) {
                    r.U32();
                    var flats = new List<bool[]>();
                    var vendors = new List<bool>();
                    for (uint i = 0; i < count; i++) {
                        r.Align(4);
                        bool name = r.Pointer(), comment = r.Pointer();
                        r.U32();
                        vendors.Add(r.U32() != 0);
                        r.U32();
                        bool data = r.Pointer();
                        flats.Add(new[] { name, comment, data });
                    }
                    for (int i = 0; i < flats.Count; i++) {
                        var c = new PSGPODhcpApiClass { Name = "", Comment = "", IsVendor = vendors[i], Data = new byte[0] };
                        if (flats[i][0]) c.Name = r.WideString();
                        if (flats[i][1]) c.Comment = r.WideString();
                        if (flats[i][2]) c.Data = r.Bytes();
                        found.Add(c);
                    }
                }
            }
            r.U32(); r.U32();
            if (!Next(Status(r), "The classes of " + server)) break;
        } while (true);
        return found.ToArray();
    }

    // R_DhcpCreateClass ($create) or R_DhcpModifyClass: a DHCP_CLASS_INFO.
    public void SetClass(string name, string comment, bool isVendor, byte[] data, bool create) {
        data = data ?? new byte[0];
        var w = Request();
        w.U32(0);
        w.Align(4);
        w.Pointer(true); w.Pointer(true);
        w.U32((uint)data.Length); w.U32(isVendor ? 1u : 0u); w.U32(0);
        w.Pointer(true);
        w.WideString(name ?? ""); w.WideString(comment ?? "");
        w.Bytes(data);
        Check(Status(Call(Srv2, create ? 24 : 25, w)), (create ? "Adding the class " : "Changing the class ") + name + " on " + server);
    }

    public void DeleteClass(string name) {
        var w = Request();
        w.U32(0);
        WriteText(w, name);
        Check(Status(Call(Srv2, 26, w)), "Deleting the class " + name + " on " + server);
    }

    // DHCP_POLICY (and DHCP_POLICY_EX, its properties after): what it holds, then (deferred) its
    // name, its conditions, its expressions, its ranges, its description, its properties.
    class PolicyFlat { public bool Name, Conditions, Expressions, Ranges, Description, Properties; public uint Global, Subnet, Order, Enabled; }

    static PolicyFlat ReadPolicyFlat(PSGPONdrReader r, bool ex) {
        r.Align(4);
        var f = new PolicyFlat();
        f.Name = r.Pointer();
        f.Global = r.U32(); f.Subnet = r.U32(); f.Order = r.U32();
        f.Conditions = r.Pointer(); f.Expressions = r.Pointer(); f.Ranges = r.Pointer(); f.Description = r.Pointer();
        f.Enabled = r.U32();
        if (ex) f.Properties = r.Pointer();
        return f;
    }

    static PSGPODhcpApiPolicy ReadPolicyDeferred(PSGPONdrReader r, PolicyFlat f) {
        var p = new PSGPODhcpApiPolicy { Name = "", Description = "", IsGlobal = f.Global != 0, Subnet = f.Subnet, Order = f.Order, Enabled = f.Enabled != 0 };
        if (f.Name) p.Name = r.WideString();
        if (f.Conditions) {
            uint count = r.U32();
            var list = new List<PSGPODhcpApiCondition>();
            if (r.Pointer()) {
                r.U32();
                var deferred = new List<bool[]>();
                for (uint i = 0; i < count; i++) {
                    r.Align(4);
                    var c = new PSGPODhcpApiCondition { Parent = r.U32(), Type = r.U16() };
                    c.OptionId = r.U32(); c.SubOptionId = r.U32();
                    bool vendor = r.Pointer();
                    c.Operator = r.U16();
                    bool value = r.Pointer();
                    r.U32();
                    c.Value = new byte[0];
                    list.Add(c);
                    deferred.Add(new[] { vendor, value });
                }
                for (int i = 0; i < list.Count; i++) {
                    if (deferred[i][0]) list[i].VendorName = r.WideString();
                    if (deferred[i][1]) list[i].Value = r.Bytes();
                }
            }
            p.Conditions = list.ToArray();
        }
        if (f.Expressions) {
            uint count = r.U32();
            var list = new List<PSGPODhcpApiExpression>();
            if (r.Pointer()) {
                r.U32();
                for (uint i = 0; i < count; i++) {
                    r.Align(4);
                    var e = new PSGPODhcpApiExpression { Parent = r.U32() };
                    e.Operator = r.U16();
                    list.Add(e);
                }
            }
            p.Expressions = list.ToArray();
        }
        if (f.Ranges) {
            uint count = r.U32();
            var list = new List<PSGPODhcpApiRange>();
            if (r.Pointer()) {
                r.U32();
                for (uint i = 0; i < count; i++) {
                    var range = new PSGPODhcpApiRange { Start = r.U32() };
                    range.End = r.U32();
                    list.Add(range);
                }
            }
            p.Ranges = list.ToArray();
        }
        if (f.Description) p.Description = r.WideString();
        if (f.Properties) {
            // DHCP_PROPERTY_ARRAY (the DNS suffix of the policy): read past.
            uint count = r.U32();
            if (r.Pointer()) {
                r.U32();
                var kinds = new int[count];
                var deferred = new bool[count];
                for (uint i = 0; i < count; i++) {
                    r.Align(4);
                    r.U16(); r.U16();
                    int kind = r.U16();
                    kinds[i] = kind;
                    // The union aligned as its largest arm: a DWORD, a pointer.
                    r.Align(4);
                    switch (kind) {
                        case 0: r.U8(); break;
                        case 1: r.U16(); break;
                        case 2: r.U32(); break;
                        case 3: deferred[i] = r.Pointer(); break;
                        case 4: r.U32(); deferred[i] = r.Pointer(); break;
                        default: throw new FormatException("The DHCP server gave a property of type " + kind + ", which HGPM does not read.");
                    }
                }
                for (uint i = 0; i < count; i++) {
                    if (!deferred[i]) continue;
                    if (kinds[i] == 3) r.WideString(); else r.Bytes();
                }
            }
        }
        return p;
    }

    // An answer of R_DhcpV4EnumPolicies(Ex): its EnumInfo a pointer to the array ($pointer), or the
    // array itself (the IDL of [MS-DHCPM] writes LPDHCP_POLICY_ARRAY EnumInfo).
    static List<PSGPODhcpApiPolicy> ReadPolicies(byte[] answer, bool ex, bool pointer, out uint resume, out uint code) {
        var r = new PSGPONdrReader(answer);
        resume = r.U32();
        var found = new List<PSGPODhcpApiPolicy>();
        if (!pointer || r.Pointer()) {
            uint count = r.U32();
            if (r.Pointer()) {
                r.U32();
                var flats = new List<PolicyFlat>();
                for (uint i = 0; i < count; i++) flats.Add(ReadPolicyFlat(r, ex));
                foreach (var f in flats) found.Add(ReadPolicyDeferred(r, f));
            }
        }
        r.U32(); r.U32();
        code = Status(r);
        return found;
    }

    List<PSGPODhcpApiPolicy> EnumPoliciesOf(bool global, uint subnet, bool ex) {
        var found = new List<PSGPODhcpApiPolicy>();
        uint resume = 0;
        do {
            var w = Request();
            w.U32(resume); w.U32(0xFFFFFFFF); w.U32(global ? 1u : 0u); w.U32(subnet);
            byte[] answer = transport(Srv2, ex ? 129 : 112, w.ToArray());
            uint code;
            List<PSGPODhcpApiPolicy> read;
            try { read = ReadPolicies(answer, ex, true, out resume, out code); }
            catch (FormatException) { read = ReadPolicies(answer, ex, false, out resume, out code); }
            found.AddRange(read);
            if (!Next(code, "The policies of " + (global ? server : "the scope " + Address(subnet) + " of " + server))) break;
        } while (true);
        return found;
    }

    // The policies of the server ($global) or of a scope: by R_DhcpV4EnumPoliciesEx, which gives them
    // all, else (a server before Windows Server 2012 R2) by R_DhcpV4EnumPolicies.
    public PSGPODhcpApiPolicy[] EnumPolicies(bool global, uint subnet) {
        try { return EnumPoliciesOf(global, subnet, true).ToArray(); }
        catch (Exception e) when (Unknown(e)) { return EnumPoliciesOf(global, subnet, false).ToArray(); }
    }

    // The server does not know the call: a fault of RPC (the client of Samba), or
    // RPC_S_PROCNUM_OUT_OF_RANGE.
    static bool Unknown(Exception e) {
        var error = e.GetBaseException() as PSGPODhcpApiException;
        return error != null && (error.Code == 0 || error.Code == 1745);
    }

    static void WritePolicy(PSGPONdrWriter w, PSGPODhcpApiPolicy p) {
        var conditions = p.Conditions ?? new PSGPODhcpApiCondition[0];
        var expressions = p.Expressions ?? new PSGPODhcpApiExpression[0];
        var ranges = p.Ranges ?? new PSGPODhcpApiRange[0];
        w.Align(4);
        w.Pointer(p.Name != null);
        w.U32(p.IsGlobal ? 1u : 0u); w.U32(p.Subnet); w.U32(p.Order);
        w.Pointer(true); w.Pointer(true); w.Pointer(true);
        w.Pointer(true);
        w.U32(p.Enabled ? 1u : 0u);
        if (p.Name != null) w.WideString(p.Name);
        w.U32((uint)conditions.Length); w.Pointer(conditions.Length > 0);
        if (conditions.Length > 0) {
            w.U32((uint)conditions.Length);
            foreach (var c in conditions) {
                var value = c.Value ?? new byte[0];
                w.Align(4);
                w.U32(c.Parent); w.U16((ushort)c.Type); w.U32(c.OptionId); w.U32(c.SubOptionId);
                w.Pointer(PSGPODhcpApi.Null(c.VendorName) != null);
                w.U16((ushort)c.Operator);
                w.Pointer(value.Length > 0);
                w.U32((uint)value.Length);
            }
            foreach (var c in conditions) {
                if (PSGPODhcpApi.Null(c.VendorName) != null) w.WideString(c.VendorName);
                if (c.Value != null && c.Value.Length > 0) w.Bytes(c.Value);
            }
        }
        w.U32((uint)expressions.Length); w.Pointer(expressions.Length > 0);
        if (expressions.Length > 0) {
            w.U32((uint)expressions.Length);
            foreach (var e in expressions) { w.Align(4); w.U32(e.Parent); w.U16((ushort)e.Operator); }
        }
        w.Align(4);
        w.U32((uint)ranges.Length); w.Pointer(ranges.Length > 0);
        if (ranges.Length > 0) {
            w.U32((uint)ranges.Length);
            foreach (var range in ranges) { w.U32(range.Start); w.U32(range.End); }
        }
        w.WideString(p.Description ?? "");
    }

    public void CreatePolicy(PSGPODhcpApiPolicy policy) {
        var w = Request();
        WritePolicy(w, policy);
        Check(Status(Call(Srv2, 108, w)), "Creating the policy " + policy.Name + " on " + server);
    }

    // R_DhcpV4SetPolicy: the fields of DHCP_POLICY_FIELDS_TO_UPDATE given in $fields.
    public void SetPolicy(uint fields, bool global, uint subnet, string name, PSGPODhcpApiPolicy policy) {
        var w = Request();
        w.U32(fields); w.U32(global ? 1u : 0u); w.U32(subnet);
        WriteText(w, name);
        WritePolicy(w, policy);
        Check(Status(Call(Srv2, 110, w)), "Changing the policy " + name + " on " + server);
    }

    public void DeletePolicy(bool global, uint subnet, string name) {
        var w = Request();
        w.U32(global ? 1u : 0u); w.U32(subnet);
        WriteText(w, name);
        Check(Status(Call(Srv2, 111, w)), "Deleting the policy " + name + " on " + server);
    }

    public void ChangePolicyRange(uint subnet, string name, uint start, uint end, bool add) {
        var w = Request();
        w.U32(subnet);
        WriteText(w, name);
        w.Align(4);
        w.U32(start); w.U32(end);
        string what = (add ? "Adding the range " : "Removing the range ") + Address(start) + " - " + Address(end) + " of the policy " + name;
        Check(Status(Call(Srv2, add ? 113 : 114, w)), what + " on " + server);
    }
}

// The RPC client of Samba: a python3 process, which reads a request by line ("<interface> <opnum>
// <stub in Base64>") and answers by line ("OK <stub in Base64>", or "ERR <message>").
public class PSGPODhcpRpcHelper : IDisposable {
    readonly System.Diagnostics.Process process;
    readonly Queue<string> errors = new Queue<string>();
    readonly object gate = new object();
    public string Binding { get; private set; }

    public PSGPODhcpRpcHelper(string python, string script, string binding) {
        Binding = binding;
        var info = new System.Diagnostics.ProcessStartInfo(python) {
            UseShellExecute = false, CreateNoWindow = true,
            RedirectStandardInput = true, RedirectStandardOutput = true, RedirectStandardError = true };
        info.ArgumentList.Add("-I");
        info.ArgumentList.Add("-c");
        info.ArgumentList.Add(script);
        info.ArgumentList.Add(binding);
        process = new System.Diagnostics.Process { StartInfo = info };
        process.ErrorDataReceived += (sender, e) => {
            if (e.Data == null) return;
            lock (errors) { errors.Enqueue(e.Data); while (errors.Count > 10) errors.Dequeue(); }
        };
        process.Start();
        process.BeginErrorReadLine();
    }

    public bool HasExited { get { return process.HasExited; } }

    public byte[] Request(int iface, int opnum, byte[] stub) {
        lock (gate) {
            string line = null;
            try {
                process.StandardInput.WriteLine(iface + " " + opnum + " " + Convert.ToBase64String(stub));
                process.StandardInput.Flush();
                line = process.StandardOutput.ReadLine();
            } catch (System.IO.IOException) { }
            if (line == null) {
                string said;
                lock (errors) { said = string.Join(" ", errors.ToArray()); }
                throw new PSGPODhcpApiException(0, "The RPC client of Samba stopped (" + Binding + ")" + (said.Length > 0 ? ": " + said : "."));
            }
            if (line.StartsWith("OK")) return Convert.FromBase64String(line.Substring(2).Trim());
            throw new PSGPODhcpApiException(0, "The DHCP server over RPC (" + Binding + "): " + (line.StartsWith("ERR ") ? line.Substring(4) : line));
        }
    }

    public void Dispose() {
        try {
            if (!process.HasExited) {
                process.StandardInput.Close();
                if (!process.WaitForExit(2000)) process.Kill();
            }
        } catch (InvalidOperationException) { }
        process.Dispose();
    }
}
'@

# The RPC client of Samba (python3, run with -I): binding first argument; Kerberos only, with the
# ticket of the user (KRB5CCNAME). A connection by interface, made at its first request: the
# endpoint mapper (0) anonymous; dhcpsrv (1) and dhcpsrv2 (2) contexts of one connection to the
# management interface of the server, which authenticates them. Samba binds a raw connection
# (ClientConnection) with its own credentials only without authentication, and crashes when a
# context of another connection is given the parameters and credentials again (4.22): neither is
# done here.
$script:PSGPODhcpRpcHelperScript = @'
import base64
import sys

def answer(text):
    sys.stdout.write(text + "\n")
    sys.stdout.flush()

def message(error):
    args = getattr(error, "args", ())
    if len(args) == 2 and isinstance(args[0], int):
        text = "%s (0x%08X)" % (args[1], args[0] & 0xFFFFFFFF)
    else:
        text = str(error) or type(error).__name__
    return text.replace("\r", " ").replace("\n", " ").encode("ascii", "backslashreplace").decode("ascii")

try:
    from samba import credentials, param
    from samba.dcerpc import base, mgmt
    lp = param.LoadParm()
    lp.load_default()
    creds = credentials.Credentials()
    creds.guess(lp)
    creds.set_kerberos_state(credentials.MUST_USE_KERBEROS)
    anonymous = credentials.Credentials()
    anonymous.guess(lp)
    anonymous.set_anonymous()
    failed = None
except Exception as error:
    failed = "The RPC client of Samba (python3-samba) is not there: " + message(error)

binding = sys.argv[1]
syntaxes = {
    "0": ("e1af8308-5d1f-11c9-91a4-08002b14a0fa", 3),
    "1": ("6bffd098-a112-3610-9833-46c3f874532d", 1),
    "2": ("5b821720-f63b-11d0-aad2-00c04fc324db", 1),
}
connections = {}

def connect(iface):
    if iface == "0":
        return base.ClientConnection(binding, syntaxes[iface], lp, anonymous)
    if "basis" not in connections:
        connections["basis"] = mgmt.mgmt(binding, lp, creds)
    return base.ClientConnection(binding, syntaxes[iface], basis_connection=connections["basis"])

while True:
    line = sys.stdin.readline()
    if not line:
        break
    if failed:
        answer("ERR " + failed)
        continue
    try:
        parts = line.split()
        iface, opnum = parts[0], int(parts[1])
        data = base64.b64decode(parts[2]) if len(parts) > 2 else b""
        connection = connections.get(iface)
        if connection is None:
            connection = connect(iface)
            connections[iface] = connection
        answer("OK " + base64.b64encode(connection.request(opnum, data)).decode("ascii"))
    except Exception as error:
        connections.clear()
        answer("ERR " + message(error))
'@

# The RPC clients of Samba of this process, by binding: started once, kept.
$script:PSGPODhcpRpcHelpers = @{}

# The TCP ports of the DHCP servers of Windows, by name, as their endpoint mappers gave them: asked
# again once a call cannot reach the server (started again, it may have another).
$script:PSGPODhcpRpcPorts = @{}

# The RPC client of Samba of a binding: the one kept, or a new one.
function Get-PSGPODhcpRpcHelper {
    [CmdletBinding()]
    [OutputType([PSGPODhcpRpcHelper])]
    param([Parameter(Mandatory)] [string]$Binding)

    $helper = $script:PSGPODhcpRpcHelpers[$Binding]
    if ($helper -and $helper.HasExited) {
        $helper.Dispose()
        $helper = $null
    }
    if (-not $helper) {
        $python = Get-Command -Name python3 -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $python) { throw 'The DHCP server of Windows is read from Linux by the RPC client of Samba: install python3 and python3-samba.' }
        $helper = [PSGPODhcpRpcHelper]::new($python.Source, $script:PSGPODhcpRpcHelperScript, $Binding)
        $script:PSGPODhcpRpcHelpers[$Binding] = $helper
    }
    $helper
}

# The binding of the DHCP server of Windows for the RPC client of Samba: TCP, the port its endpoint
# mapper gives (port 135, asked once), sealed; its RpcBinding instead when it has one.
function Get-PSGPODhcpRpcBinding {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsWindowsDhcpServer]$DhcpServer)

    if ($DhcpServer.RpcBinding) { return $DhcpServer.RpcBinding }
    $port = $script:PSGPODhcpRpcPorts[$DhcpServer.Name]
    if (-not $port) {
        $mapper = "ncacn_ip_tcp:$($DhcpServer.Name)[135]"
        try {
            $port = [PSGPODhcpRpc]::MapTcpPort($DhcpServer.Name, (Get-PSGPODhcpRpcHelper -Binding $mapper))
        } finally {
            # Asked once: its client of Samba is not kept.
            if ($script:PSGPODhcpRpcHelpers.ContainsKey($mapper)) {
                $script:PSGPODhcpRpcHelpers[$mapper].Dispose()
                $script:PSGPODhcpRpcHelpers.Remove($mapper)
            }
        }
        $script:PSGPODhcpRpcPorts[$DhcpServer.Name] = $port
    }
    "ncacn_ip_tcp:$($DhcpServer.Name)[$port,seal]"
}

# A call to the DHCP server of Windows from Linux, as Invoke-PSGPODhcpApi makes it with dhcpsapi.dll.
function Invoke-PSGPODhcpRpc {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsWindowsDhcpServer]$DhcpServer,
        [Parameter(Mandatory)] [string]$Operation,
        [object[]]$ArgumentList = @()
    )

    Initialize-PSGPODhcpApi
    try {
        $binding = Get-PSGPODhcpRpcBinding -DhcpServer $DhcpServer
        $client = [PSGPODhcpRpc]::new($DhcpServer.Name, (Get-PSGPODhcpRpcHelper -Binding $binding))
        $client.$Operation.Invoke([object[]]$ArgumentList)
    } catch {
        $base = $_.Exception.GetBaseException()
        # The server not reached (no answer of DHCP): its port is asked again at the next call.
        if ($base -isnot [PSGPODhcpApiException] -or $base.Code -eq 0) { $script:PSGPODhcpRpcPorts.Remove($DhcpServer.Name) }
        throw $base.Message
    }
}
