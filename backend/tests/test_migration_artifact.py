"""Verify that the checked-in SQL reflects the ordered Alembic history."""

from pathlib import Path
import subprocess
import sys


def test_full_migration_sql_matches_alembic_output():
    repository = Path(__file__).resolve().parents[2]
    result = subprocess.run(
        [
            sys.executable,
            "-m",
            "alembic",
            "-c",
            str(repository / "backend" / "alembic.ini"),
            "upgrade",
            "head",
            "--sql",
        ],
        cwd=repository,
        check=True,
        capture_output=True,
        text=True,
        encoding="utf-8",
    )
    artifact = (repository / "database" / "database_full_migration.sql").read_text(
        encoding="utf-8-sig"
    )
    assert [line.rstrip() for line in artifact.strip().splitlines()] == [
        line.rstrip() for line in result.stdout.strip().splitlines()
    ]
