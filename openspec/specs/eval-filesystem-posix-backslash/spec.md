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

### Requirement: Eval working directory and VFS preserve trailing backslash on POSIX
On POSIX platforms (`Sys.systemName() != "Windows"`), setting the working directory (`Sys.setCwd`) to a path ending with `\` or resolving or invalidating a directory path ending with `\` SHALL preserve the trailing `\`, and `Sys.getCwd()` SHALL append `/` rather than treating `\` as a trailing directory separator.

#### Scenario: Working directory ends with a backslash on POSIX
- **WHEN** eval code on POSIX calls `Sys.setCwd` on an existing directory whose name ends with `\` (for example `game\`)
- **THEN** `Sys.getCwd()` returns that path ending with `\/` rather than stripping `\` or omitting `/`
- **AND** relative `sys.FileSystem` operations (such as `createDirectory`, `exists`, `isDirectory`, `readDirectory`, `stat`) operate inside `game\` rather than `game`

#### Scenario: Drive-like paths in VFS normalization on POSIX
- **WHEN** eval code on POSIX resolves or normalizes a path ending with `\` or a three-character path with `:` at index 1 and trailing `\`
- **THEN** Windows drive-root exceptions are not applied on POSIX

#### Scenario: Windows preserves trailing backslash in working directory
- **WHEN** eval code runs on Windows (`Globals.is_windows`)
- **THEN** `Sys.getCwd()` and VFS path normalization continue to treat `\` as a trailing directory separator and preserve Windows drive roots (`X:\`)

### Requirement: Eval absolutePath preserves literal backslashes on POSIX
On POSIX platforms (`Sys.systemName() != "Windows"`), eval's `sys.FileSystem.absolutePath` SHALL treat `/` as the only directory separator when joining `Sys.getCwd()` and a relative `relPath`, preserving literal `\` characters in both while normalizing `.`, `..`, and repeated `/`.

#### Scenario: Working directory contains or ends with a backslash on POSIX
- **WHEN** eval code on POSIX calls `sys.FileSystem.absolutePath("child")` while `Sys.getCwd()` contains or ends with `\` (for example `/tmp/game\/` or `/tmp/game\one/`)
- **THEN** `sys.FileSystem.absolutePath("child")` returns `/tmp/game\/child` or `/tmp/game\one/child` with every `\` preserved

#### Scenario: Relative path contains backslashes alongside dot segments on POSIX
- **WHEN** eval code on POSIX calls `sys.FileSystem.absolutePath` with a relative path containing literal `\` (such as `./sub\dir`, `sub\`, or `a\b/../c\d`)
- **THEN** `.`, `..`, and repeated `/` segments are resolved along `/` only, and literal `\` characters (including trailing `\` or `\\`) are preserved

#### Scenario: Windows preserves backslash normalization in absolutePath
- **WHEN** eval code runs on Windows (`Sys.systemName() == "Windows"`)
- **THEN** `sys.FileSystem.absolutePath` continues to delegate relative paths to `haxe.io.Path.join([Sys.getCwd(), relPath])`
