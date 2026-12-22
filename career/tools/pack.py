"""Build a pristine SQLite template for new careers. Never overwrite a save."""
from pathlib import Path
import csv, sqlite3
ROOT=Path(__file__).resolve().parents[1]
out=ROOT/'catalog.sqlite'
if out.exists():
    raise SystemExit('Move existing catalog.sqlite before rebuilding the template.')
db=sqlite3.connect(':memory:')
db.executescript((ROOT/'schema.sql').read_text())
with db:
    for table in ('item','opponent','chapter','event'):
        with (ROOT/'data'/(table+'s.csv')).open() as f:
            reader=csv.reader(f)
            names=next(reader)
            if names!=[r[1] for r in db.execute(f'pragma table_info({table})')]:
                raise ValueError(table)
            db.executemany(f"insert into {table} values ({','.join('?' for _ in names)})",reader)
            print(table,db.execute(f'select count(*) from {table}').fetchone()[0])
if db.execute('PRAGMA foreign_key_check').fetchall() or db.execute('PRAGMA integrity_check').fetchone()[0]!='ok':
    raise ValueError('Invalid catalog')
with sqlite3.connect(out) as target:
    db.backup(target)
