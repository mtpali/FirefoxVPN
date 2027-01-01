# Run by the foreground VPN service, only on an explicit sharing request.
# stdin is a lifetime pipe. Never execute commands supplied through it.
PATH=/system/bin:/system/xbin:/vendor/bin
export PATH
set -f
fail() { echo "VPNHS:$1"; exit 1; }
[ "$(id -u)" = 0 ] || fail root
echo VPNHS:rooted
read -r signal && [ "$signal" = start ] || exit 1

# Prefer the modular tethering service, then the Android 10 connectivity dump.
# Only allow the Wi-Fi interface that Android identifies as actively tethered.
tether=$(dumpsys -t 5 tethering 2>/dev/null)
case "$tether" in
    *TetheredState*) ;;
    *) tether=$(dumpsys -t 5 connectivity tethering 2>/dev/null) ;;
esac
ap=$(printf '%s\n' "$tether" | sed -nE 's/^[[:space:]]*((wlan|swlan|softap|ap|wifi|ap_br_wlan)[0-9]*)[[:space:]]+-[[:space:]]+TetheredState[[:space:]]+-[[:space:]]+lastError = 0[[:space:]]*$/\1/p')
case "$ap" in ''|*[!a-zA-Z0-9_]*) fail wifi ;; esac
case "$tether" in *"Offload HALs started"*) fail offload ;; esac
unset tether
[ "$(cat /proc/sys/net/ipv4/ip_forward)" = 1 ] || fail forward
# Use this app's pair of tunnel addresses. Do not assume that tun0 is ours.
tun=$(ip -o -4 addr show | sed -nE 's/^[0-9]+: (tun[0-9]+)[[:space:]]+inet 172\.19\.0\.1\/30 .*/\1/p')
case "$tun" in ''|*[!a-z0-9]*) fail vpn ;; esac
ip -o -6 addr show dev "$tun" | grep -q 'inet6 fdfe:dcba:9876::1/126 ' || fail vpn
gateway=$(ip -o -4 addr show dev "$ap" | sed -nE 's/^.* inet ([0-9.]+)\/24 .*/\1/p')
case "$gateway" in ''|*[!0-9.]*) fail wifi ;; esac
case "$gateway" in
    192.168.*|10.*|172.1[6-9].*|172.2[0-9].*|172.3[01].*) ;;
    *) fail wifi ;;
esac
subnet=${gateway%.*}.0/24
[ "$subnet" != 172.19.0.0/24 ] || fail conflict
table=45873
prior=$(ip -4 rule show) || fail rules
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
    $prefix "$add" "$@" || fail rules
    undo="$prefix $del $*
$undo"
}
v4() { tab=$1; shift; change "iptables -w 2 -t $tab" -I -D "$@"; }
v6() { change 'ip6tables -w 2 -t filter' -I -D "$@"; }

# Restrict forwarding to the hotspot subnet and this specific TUN. Install
# the fallback drop first and remove it last, even if a later command fails.
v4 filter FORWARD -i "$ap" -j DROP
v6 FORWARD -i "$ap" -j DROP
for proto in udp tcp; do
    v6 INPUT -i "$ap" -p "$proto" --dport 53 -j DROP
done
# Android's DNS forwarder would otherwise resolve on the phone's upstream.
# hev's mapdns is UDP-only. Refuse TCP DNS to the phone itself.
v4 filter INPUT -i "$ap" -p tcp --dport 53 -j REJECT
v4 nat PREROUTING -i "$ap" -s "$subnet" -p udp --dport 53 -j DNAT --to-destination 172.19.0.2:53
v4 nat POSTROUTING -s "$subnet" -o "$tun" -j MASQUERADE
change 'ip -4 route' add del "$subnet" dev "$ap" table "$table"
change 'ip -4 route' add del default dev "$tun" table "$table"
change 'ip -4 rule' add del pref 9581 iif "$tun" to "$subnet" lookup "$table"
change 'ip -4 rule' add del pref 9582 iif "$ap" from "$subnet" lookup "$table"
v4 filter FORWARD -i "$tun" -o "$ap" -d "$subnet" -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
v4 filter FORWARD -i "$ap" -s "$subnet" -o "$tun" -j ACCEPT
echo "VPNHS:active:$ap"
# Periodic checks are driven by the existing VPN service, not a root daemon.
while read -r signal; do
    [ "$signal" = check ] || break
    ip -o -4 addr show dev "$ap" | grep -Fq "inet $gateway/24 " || fail wifi
    ip -o -4 addr show dev "$tun" | grep -Fq 'inet 172.19.0.1/30 ' || fail vpn
done
exit 0
