#!/usr/bin/python3
"""Publish counts only. Never read titles, prompts, replies or tokens."""

import argparse
import json
import os
from pathlib import Path
import sqlite3
import subprocess
import time

RUNS = "orchestration_v2_projection_provider_turns"
REQUESTS = "orchestration_v2_projection_runtime_requests"


def snapshot(db):
    with db:
        # Keep the counts from one SQLite read transaction.
        db.execute("BEGIN")
        active = {
            turn for turn, in db.execute(
                f"SELECT provider_turn_id FROM {RUNS} WHERE status = 'running'"
            )
        }
        waiting = {
            thread for thread, in db.execute(
                f"SELECT DISTINCT thread_id FROM {REQUESTS} "
                "WHERE resolved_at IS NULL AND status IN ('pending', 'open', 'requested', 'waiting')"
            )
        }
        return active, waiting


def ended(db, previous):
    if not previous:
        return set()
    placeholders = ','.join('?' for _ in previous)
    return {
        row[0] for row in db.execute(
            f"SELECT status FROM {RUNS} WHERE provider_turn_id IN ({placeholders})",
            tuple(previous),
        )
    }


def alerts_enabled():
    try:
        result = subprocess.run(
            ['/usr/bin/caelestia', 'shell', 'ipc', 'notifs', 'isDndEnabled'],
            capture_output=True, text=True, timeout=1,
        )
        return result.returncode == 0 and result.stdout.strip() == 'false'
    except (OSError, subprocess.TimeoutExpired):
        return False


def transition(active, waiting, previous, finished):
    prior_active, prior_waiting = previous
    if waiting - prior_waiting:
        return 'Butuh input'
    if 'failed' in finished:
        return 'Ada kesalahan'
    if 'completed' in finished:
        return 'Selesai'
    if active - prior_active:
        return 'Sedang kerja'
    return None


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--once', action='store_true')
    parser.add_argument('--db', type=Path)
    args = parser.parse_args()
    base = Path(os.environ.get('T3CODE_HOME', Path.home() / '.t3'))
    path = args.db or base / 'userdata/statev2.sqlite'
    db = None
    previous = None
    displayed = None
    version = None
    while True:
        try:
            if db is None:
                db = sqlite3.connect(path.resolve().as_uri() + '?mode=ro', uri=True, timeout=0.5)
                version = None
            current = db.execute("PRAGMA data_version").fetchone()[0]
            if current == version:
                time.sleep(2)
                continue
            version = current
            active, waiting = snapshot(db)
            state = {'active': len(active), 'waiting': len(waiting), 'available': True}
            if previous is not None and not args.once:
                finished = ended(db, previous[0] - active)
                event = transition(active, waiting, previous, finished)
                if event in ('Ada kesalahan', 'Selesai'):
                    state['result'] = event
                if event and alerts_enabled():
                    state['alert'] = event
            previous = (active, waiting)
        except sqlite3.Error:
            if db is not None:
                db.close()
                db = None
            previous = None
            state = {'active': 0, 'waiting': 0, 'available': False}
        if state != displayed or 'alert' in state:
            print(json.dumps(state), flush=True)
            displayed = state
        if args.once:
            return
        time.sleep(2 if db else 5)


if __name__ == '__main__':
    main()
