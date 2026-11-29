# hl-ci-hashlink-revision Specification

## Purpose

Keep the HashLink installation provisioned by the HL test runner compatible with the Haxe compiler's native output.

## Requirements

### Requirement: The HL test runner provisions a pinned HashLink revision

When the HL test runner provisions HashLink, it SHALL use a fixed compatible revision and reuse only a completed installation of that revision.

#### Scenario: Upstream has advanced beyond the pin

- **WHEN** the runner needs to install HashLink and the upstream default branch points to another revision
- **THEN** the runner builds and installs the pinned revision
- **AND** in CI the HL/C build helper comes from the same revision as the headers and libraries

#### Scenario: An installation from earlier runs is present

- **WHEN** the runner provisions HashLink and a different revision or an incomplete installation remains from an earlier run, or an installed or build-helper file is missing
- **THEN** the runner completes an installation of the pinned revision before running the tests

#### Scenario: The pinned installation is complete

- **WHEN** the runner starts again with a completed installation of the pinned revision
- **THEN** it uses that installation without fetching or rebuilding HashLink
- **AND** an installation without the JIT executable is usable when JIT tests are skipped

#### Scenario: Two runs share an empty cache

- **WHEN** two HL test runners need to provision the same HashLink revision in the same cache
- **THEN** one runner completes the installation while the other waits
- **AND** the waiting runner reuses the completed installation

#### Scenario: The caller supplies HashLink

- **WHEN** the runner finds a working HashLink on the caller's `PATH`
- **THEN** it uses the supplied installation.
