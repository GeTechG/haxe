# Proposal

## Why

The pinned HashLink runtime rejects the version 7 bytecode produced by the 2.0 test variant, so the JIT suite fails before executing tests. The native C variants must remain covered.

## What Changes

- Probe the selected JIT runtime for version 7 support and compile each requested variant regardless of support.
- Run compatible emitted bytecode and explicitly report skipped unsupported version 7 or later binaries; preserve native C coverage and propagate other probe failures.

## Capabilities

### Modified Capabilities

- `hl-ci-hashlink-revision`: Specify JIT bytecode compatibility and native test coverage for the selected installation.

## Impact

The HashLink CI test runner and its regression tests change; compiler output and HashLink itself do not.
