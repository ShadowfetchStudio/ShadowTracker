"""Audit Endurance.swift output. Exit 2 while running and 1 for malformed results."""
from datetime import datetime
from pathlib import Path
import re
import sys


def audit(lines):
    last = 0
    count = 0
    first = None
    gaps = []
    complete = False
    for line in lines:
        if complete:
            raise ValueError('Extra output after completion')
        if line == f'Complete {count} observations. Inspect timing gaps before certification.':
            if last < 172800:
                raise ValueError('Premature completion')
            complete = True
            continue
        row = re.fullmatch(r'(.+ \+0000) verified (\d+) elapsed (\d+)', line)
        if not row:
            raise ValueError('Unexpected output after observation ' + str(count))
        date = datetime.strptime(row[1], '%Y-%m-%d %H:%M:%S %z')
        count += 1
        elapsed = int(row[3])
        if count != int(row[2]) or elapsed <= last:
            raise ValueError('Missing or unordered observations')
        if first is None:
            first = date.timestamp() - elapsed
        if abs(date.timestamp() - first - elapsed) > 1:
            raise ValueError('Clock and elapsed seconds disagree')
        gaps.append(elapsed - last)
        last = elapsed
    if not count:
        raise ValueError('No observations')
    return count, last, max(gaps), complete


if __name__ == '__main__':
    n, seconds, gap, done = audit(Path(sys.argv[1]).read_text().splitlines())
    print('Recorded finish' if done else 'Incomplete', n, 'observations,', seconds,
          'seconds, longest gap', gap, 'seconds. Review gaps before certification.')
    sys.exit(0 if done else 2)
