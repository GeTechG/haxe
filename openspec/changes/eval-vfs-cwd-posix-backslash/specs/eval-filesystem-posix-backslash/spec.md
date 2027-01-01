## ADDED Requirements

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
