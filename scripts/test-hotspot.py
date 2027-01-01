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
cat() { echo 1; }
dumpsys() {
    [ "$3" = "${SERVICE:-connectivity}" ] || return 1
    printf '%s\n' "$STATE"
}
record() {
    case "$*" in *"$FAIL_AT"*) return 1 ;; esac
    echo "$*" >>events
}
ip() {
    case "$*" in
        '-o -4 addr show') echo "4: tun7    inet $VPN/30 scope global tun7" ;;
        '-o -6 addr show dev tun7') echo "4: tun7    inet6 fdfe:dcba:9876::1/126 scope global" ;;
        '-o -4 addr show dev tun7') echo "4: tun7    inet 172.19.0.1/30 scope global tun7" ;;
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
        for tool in ['grep', 'sed']:
            Path(tmp, tool).symlink_to(shutil.which(tool))
        settings = dict(STATE=active, VPN='172.19.0.1', GATEWAY='192.168.43.1',
                        FAIL_AT='never', PATH=tmp, LC_ALL='C')
        settings.update(env)
        result = subprocess.run(['/bin/sh', '-c', mocks + script.replace(path, 'PATH='+tmp)],
                                input='start\ncheck\n', text=True, capture_output=True,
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
check('vpn', VPN='10.1.1.1')
check('wifi', STATE='')
check('wifi', STATE=active.replace('wlan0', 'usb0'))
check('wifi', STATE=active + '\n' + active.replace('wlan0', 'ap0'))
check('wifi', GATEWAY='172.32.0.1')
check('offload', STATE=active + '\nOffload HALs started')
check('conflict', PRIOR='9581: from all lookup 123')
check('rules', 10, FAIL_AT='add pref 9582')
check('wifi', 13, LOST='yes')
print('Hotspot simulation passed')
