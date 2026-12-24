<#
    The DHCP server of Windows Server over its own RPC ([MS-DHCPM]), with the identity of the user
    (Kerberos), as the DHCP console of Windows reads and writes it:

    - Windows: dhcpsapi.dll, the client of the system (there without the RSAT);
    - Linux: the RPC client of Samba (python3-samba), the requests encoded by HGPM
      (PSGPODhcpRpc.ps1).

    Both give the same answers (PSGPODhcpApi*): the scopes (subnets) and their info, their elements
    (the range, the exclusions, the reservations), their clients (the leases, and the names and
    descriptions of the reservations), the options of the server, of a scope, of a reservation.
    The addresses are numbers in the order of the protocol (DHCP_IP_ADDRESS: 192.168.250.0 is
    0xC0A8FA00). 64-bit processes only.
#>

$script:PSGPODhcpApiSource = @'
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text;

public class PSGPODhcpApiSubnet { public uint Address; public uint Mask; public string Name; public string Comment; public int State; }
public class PSGPODhcpApiRange { public uint Start; public uint End; }
public class PSGPODhcpApiReservation { public uint Address; public byte[] ClientUid; public byte Types; }
public class PSGPODhcpApiClient { public uint Address; public uint Mask; public byte[] HardwareAddress; public string Name; public string Comment; public long Expires; public byte ClientType; public byte AddressState; }
// A value of an option: of a user class (ClassName), of a vendor class (VendorName), of a policy
// (PolicyName); empty: of every client.
public class PSGPODhcpApiOption { public uint Id; public int Type; public string[] Values; public string ClassName = ""; public string VendorName = ""; public string PolicyName = ""; }
// The definition of an option (DHCP_OPTION): its type that of its default value.
public class PSGPODhcpApiOptionInfo { public uint Id; public string Name; public string Comment; public int Type; public bool IsArray; public string[] Default; public string VendorName = ""; public string ClassName = ""; }
public class PSGPODhcpApiClass { public string Name; public string Comment; public bool IsVendor; public byte[] Data; }
// A policy (DHCP_POLICY): its conditions under its expressions, Expressions[0] the root.
public class PSGPODhcpApiCondition { public uint Parent; public int Type; public uint OptionId; public uint SubOptionId; public string VendorName; public int Operator; public byte[] Value; }
public class PSGPODhcpApiExpression { public uint Parent; public int Operator; }
public class PSGPODhcpApiPolicy {
    public string Name; public bool IsGlobal; public uint Subnet; public uint Order; public string Description; public bool Enabled;
    public PSGPODhcpApiCondition[] Conditions = new PSGPODhcpApiCondition[0];
    public PSGPODhcpApiExpression[] Expressions = new PSGPODhcpApiExpression[0];
    public PSGPODhcpApiRange[] Ranges = new PSGPODhcpApiRange[0];
}

public class PSGPODhcpApiException : Exception {
    public uint Code;
    public PSGPODhcpApiException(uint code, string message) : base(message) { Code = code; }
}

public static class PSGPODhcpApi {
    const uint ERROR_MORE_DATA = 234, ERROR_NO_MORE_ITEMS = 259;

