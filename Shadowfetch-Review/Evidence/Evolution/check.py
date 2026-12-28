"""Audit the saved candidate receipts independently of build products."""
import csv
from pathlib import Path
import re
from statistics import median

root = Path(__file__).resolve().parent
def log(name):
    return (root / (name + '.log')).read_text()

assert __debug__, 'Run without -O'
expected = None
for mode in ('debug', 'release', 'thread', 'address'):
    text = log(mode)
    cases = re.findall(r"Test Case '-\[ShadowTrackerTests\.([^ ]+ test\w+)\]' passed", text)
    assert len(cases) == len(set(cases)) == 237 and 'Executed 237 tests, with 0 failures' in text
    if expected is None:
        expected = set(cases)
    assert set(cases) == expected
assert log('red').count('XCTAssertEqual failed') == 4
for name, count in [('ax2',46),('Controls',56),('Windows',81),('Discovery',15),('Disclosure',24)]:
    assert f'Checks {count} failures 0' in log(name)
assert log('Helper2').count('checks 4 failures 0') == 2
assert '71 of 71 passed' in log('Retry') and 'Cases 8 failures 0' in log('CreditLayout')
assert '52 cases 260 observations 0 failed' in log('V2')
assert log('Controls').count('WARN Privacy AXPress returned false') == 2
assert '14/16 passed' in log('race') and '16/16 passed' in log('race2')
assert 'present checks 4 failures 4' in log('Helper')
assert 'does not have a ticket stapled' in log('gate')
assert (log('empty') + log('launch')).count('graceful true exit 0 unchanged profiles true no usage files true') == 4
print('948 XCTest executions, hosted checks, failures and launch receipts matched')
for depth in (24,144):
    with (root / f'{depth}-stages.csv').open() as stream:
        rows = list(csv.DictReader(stream))
    for count in (12,48):
        times = []
        for side in ('baseline','candidate'):
            values = [int(row['refresh_ns']) for row in rows if row['accounts']==str(count) and row['build']==side]
            assert len(values) == (96 if count == 12 else 48)
            times.append(median(values)/1e6)
        a,b = times
        print(f'{count} × {depth} samples, {a:.3f} → {b:.3f} ms, {(b/a-1)*100:+.2f}%')
