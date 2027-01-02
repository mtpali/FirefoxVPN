# Run by the foreground VPN service, only on an explicit sharing request.
# stdin is a lifetime pipe. Never execute commands supplied through it.
PATH=/system/bin:/system/xbin:/vendor/bin
export PATH
set -f
fail() { echo "VPNHS:$1"; exit 1; }
[ "$(id -u)" = 0 ] || fail root
echo VPNHS:rooted
read -r signal hint && [ "$signal" = start ] || exit 1
# The optional hint comes from Android's sticky tether broadcast, never the UI.
# Allow only one Wi-Fi interface; no general shell arguments on the pipe.
wifi_name() {
    case "$1" in ''|*[!a-zA-Z0-9_]*) return 1 ;; esac
    printf '%s\n' "$1" | grep -Eq '^(wlan|swlan|softap|ap|wifi|ap_br_wlan|wlan_ap|sap)[0-9]*$'
}
if [ -n "$hint" ]; then wifi_name "$hint" || fail wifi; fi
read_ap() {
    case "$1" in *"Offload HALs started"*) fail offload ;; esac
    ap=$(printf '%s\n' "$1" | sed -nE 's/^[[:space:]]*((wlan|swlan|softap|ap|wifi|ap_br_wlan|wlan_ap|sap)[0-9]*)[[:space:]]*[-:][[:space:]]*TetheredState[[:space:]]*-[[:space:]]*lastError[[:space:]]*=[[:space:]]*0([[:space:],].*)?$/\1/p')
    if [ -n "$ap" ]; then wifi_name "$ap" || fail wifi; fi
}
# History entries can mention TetheredState even with no current AP.
read_ap "$(dumpsys -t 5 tethering </dev/null 2>/dev/null)"
if [ -z "$ap" ]; then
    read_ap "$(dumpsys -t 5 connectivity tethering </dev/null 2>/dev/null)"
fi
[ -n "$ap" ] || ap=$hint
wifi_name "$ap" || fail wifi
[ "$(cat /proc/sys/net/ipv4/ip_forward)" = 1 ] || fail forward

# Accept both one-line iproute2 output and the multiline Android variant.
addresses() {
    ip -o -4 addr show "$@" 2>/dev/null || ip -4 addr show "$@"
}
# CoreService starts us only after our TUN is up. Match its exact IPv4
# address without requiring the vendor to expose a second IPv6 address.
listing=$(addresses) || fail ip
tun=$(printf '%s\n' "$listing" | sed -nE '
    /^[0-9]+:/h
    /[[:space:]]inet[[:space:]]+172\.19\.0\.1\/30([[:space:]]|$)/ {
        g
        s/^[0-9]+:[[:space:]]*(tun[0-9]+)([[:space:]:@].*)?$/\1/p
    }')
case "$tun" in ''|*[!a-z0-9]*) fail tun ;; esac
gateway=$(addresses dev "$ap" | sed -nE 's/^.*[[:space:]]inet[[:space:]]+([0-9.]+)\/24([[:space:]].*)?$/\1/p')
case "$gateway" in ''|*[!0-9.]*) fail subnet ;; esac
case "$gateway" in
    192.168.*|10.*|172.1[6-9].*|172.2[0-9].*|172.3[01].*) ;;
    *) fail subnet ;;
esac
subnet=${gateway%.*}.0/24
[ "$subnet" != 172.19.0.0/24 ] || fail conflict
table=45873
prior=$(ip -4 rule show) || fail policy
if printf '%s\n' "$prior" | grep -Eq '^9(581|582):|lookup 45873([[:space:]]|$)'; then fail conflict; fi
[ -z "$(ip -4 route show table "$table" 2>/dev/null)" ] || fail conflict

# Each successful change records its exact inverse. Arguments are single,
# validated tokens. No eval, global chain flush, sysctl or persistent setting.
undo=
cleanup() {
    trap - EXIT HUP INT TERM
    bad=0
    while IFS= read -r cmd; do
        [ -n "$cmd" ] || continue
        $cmd >/dev/null 2>&1 || bad=1
    done <<END
$undo
END
    [ "$bad" = 0 ] || echo VPNHS:cleanup
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
change() {
    prefix=$1
    add=$2
    del=$3
    shift 3
    $prefix "$add" "$@" || return 1
    undo="$prefix $del $*
$undo"
}
# Some Android builds implement -w without a numeric timeout. Probe a
# read-only command before the first change. Never wait indefinitely.
wait4='-w 2'
iptables -w 2 -t filter -S FORWARD >/dev/null 2>&1 || wait4=''
v4() { tab=$1; shift; change "iptables $wait4 -t $tab" -I -D "$@" || fail "$stage"; }
v6() { change "ip6tables $wait6 -t filter" -I -D "$@" || fail "$stage"; }

# Restrict forwarding to the hotspot subnet and this specific TUN. Install
# the fallback drop first and remove it last, even if a later command fails.
stage=filter
v4 filter FORWARD -i "$ap" -j DROP
# Missing ip6tables is safe only when the kernel explicitly reports that
# IPv6 is disabled on the hotspot. Otherwise fail and roll back.
if [ "$(cat "/proc/sys/net/ipv6/conf/$ap/disable_ipv6" 2>/dev/null)" != 1 ]; then
    stage=ipv6
    wait6='-w 2'
    ip6tables -w 2 -t filter -S FORWARD >/dev/null 2>&1 || wait6=''
    v6 FORWARD -i "$ap" -j DROP
    for proto in udp tcp; do
        v6 INPUT -i "$ap" -p "$proto" --dport 53 -j DROP
    done
fi
stage=dns
# Android's DNS forwarder would otherwise resolve on the phone's upstream.
# hev's mapdns is UDP-only. Refuse TCP DNS to the phone itself.
v4 filter INPUT -i "$ap" -p tcp --dport 53 -j REJECT
v4 nat PREROUTING -i "$ap" -s "$subnet" -p udp --dport 53 -j DNAT --to-destination 172.19.0.2:53
stage=nat
v4 nat POSTROUTING -s "$subnet" -o "$tun" -j MASQUERADE
stage=route
change 'ip -4 route' add del "$subnet" dev "$ap" table "$table" || fail "$stage"
change 'ip -4 route' add del default dev "$tun" table "$table" || fail "$stage"
stage=policy
change 'ip -4 rule' add del pref 9581 iif "$tun" to "$subnet" lookup "$table" || fail "$stage"
change 'ip -4 rule' add del pref 9582 iif "$ap" from "$subnet" lookup "$table" || fail "$stage"
stage=return
# Older vendor kernels may only expose the equivalent state match.
change "iptables $wait4 -t filter" -I -D FORWARD -i "$tun" -o "$ap" -d "$subnet" -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT ||
    v4 filter FORWARD -i "$tun" -o "$ap" -d "$subnet" -m state --state ESTABLISHED,RELATED -j ACCEPT
stage=outbound
v4 filter FORWARD -i "$ap" -s "$subnet" -o "$tun" -j ACCEPT
echo "VPNHS:active:$ap"
# Periodic checks are driven by the existing VPN service, not a root daemon.
while read -r signal; do
    [ "$signal" = check ] || break
    addresses dev "$ap" | grep -Fq "inet $gateway/24 " || fail wifi
    addresses dev "$tun" | grep -Fq 'inet 172.19.0.1/30 ' || fail tun
done
exit 0