    [StructLayout(LayoutKind.Sequential)] struct DHCP_IP_ARRAY { public uint NumElements; public IntPtr Elements; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_HOST_INFO { public uint IpAddress; public IntPtr NetBiosName; public IntPtr HostName; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_SUBNET_INFO { public uint SubnetAddress; public uint SubnetMask; public IntPtr SubnetName; public IntPtr SubnetComment; public DHCP_HOST_INFO PrimaryHost; public int SubnetState; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_ELEMENT_ARRAY { public uint NumElements; public IntPtr Elements; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_SUBNET_ELEMENT_DATA_V5 { public int ElementType; public IntPtr Element; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_BOOTP_IP_RANGE { public uint StartAddress; public uint EndAddress; public uint BootpAllocated; public uint MaxBootpAllowed; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_IP_RANGE { public uint StartAddress; public uint EndAddress; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_BINARY_DATA { public uint DataLength; public IntPtr Data; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_IP_RESERVATION_V4 { public uint ReservedIpAddress; public IntPtr ReservedForClient; public byte bAllowedClientTypes; }
    [StructLayout(LayoutKind.Sequential)] struct DATE_TIME { public uint dwLowDateTime; public uint dwHighDateTime; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_CLIENT_INFO_V5 { public uint ClientIpAddress; public uint SubnetMask; public DHCP_BINARY_DATA ClientHardwareAddress; public IntPtr ClientName; public IntPtr ClientComment; public DATE_TIME ClientLeaseExpires; public DHCP_HOST_INFO OwnerHost; public byte bClientType; public byte AddressState; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_CLIENT_INFO_V4 { public uint ClientIpAddress; public uint SubnetMask; public DHCP_BINARY_DATA ClientHardwareAddress; public IntPtr ClientName; public IntPtr ClientComment; public DATE_TIME ClientLeaseExpires; public DHCP_HOST_INFO OwnerHost; public byte bClientType; }
    // The union of DHCP_SEARCH_INFO, of DHCP_OPTION_SCOPE_INFO and of DHCP_OPTION_DATA_ELEMENT
    // starts at 8 in a 64-bit process: the address in the low half of the first IntPtr.
    [StructLayout(LayoutKind.Sequential)] struct DHCP_SEARCH_INFO { public int SearchType; public IntPtr Union0; public IntPtr Union1; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_OPTION_SCOPE_INFO { public int ScopeType; public IntPtr Union; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_OPTION_DATA_ELEMENT { public int OptionType; public IntPtr Union0; public IntPtr Union1; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_OPTION_DATA { public uint NumElements; public IntPtr Elements; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_OPTION_VALUE { public uint OptionID; public DHCP_OPTION_DATA Value; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_OPTION { public uint OptionID; public IntPtr OptionName; public IntPtr OptionComment; public DHCP_OPTION_DATA DefaultValue; public int OptionType; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_ALL_OPTIONS { public uint Flags; public IntPtr NonVendorOptions; public uint NumVendorOptions; public IntPtr VendorOptions; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_VENDOR_OPTION { public DHCP_OPTION Option; public IntPtr VendorName; public IntPtr ClassName; }
    // DHCP_ALL_OPTION_VALUES and DHCP_ALL_OPTION_VALUES_PB: their sets of values, of a class or of
    // a policy (ClassName), of a vendor class.
    [StructLayout(LayoutKind.Sequential)] struct DHCP_ALL_OPTION_VALUES { public uint Flags; public uint NumElements; public IntPtr Options; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_OPTION_SET { public IntPtr ClassName; public IntPtr VendorName; public int IsVendor; public IntPtr OptionsArray; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_CLASS_INFO { public IntPtr ClassName; public IntPtr ClassComment; public uint ClassDataLength; public int IsVendor; public uint Flags; public IntPtr ClassData; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_POL_COND { public uint ParentExpr; public int Type; public uint OptionID; public uint SubOptionID; public IntPtr VendorName; public int Operator; public IntPtr Value; public uint ValueLength; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_POL_EXPR { public uint ParentExpr; public int Operator; }
    [StructLayout(LayoutKind.Sequential)] struct DHCP_POLICY { public IntPtr PolicyName; public int IsGlobalPolicy; public uint Subnet; public uint ProcessingOrder; public IntPtr Conditions; public IntPtr Expressions; public IntPtr Ranges; public IntPtr Description; public int Enabled; }
    // DHCP_POLICY then its properties (the DNS suffix), as the Ex functions give it.
    [StructLayout(LayoutKind.Sequential)] struct DHCP_POLICY_EX { public DHCP_POLICY Policy; public IntPtr Properties; }

    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpGetVersion(string server, out uint major, out uint minor);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpEnumSubnets(string server, ref uint resume, uint preferred, out IntPtr info, out uint read, out uint total);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpGetSubnetInfo(string server, uint subnet, out IntPtr info);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpSetSubnetInfo(string server, uint subnet, ref DHCP_SUBNET_INFO info);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpCreateSubnet(string server, uint subnet, ref DHCP_SUBNET_INFO info);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpDeleteSubnet(string server, uint subnet, int force);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpEnumSubnetElementsV5(string server, uint subnet, int type, ref uint resume, uint preferred, out IntPtr info, out uint read, out uint total);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpAddSubnetElementV5(string server, uint subnet, ref DHCP_SUBNET_ELEMENT_DATA_V5 element);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpRemoveSubnetElementV5(string server, uint subnet, ref DHCP_SUBNET_ELEMENT_DATA_V5 element, int force);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpEnumSubnetClientsV5(string server, uint subnet, ref uint resume, uint preferred, out IntPtr info, out uint read, out uint total);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpGetClientInfoV4(string server, ref DHCP_SEARCH_INFO search, out IntPtr info);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpSetClientInfoV4(string server, ref DHCP_CLIENT_INFO_V4 info);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpDeleteClientInfo(string server, ref DHCP_SEARCH_INFO search);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpEnumOptionValues(string server, ref DHCP_OPTION_SCOPE_INFO scope, ref uint resume, uint preferred, out IntPtr values, out uint read, out uint total);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpSetOptionValue(string server, uint option, ref DHCP_OPTION_SCOPE_INFO scope, ref DHCP_OPTION_DATA value);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpRemoveOptionValue(string server, uint option, ref DHCP_OPTION_SCOPE_INFO scope);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpGetOptionInfo(string server, uint option, out IntPtr info);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpGetAllOptions(string server, uint flags, out IntPtr options);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpCreateOptionV5(string server, uint flags, uint option, string className, string vendorName, ref DHCP_OPTION info);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpSetOptionInfoV5(string server, uint flags, uint option, string className, string vendorName, ref DHCP_OPTION info);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpRemoveOptionV5(string server, uint flags, uint option, string className, string vendorName);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpGetAllOptionValues(string server, uint flags, ref DHCP_OPTION_SCOPE_INFO scope, out IntPtr values);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpV4GetAllOptionValues(string server, uint flags, ref DHCP_OPTION_SCOPE_INFO scope, out IntPtr values);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpSetOptionValueV5(string server, uint flags, uint option, string className, string vendorName, ref DHCP_OPTION_SCOPE_INFO scope, ref DHCP_OPTION_DATA value);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpV4SetOptionValue(string server, uint flags, uint option, string policyName, string vendorName, ref DHCP_OPTION_SCOPE_INFO scope, ref DHCP_OPTION_DATA value);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpRemoveOptionValueV5(string server, uint flags, uint option, string className, string vendorName, ref DHCP_OPTION_SCOPE_INFO scope);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpV4RemoveOptionValue(string server, uint flags, uint option, string policyName, string vendorName, ref DHCP_OPTION_SCOPE_INFO scope);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpEnumClasses(string server, uint reserved, ref uint resume, uint preferred, out IntPtr classes, out uint read, out uint total);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpCreateClass(string server, uint reserved, ref DHCP_CLASS_INFO info);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpModifyClass(string server, uint reserved, ref DHCP_CLASS_INFO info);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpDeleteClass(string server, uint reserved, string name);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpV4EnumPolicies(string server, ref uint resume, uint preferred, int global, uint subnet, out IntPtr policies, out uint read, out uint total);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpV4EnumPoliciesEx(string server, ref uint resume, uint preferred, int global, uint subnet, out IntPtr policies, out uint read, out uint total);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpV4CreatePolicy(string server, IntPtr policy);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpV4SetPolicy(string server, uint fields, int global, uint subnet, string name, IntPtr policy);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpV4DeletePolicy(string server, int global, uint subnet, string name);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpV4AddPolicyRange(string server, uint subnet, string name, ref DHCP_IP_RANGE range);
    [DllImport("dhcpsapi.dll", CharSet = CharSet.Unicode)] static extern uint DhcpV4RemovePolicyRange(string server, uint subnet, string name, ref DHCP_IP_RANGE range);
    [DllImport("dhcpsapi.dll")] static extern void DhcpRpcFreeMemory(IntPtr buffer);

    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern IntPtr LoadLibraryEx(string file, IntPtr reserved, uint flags);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern int FormatMessage(uint flags, IntPtr source, uint id, uint language, StringBuilder buffer, int size, IntPtr arguments);

    // What an error of the DHCP server says (its messages are in dhcpsapi.dll), else of the system.
    static string Message(uint code) {
        var text = new StringBuilder(1024);
        IntPtr module = LoadLibraryEx("dhcpsapi.dll", IntPtr.Zero, 0x00000002);
        int length = FormatMessage(0x00000800 | 0x00001000 | 0x00000200, module, code, 0, text, text.Capacity, IntPtr.Zero);
        if (length > 0) return text.ToString().Trim();
        return new Win32Exception((int)code).Message;
    }

    static void Check(uint code, string what) {
        if (code != 0) throw new PSGPODhcpApiException(code, what + ": " + Message(code) + " (" + code + ")");
    }

    static void Assert64() {
        if (IntPtr.Size != 8) throw new PlatformNotSupportedException("The DHCP server of Windows is read by a 64-bit PowerShell only.");
    }

    static string Text(IntPtr p) { return p == IntPtr.Zero ? "" : Marshal.PtrToStringUni(p); }

    static byte[] Bytes(DHCP_BINARY_DATA data) {
        var bytes = new byte[data.DataLength];
        if (data.DataLength > 0 && data.Data != IntPtr.Zero) Marshal.Copy(data.Data, bytes, 0, (int)data.DataLength);
        return bytes;
    }

    // An empty name is none (PowerShell gives "" for $null).
    internal static string Null(string text) { return string.IsNullOrEmpty(text) ? null : text; }

    // Bytes written in hexadecimal (0a-0b, 0A:0B, 0a0b); none for an empty text.
    internal static byte[] ParseHex(string text) {
        string digits = (text ?? "").Replace("-", "").Replace(":", "").Replace(" ", "");
        if (digits.StartsWith("0x", StringComparison.OrdinalIgnoreCase)) digits = digits.Substring(2);
        if (digits.Length % 2 != 0) throw new FormatException(text + " is not bytes in hexadecimal.");
        var bytes = new byte[digits.Length / 2];
        for (int i = 0; i < bytes.Length; i++) bytes[i] = Convert.ToByte(digits.Substring(2 * i, 2), 16);
        return bytes;
    }

    // A number of 64 bits (DWORD_DWORD): its high half first.
    internal static void SplitLong(string text, out uint high, out uint low) {
        ulong value = ulong.Parse(text);
        high = (uint)(value >> 32);
        low = (uint)value;
    }

    // Memory given to the API, freed after the call.
    static IntPtr Alloc(int size, List<IntPtr> memory) {
        IntPtr p = Marshal.AllocHGlobal(Math.Max(1, size));
        memory.Add(p);
        return p;
    }

    static IntPtr Wide(string text, List<IntPtr> memory) {
        if (text == null) return IntPtr.Zero;
        IntPtr p = Marshal.StringToHGlobalUni(text);
        memory.Add(p);
        return p;
    }

    static void Free(List<IntPtr> memory) { foreach (var p in memory) Marshal.FreeHGlobal(p); }

    internal static string Address(uint a) { return (a >> 24) + "." + ((a >> 16) & 255) + "." + ((a >> 8) & 255) + "." + (a & 255); }

    internal static uint ParseAddress(string text) {
        var parts = text.Trim().Split('.');
        if (parts.Length != 4) throw new FormatException(text + " is not an IPv4 address.");
        uint value = 0;
        foreach (var part in parts) value = (value << 8) | byte.Parse(part);
        return value;
    }

    public static string GetVersion(string server) {
        Assert64();
        uint major, minor;
        Check(DhcpGetVersion(server, out major, out minor), "The version of the DHCP server " + server);
        return major + "." + minor;
    }

    public static uint[] EnumSubnets(string server) {
        Assert64();
        var found = new List<uint>();
        uint resume = 0;
        while (true) {
            IntPtr info; uint read, total;
            uint code = DhcpEnumSubnets(server, ref resume, 0xFFFFFFFF, out info, out read, out total);
            if (code == ERROR_NO_MORE_ITEMS) break;
            if (code != 0 && code != ERROR_MORE_DATA) Check(code, "The scopes of " + server);
            if (info != IntPtr.Zero) {
                var array = (DHCP_IP_ARRAY)Marshal.PtrToStructure(info, typeof(DHCP_IP_ARRAY));
                for (int i = 0; i < array.NumElements; i++) found.Add((uint)Marshal.ReadInt32(array.Elements, i * 4));
                DhcpRpcFreeMemory(info);
            }
            if (code == 0) break;
        }
        return found.ToArray();
    }

    public static PSGPODhcpApiSubnet GetSubnetInfo(string server, uint subnet) {
        Assert64();
        IntPtr info;
        Check(DhcpGetSubnetInfo(server, subnet, out info), "The scope " + Address(subnet) + " of " + server);
        try {
            var s = (DHCP_SUBNET_INFO)Marshal.PtrToStructure(info, typeof(DHCP_SUBNET_INFO));
            return new PSGPODhcpApiSubnet { Address = s.SubnetAddress, Mask = s.SubnetMask, Name = Text(s.SubnetName), Comment = Text(s.SubnetComment), State = s.SubnetState };
        } finally { DhcpRpcFreeMemory(info); }
    }

    // Creates a scope ($create), or changes its name, description and state: the rest of its info
    // (its primary host) kept.
    public static void SetSubnetInfo(string server, uint subnet, uint mask, string name, string comment, int state, bool create) {
        Assert64();
        var s = new DHCP_SUBNET_INFO { SubnetAddress = subnet, SubnetMask = mask, SubnetState = state };
        IntPtr existing = IntPtr.Zero;
        if (!create) {
            Check(DhcpGetSubnetInfo(server, subnet, out existing), "The scope " + Address(subnet) + " of " + server);
            var old = (DHCP_SUBNET_INFO)Marshal.PtrToStructure(existing, typeof(DHCP_SUBNET_INFO));
            s.SubnetMask = old.SubnetMask;
            s.PrimaryHost = old.PrimaryHost;
        }
        s.SubnetName = Marshal.StringToHGlobalUni(name ?? "");
        s.SubnetComment = Marshal.StringToHGlobalUni(comment ?? "");
        try {
            if (create) Check(DhcpCreateSubnet(server, subnet, ref s), "Creating the scope " + Address(subnet) + " on " + server);
            else Check(DhcpSetSubnetInfo(server, subnet, ref s), "Changing the scope " + Address(subnet) + " on " + server);
        } finally {
            Marshal.FreeHGlobal(s.SubnetName);
            Marshal.FreeHGlobal(s.SubnetComment);
            if (existing != IntPtr.Zero) DhcpRpcFreeMemory(existing);
        }
    }

    public static void DeleteSubnet(string server, uint subnet, bool force) {
        Assert64();
        Check(DhcpDeleteSubnet(server, subnet, force ? 0 : 1), "Deleting the scope " + Address(subnet) + " on " + server);
    }

    // The elements of a scope of a type: 0 its ranges, 2 its reservations, 3 its exclusions.
    static List<DHCP_SUBNET_ELEMENT_DATA_V5> EnumElements(string server, uint subnet, int type, List<IntPtr> buffers) {
        var found = new List<DHCP_SUBNET_ELEMENT_DATA_V5>();
        uint resume = 0;
        int size = Marshal.SizeOf(typeof(DHCP_SUBNET_ELEMENT_DATA_V5));
        while (true) {
            IntPtr info; uint read, total;
            uint code = DhcpEnumSubnetElementsV5(server, subnet, type, ref resume, 0xFFFFFFFF, out info, out read, out total);
            if (code == ERROR_NO_MORE_ITEMS) break;
            if (code != 0 && code != ERROR_MORE_DATA) Check(code, "The elements of the scope " + Address(subnet) + " of " + server);
            if (info != IntPtr.Zero) {
                buffers.Add(info);
                var array = (DHCP_ELEMENT_ARRAY)Marshal.PtrToStructure(info, typeof(DHCP_ELEMENT_ARRAY));
                for (int i = 0; i < array.NumElements; i++) found.Add((DHCP_SUBNET_ELEMENT_DATA_V5)Marshal.PtrToStructure(array.Elements + i * size, typeof(DHCP_SUBNET_ELEMENT_DATA_V5)));
            }
            if (code == 0) break;
        }
        return found;
    }

    public static PSGPODhcpApiRange[] EnumRanges(string server, uint subnet, bool exclusions) {
        Assert64();
        var buffers = new List<IntPtr>();
        try {
            var found = new List<PSGPODhcpApiRange>();
            foreach (var element in EnumElements(server, subnet, exclusions ? 3 : 0, buffers)) {
                if (element.Element == IntPtr.Zero) continue;
                var range = (DHCP_IP_RANGE)Marshal.PtrToStructure(element.Element, typeof(DHCP_IP_RANGE));
                found.Add(new PSGPODhcpApiRange { Start = range.StartAddress, End = range.EndAddress });
            }
            return found.ToArray();
        } finally { foreach (var b in buffers) DhcpRpcFreeMemory(b); }
    }

    public static PSGPODhcpApiReservation[] EnumReservations(string server, uint subnet) {
        Assert64();
        var buffers = new List<IntPtr>();
        try {
            var found = new List<PSGPODhcpApiReservation>();
            foreach (var element in EnumElements(server, subnet, 2, buffers)) {
                if (element.Element == IntPtr.Zero) continue;
                var r = (DHCP_IP_RESERVATION_V4)Marshal.PtrToStructure(element.Element, typeof(DHCP_IP_RESERVATION_V4));
                byte[] uid = new byte[0];
                if (r.ReservedForClient != IntPtr.Zero) uid = Bytes((DHCP_BINARY_DATA)Marshal.PtrToStructure(r.ReservedForClient, typeof(DHCP_BINARY_DATA)));
                found.Add(new PSGPODhcpApiReservation { Address = r.ReservedIpAddress, ClientUid = uid, Types = r.bAllowedClientTypes });
            }
            return found.ToArray();
        } finally { foreach (var b in buffers) DhcpRpcFreeMemory(b); }
    }

    // Adds ($add) or removes an element of a scope: its range (DHCP only), an exclusion, a
    // reservation.
    static void ChangeElement(string server, uint subnet, int type, IntPtr element, bool add, string what) {
        var data = new DHCP_SUBNET_ELEMENT_DATA_V5 { ElementType = type, Element = element };
        if (add) Check(DhcpAddSubnetElementV5(server, subnet, ref data), what + " on " + server);
        else Check(DhcpRemoveSubnetElementV5(server, subnet, ref data, 1), what + " on " + server);
    }

    public static void ChangeRange(string server, uint subnet, uint start, uint end, bool exclusion, bool add) {
        Assert64();
        IntPtr p;
        if (exclusion) {
            p = Marshal.AllocHGlobal(Marshal.SizeOf(typeof(DHCP_IP_RANGE)));
            Marshal.StructureToPtr(new DHCP_IP_RANGE { StartAddress = start, EndAddress = end }, p, false);
        } else {
            p = Marshal.AllocHGlobal(Marshal.SizeOf(typeof(DHCP_BOOTP_IP_RANGE)));
            Marshal.StructureToPtr(new DHCP_BOOTP_IP_RANGE { StartAddress = start, EndAddress = end }, p, false);
        }
        try {
            string what = (add ? "Adding " : "Removing ") + (exclusion ? "the exclusion " : "the range ") + Address(start) + " - " + Address(end);
            // A range of DHCP clients only (DhcpIpRangesDhcpOnly), as the console makes it.
            ChangeElement(server, subnet, exclusion ? 3 : (add ? 5 : 0), p, add, what);
        } finally { Marshal.FreeHGlobal(p); }
    }

    public static void ChangeReservation(string server, uint subnet, uint address, byte[] clientUid, byte types, bool add) {
        Assert64();
        IntPtr bytes = Marshal.AllocHGlobal(clientUid.Length);
        IntPtr uid = Marshal.AllocHGlobal(Marshal.SizeOf(typeof(DHCP_BINARY_DATA)));
        IntPtr reservation = Marshal.AllocHGlobal(Marshal.SizeOf(typeof(DHCP_IP_RESERVATION_V4)));
        try {
            Marshal.Copy(clientUid, 0, bytes, clientUid.Length);
            Marshal.StructureToPtr(new DHCP_BINARY_DATA { DataLength = (uint)clientUid.Length, Data = bytes }, uid, false);
            Marshal.StructureToPtr(new DHCP_IP_RESERVATION_V4 { ReservedIpAddress = address, ReservedForClient = uid, bAllowedClientTypes = types }, reservation, false);
            ChangeElement(server, subnet, 2, reservation, add, (add ? "Adding" : "Removing") + " the reservation " + Address(address));
        } finally {
            Marshal.FreeHGlobal(reservation);
            Marshal.FreeHGlobal(uid);
            Marshal.FreeHGlobal(bytes);
        }
    }

    public static PSGPODhcpApiClient[] EnumClients(string server, uint subnet) {
        Assert64();
        var found = new List<PSGPODhcpApiClient>();
        uint resume = 0;
        while (true) {
            IntPtr info; uint read, total;
            uint code = DhcpEnumSubnetClientsV5(server, subnet, ref resume, 0xFFFFFFFF, out info, out read, out total);
            if (code == ERROR_NO_MORE_ITEMS) break;
            if (code != 0 && code != ERROR_MORE_DATA) Check(code, "The leases of the scope " + Address(subnet) + " of " + server);
            if (info != IntPtr.Zero) {
                try {
                    var array = (DHCP_ELEMENT_ARRAY)Marshal.PtrToStructure(info, typeof(DHCP_ELEMENT_ARRAY));
                    for (int i = 0; i < array.NumElements; i++) {
                        IntPtr each = Marshal.ReadIntPtr(array.Elements, i * IntPtr.Size);
                        if (each == IntPtr.Zero) continue;
                        var c = (DHCP_CLIENT_INFO_V5)Marshal.PtrToStructure(each, typeof(DHCP_CLIENT_INFO_V5));
                        found.Add(new PSGPODhcpApiClient {
                            Address = c.ClientIpAddress, Mask = c.SubnetMask, HardwareAddress = Bytes(c.ClientHardwareAddress),
                            Name = Text(c.ClientName), Comment = Text(c.ClientComment),
                            Expires = ((long)c.ClientLeaseExpires.dwHighDateTime << 32) | c.ClientLeaseExpires.dwLowDateTime,
                            ClientType = c.bClientType, AddressState = c.AddressState });
                    }
                } finally { DhcpRpcFreeMemory(info); }
            }
            if (code == 0) break;
        }
        return found.ToArray();
    }

    static DHCP_SEARCH_INFO ByAddress(uint address) {
        return new DHCP_SEARCH_INFO { SearchType = 0, Union0 = new IntPtr((long)address) };
    }

    // The name and the description of a client (of a reservation): its record read, changed, written.
    public static void SetClientName(string server, uint address, string name, string comment) {
        Assert64();
        var search = ByAddress(address);
        IntPtr info;
        Check(DhcpGetClientInfoV4(server, ref search, out info), "The client " + Address(address) + " of " + server);
        IntPtr newName = Marshal.StringToHGlobalUni(name ?? "");
        IntPtr newComment = Marshal.StringToHGlobalUni(comment ?? "");
        try {
            var c = (DHCP_CLIENT_INFO_V4)Marshal.PtrToStructure(info, typeof(DHCP_CLIENT_INFO_V4));
            c.ClientName = newName;
            c.ClientComment = newComment;
            Check(DhcpSetClientInfoV4(server, ref c), "Changing the client " + Address(address) + " on " + server);
        } finally {
            Marshal.FreeHGlobal(newName);
            Marshal.FreeHGlobal(newComment);
            DhcpRpcFreeMemory(info);
        }
    }

    public static void DeleteClient(string server, uint address) {
        Assert64();
        var search = ByAddress(address);
        Check(DhcpDeleteClientInfo(server, ref search), "Deleting the lease " + Address(address) + " on " + server);
    }

    // The level of an option: 1 the server, 2 a scope, 3 a reservation of a scope.
    static DHCP_OPTION_SCOPE_INFO Level(int level, uint subnet, uint reserved) {
        long union = level == 2 ? subnet : level == 3 ? (long)(((ulong)subnet << 32) | reserved) : 0;
        return new DHCP_OPTION_SCOPE_INFO { ScopeType = level, Union = new IntPtr(union) };
    }

    static string[] ElementValues(DHCP_OPTION_DATA data, out int type) {
        type = -1;
        var values = new List<string>();
        int size = Marshal.SizeOf(typeof(DHCP_OPTION_DATA_ELEMENT));
        for (int i = 0; i < data.NumElements; i++) {
            var e = (DHCP_OPTION_DATA_ELEMENT)Marshal.PtrToStructure(data.Elements + i * size, typeof(DHCP_OPTION_DATA_ELEMENT));
            type = e.OptionType;
            long u = e.Union0.ToInt64();
            switch (e.OptionType) {
                case 0: values.Add(((byte)u).ToString()); break;
                case 1: values.Add(((ushort)u).ToString()); break;
                case 2: values.Add(((uint)u).ToString()); break;
                case 3: values.Add((((ulong)(uint)u << 32) | (uint)(u >> 32)).ToString()); break;
                case 4: values.Add(Address((uint)u)); break;
                case 5: case 8: values.Add(Text(e.Union0)); break;
                default:
                    var bytes = Bytes(new DHCP_BINARY_DATA { DataLength = (uint)u, Data = e.Union1 });
                    values.Add(BitConverter.ToString(bytes));
                    break;
            }
        }
        return values.ToArray();
    }

    public static PSGPODhcpApiOption[] EnumOptionValues(string server, int level, uint subnet, uint reserved) {
        Assert64();
        var found = new List<PSGPODhcpApiOption>();
        var scope = Level(level, subnet, reserved);
        uint resume = 0;
        int size = Marshal.SizeOf(typeof(DHCP_OPTION_VALUE));
        while (true) {
            IntPtr info; uint read, total;
            uint code = DhcpEnumOptionValues(server, ref scope, ref resume, 0xFFFFFFFF, out info, out read, out total);
            if (code == ERROR_NO_MORE_ITEMS) break;
            if (code != 0 && code != ERROR_MORE_DATA) Check(code, "The options of " + server);
            if (info != IntPtr.Zero) {
                try {
                    var array = (DHCP_ELEMENT_ARRAY)Marshal.PtrToStructure(info, typeof(DHCP_ELEMENT_ARRAY));
                    for (int i = 0; i < array.NumElements; i++) {
                        var v = (DHCP_OPTION_VALUE)Marshal.PtrToStructure(array.Elements + i * size, typeof(DHCP_OPTION_VALUE));
                        int type;
                        var values = ElementValues(v.Value, out type);
                        found.Add(new PSGPODhcpApiOption { Id = v.OptionID, Type = type, Values = values });
                    }
                } finally { DhcpRpcFreeMemory(info); }
            }
            if (code == 0) break;
        }
        return found.ToArray();
    }

    // The type of the values of an option the server defines (DHCP_OPTION_DATA_TYPE); -1 when it
    // does not define it.
    public static int GetOptionType(string server, uint option) {
        Assert64();
        IntPtr info;
        uint code = DhcpGetOptionInfo(server, option, out info);
        if (code != 0) return -1;
        try {
            var o = (DHCP_OPTION)Marshal.PtrToStructure(info, typeof(DHCP_OPTION));
            int type;
            ElementValues(o.DefaultValue, out type);
            return type;
        } finally { DhcpRpcFreeMemory(info); }
    }

    // The values of an option as the API takes them (DHCP_OPTION_DATA), of their type
    // (DHCP_OPTION_DATA_TYPE): numbers, addresses, strings, bytes in hexadecimal.
    static DHCP_OPTION_DATA BuildData(int type, string[] values, List<IntPtr> memory) {
        values = values ?? new string[0];
        int size = Marshal.SizeOf(typeof(DHCP_OPTION_DATA_ELEMENT));
        IntPtr elements = Alloc(size * values.Length, memory);
        for (int i = 0; i < values.Length; i++) {
            string value = values[i] ?? "";
            var e = new DHCP_OPTION_DATA_ELEMENT { OptionType = type };
            switch (type) {
                case 0: e.Union0 = new IntPtr(byte.Parse(value)); break;
                case 1: e.Union0 = new IntPtr(ushort.Parse(value)); break;
                case 2: e.Union0 = new IntPtr((long)uint.Parse(value)); break;
                case 3: { uint high, low; SplitLong(value, out high, out low); e.Union0 = new IntPtr((long)(high | ((ulong)low << 32))); break; }
                case 4: e.Union0 = new IntPtr((long)ParseAddress(value)); break;
                case 5: case 8: e.Union0 = Wide(value, memory); break;
                case 6: case 7: {
                    byte[] bytes = ParseHex(value);
                    IntPtr p = Alloc(bytes.Length, memory);
                    Marshal.Copy(bytes, 0, p, bytes.Length);
                    e.Union0 = new IntPtr(bytes.Length);
                    e.Union1 = p;
                    break;
                }
                default: throw new NotSupportedException("HGPM does not write the values of type " + type + ".");
            }
            Marshal.StructureToPtr(e, elements + i * size, false);
        }
        return new DHCP_OPTION_DATA { NumElements = (uint)values.Length, Elements = elements };
    }

    public static void SetOptionValue(string server, uint option, int level, uint subnet, uint reserved, int type, string[] values) {
        Assert64();
        var scope = Level(level, subnet, reserved);
        var memory = new List<IntPtr>();
        try {
            var data = BuildData(type, values, memory);
            Check(DhcpSetOptionValue(server, option, ref scope, ref data), "Setting the option " + option + " on " + server);
        } finally { Free(memory); }
    }

    public static void RemoveOptionValue(string server, uint option, int level, uint subnet, uint reserved) {
        Assert64();
        var scope = Level(level, subnet, reserved);
        Check(DhcpRemoveOptionValue(server, option, ref scope), "Deleting the option " + option + " on " + server);
    }

    // The Flags of the functions of the options: DHCP_FLAGS_OPTION_IS_VENDOR for a vendor class.
    static uint VendorFlags(string vendor) { return vendor == null ? 0u : 3u; }

    static PSGPODhcpApiOptionInfo OptionInfo(DHCP_OPTION o, string vendor, string className) {
        int type;
        var values = ElementValues(o.DefaultValue, out type);
        return new PSGPODhcpApiOptionInfo { Id = o.OptionID, Name = Text(o.OptionName), Comment = Text(o.OptionComment), Type = type, IsArray = o.OptionType == 1, Default = values, VendorName = vendor, ClassName = className };
    }

    // The definitions of the options of the server: the standard ones, those of its administrator,
    // those of its vendor classes.
    public static PSGPODhcpApiOptionInfo[] GetAllOptions(string server) {
        Assert64();
        IntPtr info;
        Check(DhcpGetAllOptions(server, 0, out info), "The options defined on " + server);
        var found = new List<PSGPODhcpApiOptionInfo>();
        if (info == IntPtr.Zero) return found.ToArray();
        try {
            var all = (DHCP_ALL_OPTIONS)Marshal.PtrToStructure(info, typeof(DHCP_ALL_OPTIONS));
            if (all.NonVendorOptions != IntPtr.Zero) {
                var array = (DHCP_ELEMENT_ARRAY)Marshal.PtrToStructure(all.NonVendorOptions, typeof(DHCP_ELEMENT_ARRAY));
                int size = Marshal.SizeOf(typeof(DHCP_OPTION));
                for (int i = 0; i < array.NumElements; i++) found.Add(OptionInfo((DHCP_OPTION)Marshal.PtrToStructure(array.Elements + i * size, typeof(DHCP_OPTION)), "", ""));
            }
            int vendorSize = Marshal.SizeOf(typeof(DHCP_VENDOR_OPTION));
            for (int i = 0; i < all.NumVendorOptions && all.VendorOptions != IntPtr.Zero; i++) {
                var v = (DHCP_VENDOR_OPTION)Marshal.PtrToStructure(all.VendorOptions + i * vendorSize, typeof(DHCP_VENDOR_OPTION));
                found.Add(OptionInfo(v.Option, Text(v.VendorName), Text(v.ClassName)));
            }
            return found.ToArray();
        } finally { DhcpRpcFreeMemory(info); }
    }

    // Defines an option ($create) or changes its definition: its name, its description, its default
    // value (its type that of its values); of a vendor class when $vendor is given.
    public static void SetOptionInfo(string server, uint option, string vendor, string name, string comment, int type, bool isArray, string[] defaults, bool create) {
        Assert64();
        vendor = Null(vendor);
        var memory = new List<IntPtr>();
        try {
            var o = new DHCP_OPTION { OptionID = option, OptionName = Wide(name ?? "", memory), OptionComment = Wide(comment ?? "", memory), DefaultValue = BuildData(type, defaults, memory), OptionType = isArray ? 1 : 0 };
            if (create) Check(DhcpCreateOptionV5(server, VendorFlags(vendor), option, null, vendor, ref o), "Defining the option " + option + " on " + server);
            else Check(DhcpSetOptionInfoV5(server, VendorFlags(vendor), option, null, vendor, ref o), "Changing the definition of the option " + option + " on " + server);
        } finally { Free(memory); }
    }

    public static void RemoveOption(string server, uint option, string vendor) {
        Assert64();
        vendor = Null(vendor);
        Check(DhcpRemoveOptionV5(server, VendorFlags(vendor), option, null, vendor), "Deleting the definition of the option " + option + " on " + server);
    }

    // The values of the options of a level, of every class ($policies false), or of the policies.
    public static PSGPODhcpApiOption[] GetAllOptionValues(string server, int level, uint subnet, uint reserved, bool policies) {
        Assert64();
        var scope = Level(level, subnet, reserved);
        IntPtr info;
        uint code = policies ? DhcpV4GetAllOptionValues(server, 0, ref scope, out info) : DhcpGetAllOptionValues(server, 0, ref scope, out info);
        Check(code, "The options " + (policies ? "of the policies " : "") + "of " + server);
        var found = new List<PSGPODhcpApiOption>();
        if (info == IntPtr.Zero) return found.ToArray();
        try {
            var all = (DHCP_ALL_OPTION_VALUES)Marshal.PtrToStructure(info, typeof(DHCP_ALL_OPTION_VALUES));
            int setSize = Marshal.SizeOf(typeof(DHCP_OPTION_SET)), valueSize = Marshal.SizeOf(typeof(DHCP_OPTION_VALUE));
            for (int i = 0; i < all.NumElements && all.Options != IntPtr.Zero; i++) {
                var set = (DHCP_OPTION_SET)Marshal.PtrToStructure(all.Options + i * setSize, typeof(DHCP_OPTION_SET));
                if (set.OptionsArray == IntPtr.Zero) continue;
                string first = Text(set.ClassName), vendor = Text(set.VendorName);
                var array = (DHCP_ELEMENT_ARRAY)Marshal.PtrToStructure(set.OptionsArray, typeof(DHCP_ELEMENT_ARRAY));
                for (int j = 0; j < array.NumElements; j++) {
                    var v = (DHCP_OPTION_VALUE)Marshal.PtrToStructure(array.Elements + j * valueSize, typeof(DHCP_OPTION_VALUE));
                    int type;
                    var values = ElementValues(v.Value, out type);
                    found.Add(new PSGPODhcpApiOption { Id = v.OptionID, Type = type, Values = values, ClassName = policies ? "" : first, PolicyName = policies ? first : "", VendorName = vendor });
                }
            }
            return found.ToArray();
        } finally { DhcpRpcFreeMemory(info); }
    }

    // Sets the value of an option at its level: of a policy, or of a user class and a vendor class.
    public static void SetOptionValueOf(string server, uint option, int level, uint subnet, uint reserved, string policy, string userClass, string vendor, int type, string[] values) {
        Assert64();
        policy = Null(policy); userClass = Null(userClass); vendor = Null(vendor);
        var scope = Level(level, subnet, reserved);
        var memory = new List<IntPtr>();
        try {
            var data = BuildData(type, values, memory);
            uint code = policy != null
                ? DhcpV4SetOptionValue(server, VendorFlags(vendor), option, policy, vendor, ref scope, ref data)
                : DhcpSetOptionValueV5(server, VendorFlags(vendor), option, userClass, vendor, ref scope, ref data);
            Check(code, "Setting the option " + option + (policy != null ? " of the policy " + policy : "") + " on " + server);
        } finally { Free(memory); }
    }

    public static void RemoveOptionValueOf(string server, uint option, int level, uint subnet, uint reserved, string policy, string userClass, string vendor) {
        Assert64();
        policy = Null(policy); userClass = Null(userClass); vendor = Null(vendor);
        var scope = Level(level, subnet, reserved);
        uint code = policy != null
            ? DhcpV4RemoveOptionValue(server, VendorFlags(vendor), option, policy, vendor, ref scope)
            : DhcpRemoveOptionValueV5(server, VendorFlags(vendor), option, userClass, vendor, ref scope);
        Check(code, "Deleting the option " + option + (policy != null ? " of the policy " + policy : "") + " on " + server);
    }

    public static PSGPODhcpApiClass[] EnumClasses(string server) {
        Assert64();
        var found = new List<PSGPODhcpApiClass>();
        uint resume = 0;
        int size = Marshal.SizeOf(typeof(DHCP_CLASS_INFO));
        while (true) {
            IntPtr info; uint read, total;
            uint code = DhcpEnumClasses(server, 0, ref resume, 0xFFFFFFFF, out info, out read, out total);
            if (code == ERROR_NO_MORE_ITEMS) break;
            if (code != 0 && code != ERROR_MORE_DATA) Check(code, "The classes of " + server);
            if (info != IntPtr.Zero) {
                try {
                    var array = (DHCP_ELEMENT_ARRAY)Marshal.PtrToStructure(info, typeof(DHCP_ELEMENT_ARRAY));
                    for (int i = 0; i < array.NumElements; i++) {
                        var c = (DHCP_CLASS_INFO)Marshal.PtrToStructure(array.Elements + i * size, typeof(DHCP_CLASS_INFO));
                        found.Add(new PSGPODhcpApiClass { Name = Text(c.ClassName), Comment = Text(c.ClassComment), IsVendor = c.IsVendor != 0, Data = Bytes(new DHCP_BINARY_DATA { DataLength = c.ClassDataLength, Data = c.ClassData }) });
                    }
                } finally { DhcpRpcFreeMemory(info); }
            }
            if (code == 0) break;
        }
        return found.ToArray();
    }

    // Adds a class ($create), or changes its description and data (found by its name).
    public static void SetClass(string server, string name, string comment, bool isVendor, byte[] data, bool create) {
        Assert64();
        var memory = new List<IntPtr>();
        try {
            data = data ?? new byte[0];
            IntPtr bytes = Alloc(data.Length, memory);
            Marshal.Copy(data, 0, bytes, data.Length);
            var c = new DHCP_CLASS_INFO { ClassName = Wide(name, memory), ClassComment = Wide(comment ?? "", memory), ClassDataLength = (uint)data.Length, IsVendor = isVendor ? 1 : 0, ClassData = bytes };
            if (create) Check(DhcpCreateClass(server, 0, ref c), "Adding the class " + name + " on " + server);
            else Check(DhcpModifyClass(server, 0, ref c), "Changing the class " + name + " on " + server);
        } finally { Free(memory); }
    }

    public static void DeleteClass(string server, string name) {
        Assert64();
        Check(DhcpDeleteClass(server, 0, name), "Deleting the class " + name + " on " + server);
    }

    static PSGPODhcpApiPolicy ReadPolicy(IntPtr at) {
        var p = (DHCP_POLICY)Marshal.PtrToStructure(at, typeof(DHCP_POLICY));
        var policy = new PSGPODhcpApiPolicy { Name = Text(p.PolicyName), IsGlobal = p.IsGlobalPolicy != 0, Subnet = p.Subnet, Order = p.ProcessingOrder, Description = Text(p.Description), Enabled = p.Enabled != 0 };
        if (p.Conditions != IntPtr.Zero) {
            var array = (DHCP_ELEMENT_ARRAY)Marshal.PtrToStructure(p.Conditions, typeof(DHCP_ELEMENT_ARRAY));
            int size = Marshal.SizeOf(typeof(DHCP_POL_COND));
            var list = new List<PSGPODhcpApiCondition>();
            for (int i = 0; i < array.NumElements; i++) {
                var c = (DHCP_POL_COND)Marshal.PtrToStructure(array.Elements + i * size, typeof(DHCP_POL_COND));
                list.Add(new PSGPODhcpApiCondition { Parent = c.ParentExpr, Type = c.Type, OptionId = c.OptionID, SubOptionId = c.SubOptionID, VendorName = Text(c.VendorName), Operator = c.Operator, Value = Bytes(new DHCP_BINARY_DATA { DataLength = c.ValueLength, Data = c.Value }) });
            }
            policy.Conditions = list.ToArray();
        }
        if (p.Expressions != IntPtr.Zero) {
            var array = (DHCP_ELEMENT_ARRAY)Marshal.PtrToStructure(p.Expressions, typeof(DHCP_ELEMENT_ARRAY));
            int size = Marshal.SizeOf(typeof(DHCP_POL_EXPR));
            var list = new List<PSGPODhcpApiExpression>();
            for (int i = 0; i < array.NumElements; i++) {
                var e = (DHCP_POL_EXPR)Marshal.PtrToStructure(array.Elements + i * size, typeof(DHCP_POL_EXPR));
                list.Add(new PSGPODhcpApiExpression { Parent = e.ParentExpr, Operator = e.Operator });
            }
            policy.Expressions = list.ToArray();
        }
        if (p.Ranges != IntPtr.Zero) {
            var array = (DHCP_ELEMENT_ARRAY)Marshal.PtrToStructure(p.Ranges, typeof(DHCP_ELEMENT_ARRAY));
            int size = Marshal.SizeOf(typeof(DHCP_IP_RANGE));
            var list = new List<PSGPODhcpApiRange>();
            for (int i = 0; i < array.NumElements; i++) {
                var r = (DHCP_IP_RANGE)Marshal.PtrToStructure(array.Elements + i * size, typeof(DHCP_IP_RANGE));
                list.Add(new PSGPODhcpApiRange { Start = r.StartAddress, End = r.EndAddress });
            }
            policy.Ranges = list.ToArray();
        }
        return policy;
    }

    // The policies of the server ($global) or of a scope: by the Ex function, which gives them all
    // (those of a name or of a relay agent compared in part too), else by the first one.
    public static PSGPODhcpApiPolicy[] EnumPolicies(string server, bool global, uint subnet) {
        Assert64();
        var found = new List<PSGPODhcpApiPolicy>();
        bool ex = true;
        uint resume = 0;
        while (true) {
            IntPtr info; uint read, total, code;
            if (ex) {
                try { code = DhcpV4EnumPoliciesEx(server, ref resume, 0xFFFFFFFF, global ? 1 : 0, subnet, out info, out read, out total); }
                catch (EntryPointNotFoundException) { ex = false; resume = 0; continue; }
                // RPC_S_PROCNUM_OUT_OF_RANGE: a server before Windows Server 2012 R2.
                if (code == 1745 && found.Count == 0) { ex = false; resume = 0; continue; }
            } else code = DhcpV4EnumPolicies(server, ref resume, 0xFFFFFFFF, global ? 1 : 0, subnet, out info, out read, out total);
            if (code == ERROR_NO_MORE_ITEMS) break;
            if (code != 0 && code != ERROR_MORE_DATA) Check(code, "The policies of " + (global ? server : "the scope " + Address(subnet) + " of " + server));
            if (info != IntPtr.Zero) {
                try {
                    var array = (DHCP_ELEMENT_ARRAY)Marshal.PtrToStructure(info, typeof(DHCP_ELEMENT_ARRAY));
                    int size = Marshal.SizeOf(ex ? typeof(DHCP_POLICY_EX) : typeof(DHCP_POLICY));
                    for (int i = 0; i < array.NumElements; i++) found.Add(ReadPolicy(array.Elements + i * size));
                } finally { DhcpRpcFreeMemory(info); }
            }
            if (code == 0) break;
        }
        return found.ToArray();
    }

    static IntPtr BuildArray<T>(T[] items, List<IntPtr> memory) {
        int size = Marshal.SizeOf(typeof(T));
        IntPtr elements = items.Length > 0 ? Alloc(size * items.Length, memory) : IntPtr.Zero;
        for (int i = 0; i < items.Length; i++) Marshal.StructureToPtr(items[i], elements + i * size, false);
        IntPtr array = Alloc(Marshal.SizeOf(typeof(DHCP_ELEMENT_ARRAY)), memory);
        Marshal.StructureToPtr(new DHCP_ELEMENT_ARRAY { NumElements = (uint)items.Length, Elements = elements }, array, false);
        return array;
    }

    static IntPtr BuildPolicy(PSGPODhcpApiPolicy p, List<IntPtr> memory) {
        var conditions = new List<DHCP_POL_COND>();
        foreach (var c in p.Conditions ?? new PSGPODhcpApiCondition[0]) {
            byte[] value = c.Value ?? new byte[0];
            IntPtr bytes = IntPtr.Zero;
            if (value.Length > 0) { bytes = Alloc(value.Length, memory); Marshal.Copy(value, 0, bytes, value.Length); }
            conditions.Add(new DHCP_POL_COND { ParentExpr = c.Parent, Type = c.Type, OptionID = c.OptionId, SubOptionID = c.SubOptionId, VendorName = Wide(Null(c.VendorName), memory), Operator = c.Operator, Value = bytes, ValueLength = (uint)value.Length });
        }
        var expressions = new List<DHCP_POL_EXPR>();
        foreach (var e in p.Expressions ?? new PSGPODhcpApiExpression[0]) expressions.Add(new DHCP_POL_EXPR { ParentExpr = e.Parent, Operator = e.Operator });
        var ranges = new List<DHCP_IP_RANGE>();
        foreach (var r in p.Ranges ?? new PSGPODhcpApiRange[0]) ranges.Add(new DHCP_IP_RANGE { StartAddress = r.Start, EndAddress = r.End });
        var policy = new DHCP_POLICY {
            PolicyName = Wide(p.Name, memory), IsGlobalPolicy = p.IsGlobal ? 1 : 0, Subnet = p.Subnet, ProcessingOrder = p.Order,
            Conditions = BuildArray(conditions.ToArray(), memory), Expressions = BuildArray(expressions.ToArray(), memory), Ranges = BuildArray(ranges.ToArray(), memory),
            Description = Wide(p.Description ?? "", memory), Enabled = p.Enabled ? 1 : 0 };
        IntPtr at = Alloc(Marshal.SizeOf(typeof(DHCP_POLICY)), memory);
        Marshal.StructureToPtr(policy, at, false);
        return at;
    }

    public static void CreatePolicy(string server, PSGPODhcpApiPolicy policy) {
        Assert64();
        var memory = new List<IntPtr>();
        try { Check(DhcpV4CreatePolicy(server, BuildPolicy(policy, memory)), "Creating the policy " + policy.Name + " on " + server); }
        finally { Free(memory); }
    }

    // Changes a policy (by its name): the fields of DHCP_POLICY_FIELDS_TO_UPDATE given in $fields.
    public static void SetPolicy(string server, uint fields, bool global, uint subnet, string name, PSGPODhcpApiPolicy policy) {
        Assert64();
        var memory = new List<IntPtr>();
        try { Check(DhcpV4SetPolicy(server, fields, global ? 1 : 0, subnet, name, BuildPolicy(policy, memory)), "Changing the policy " + name + " on " + server); }
        finally { Free(memory); }
    }

    public static void DeletePolicy(string server, bool global, uint subnet, string name) {
        Assert64();
        Check(DhcpV4DeletePolicy(server, global ? 1 : 0, subnet, name), "Deleting the policy " + name + " on " + server);
    }

    public static void ChangePolicyRange(string server, uint subnet, string name, uint start, uint end, bool add) {
        Assert64();
        var range = new DHCP_IP_RANGE { StartAddress = start, EndAddress = end };
        string what = (add ? "Adding the range " : "Removing the range ") + Address(start) + " - " + Address(end) + " of the policy " + name + " on " + server;
        Check(add ? DhcpV4AddPolicyRange(server, subnet, name, ref range) : DhcpV4RemovePolicyRange(server, subnet, name, ref range), what);
    }
}
'@

# The clients of the DHCP server of Windows of this process, compiled once: dhcpsapi.dll (Windows)
# and the requests of RPC for the client of Samba (Linux, PSGPODhcpRpc.ps1).
function Initialize-PSGPODhcpApi {
    [CmdletBinding()]
    param()

    if (-not ('PSGPODhcpApi' -as [type])) { Add-Type -TypeDefinition ($script:PSGPODhcpApiSource + $script:PSGPODhcpRpcSource) -ErrorAction Stop }
}

# A call to the DHCP server of Windows: dhcpsapi.dll on Windows, the RPC client of Samba on Linux.
# Its errors say what failed and why, as the server answers it.
function Invoke-PSGPODhcpApi {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsWindowsDhcpServer]$DhcpServer,
        [Parameter(Mandatory)] [string]$Operation,
        [object[]]$ArgumentList = @()
    )

    if (-not $IsWindows) { return Invoke-PSGPODhcpRpc -DhcpServer $DhcpServer -Operation $Operation -ArgumentList $ArgumentList }
    Initialize-PSGPODhcpApi
    try { [PSGPODhcpApi]::$Operation.Invoke([object[]](@($DhcpServer.Name) + $ArgumentList)) }
    catch {
        $base = $_.Exception.GetBaseException()
        throw $base.Message
    }
}

# A MAC address from the client id of a reservation or a lease: the 6 bytes of a MAC address, or
# the last 6 of 11 (the network of the scope, the type of hardware 1, the MAC address) as the
# server gives the reservations; in hexadecimal otherwise.
function ConvertFrom-PSGPODhcpApiClientId {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowEmptyCollection()] [byte[]]$Bytes)

    if (-not $Bytes -or -not $Bytes.Length) { return '' }
    $mac = if ($Bytes.Length -eq 11) { $Bytes[5..10] } elseif ($Bytes.Length -eq 7 -and $Bytes[0] -eq 1) { $Bytes[1..6] } else { $Bytes }
    ([System.BitConverter]::ToString([byte[]]$mac)).ToLowerInvariant()
}

# A time of the server (a FILETIME in UTC) as a local time; $null for never (0 or the infinite).
function ConvertFrom-PSGPODhcpApiTime {
    [CmdletBinding()]
    [OutputType([Nullable[datetime]])]
    param([long]$FileTime)

    if ($FileTime -le 0 -or $FileTime -ge 0x7FFFFFFFFFFFFFFF -or $FileTime -eq [long]0x7FFFFFFF7FFFFFFF) { return $null }
    try { [datetime]::FromFileTimeUtc($FileTime).ToLocalTime() } catch { $null }
}

function Get-PSGPOWindowsDhcpScope {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpScope])]
    param([Parameter(Mandatory)] [GPOToolsWindowsDhcpServer]$DhcpServer)

    if (-not $DhcpServer.Version) { $DhcpServer.Version = "Windows DHCP $(Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation GetVersion)" }
    foreach ($subnet in @(Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation EnumSubnets)) {
        $info = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation GetSubnetInfo -ArgumentList @([uint32]$subnet)
        $scope = [GPOToolsDhcpScope]::new()
        $scope.ScopeId = ConvertFrom-PSGPODhcpAddressNumber -Number $info.Address
        $scope.SubnetMask = ConvertFrom-PSGPODhcpAddressNumber -Number $info.Mask
        $scope.PrefixLength = Get-PSGPODhcpPrefixLength -SubnetMask $scope.SubnetMask
        $scope.Name = $info.Name
        $scope.Description = $info.Comment
        # DhcpSubnetEnabled (0) and DhcpSubnetEnabledSwitched (2) are active.
        $scope.State = if ($info.State -in 0, 2) { 'Active' } else { 'Inactive' }
        $range = @(Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation EnumRanges -ArgumentList @([uint32]$subnet, $false))
        if ($range.Count) {
            $scope.StartRange = ConvertFrom-PSGPODhcpAddressNumber -Number $range[0].Start
            $scope.EndRange = ConvertFrom-PSGPODhcpAddressNumber -Number $range[0].End
        }
        $scope.Exclusions = [GPOToolsDhcpRange[]]@(foreach ($each in @(Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation EnumRanges -ArgumentList @([uint32]$subnet, $true))) {
                [GPOToolsDhcpRange]::new((ConvertFrom-PSGPODhcpAddressNumber -Number $each.Start), (ConvertFrom-PSGPODhcpAddressNumber -Number $each.End))
            })
        $lease = @(Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation EnumOptionValues -ArgumentList @(2, [uint32]$subnet, [uint32]0) | Where-Object Id -EQ 51)
        $scope.LeaseDuration = if ($lease.Count -and $lease[0].Values) { [timespan]::FromSeconds([double]$lease[0].Values[0]) } else { [timespan]::FromDays(8) }
        $scope
    }
}

# The reservations of a scope, their names and descriptions those of their clients.
function Get-PSGPOWindowsDhcpReservation {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpReservation])]
    param([Parameter(Mandatory)] [GPOToolsWindowsDhcpServer]$DhcpServer, [Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope)

    $subnet = [uint32](ConvertTo-PSGPODhcpAddressNumber -Address $Scope.ScopeId)
    $clients = @{}
    foreach ($each in @(Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation EnumClients -ArgumentList @($subnet))) { $clients[[uint32]$each.Address] = $each }
    foreach ($each in @(Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation EnumReservations -ArgumentList @($subnet))) {
        $reservation = [GPOToolsDhcpReservation]::new()
        $reservation.IPAddress = ConvertFrom-PSGPODhcpAddressNumber -Number $each.Address
        $reservation.ClientId = ConvertFrom-PSGPODhcpApiClientId -Bytes $each.ClientUid
        $reservation.Type = switch ([int]$each.Types) { 2 { 'Bootp' } 3 { 'Both' } default { 'Dhcp' } }
        $client = $clients[[uint32]$each.Address]
        if ($client) {
            $reservation.Name = $client.Name
            $reservation.Description = $client.Comment
        }
        $reservation
    }
}

# The leases of a scope: its clients, those of its reservations no client holds Reserved.
function Get-PSGPOWindowsDhcpLease {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpLease])]
    param([Parameter(Mandatory)] [GPOToolsWindowsDhcpServer]$DhcpServer, [Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope)

    $subnet = [uint32](ConvertTo-PSGPODhcpAddressNumber -Address $Scope.ScopeId)
    $reserved = @{}
    foreach ($each in @(Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation EnumReservations -ArgumentList @($subnet))) { $reserved[[uint32]$each.Address] = $true }
    $now = [datetime]::Now
    foreach ($each in @(Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation EnumClients -ArgumentList @($subnet))) {
        $lease = [GPOToolsDhcpLease]::new()
        $lease.IPAddress = ConvertFrom-PSGPODhcpAddressNumber -Number $each.Address
        $lease.ClientId = ConvertFrom-PSGPODhcpApiClientId -Bytes $each.HardwareAddress
        $lease.HostName = $each.Name
        $lease.Description = $each.Comment
        $lease.Expires = ConvertFrom-PSGPODhcpApiTime -FileTime $each.Expires
        # AddressState: the low 2 bits (0 offered, 1 active, 2 declined, 3 doomed).
        $state = [int]$each.AddressState -band 3
        $lease.State = if ($state -eq 2) { 'Declined' }
        elseif ($reserved.ContainsKey([uint32]$each.Address) -and ($null -eq $lease.Expires -or $state -ne 1)) { 'Reserved' }
        elseif ($null -ne $lease.Expires -and $lease.Expires -lt $now) { 'Expired' }
        else { 'Active' }
        if ($lease.State -eq 'Reserved') { $lease.Expires = $null }
        $lease
    }
}

# The level of an option for the API: 1 the server, 2 a scope, 3 a reservation.
function Get-PSGPODhcpApiOptionLevel {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([AllowNull()] [GPOToolsDhcpScope]$Scope, [string]$ReservationAddress)

    $subnet = if ($Scope) { [uint32](ConvertTo-PSGPODhcpAddressNumber -Address $Scope.ScopeId) } else { [uint32]0 }
    $reserved = if ($ReservationAddress) { [uint32](ConvertTo-PSGPODhcpAddressNumber -Address $ReservationAddress) } else { [uint32]0 }
    $level = if ($ReservationAddress) { 3 } elseif ($Scope) { 2 } else { 1 }
    , [object[]]@($level, $subnet, $reserved)
}

# The options of a level: those of every client, of the user and vendor classes, and (server and
# scope) of the policies; named and typed as the server defines them.
function Get-PSGPOWindowsDhcpOption {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpOption])]
    param([Parameter(Mandatory)] [GPOToolsWindowsDhcpServer]$DhcpServer, [AllowNull()] [GPOToolsDhcpScope]$Scope, [string]$ReservationAddress)

    $level = Get-PSGPODhcpApiOptionLevel -Scope $Scope -ReservationAddress $ReservationAddress
    $definitions = @{}
    foreach ($each in @(Get-PSGPOWindowsDhcpOptionDefinition -DhcpServer $DhcpServer)) { $definitions["$($each.VendorClass)|$($each.OptionId)"] = $each }
    $policyValues = @()
    if (-not $ReservationAddress) {
        # A server before Windows Server 2012 has no policies.
        try { $policyValues = @(Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation GetAllOptionValues -ArgumentList ($level + @($true)) | Where-Object PolicyName) }
        catch { Write-Verbose "The options of the policies of $($DhcpServer.Name) are not read: $($_.Exception.Message)" }
    }
    # The sets of the classes may hold those of the policies, by their names: left out, not a user
    # class of the same name.
    $keyOf = { param($Set, $Value) "$Set|$($Value.VendorName)|$(if ($Value.Id -gt 256) { $Value.Id - 256 } else { $Value.Id })" }
    $ofPolicies = @{}
    foreach ($each in $policyValues) { $ofPolicies[(& $keyOf $each.PolicyName $each)] = $true }
    $values = @(Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation GetAllOptionValues -ArgumentList ($level + @($false)) | Where-Object { -not $_.ClassName -or -not $ofPolicies.ContainsKey((& $keyOf $_.ClassName $_)) })
    foreach ($each in $values + $policyValues) {
        $id = [int]$each.Id
        # The options of a vendor class are numbered after 256 in the sets of the server.
        if ($id -gt 256) { $id -= 256 }
        # The lease duration of a scope, of a policy, is its own setting in the consoles, not an option.
        if (-not $ReservationAddress -and $id -eq 51 -and -not $each.ClassName -and -not $each.VendorName -and ($Scope -or $each.PolicyName)) { continue }
        $definition = $definitions["$($each.VendorName)|$id"]
        $option = [GPOToolsDhcpOption]::new()
        $option.OptionId = $id
        $option.Name = if ($definition) { $definition.Name } else { (Get-PSGPODhcpOptionCatalogEntry -Id $id).Name }
        $option.Type = if ($definition) { $definition.Type } else { Get-PSGPODhcpOptionTypeName -WindowsType ([int]$each.Type) }
        $option.Value = ConvertFrom-PSGPODhcpApiValue -Type $option.Type -Value $each.Values
        $option.PolicyName = $each.PolicyName
        $option.VendorClass = $each.VendorName
        $option.UserClass = $each.ClassName
        $option
    }
}

# A scope created, changed or deleted: its info (name, description, state), its range, its
# exclusions and its lease duration (option 51 of the scope), each as the server writes it.
function Set-PSGPOWindowsDhcpScope {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [GPOToolsWindowsDhcpServer]$DhcpServer, [AllowNull()] [GPOToolsDhcpScope]$Old, [AllowNull()] [GPOToolsDhcpScope]$New)

    if ($New) {
        $problem = Test-PSGPODhcpScope -Scope $New
        if ($problem) { throw $problem }
        if ($Old -and ($New.ScopeId -ne $Old.ScopeId -or $New.SubnetMask -ne $Old.SubnetMask)) { throw 'The network and the mask of a scope do not change: create another scope.' }
    }
    $shown = if ($New) { $New } else { $Old }
    if (-not $PSCmdlet.ShouldProcess("$($DhcpServer.Name) $($shown.ScopeId)", 'Change the scope')) { return }
    $subnet = [uint32](ConvertTo-PSGPODhcpAddressNumber -Address $shown.ScopeId)
    $number = { param($Address) [uint32](ConvertTo-PSGPODhcpAddressNumber -Address $Address) }
    if (-not $New) {
        # Its leases and reservations deleted with it, as the console does.
        $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation DeleteSubnet -ArgumentList @($subnet, $true)
        return
    }
    $state = if ($New.State -eq 'Inactive') { 1 } else { 0 }
    if (-not $Old) {
        $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation SetSubnetInfo -ArgumentList @($subnet, (& $number $New.SubnetMask), $New.Name, $New.Description, $state, $true)
        try {
            $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation ChangeRange -ArgumentList @($subnet, (& $number $New.StartRange), (& $number $New.EndRange), $false, $true)
            foreach ($each in @($New.Exclusions)) { $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation ChangeRange -ArgumentList @($subnet, (& $number $each.StartAddress), (& $number $each.EndAddress), $true, $true) }
            $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation SetOptionValue -ArgumentList @([uint32]51, 2, $subnet, [uint32]0, 2, [string[]]@("$([uint32]$New.LeaseDuration.TotalSeconds)"))
        } catch {
            # A scope half made is not left behind.
            try { $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation DeleteSubnet -ArgumentList @($subnet, $true) } catch { Write-Verbose "The scope $($New.ScopeId) half made: $($_.Exception.Message)" }
            throw
        }
        return
    }
    if ($New.Name -cne $Old.Name -or $New.Description -cne $Old.Description -or $New.State -ne $Old.State) {
        $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation SetSubnetInfo -ArgumentList @($subnet, (& $number $New.SubnetMask), $New.Name, $New.Description, $state, $false)
    }
    if ($New.StartRange -ne $Old.StartRange -or $New.EndRange -ne $Old.EndRange) {
        # The range replaced: the new one added replaces the one the scope has.
        $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation ChangeRange -ArgumentList @($subnet, (& $number $New.StartRange), (& $number $New.EndRange), $false, $true)
    }
    $oldExclusions = @($Old.Exclusions | ForEach-Object { "$_" })
    $newExclusions = @($New.Exclusions | ForEach-Object { "$_" })
    foreach ($each in @($Old.Exclusions)) {
        if ($newExclusions -notcontains "$each") { $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation ChangeRange -ArgumentList @($subnet, (& $number $each.StartAddress), (& $number $each.EndAddress), $true, $false) }
    }
    foreach ($each in @($New.Exclusions)) {
        if ($oldExclusions -notcontains "$each") { $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation ChangeRange -ArgumentList @($subnet, (& $number $each.StartAddress), (& $number $each.EndAddress), $true, $true) }
    }
    if ($New.LeaseDuration -ne $Old.LeaseDuration) {
        $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation SetOptionValue -ArgumentList @([uint32]51, 2, $subnet, [uint32]0, 2, [string[]]@("$([uint32]$New.LeaseDuration.TotalSeconds)"))
    }
}

# A reservation added, changed (deleted, then added again) or deleted; its name and description
# written in its client.
function Set-PSGPOWindowsDhcpReservation {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [GPOToolsWindowsDhcpServer]$DhcpServer, [Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope, [AllowNull()] [GPOToolsDhcpReservation]$Old, [AllowNull()] [GPOToolsDhcpReservation]$New)

    if ($New) {
        $problem = Test-PSGPODhcpReservation -Scope $Scope -Reservation $New
        if ($problem) { throw $problem }
    }
    $shown = if ($New) { $New } else { $Old }
    if (-not $PSCmdlet.ShouldProcess("$($DhcpServer.Name) $($shown.IPAddress)", 'Change the reservation')) { return }
    $subnet = [uint32](ConvertTo-PSGPODhcpAddressNumber -Address $Scope.ScopeId)
    $types = @{ Dhcp = [byte]1; Bootp = [byte]2; Both = [byte]3 }
    $macOf = { param($ClientId) [byte[]]@((ConvertTo-PSGPODhcpClientId -ClientId $ClientId).Split('-') | ForEach-Object { [System.Convert]::ToByte($_, 16) }) }
    $same = $Old -and $New -and $Old.IPAddress -eq $New.IPAddress -and (ConvertTo-PSGPODhcpClientId -ClientId $Old.ClientId) -eq (ConvertTo-PSGPODhcpClientId -ClientId $New.ClientId) -and $Old.Type -eq $New.Type
    if ($Old -and -not $same) {
        $current = @(Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation EnumReservations -ArgumentList @($subnet) | Where-Object { (ConvertFrom-PSGPODhcpAddressNumber -Number $_.Address) -eq $Old.IPAddress })
        if (-not $current.Count) { throw "The scope $($Scope.ScopeId) has no reservation $($Old.IPAddress)." }
        $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation ChangeReservation -ArgumentList @($subnet, [uint32]$current[0].Address, [byte[]]$current[0].ClientUid, [byte]$current[0].Types, $false)
    }
    if (-not $New) { return }
    $address = [uint32](ConvertTo-PSGPODhcpAddressNumber -Address $New.IPAddress)
    if (-not $same) {
        $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation ChangeReservation -ArgumentList @($subnet, $address, (& $macOf $New.ClientId), $types[$New.Type], $true)
    }
    if (-not $same -or $New.Name -cne $Old.Name -or $New.Description -cne $Old.Description) {
        $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation SetClientName -ArgumentList @($address, "$($New.Name)", "$($New.Description)")
    }
}

function Remove-PSGPOWindowsDhcpLease {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [GPOToolsWindowsDhcpServer]$DhcpServer, [Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope, [Parameter(Mandatory)] [GPOToolsDhcpLease]$Lease)

    if ($Lease.State -eq 'Reserved') { throw "$($Lease.IPAddress) is a reservation no client holds: delete the reservation." }
    if (-not $PSCmdlet.ShouldProcess("$($DhcpServer.Name) $($Lease.IPAddress)", 'Delete the lease')) { return }
    $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation DeleteClient -ArgumentList @([uint32](ConvertTo-PSGPODhcpAddressNumber -Address $Lease.IPAddress))
}

# An option set or deleted at its level (of a policy, of a user or vendor class), its values of the
# type the server defines for it.
function Set-PSGPOWindowsDhcpOption {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [GPOToolsWindowsDhcpServer]$DhcpServer, [AllowNull()] [GPOToolsDhcpScope]$Scope, [Parameter(Mandatory)] [GPOToolsDhcpOption]$Option, [bool]$Remove)

    if (-not $PSCmdlet.ShouldProcess("$($DhcpServer.Name) $($Option.OptionId)", 'Change the option')) { return }
    $level = Get-PSGPODhcpApiOptionLevel -Scope $(if ($Option.Level -ne 'Server') { $Scope }) -ReservationAddress $(if ($Option.Level -eq 'Reservation') { $Option.ReservationAddress })
    $policy = if ($Option.PolicyName) { $Option.PolicyName } else { $null }
    $user = if ($Option.UserClass) { $Option.UserClass } else { $null }
    $vendor = if ($Option.VendorClass) { $Option.VendorClass } else { $null }
    $names = @($policy, $user, $vendor)
    if ($Remove) {
        $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation RemoveOptionValueOf -ArgumentList (@([uint32]$Option.OptionId) + $level + $names)
        return
    }
    $known = $DhcpServer.FindOptionDefinition($Option.OptionId, "$vendor")
    if (-not $known) { throw "The DHCP server $($DhcpServer.Name) does not define the option $($Option.OptionId)$(if ($vendor) { " of the vendor class $vendor" }): define it first (Add-PSGPODhcpOptionDefinition)." }
    $type = $script:PSGPODhcpOptionType[$known.Type].Windows
    $values = ConvertTo-PSGPODhcpOptionValue -Definition (ConvertTo-PSGPODhcpOptionCheck -Definition $known) -Value $Option.Value
    $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation SetOptionValueOf -ArgumentList (@([uint32]$Option.OptionId) + $level + $names + @([int]$type, [string[]]@($values)))
}
