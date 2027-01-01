## Why

On POSIX platforms, `Vfs.full_path` (`src/core/vfs.ml`) unconditionally strips a trailing `\` (except for Windows drive roots `X:\`), and `StdSys.getCwd` (`src/macro/eval/evalStdLib.ml`) unconditionally treats `\` as a trailing directory separator and omits `/`. As a result, calling `Sys.setCwd` on a directory whose name ends with `\` (such as `game\`) causes `Vfs.setcwd` to store `game` instead of `game\`, breaking `Sys.getCwd()` and subsequent relative `FileSystem` / `Vfs` operations.

## What Changes

- Restrict trailing `\` stripping and drive-root (`len = 3 && path.[1] = ':'`) checks in `Vfs.full_path` (`src/core/vfs.ml`) to `Globals.is_windows`.
- Restrict trailing `\` separator matching in `StdSys.getCwd` (`src/macro/eval/evalStdLib.ml`) to `Globals.is_windows` so POSIX `Sys.getCwd()` appends `/` when the directory name ends with `\`.
- Add eval POSIX regression tests in `tests/sys/src/TestFileSystem.hx` covering `Sys.setCwd`, `Sys.getCwd`, and relative `FileSystem` operations on a directory ending with `\`.

## Capabilities

### New Capabilities

### Modified Capabilities
- `eval-filesystem-posix-backslash`: Extend POSIX literal-backslash requirements to cover `Vfs.full_path` and `Sys.setCwd` / `Sys.getCwd` when a directory path ends with `\`.

## Impact

- `src/core/vfs.ml`: `Vfs.full_path` (affecting `Vfs.setcwd`, `Vfs.stat`, `Vfs.readdir`, `Vfs.invalidate`).
- `src/macro/eval/evalStdLib.ml`: `StdSys.getCwd` (`Sys.getCwd()`).
- `tests/sys/src/TestFileSystem.hx`: Eval POSIX regression tests.
- Windows behavior is unchanged (`Globals.is_windows` preserves `\` as a separator and drive-root handling).
