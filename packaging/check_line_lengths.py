"""Line-length ratchet for GDScript sources.

Fails when a script under scripts/ has more lines longer than LIMIT characters
than packaging/line_length_baseline.json records for it. A script missing
from the baseline (every new script) may not have any such line at all.

  python3 packaging/check_line_lengths.py           check against the baseline
  python3 packaging/check_line_lengths.py --update  lower the baseline to the
                                                    current counts (never raises one;
                                                    creates it when it is missing)
"""
from pathlib import Path
import argparse, json, sys

ROOT = Path(__file__).resolve().parents[1]
BASELINE = ROOT / 'packaging' / 'line_length_baseline.json'
LIMIT = 300


def long_lines(path: Path, limit: int = LIMIT) -> list:
    """1-based numbers of the lines longer than limit characters."""
    text = path.read_text(encoding='utf-8')
    return [number for number, line in enumerate(text.splitlines(), 1) if len(line) > limit]


def scan(root: Path, limit: int = LIMIT) -> dict:
    """Relative script path -> count of long lines, for scripts that have any."""
    counts = {}
    for path in sorted((root / 'scripts').rglob('*.gd')):
        count = len(long_lines(path, limit))
        if count:
            counts[path.relative_to(root).as_posix()] = count
    return counts


def load_baseline(path: Path) -> dict:
    data = json.loads(path.read_text(encoding='utf-8'))
    return {str(name): int(count) for name, count in data.get('files', {}).items()}


def compare(current: dict, baseline: dict) -> tuple:
    """(failures, improvements) as lists of human-readable lines."""
    failures, improvements = [], []
    for name, count in sorted(current.items()):
        allowed = baseline.get(name, 0)
        if count > allowed:
            if name in baseline:
                failures.append(f'{name}: {count} lines over {LIMIT} characters, baseline allows {allowed}')
            else:
                failures.append(f'{name}: new script has {count} lines over {LIMIT} characters, none are allowed')
    for name, allowed in sorted(baseline.items()):
        count = current.get(name, 0)
        if count < allowed:
            improvements.append(f'{name}: {count} long lines, baseline records {allowed}')
    return failures, improvements


def write_baseline(path: Path, counts: dict) -> None:
    data = {'limit': LIMIT, 'files': dict(sorted(counts.items()))}
    path.write_text(json.dumps(data, indent=1) + '\n', encoding='utf-8')


def main(argv=None, root: Path = ROOT, baseline_path: Path = BASELINE) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--update', action='store_true', help='lower the baseline to the current counts')
    args = parser.parse_args(argv)
    current = scan(root)
    baseline = load_baseline(baseline_path) if baseline_path.exists() else {}
    failures, improvements = compare(current, baseline)
    if args.update:
        if failures and baseline_path.exists():
            for line in failures:
                print('FAIL: ' + line)
            print('Refusing to raise the baseline; wrap the new long lines instead.')
            return 1
        write_baseline(baseline_path, {name: count for name, count in current.items()})
        print(f'Baseline updated: {sum(current.values())} long lines in {len(current)} scripts')
        return 0
    for line in improvements:
        print('Below baseline (run with --update to lock it in): ' + line)
    for line in failures:
        print('FAIL: ' + line)
    if failures:
        return 1
    print(f'Line lengths OK: {sum(current.values())} lines over {LIMIT} characters in {len(current)} scripts '
          f'(baseline {sum(baseline.values())})')
    return 0


if __name__ == '__main__':
    sys.exit(main())
