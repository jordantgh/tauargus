# Tau-Argus

Tau-Argus applies statistical disclosure control techniques to tabular data.
This fork follows [sdcTools/tauargus](https://github.com/sdcTools/tauargus) and
maintains a portable, headless batch mode plus a complete Linux x86_64 build.
The desktop application and the existing Windows project remain available.

The Tau-Argus application in this repository depends on supporting projects
such as TauHiTaS, TauRounder, libtauargus, CSP, and CRP. Linux releases combine
them using the exact revisions recorded in
[`components.lock.json`](components.lock.json). CMake downloads those
dependencies, or uses source folders supplied by a developer, but does not
write build output into them. Generated bindings, compiled libraries, and
other outputs go under `.tauargus-build/`, so neither this repository nor the
supporting projects are modified by the Linux build. CMake then tests the
installed application and packages a minimized Java runtime.

## Run the Linux release

The release archive is self-contained and does not require a system Java
installation. Download the archive and checksum from the
[GitHub release](https://github.com/jordantgh/tauargus/releases/tag/v4.2.5.3-jordantgh.6):

```sh
version=4.2.5.3-jordantgh.6
archive="tauargus-${version}-linux-x86_64.tar.gz"
curl -fLO "https://github.com/jordantgh/tauargus/releases/download/v${version}/${archive}"
curl -fLO "https://github.com/jordantgh/tauargus/releases/download/v${version}/${archive}.sha256"
sha256sum --check "${archive}.sha256"
tar -xzf "${archive}"
cd "tauargus-${version}-linux-x86_64"
bin/tauargus --help
```

Run a batch file by passing its path and, optionally, a logbook, temporary
directory, and batch-data directory:

```sh
bin/tauargus /path/to/job.arb /path/to/logbook.txt
```

Relative input paths are resolved from the batch file directory first and
then from the optional batch-data directory.

## Build from source

### Reproducible Linux build

Docker and GNU Make are the only host requirements for the canonical build.
The container pins Debian by image digest, uses a fixed Debian package
snapshot, fetches the locked component commits, runs all CTest checks, and
creates the release archive:

```sh
make linux-test
make linux-dist
```

The tested archive is written to `dist/linux/`. The build does not patch,
rewrite, or generate files in any component source tree.

### Direct CMake build

A direct Linux build requires CMake 3.25 or newer, Ninja, GCC/G++, Make, Git,
SWIG, Ant, JDK 17, Python 3, `patchelf`, binutils, and network access to the
locked repositories and SCIP archive. This is useful for development; use the
container entry points above when producing a release.

To fetch the locked sources, build, test, install, and package:

```sh
cmake --preset linux-release
cmake --build --preset linux-release --parallel
ctest --preset linux-release --output-on-failure
cmake --install .tauargus-build/cmake-release --prefix dist/linux-install
cpack --config .tauargus-build/cmake-release/CPackConfig.cmake
```

To develop against existing component checkouts, set
`TAUARGUS_COMPONENT_SOURCE_ROOT` to a directory containing checkouts named
`CSP`, `CRP`, `tauhitas`, `taurounder`, `libtauargus`, `arguslibrary`, and
`checkTauArgus`:

```sh
export TAUARGUS_COMPONENT_SOURCE_ROOT=/path/to/components
cmake --preset linux-workspace
cmake --build --preset linux-workspace --parallel
ctest --preset linux-workspace --output-on-failure
```

The workspace preset permits pre-existing local edits. It records the status
of each component when CMake configures and fails if generation, compilation,
installation, or tests introduce any additional source-tree changes.

The build preserves the JNI names expected by Java:
`libTauHitas.so`, `libTauRounder.so`, and `libTauArgusJava.so`. Generated SWIG
sources, Java classes, native objects, installed files, and fetched release
dependencies all live under `.tauargus-build/`.

### Existing Windows and NetBeans build

The upstream NetBeans/Ant project and Windows native build remain unchanged.
They require matching component sources, generated SWIG bindings, native
libraries, and `ArgusLib.jar`; running Ant alone builds only the Java
application, not a complete distribution. The historical NetBeans platform
property `JDK_1.8_Zulu_32_bit` is only a property name and can point to a
compatible installed JDK.

The legacy Java command is:

```sh
ant -Dplatforms.JDK_1.8_Zulu_32_bit.home="$JAVA_HOME" clean jar
```

See [`doc/README.MD`](doc/README.MD) and the upstream project history for the
original Windows-oriented instructions.

## Maintaining the fork

[`docs/maintaining-the-fork.md`](docs/maintaining-the-fork.md) describes the
source-of-truth rules, upstream synchronization, component lock updates,
branch strategy, and release-to-Docker handoff.

## User guides

The upstream manuals include a
[step-by-step procedure](https://github.com/sdcTools/manuals/blob/master/tau-argus/Step-by-step%20test%20procedure%20%20TauArgus.pdf),
a [Getting Started PDF](https://github.com/sdcTools/manuals/blob/master/tau-argus/Getting%20started%20with%20TauArgus.pdf),
and [animated examples](https://github.com/sdcTools/manuals/blob/master/tau-argus/Tau-Argus%20in%20animated%20gif.zip).
These documents describe older Tau-Argus versions, but the core concepts are
still relevant.

## Licence

Copyright 2014 Statistics Netherlands.

This program is free software; you can redistribute it and/or modify it under
the terms of the European Union Public Licence (EUPL) version 1.2, as
published by the European Commission. See [`LICENSE`](LICENSE).

This software is distributed on an "AS IS" basis without warranties or
conditions of any kind, either express or implied.
