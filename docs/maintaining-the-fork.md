# Maintaining the Tau-Argus fork

This fork owns the source changes and integration machinery required for a
tested Linux Tau-Argus distribution. Its releases are the input to the
Tau-Argus Docker image; the Docker repository does not rebuild or modify
Tau-Argus source code.

## Source-of-truth rules

- Source changes belong in the repository that owns the source. A build must
  never patch, substitute text in, or generate files inside a component
  source tree.
- Keep generally useful component fixes upstream where possible. Maintain a
  component fork only when a required source change is not available
  upstream. Tau-Argus and TauHiTaS are currently the only maintained forks.
- Generate SWIG wrappers, Java sources, native outputs, and staged libraries
  under the CMake binary directory.
- Treat `components.lock.json` as the dependency source of truth. Record the
  repository, a human-readable tag or version, and the exact commit
  separately. CMake fetches the commit, so a moved tag cannot change a build.
- Never move or replace a published tag. Correct a release with a new fork
  version.

## Branches and review

Create focused branches from the default branch using conventional prefixes
such as `fix/`, `build/`, `docs/`, or `sync/`. A stacked series may base each
branch on the preceding branch while it is under review. Before considering
the series complete, make sure the complete stack is merged into `master` by
retargeting the final pull request or opening an explicit integration pull
request. Merging each pull request only into its intermediate base does not
put the work on the default branch.

Pull request descriptions should state the problem, list the concrete
changes, and name a dependency only when one exists. Keep release and
maintenance changes separate from unrelated application changes.

## Synchronizing upstream Tau-Argus

The fork keeps upstream history and uses merges for routine synchronization;
do not rewrite the public `master` branch.

```sh
git remote add upstream https://github.com/sdcTools/tauargus.git  # once
git fetch upstream --tags
git switch master
git pull --ff-only origin master
git switch -c sync/upstream-YYYYMMDD
git merge --no-ff upstream/master
```

Resolve conflicts in the synchronization branch, then run the complete Linux
test build and verify the Windows/NetBeans project has not been unintentionally
changed. Merge the reviewed synchronization pull request into `master`.

For each component update, inspect its upstream history and compatibility
before changing `components.lock.json`. Prefer an upstream commit. If a source
change is necessary, make the change in a dedicated fork, tag its reviewed
default-branch commit with a fork-qualified version, and lock both that tag and
commit here. A display tag never replaces the exact commit pin.

## Linux release checklist

1. Update `VERSION` to the next `-jordantgh.N` version and add matching notes
   under `docs/releases/`.
2. Confirm every entry in `components.lock.json` resolves to its recorded
   commit and that the SCIP archive matches its SHA-256.
3. Run `make linux-test` and `make linux-dist` from a clean commit.
4. Review the CTest results: source-tree status, Java 8 bytecode, JNI loading,
   batch fixtures, native linkage and RPATH, and packaged runtime contents.
5. Merge all required changes into `master` and wait for its pull request
   checks to pass.
6. Create and push an annotated `v$(cat VERSION)` tag at the merged `master`
   commit. The release workflow verifies the tag/version relationship and
   publishes the exact archive, checksum, and manifest produced by its test
   job.
7. Download the release assets, verify the checksum, extract the archive in a
   clean environment, and run help and batch smoke tests.
8. Update the single release lock in the Docker repository with the new
   version, asset URL, and published SHA-256. Its checks must reject a bad
   checksum and pass runtime tests before the image is published.

The release archive is the boundary between the two repositories. The Docker
build may verify and copy it, but must not contain compilers, source checkouts,
or source-rewriting build steps.
