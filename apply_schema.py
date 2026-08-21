"""Apply supabase_schema.sql directly to the Postgres database.

The REST API cannot run DDL, so creating the tables needs either the Supabase
SQL editor or a direct database connection. This script does the latter.

Setup (one time):
    1. Supabase Dashboard -> Project Settings -> Database -> Connection string
       -> URI. Copy it and fill in your database password.
    2. Add it to .env as a single line:
           SUPABASE_DB_URL=postgresql://postgres:PASSWORD@db.<ref>.supabase.co:5432/postgres
       (.env is gitignored, so the password stays out of the repo.)
    3. pip install pg8000

Then:
    .venv/bin/python apply_schema.py            # apply the schema
    .venv/bin/python apply_schema.py --dry-run  # just show what would run
"""

import os
import sys
from urllib.parse import unquote, urlparse

from dotenv import load_dotenv

load_dotenv()

SCHEMA_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "supabase_schema.sql")


def main():
    db_url = os.getenv("SUPABASE_DB_URL", "").strip()
    if not db_url:
        print("✗ SUPABASE_DB_URL is not set in .env")
        print()
        print(__doc__)
        return 1

    with open(SCHEMA_FILE) as f:
        sql = f.read()

    if "--dry-run" in sys.argv:
        print(sql)
        return 0

    try:
        import pg8000.native
    except ImportError:
        print("✗ pg8000 is not installed. Run:")
        print()
        print("    .venv/bin/pip install pg8000")
        return 1

    parsed = urlparse(db_url)
    if not parsed.hostname:
        print(f"✗ Could not parse SUPABASE_DB_URL (got host={parsed.hostname!r})")
        return 1

    print(f"Connecting to {parsed.hostname}:{parsed.port or 5432} ...")
    conn = pg8000.native.Connection(
        user=unquote(parsed.username or "postgres"),
        password=unquote(parsed.password or ""),
        host=parsed.hostname,
        port=parsed.port or 5432,
        database=(parsed.path or "/postgres").lstrip("/") or "postgres",
        ssl_context=True,
    )

    try:
        print(f"Applying {os.path.basename(SCHEMA_FILE)} ...")
        conn.run(sql)
        print("✓ Schema applied.")
    finally:
        conn.close()

    print()
    print("Now verify with:")
    print("    .venv/bin/python setup_supabase.py --test")
    return 0


if __name__ == "__main__":
    sys.exit(main())
