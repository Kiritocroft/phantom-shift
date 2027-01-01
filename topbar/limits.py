"""Print only the two remaining Codex allowances, never account data."""
from datetime import datetime, timezone
import json
from pathlib import Path
import subprocess


def summary(payload, now):
    accounts = [a for a in payload.get('accounts', []) if a.get('driver') == 'codex']
    if len(accounts) != 1:
        return '5h —  /  7d —'
    windows = (accounts[0].get('limits') or {}).get('windows', [])

    def remaining(minutes):
        for window in windows:
            if window.get('windowDurationMins') != minutes:
                continue
            reset = window.get('resetsAt')
            if reset and datetime.fromisoformat(reset) <= now:
                continue
            left = window.get('remainingPercent')
            if isinstance(left, (int, float)) and 0 <= left <= 100:
                return f'{left:.0f}%'
        return '—'

    return f'5h {remaining(300)}  /  7d {remaining(10080)}'


if __name__ == '__main__':
    try:
        data = subprocess.check_output([str(Path.home()/'.local/bin/t3'), 'usage', 'limits'],
                                       timeout=6, stderr=subprocess.DEVNULL)
        print(summary(json.loads(data), datetime.now(timezone.utc)))
    except (OSError, subprocess.SubprocessError, ValueError, TypeError, AttributeError):
        print('5h —  /  7d —')
