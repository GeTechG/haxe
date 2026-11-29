# Design

## Context

The HL/C generator writes C and `hlc.json`, then invokes `haxelib run hashlink build`. Haxelib resolves `haxe` from `PATH` when it runs the library's script.

## Decisions

- Resolve haxelib with the caller's shell lookup. Prepend the invoking compiler's directory for the helper's process so its own tools can still use the rest of `PATH`.
- Reuse the generator's command runner to retain its output handling. Apply the shell environment assignment on Unix, where the fork publishes the affected distribution.
- Exercise the generator with local command shims in the HashLink test runner. The test will verify tool lookup and generated artifacts without a native toolchain dependency for this assertion.
