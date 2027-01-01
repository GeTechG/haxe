## Why

On POSIX platforms (Linux, macOS), backslash (`\`) is a valid literal filename character, not a directory separator. In the eval interpreter, `sys.FileSystem.createDirectory` calls `Path.mkdir_from_path_unix_err` with `Path.add_trailing_slash`, which unconditionally splits paths on `[\/]+` and treats trailing `\` as a directory separator. As a result, calling `FileSystem.createDirectory("/tmp/dir/game\\one")` on Linux creates two nested directories (`/tmp/dir/game/one`) instead of a single directory `game\one`, and paths ending with `\` are stripped or dropped instead of creating or querying the directory.

## What Changes

- Stop treating `\` as a path separator on POSIX in `Path.mkdir_from_path_unix_err`, `Path.mkdir_recursive`, `Path.add_trailing_slash`, and `Path.remove_trailing_slash` (`src/core/path.ml`), keeping `\` separator handling gated on `Globals.is_windows`.
- Stop stripping trailing `\` on POSIX in `StdFileSystem.remove_trailing_slash` (`src/macro/eval/evalStdLib.ml`) so `exists`, `isDirectory`, `readDirectory`, and `stat` work consistently on directories whose names end with `\`.
- Add eval POSIX regression tests in `tests/sys/src/TestFileSystem.hx` covering embedded backslashes, trailing backslashes, nested paths under directories containing backslashes, and relative paths when `Sys.getCwd()` contains a backslash.

## Capabilities

### New Capabilities
- `eval-filesystem-posix-backslash`: Defines how eval's `sys.FileSystem` treats backslashes in paths on POSIX platforms (literal filename characters rather than directory separators).

### Modified Capabilities
- None.

## Impact

- `src/core/path.ml`: POSIX path splitting and trailing slash handling in directory creation helpers.
- `src/macro/eval/evalStdLib.ml`: POSIX trailing slash stripping in `StdFileSystem`.
- `tests/sys/src/TestFileSystem.hx`: Eval POSIX regression tests.
- Windows behavior is unchanged (`Globals.is_windows` preserves `\` as a separator).
