"""Run android_input_smoke.py, retrying it once only after an emulator system death.

The Android emulator's system_server occasionally dies mid-run
(android.os.DeadSystemException). That restarts the Android framework under the
game and fails the smoke for reasons unrelated to it. When, and only when, the
failed attempt shows that signature, this wrapper keeps the first attempt's
output and logcat, waits for the framework to come back, clears the app's data
(the state a fresh install had), relaunches it offline and runs the whole smoke
once more. The second attempt's result is final. Any other failure, including
every game assertion without that signature, is returned unchanged.
"""
from pathlib import Path
import argparse, subprocess, sys, time

PACKAGE = 'com.kaansavukduran.aionendlessrun'
ACTIVITY = PACKAGE + '/com.godot.game.GodotAppLauncher'
SMOKE = Path(__file__).with_name('android_input_smoke.py')
# Only Android framework deaths: a game failure cannot produce either line.
DEATH_MARKERS = ('android.os.DeadSystemException', 'FATAL EXCEPTION IN SYSTEM PROCESS')


def system_died(*texts: str) -> bool:
    return any(marker in text for text in texts for marker in DEATH_MARKERS)


def adb(*args: str, timeout: float = 120) -> subprocess.CompletedProcess:
    return subprocess.run(['adb', *args], capture_output=True, text=True, timeout=timeout)


def run_smoke(output: Path) -> tuple:
    """Streams the smoke's output live and returns (exit code, combined output)."""
    process = subprocess.Popen([sys.executable, str(SMOKE), '--output', str(output)],
                               stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    lines = []
    for line in process.stdout:
        sys.stdout.write(line)
        sys.stdout.flush()
        lines.append(line)
    return process.wait(), ''.join(lines)


def framework_logs() -> str:
    try:
        return adb('logcat', '-d', '-b', 'crash', '-b', 'system').stdout
    except (OSError, subprocess.SubprocessError):
        return ''


def wait_for_framework(timeout: float = 420) -> None:
    adb('wait-for-device', timeout=timeout)
    until = time.monotonic() + timeout
    while time.monotonic() < until:
        booted = adb('shell', 'getprop', 'sys.boot_completed').stdout.strip() == '1'
        if booted and adb('shell', 'pm', 'path', 'android').returncode == 0:
            return
        time.sleep(3)
    raise SystemExit('Android framework did not come back after the system death')


def relaunch() -> None:
    for args in (('shell', 'svc', 'wifi', 'disable'), ('shell', 'svc', 'data', 'disable'),
                 ('shell', 'pm', 'clear', PACKAGE), ('logcat', '-c'),
                 ('shell', 'am', 'start', '-W', '-n', ACTIVITY)):
        result = adb(*args)
        print('retry setup: adb ' + ' '.join(args) + ' -> ' + str(result.returncode), flush=True)


def main(argv=None, smoke=run_smoke, logs=framework_logs, recover=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--output', type=Path, default=Path('build'))
    args = parser.parse_args(argv)
    args.output.mkdir(parents=True, exist_ok=True)
    code, text = smoke(args.output)
    if code == 0:
        return 0
    framework = logs()
    if not system_died(text, framework):
        return code
    (args.output / 'android-smoke-attempt1.txt').write_text(text + '\n--- crash/system logcat ---\n' + framework)
    print('ANDROID SMOKE RETRY: the emulator system server died during attempt 1 '
          '(see android-smoke-attempt1.txt); running the whole smoke once more.', flush=True)
    if recover is None:
        wait_for_framework()
        relaunch()
    else:
        recover()
    code, _ = smoke(args.output)
    print('ANDROID SMOKE RETRY: attempt 2 ' + ('passed' if code == 0 else 'failed with exit code %d' % code), flush=True)
    return code


if __name__ == '__main__':
    sys.exit(main())
