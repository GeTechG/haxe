# hlc-build-helper-compiler Specification

## Purpose

Keep the compiler used by the HL/C build helper compatible with the standard library selected for code generation.

## Requirements

### Requirement: The HL/C build helper finds the invoking Haxe compiler

On Unix, the HL/C build helper SHALL find the invoking `haxe` before earlier entries in the caller's `PATH` when its executable directory contains a `haxe` name that refers to the same executable.

#### Scenario: Another Haxe is first on the caller's PATH

- **WHEN** an explicitly invoked `haxe` generates C with automatic compilation enabled and the caller's `PATH` starts with a different Haxe installation
- **THEN** the helper resolves `haxe` to the compiler that generated the C
- **AND** it inherits the selected `HAXE_STD_PATH`

#### Scenario: Haxelib is found in the working directory

- **WHEN** the caller's first PATH entry is empty and the working directory contains an executable `haxelib`
- **THEN** the HL/C build uses that haxelib

#### Scenario: A versioned compiler has an unrelated sibling

- **WHEN** a versioned compiler is invoked by its full path and the `haxe` beside it points to a different executable
- **THEN** the helper resolves `haxe` using the caller's PATH

#### Scenario: A server's executable directory contains percent signs

- **WHEN** the compilation server builds HL/C from an executable directory whose name contains a literal `%NAME%` segment
- **THEN** the helper can find the server's `haxe` in that literal directory
