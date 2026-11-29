# HL/C build helper compiler delta

## Purpose

Keep the compiler used by the HL/C build helper compatible with the standard library selected for code generation.

## ADDED Requirements

### Requirement: The HL/C build helper finds the invoking Haxe compiler

On Unix, the HL/C build helper SHALL find the invoking `haxe` before earlier entries in the caller's `PATH` when that compiler is available by its conventional name.

#### Scenario: Another Haxe is first on the caller's PATH

- **WHEN** an explicitly invoked `haxe` generates C with automatic compilation enabled and the caller's `PATH` starts with a different Haxe installation
- **THEN** the helper resolves `haxe` to the compiler that generated the C
- **AND** it inherits the selected `HAXE_STD_PATH`
