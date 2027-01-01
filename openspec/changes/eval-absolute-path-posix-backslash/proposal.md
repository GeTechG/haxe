## Why

On POSIX platforms, eval's `sys.FileSystem.absolutePath` (`std/eval/_std/sys/FileSystem.hx`) delegates relative paths to `haxe.io.Path.join([Sys.getCwd(), relPath])`, which passes the joined path through `haxe.io.Path.normalize`. Because `haxe.io.Path.normalize` unconditionally replaces all `\` characters with `/` and collapses consecutive slashes, calling `FileSystem.absolutePath("child")` when `Sys.getCwd()` ends with `\/` (for example `/tmp/game\/`) returns `/tmp/game/child` instead of `/tmp/game\/child`, and backslashes in `relPath` are also turned into `/`.

## What Changes

- Update `sys.FileSystem.absolutePath` in `std/eval/_std/sys/FileSystem.hx` so that on POSIX (`Sys.systemName() != "Windows"`), relative paths are joined against `Sys.getCwd()` using `/` only and normalized (`.`, `..`, and consecutive `/`) without converting literal `\` characters to `/` or collapsing them.
- Keep `haxe.io.Path` cross-platform behavior unchanged and preserve existing `haxe.io.Path.isAbsolute` handling and Windows (`Sys.systemName() == "Windows"`) behavior in `std/eval/_std/sys/FileSystem.hx`.
- Add eval POSIX regression tests in `tests/sys/src/TestFileSystem.hx` covering `FileSystem.absolutePath` with backslashes in `Sys.getCwd()` and `relPath`.

## Capabilities

### New Capabilities

### Modified Capabilities
- `eval-filesystem-posix-backslash`: Extend POSIX literal-backslash requirements to cover eval's `sys.FileSystem.absolutePath`.

## Impact

- `std/eval/_std/sys/FileSystem.hx`: `FileSystem.absolutePath` on POSIX in eval.
- `tests/sys/src/TestFileSystem.hx`: Eval POSIX regression tests for `FileSystem.absolutePath`.
- `haxe.io.Path`, other `sys` targets, and Windows behavior in eval are unchanged.
