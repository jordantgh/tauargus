from __future__ import annotations

import argparse
import csv
import math
import pathlib
import subprocess
import tempfile


def check_case(launcher: pathlib.Path, fixtures: pathlib.Path, name: str,
               value_column: str, first_value: str) -> None:
    expected = ["s", "s", "s", "s", "x", "u", "s", "s", "s", "s", "x", "x", "s", "s", "s"]
    with tempfile.TemporaryDirectory(prefix=f"tauargus-{name}-") as temporary:
        work = pathlib.Path(temporary)
        source = fixtures / name
        subprocess.run(
            [str(launcher), str(source / f"batch_{name}.arb"),
             str(work / "command.log"), str(work), str(work)],
            check=True,
        )
        output = work / f"tabout_{name}.txt"
        if not output.exists():
            raise SystemExit(f"missing output {output}")
        with output.open(newline="") as stream:
            rows = list(csv.DictReader(stream))
        if len(rows) != 15:
            raise SystemExit(f"{name}: expected 15 rows, got {len(rows)}")
        if value_column not in rows[0] or "Status" not in rows[0]:
            raise SystemExit(f"{name}: unexpected columns {list(rows[0])}")
        actual_first = float(rows[0][value_column])
        if not math.isclose(actual_first, float(first_value), rel_tol=0, abs_tol=1e-9):
            raise SystemExit(f"{name}: unexpected first {value_column}: {actual_first}")
        status_map = {"0": "s", "1": "s", "2": "s", "3": "u", "9": "u",
                      "11": "x", "12": "x", "s": "s", "u": "u", "x": "x",
                      "S": "s", "U": "u", "X": "x"}
        statuses = [status_map.get(row["Status"].strip(), row["Status"].strip()) for row in rows]
        if statuses != expected:
            raise SystemExit(f"{name}: unexpected statuses {statuses}")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--launcher", type=pathlib.Path, required=True)
    parser.add_argument("--fixtures", type=pathlib.Path, required=True)
    args = parser.parse_args()
    subprocess.run([str(args.launcher), "--help"], check=True)
    check_case(args.launcher, args.fixtures, "ex1", "freq", "5146")
    check_case(args.launcher, args.fixtures, "ex2", "num1", "10484.95")


if __name__ == "__main__":
    main()
