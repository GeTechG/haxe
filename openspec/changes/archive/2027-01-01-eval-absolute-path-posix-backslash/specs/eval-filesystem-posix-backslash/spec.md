## ADDED Requirements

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
