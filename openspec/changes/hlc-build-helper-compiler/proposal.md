# HL/C build helper compiler

## Why

An explicitly invoked Haxe 5 distribution can generate C successfully and then fail when haxelib runs the HashLink build script with an older `haxe` from `PATH`. The older compiler inherits `HAXE_STD_PATH` and fails to type the newer standard library.

## What Changes

- Give the compiler that generated the C precedence when the HL/C build helper looks up `haxe` on Unix.
- Add a regression test with a competing `haxe` first on the caller's `PATH`.

## Capabilities

### New Capabilities

- `hlc-build-helper-compiler` covers compiler selection when the HL/C build helper runs.

### Modified Capabilities

## Impact

The change affects HL/C build helper invocation on Unix. The regression runs with the HashLink target tests.
