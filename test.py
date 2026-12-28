"""Run after build.sh. No authorization or changes to real power settings."""
from pathlib import Path
import subprocess as sp, tempfile, re
app=Path(__file__).resolve().parent/'VPNNap.app/Contents/MacOS/VPNNap'
sp.run([app,'--test'],check=True)
probe=sp.check_output([app,'--probe'],text=True)
state, script=probe.split('\n',1)
print(state)
assert 'Optional' in state
script=re.sub(r'marker=/private/tmp/.*','marker=enabled',script)
script=re.sub(r'kill -0 \d+', 'test -f running',script)
script=script.replace('/usr/bin/pmset','./power').replace('/usr/sbin/ioreg','./registry').replace('/bin/sleep','./tick')
assert 'pmset' not in script and 'ioreg' not in script
with tempfile.TemporaryDirectory() as base:
    root=Path(base)
    def helper(name,body):
        path=root/name
        path.write_text('#!/bin/sh\n'+body)
        path.chmod(0o700)
    helper('power','''if [ "$1" = -g ]; then cat battery; exit; fi
echo "$3" >> events
if [ "$3" = 1 ]; then
  test -f fail && exit 1
  echo Yes > state
else echo No > state; fi
''')
    helper('registry','''echo '\u0022SleepDisabled\u0022 =' "$(cat state)"''')
    for case,expected,code in [('off','10',0),('crash','10',0),('drain','10',2),('ac','10',0),('low','',2),('external','',3),('cancel','',0),('fail','10',6)]:
        for f in ('running','enabled','fail'):
            (root/f).unlink(missing_ok=True)
        if case=='fail': (root/'fail').touch()
        (root/'running').touch()
        if case!='cancel': (root/'enabled').touch()
        (root/'battery').write_text({'ac':'AC Power','low':'InternalBattery 15%'}.get(case,'InternalBattery 81%'))
        (root/'state').write_text('Yes' if case=='external' else 'No')
        (root/'events').write_text('')
        helper('tick',{'crash':'rm running','drain':'echo "InternalBattery 15%" > battery'}.get(case,'rm enabled'))
        r=sp.run(['/bin/sh','-c',script],cwd=root,timeout=3,capture_output=True)
        assert (r.returncode,''.join((root/'events').read_text().split()))==(code,expected),(case,r)
        print(case,'passed')
