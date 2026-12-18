import csv
import json
from pathlib import Path
import sys
from statistics import median


def collect(root):
    rows = []
    for log in sorted(root.glob('*/logcat')):
        for line in log.read_text(errors='replace').splitlines():
            marker = 'LINGUO_PERF '
            if marker not in line:
                continue
            payload = line.split(marker, 1)[1]
            try:
                row = json.loads(payload)
            except json.JSONDecodeError as error:
                raise ValueError(f'Malformed performance record in {log}') from error
            if row.get('schema') != 1 or row.get('status') not in {'ok', 'error', 'skipped'}:
                raise ValueError(f'Unsupported performance record in {log}')
            if row['status'] == 'ok' and not isinstance(row.get('elapsed_us'), int):
                raise ValueError(f'Missing duration in {log}')
            rows.append({'device': log.parent.name, **row})
    return rows


def summary(rows):
    lines = ['## Performance measurements', '',
             '| Device | Metric | Samples | Median (ms) | Min–max (ms) | Status |',
             '| --- | --- | ---: | ---: | ---: | --- |']
    groups = sorted({(row['device'], row['metric']) for row in rows})
    for device, metric in groups:
        group = [row for row in rows if (row['device'], row['metric']) == (device, metric)]
        times = [row['elapsed_us'] / 1000 for row in group if row['status'] == 'ok']
        statuses = ', '.join(sorted({row['status'] for row in group}))
        middle = f'{median(times):.3f}' if times else '—'
        spread = f'{min(times):.3f}–{max(times):.3f}' if times else '—'
        lines.append(f'| {device} | {metric} | {len(times)} | {middle} | {spread} | {statuses} |')
    if not rows:
        lines += ['', 'No measurements found in the device logs.']
    modes = sorted({row.get('build_mode', 'unknown') for row in rows})
    commits = sorted({row.get('commit', 'unknown') for row in rows})
    lines += ['', f'Build mode: {", ".join(modes) or "unknown"}.',
              f'APK commit: {", ".join(commits) or "unknown"}.', '',
              '`capture_memory` measures capture with in-memory storage and a pending translation.',
              '`save_word` measures the Supabase write; `sync` measures an account refresh.',
              '`translation_round_trip` includes the Edge Function and translation provider.',
              'Debug-build timings are not release-build performance results.']
    for reason in sorted({row['reason'] for row in rows if 'reason' in row}):
        lines += ['', f'Skipped: {reason}.']
    return '\n'.join(lines) + '\n'


def main():
    root = Path(sys.argv[1])
    rows = collect(root)
    root.mkdir(parents=True, exist_ok=True)
    (root / 'performance.json').write_text(json.dumps(rows, indent=2) + '\n')
    (root / 'performance.md').write_text(summary(rows))
    fields = sorted({key for row in rows for key in row})
    if rows:
        with (root / 'performance.csv').open('w', newline='') as output:
            writer = csv.DictWriter(output, fieldnames=fields)
            writer.writeheader()
            writer.writerows(rows)
    else:
        print('::warning::No performance samples found; this APK may predate the benchmarks.')
    print(f'Collected {len(rows)} performance records.')


if __name__ == '__main__':
    main()
