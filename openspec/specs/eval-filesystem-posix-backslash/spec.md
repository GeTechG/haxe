# eval-filesystem-posix-backslash Specification

## Purpose

Define how eval's `sys.FileSystem` and compiler path helpers treat backslashes (`\`) and drive-like paths on POSIX versus Windows platforms.

## Requirements

### Requirement: Eval FileSystem treats backslash as a literal character on POSIX
On POSIX platforms (`Sys.systemName() != "Windows"`), eval's `sys.FileSystem.createDirectory` SHALL treat `/` as the only directory separator and SHALL treat `\` as an ordinary filename character, and `sys.FileSystem` path queries (`exists`, `isDirectory`, `readDirectory`, `stat`) SHALL NOT strip a trailing `\`.

#### Scenario: Creating a directory with an embedded backslash
- **WHEN** eval code on POSIX calls `sys.FileSystem.createDirectory` with a path whose component contains `\` (for example `dir + "game\\one"`)
- **THEN** a single directory named `game\one` is created inside `dir`
- **AND** no nested directory `game/one` is created

#### Scenario: Creating a directory with a trailing backslash
- **WHEN** eval code on POSIX calls `sys.FileSystem.createDirectory` with a path ending in `\` (for example `dir + "game\\"`)
- **THEN** a directory named `game\` is created inside `dir`
- **AND** calling `sys.FileSystem.createDirectory` on that same path again succeeds without throwing
- **AND** `sys.FileSystem.exists`, `sys.FileSystem.isDirectory`, and `sys.FileSystem.stat` succeed for that path

#### Scenario: Creating a relative directory when cwd contains an embedded backslash
- **WHEN** eval code on POSIX sets the working directory to a path containing an embedded `\` and calls `sys.FileSystem.createDirectory` with a relative path (including one containing `\`)
- **THEN** the directory is created inside that working directory without splitting on `\`

#### Scenario: Drive-like relative paths on POSIX
- **WHEN** eval code on POSIX creates a relative directory whose name is two characters ending with `:` (such as `\:`) or queries a regular file whose name is three characters with `:` at index 1 and trailing `\` (such as `C:\`)
- **THEN** `sys.FileSystem.createDirectory` creates the directory and `sys.FileSystem.exists`, `isDirectory`, and `stat` query the literal path without applying Windows drive-root handling

#### Scenario: Windows preserves backslash as a directory separator
- **WHEN** eval code runs on Windows (`Globals.is_windows`)
- **THEN** both `/` and `\` continue to be treated as directory separators by `sys.FileSystem.createDirectory` and trailing-slash helpers
