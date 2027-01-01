## Why

On POSIX platforms, eval's `sys.FileSystem.absolutePath` (`std/eval/_std/sys/FileSystem.hx`) delegates relative paths to `haxe.io.Path.join([Sys.getCwd(), relPath])`, which passes the joined path through `haxe.io.Path.normalize`. Because `haxe.io.Path.normalize` unconditionally replaces all `\` characters with `/` and collapses consecutive slashes, calling `FileSystem.absolutePath("child")` when `Sys.getCwd()` ends with `\/` (for example `/tmp/game\/`) returns `/tmp/game/child` instead of `/tmp/game\/child`, and backslashes in `relPath` are also turned into `/`.

## What Changes

- Expose `StdFileSystem.isWindows` (`Globals.is_windows`) in `src/macro/eval/evalStdLib.ml` and update `sys.FileSystem.absolutePath` in `std/eval/_std/sys/FileSystem.hx` so that on POSIX (`not Globals.is_windows`), relative paths are joined against `Sys.getCwd()` using `/` only and normalized (`.`, `..`, and consecutive `/`) without converting literal `\` characters to `/` or collapsing them, and without invoking `uname` via `Sys.systemName()`.
- Keep `haxe.io.Path` cross-platform behavior unchanged and preserve existing `haxe.io.Path.isAbsolute` handling and Windows (`Globals.is_windows`) behavior in `std/eval/_std/sys/FileSystem.hx`.
- Add eval POSIX regression tests in `tests/sys/src/TestFileSystem.hx` covering `FileSystem.absolutePath` with backslashes in `Sys.getCwd()` and `relPath` (including restricted `PATH` without `uname`).

## Capabilities

### New Capabilities

### Modified Capabilities
- `eval-filesystem-posix-backslash`: Extend POSIX literal-backslash requirements to cover eval's `sys.FileSystem.absolutePath`.

## Impact

- `src/macro/eval/evalStdLib.ml`: `StdFileSystem.isWindows` builtin exposing `Globals.is_windows`.
- `std/eval/_std/sys/FileSystem.hx`: `FileSystem.absolutePath` on POSIX in eval.
- `tests/sys/src/TestFileSystem.hx`: Eval POSIX regression tests for `FileSystem.absolutePath`.
- `haxe.io.Path`, other `sys` targets, and Windows behavior in eval are unchanged.
