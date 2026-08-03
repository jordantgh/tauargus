from __future__ import annotations

import argparse
import pathlib
import subprocess


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--prefix", type=pathlib.Path, required=True)
    prefix = parser.parse_args().prefix
    launcher = prefix / "bin" / "tauargus"
    if not launcher.is_file() or not launcher.stat().st_mode & 0o111:
        raise SystemExit("launcher is missing or not executable")
    for required in (prefix / "TauArgus.jar", prefix / "lib" / "ArgusLib.jar",
                     prefix / "TauArgus.properties", prefix / "ErrorStrings.txt",
                     prefix / "doc" / "BUILD-MANIFEST.json",
                     prefix / "doc" / "components.lock.json"):
        if not required.exists():
            raise SystemExit(f"missing installed file: {required}")
    forbidden = list(prefix.rglob("*.java")) + list(prefix.rglob("*.cpp"))
    if forbidden:
        raise SystemExit(f"source files leaked into distribution: {forbidden}")
    for forbidden_name in ("ICEpdf.jar", "spssjavaplugin.jar"):
        if (prefix / "lib" / forbidden_name).exists():
            raise SystemExit(f"forbidden runtime jar present: {forbidden_name}")
    native = prefix / "lib" / "native"
    libraries = sorted(native.glob("*.so*"))
    if not libraries:
        raise SystemExit("no native libraries installed")
    for library in libraries:
        if library.is_symlink() and not library.resolve().exists():
            raise SystemExit(f"broken native symlink: {library}")
        result = subprocess.run(["ldd", str(library)], text=True,
                                capture_output=True, check=False)
        if "not found" in result.stdout:
            raise SystemExit(f"unresolved native dependency in {library}: {result.stdout}")
        readelf = subprocess.run(["readelf", "-d", str(library)], text=True,
                                 capture_output=True, check=False)
        if "RUNPATH" not in readelf.stdout and "RPATH" not in readelf.stdout:
            raise SystemExit(f"missing RPATH/RUNPATH in {library}")


if __name__ == "__main__":
    main()
