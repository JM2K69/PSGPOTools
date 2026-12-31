#!/bin/bash
# Two domain controllers of Samba AD on this computer, for the tests that need more than one
# (HMAD/CI/tests/PSGPOTools.Replication.tests.ps1): the domain REPL.TEST, thrown away with the computer.
# Each has its own network, host name and folders of Samba, in the namespaces of a process that
# sleeps: a command runs beside the first one with
#     nsenter -t "$(cat <folder>/dc1/pid)" -n -m -u <command>
#
# Usage, as root, with the packages samba, samba-ad-dc, krb5-user and iproute2 installed:
#     CI/Start-SambaReplicationLab.sh <folder> <password of the administrator>
set -euo pipefail

lab=$1
password=$2
network=10.99.0

# The namespaces of one domain controller: its folders over those of the system, its names, its DNS.
if [ "${3:-}" = node ]; then
    number=$4
    home=$lab/dc$number
    hostname "dc$number"
    mount --make-rprivate /
    for pair in lib:/var/lib/samba cache:/var/cache/samba run:/run/samba etc:/etc/samba log:/var/log/samba; do
        mkdir -p "$home/${pair%%:*}" "${pair#*:}"
        mount --bind "$home/${pair%%:*}" "${pair#*:}"
    done
    mkdir -p /var/lib/samba/private
    printf '127.0.0.1 localhost\n%s.1 dc1.repl.test dc1\n%s.2 dc2.repl.test dc2\n' "$network" "$network" > "$home/hosts"
    # The first one answers for the domain; it is asked by the second one before that has a DNS server.
    printf 'search repl.test\nnameserver %s.1\n' "$network" > "$home/resolv.conf"
    cat > "$home/krb5.conf" <<KRB5
[libdefaults]
    default_realm = REPL.TEST
    dns_lookup_realm = false
    dns_lookup_kdc = false
    rdns = false
[realms]
    REPL.TEST = {
        kdc = dc1.repl.test
        admin_server = dc1.repl.test
    }
[domain_realm]
    .repl.test = REPL.TEST
    repl.test = REPL.TEST
KRB5
    printf 'SASL_NOCANON on\n' > "$home/ldap.conf"
    touch /etc/krb5.conf
    mount --bind "$home/hosts" /etc/hosts
    mount --bind "$home/resolv.conf" "$(realpath /etc/resolv.conf)"
    mount --bind "$home/krb5.conf" /etc/krb5.conf
    if [ -e /etc/ldap/ldap.conf ]; then mount --bind "$home/ldap.conf" /etc/ldap/ldap.conf; fi
    ip link set lo up
    echo $$ > "$home/pid"
    exec sleep infinity
fi

mkdir -p "$lab/dc1" "$lab/dc2"
chmod 755 "$lab" "$lab/dc1" "$lab/dc2"
rm -f "$lab/dc1/pid" "$lab/dc2/pid"
for number in 1 2; do
    setsid unshare --net --mount --uts "$0" "$lab" "$password" node "$number" > "$lab/dc$number/node.log" 2>&1 < /dev/null &
done
for _ in $(seq 1 100); do
    if [ -s "$lab/dc1/pid" ] && [ -s "$lab/dc2/pid" ]; then break; fi
    sleep 0.1
done
if ! [ -s "$lab/dc1/pid" ] || ! [ -s "$lab/dc2/pid" ]; then cat "$lab"/dc*/node.log; exit 1; fi
in_dc() { local number=$1; shift; nsenter -t "$(cat "$lab/dc$number/pid")" -n -m -u --wd=/ "$@"; }

# One cable between the two.
ip link add hgpm-lab1 type veth peer name hgpm-lab2
for number in 1 2; do
    ip link set "hgpm-lab$number" netns "$(cat "$lab/dc$number/pid")" name lab0
    in_dc "$number" ip address add "$network.$number/24" dev lab0
    in_dc "$number" ip link set lab0 up
done

# Samba started, and what it says when one of its ports does not listen.
start() {
    in_dc "$1" samba -D
    local port
    for port in 53 88 135 389 445; do
        for _ in $(seq 1 60); do
            if in_dc "$1" ss -ltn | grep -q ":$port "; then continue 2; fi
            sleep 1
        done
        echo "dc$1 does not listen on $port."
        in_dc "$1" tail -n 80 /var/log/samba/log.samba || true
        exit 1
    done
}

in_dc 1 samba-tool domain provision --realm=REPL.TEST --domain=REPL --server-role=dc --dns-backend=SAMBA_INTERNAL \
    --host-name=dc1 --host-ip="$network.1" --adminpass="$password" --option='interfaces=lab0' --option='bind interfaces only=yes'
start 1
in_dc 2 samba-tool domain join repl.test DC -U administrator --password="$password" --server=dc1.repl.test --dns-backend=SAMBA_INTERNAL \
    --option='interfaces=lab0' --option='bind interfaces only=yes'
start 2

# The second one registers its names, and each connects to the other, in the first minutes: at once here.
in_dc 2 samba_dnsupdate --verbose > "$lab/dc2/dnsupdate.log" 2>&1 || true
for number in 1 2; do in_dc "$number" samba-tool drs kcc "dc$number.repl.test" -U administrator --password="$password"; done
for _ in $(seq 1 30); do
    if in_dc 1 samba-tool drs replicate dc1.repl.test dc2.repl.test DC=repl,DC=test -U administrator --password="$password" > "$lab/replicate.log" 2>&1; then
        echo 'dc1.repl.test and dc2.repl.test replicate.'
        exit 0
    fi
    sleep 2
done
cat "$lab/dc2/dnsupdate.log" "$lab/replicate.log"
exit 1
