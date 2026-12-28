"""Run after build.sh. No authorization or changes to real power settings."""
from pathlib import Path
import re
import subprocess as sp
import tempfile

APP = Path(__file__).resolve().parent / 'VPNNap.app/Contents/MacOS/VPNNap'


def mock_script(automatic):
    probe = sp.check_output([APP, '--probe-auto' if automatic else '--probe'],
                            text=True, timeout=10)
    state, script = probe.split('\n', 1)
    assert 'Optional' in state, state
    assert f'auto={int(automatic)}\n' in script
    # Only test the generated shell control flow. Fail closed if the guard starts
    # calling any unfamiliar system command, even when Python assertions are off.
    script = re.sub(r'marker=/private/tmp/VPNNap-[\w-]+/[\w-]+',
                    'marker=enabled', script)
    script = re.sub(r'kill -0 \d+', 'test -f running', script)
    script = re.sub(r'export PATH=\S+', 'export PATH=./empty', script)
    for command, mock in [('/usr/bin/pmset', './power'), ('/usr/sbin/ioreg', './registry'),
                          ('/bin/sleep', './tick'), ('/bin/unlink', './ready')]:
        script = script.replace(command, mock)
    if ('marker=enabled' not in script or 'PATH=./empty' not in script
            or any(cmd in script for cmd in ('pmset', 'ioreg', 'kill ', 'sudo', 'curl', 'networksetup'))
            or re.search(r'(?<!\.)/[\w.-]+/[\w.-]', script.replace('/usr/bin/awk', '').replace('/dev/null', ''))):
        raise ValueError('Refusing to run an unmocked guard')
    return script


def exercise(script, case, events, code, *, auto=False, keep=False, pending=True,
             steps=('rm enabled',), battery='InternalBattery 81%', external=False,
             fault='', final='No', trace=None):
    with tempfile.TemporaryDirectory() as base:
        root = Path(base)

        def helper(name, body):
            path = root / name
            path.write_text('#!/bin/sh\nPATH=/usr/bin:/bin\n' + body + '\n')
            path.chmod(0o700)

        (root / 'running').touch()
        if case != 'cancel':
            (root / 'enabled').touch()
        if auto and pending:
            (root / 'enabled.pending').touch()
        if keep:
            (root / 'enabled.keep').touch()
        if fault:
            (root / fault).touch()
        (root / 'battery').write_text(battery)
        (root / 'state').write_text('Yes' if external else 'No')
        for name in ('events', 'trace'):
            (root / name).touch()

        helper('ready', 'test "$1" = enabled.pending && /bin/unlink enabled.pending')
        helper('registry', '''echo '"SleepDisabled" =' "$(cat state)"''')
        helper('power', '''if [ "$1" = -g ]; then cat battery; exit; fi
test -e enabled.pending && touch premature
printf '%s' "$3" >> events
if [ "$3" = 1 ]; then
    test -f fail && exit 1
    test -f ignored && exit 0
    echo Yes > state
else
    test -f blocked && exit 1
    if test -f retry; then rm retry; exit 1; fi
    echo No > state
fi''')
        # Each simulated sleep advances the scenario by one tick. The trace
        # records whether sleep was disabled *before* the next change.
        actions = '\n'.join(f'{i}) {step} ;;' for i, step in enumerate(steps, 1))
        helper('tick', '''test -e enabled.pending && touch premature
if [ "$(cat state)" = Yes ]; then printf 1; else printf 0; fi >> trace
case $(wc -c < trace | tr -d ' ') in
''' + actions + '''
*) touch unexpected; rm -f enabled ;;
esac''')
        run = sp.run(['/bin/sh', '-c', script], cwd=root, timeout=3,
                     env={'PATH': './empty'}, capture_output=True, text=True)
        got = (run.returncode, (root / 'events').read_text(), (root / 'state').read_text().strip())
        assert got == (code, events, final), (case, got, run.stderr)
        assert not (root / 'premature').exists(), case
        assert not (root / 'unexpected').exists(), case
        if trace is not None:
            assert (root / 'trace').read_text() == trace, case
        if auto:
            still_pending = pending and (case == 'cancel' or external or case == 'low')
            assert (root / 'enabled.pending').exists() == still_pending, case
        print('auto' if auto else 'manual', case, 'passed')


def main():
    sp.run([APP, '--test'], check=True)
    for auto in (False, True):
        script = mock_script(auto)

        def check(case, events, code=0, **options):
            exercise(script, case, events, code, auto=auto, keep=options.pop('keep', auto), **options)

        check('off', '10')
        check('crash', '10', steps=('rm running',))
        check('drain', '10', 2, steps=('echo "InternalBattery 15%" > battery',))
        check('ac', '10', battery='AC Power')
        check('low', '', 2, battery='InternalBattery 15%')
        check('external', '', 3, external=True, final='Yes')
        check('cancel', '')
        check('fail', '10', 6, fault='fail')
        if not auto:
            continue
        check('missing pending', '', 8, pending=False)
        check('idle', '', keep=False, trace='00', steps=(':', 'rm enabled'))
        check('two jobs', '1010', keep=False, trace='011010',
              steps=('touch enabled.keep', ':', 'rm enabled.keep',
                     'touch enabled.keep', 'rm enabled.keep', 'rm enabled'))
        check('low before job', '', 2, keep=False, trace='0',
              steps=('echo "InternalBattery 15%" > battery; touch enabled.keep',))
        check('external before job', '', 3, keep=False, trace='0', final='Yes',
              steps=('echo Yes > state; touch enabled.keep',))
        check('failed verification', '10', 7, fault='ignored')
        check('restore retry', '100', fault='retry', steps=('rm enabled', ':'))
        check('restore failed', '1000', 4, fault='blocked', final='Yes',
              steps=('rm enabled', ':', ':', ':'))


if __name__ == '__main__':
    main()
