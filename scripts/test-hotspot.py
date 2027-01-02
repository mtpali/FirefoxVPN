"""Run the APK's shell against fake interfaces and a reversible command log."""
import shutil
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

script = Path('app/android/app/src/main/res/raw/vpn_hotspot.sh').read_text()
path = 'PATH=/system/bin:/system/xbin:/vendor/bin'
assert script.count(path) == 1
# No network tools, Android services or privilege changes available to this shell.
mocks = r'''
id() { echo "${UID_TEST:-0}"; }
cat() {
    case "$1" in
        */disable_ipv6) echo "${DISABLED6:-0}" ;;
        */ip_forward) echo "${FORWARD:-1}" ;;
    esac
}
dumpsys() {
    if [ "$3" != "${SERVICE:-connectivity}" ]; then
        echo "$HISTORY"
        return 1
    fi
    printf '%s\n' "$STATE"
}
record() {
    case "$*" in *"$FAIL_AT"*) return 1 ;; *" -S FORWARD") return 0 ;; esac
    echo "$*" >>events
}
ip() {
    if [ -n "$MULTILINE" ]; then
        [ "$1" = -o ] && return 1
        case "$*" in
            '-4 addr show') printf '5: wlan0: <UP>\n4: tun7: <UP>\n    inet %s/30 scope global tun7\n' "$VPN"; return ;;
            '-4 addr show dev wlan0') printf '5: wlan0: <UP>\n    inet %s/24 scope global wlan0\n' "$GATEWAY"; return ;;
            '-4 addr show dev tun7') printf '4: tun7: <UP>\n    inet %s/30 scope global tun7\n' "$VPN"; return ;;
        esac
    fi
    case "$*" in
        '-o -4 addr show') echo "4: tun7    inet $VPN/30 scope global tun7" ;;
        '-o -4 addr show dev tun7') echo "4: tun7    inet 172.19.0.1/30 scope global tun7" ;;
        '-4 addr show dev wlan0') return 1 ;;
        '-o -4 addr show dev wlan0')
            if [ "$signal" = check ] && [ -n "$LOST" ]; then return 1; fi
            echo "6: wlan0    inet $GATEWAY/24 brd 192.168.43.255 scope global wlan0" ;;
        '-4 rule show') echo "$PRIOR" ;;
        '-4 route show table 45873') return 0 ;;
        *) record ip "$@" ;;
    esac
}
iptables() { record iptables "$@"; }
ip6tables() { record ip6tables "$@"; }
'''
active = '  wlan0 - TetheredState - lastError = 0'


def check(expected, count=0, **env):
    with TemporaryDirectory() as tmp:
        for tool in ['grep', 'sed', 'printf']:
            Path(tmp, tool).symlink_to(shutil.which(tool))
        settings = dict(STATE=active, VPN='172.19.0.1', GATEWAY='192.168.43.1',
                        FAIL_AT='never', PATH=tmp, LC_ALL='C')
        settings.update(env)
        result = subprocess.run(['/bin/sh', '-c', mocks + script.replace(path, 'PATH='+tmp)],
                                input='start ' + env.get('HINT', '') + '\ncheck\n', text=True, capture_output=True,
                                cwd=tmp, env=settings, timeout=5)
        assert result.stdout.splitlines()[-1] == 'VPNHS:' + expected, result
        assert (result.returncode == 0) == expected.startswith('active:'), result
        log = Path(tmp, 'events')
        commands = log.read_text().splitlines() if log.exists() else []
        assert len(commands) == count * 2, commands
        reverse = [cmd.replace(' -I ', ' -D ').replace(' add ', ' del ')
                   for cmd in reversed(commands[:count])]
        assert commands[count:] == reverse, commands
        if count == 13:
            block = '\n'.join(commands[:count])
            assert 'default dev tun7 table 45873' in block
            assert 'iif wlan0 from ' + settings['GATEWAY'].rsplit('.', 1)[0] + '.0/24' in block
            assert '--to-destination 172.19.0.2:53' in block


check('active:wlan0', 13)
check('active:wlan0', 13, SERVICE='tethering', GATEWAY='192.168.81.29')
check('root', UID_TEST='2000')
check('tun', VPN='10.1.1.1')
check('wifi', STATE='')
check('wifi', STATE=active.replace('wlan0', 'usb0'))
check('wifi', STATE=active + '\n' + active.replace('wlan0', 'ap0'))
check('subnet', GATEWAY='172.32.0.1')
check('offload', STATE=active + '\nOffload HALs started')
check('conflict', PRIOR='9581: from all lookup 123')
check('policy', 10, FAIL_AT='add pref 9582')
check('wifi', 13, LOST='yes')
check('active:wlan0', 13, STATE='wlan0: TetheredState - lastError=0, downstream')
check('active:wlan0', 13, HISTORY='from TetheredState to AvailableState')
check('active:wlan0', 13, STATE='', HINT='wlan0')
check('active:wlan0', 13, MULTILINE='1')
check('active:wlan0', 13, FAIL_AT='-w 2')
check('active:wlan0', 10, DISABLED6='1', FAIL_AT='ip6tables')
check('offload', STATE='Offload HALs started', HINT='wlan0')
check('wifi', STATE='', HINT='wlan0;false')
check('wifi', STATE='', HINT='rmnet0')
check('forward', FORWARD='0')
check('filter', FAIL_AT='iptables')
check('ipv6', 1, FAIL_AT='ip6tables')
check('dns', 5, FAIL_AT='PREROUTING')
check('nat', 6, FAIL_AT='MASQUERADE')
check('route', 8, FAIL_AT='add default')
check('active:wlan0', 13, FAIL_AT='conntrack')
check('return', 11, FAIL_AT='ESTABLISHED,RELATED')
check('outbound', 12, FAIL_AT='-o tun7 -j ACCEPT')
print('Hotspot simulation passed')
