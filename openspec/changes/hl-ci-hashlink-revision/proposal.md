# Proposal

## Why

The HL test runner builds HashLink from the tip of its default branch. That revision can change independently of Haxe and break native HL/C tests when its headers are incompatible with the generated C.

## What Changes

- Pin the HashLink revision that the HL test runner installs.
- Keep installations from different revisions distinct so an existing runner cache can be reused safely.

## Capabilities

### New Capabilities

- `hl-ci-hashlink-revision` governs the HashLink revision provisioned by the HL test runner.

### Modified Capabilities

## Impact

The test runner provisions HashLink for the HL and HL/C test suites. A working HashLink supplied on `PATH` remains supported.
