from __future__ import annotations

import argparse
import ctypes
import pathlib
import subprocess
import zipfile


def verify_java_8_bytecode(jar: pathlib.Path) -> None:
    """Reject class files newer than Java 8 (class-file major version 52)."""
    with zipfile.ZipFile(jar) as archive:
        classes = [name for name in archive.namelist() if name.endswith(".class")]
        if not classes:
            raise SystemExit(f"no class files found in {jar}")
        for name in classes:
            header = archive.read(name)[:8]
            if len(header) != 8 or header[:4] != b"\xca\xfe\xba\xbe":
                raise SystemExit(f"invalid class file in {jar}: {name}")
            major = int.from_bytes(header[6:8], "big")
            if major != 52:
                raise SystemExit(
                    f"non-Java-8 bytecode in {jar}: {name} has major version {major}"
                )


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--prefix", type=pathlib.Path, required=True)
    prefix = parser.parse_args().prefix
    launcher = prefix / "bin" / "tauargus"
    if not launcher.is_file() or not launcher.stat().st_mode & 0o111:
        raise SystemExit("launcher is missing or not executable")
    for required in (prefix / "TauArgus.jar", prefix / "lib" / "ArgusLib.jar",
                     prefix / "TauArgus.properties", prefix / "ErrorStrings.txt",
                     prefix / "README.md", prefix / "VERSION",
                     prefix / "docs" / "maintaining-the-fork.md",
                     prefix / "doc" / "BUILD-MANIFEST.json",
                     prefix / "doc" / "components.lock.json"):
        if not required.exists():
            raise SystemExit(f"missing installed file: {required}")
    verify_java_8_bytecode(prefix / "TauArgus.jar")
    verify_java_8_bytecode(prefix / "lib" / "ArgusLib.jar")
    source_patterns = ("*.c", "*.cc", "*.cpp", "*.cxx", "*.h", "*.hpp", "*.java")
    forbidden = [path for pattern in source_patterns for path in prefix.rglob(pattern)]
    if forbidden:
        raise SystemExit(f"source files leaked into distribution: {forbidden}")
    for tool_name in ("ant", "cmake", "gcc", "g++", "git", "make", "ninja", "swig"):
        if any(path.name == tool_name for path in prefix.rglob(tool_name)):
            raise SystemExit(f"build tool leaked into distribution: {tool_name}")
    for forbidden_name in ("ICEpdf.jar", "spssjavaplugin.jar"):
        if (prefix / "lib" / forbidden_name).exists():
            raise SystemExit(f"forbidden runtime jar present: {forbidden_name}")
    native = prefix / "lib" / "native"
    libraries = sorted(native.glob("*.so*"))
    if not libraries:
        raise SystemExit("no native libraries installed")
    for jni_name in ("libTauHitas.so", "libTauRounder.so", "libTauArgusJava.so"):
        jni_library = native / jni_name
        if not jni_library.is_file():
            raise SystemExit(f"missing JNI library: {jni_library}")
        try:
            ctypes.CDLL(str(jni_library))
        except OSError as error:
            raise SystemExit(f"cannot load JNI library {jni_library}: {error}") from error
    for library in libraries:
        if library.is_symlink() and not library.resolve().exists():
            raise SystemExit(f"broken native symlink: {library}")
        result = subprocess.run(["ldd", str(library)], text=True,
                                capture_output=True, check=False)
        if "not found" in result.stdout:
            raise SystemExit(f"unresolved native dependency in {library}: {result.stdout}")
        readelf = subprocess.run(["readelf", "-d", str(library)], text=True,
                                 capture_output=True, check=False)
        if "$ORIGIN" not in readelf.stdout:
            raise SystemExit(f"missing $ORIGIN RPATH/RUNPATH in {library}")


if __name__ == "__main__":
    main()
