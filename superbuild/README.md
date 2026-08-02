# Tau-Argus superbuild

This directory turns the Tau-Argus application and its sibling component
repositories into one tested distribution. It is intentionally independent of
the final packaging format: the reference container and a direct Linux build
both invoke the same source-fetch, native-build, Java-build, staging, and test
scripts.

## Build graph

```text
SCIP + SoPlex
├── CSP ──> TauHiTaS ──┐
└── CRP ──> TauRounder ├──> generated SWIG bindings ──> Tau-Argus
libtauargus ───────────┘
arguslibrary ─────────────────────────────────────────> Tau-Argus
```

`components.lock` is the compatibility contract. Component forks are used only
where portable source changes are genuinely required. Ordinary platform
compiler definitions are kept in this integration layer when the locked
upstream source can remain unchanged. The build never applies patches or edits
fetched component source; SWIG output and compiler products are written under
the generated build directory.

The current Linux graph therefore uses the maintained `tauhitas` fork for its
case-sensitive header and portable export fixes, but consumes `taurounder`
directly from upstream. TauRounder's Windows-only export annotation is handled
as a SWIG/C++ platform definition, with its checkout verified clean after the
build.

## Entry points

- `fetch-components.sh` creates or refreshes managed component checkouts at the
  locked refs.
- `linux/build-native.sh` builds SCIP/SoPlex and the five native libraries and
  generates the Java bindings.
- `build-java.sh` builds ArgusLib and Tau-Argus in isolated output directories.
- `verify-component-sources.sh` fails if any build step changes a fetched source
  checkout, enforcing the tagged and locked repositories as the source of truth.
- `stage-runtime.sh` assembles the application, native libraries, notices,
  launcher, and optional minimized JRE.
- `run-smoke-tests.sh` checks frequency and magnitude batch processing using
  fixtures from `checkTauArgus`.
- `linux/Dockerfile` supplies the canonical toolchain and exports only the
  staged distribution.

Run `make linux-test` for the canonical build and test, or
`make linux-test-local` when the documented tools are already installed on a
Linux host.

## Updating a component

1. First determine whether ordinary build configuration supports the untouched
   upstream source. Never add build-time substitutions or patch application.
2. If a source-level portability change is required, make it in the component's
   maintained fork and add comments explaining the platform behaviour.
3. Test and tag a changed component with a version that identifies it as a fork
   release; otherwise pin the untouched upstream repository to an immutable
   release tag or full commit ID.
4. Update its repository and immutable ref in `components.lock`.
5. Run `make linux-test`.
6. Review the generated `doc/components.lock` and `BUILD-MANIFEST.txt` in the
   distribution before tagging a Tau-Argus release.

Untouched upstream components may remain pinned to full commit IDs when they do
not publish suitable release tags. Moving a lock is an explicit compatibility
change, even when no Tau-Argus application source changes.
