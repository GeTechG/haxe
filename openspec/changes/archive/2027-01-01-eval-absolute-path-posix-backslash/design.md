# Design

## Context

See `proposal.md` for motivation. In `std/eval/_std/sys/FileSystem.hx`:
```haxe
static public function absolutePath(relPath:String):String {
	if (haxe.io.Path.isAbsolute(relPath))
		return relPath;
	return haxe.io.Path.join([Sys.getCwd(), relPath]);
}
```
`haxe.io.Path.join` calls `haxe.io.Path.addTrailingSlash` (which treats `\` as a trailing slash) and `haxe.io.Path.normalize` (`std/haxe/io/Path.hx`), which executes `path.split("\\").join("/")` and collapses consecutive `/`. Modifying `haxe.io.Path` itself would break its documented cross-platform behavior (`tests/unit/src/unit/teststd/haxe/io/TestPath.hx`) and existing `TestFileSystem.testAbsolutePath` expectations (`"c:\\nadako"` -> `"c:\\nadako"`).

## Goals / Non-Goals

**Goals:**
- On POSIX (`Sys.systemName() != "Windows"`), eval's `sys.FileSystem.absolutePath` preserves literal `\` characters in both `Sys.getCwd()` and relative `relPath` values while still joining with `/` and normalizing `.`, `..`, and repeated `/`.
- Preserve `haxe.io.Path.isAbsolute(relPath)` short-circuiting and existing `TestFileSystem.testAbsolutePath` behavior.
- Preserve existing Windows (`Sys.systemName() == "Windows"`) behavior by delegating to `haxe.io.Path.join([Sys.getCwd(), relPath])`.
- Add eval POSIX regression tests in `tests/sys/src/TestFileSystem.hx` that fail without the fix and pass with it.

**Non-Goals:**
- Changing `haxe.io.Path.join`, `haxe.io.Path.normalize`, or `haxe.io.Path.isAbsolute`.
- Changing `FileSystem.absolutePath` for non-eval `sys` targets.

## Decisions

1. **In-process platform check and POSIX-specific join/normalization helper (`src/macro/eval/evalStdLib.ml`, `std/eval/_std/sys/FileSystem.hx`):**
   - Expose `StdFileSystem.isWindows` (`vbool Globals.is_windows`) as a private `extern static function isWindows():Bool` on `sys.FileSystem`, avoiding `Sys.systemName()` which invokes external `uname` on Unix.
   - Keep `if (haxe.io.Path.isAbsolute(relPath)) return relPath;` at the start of `FileSystem.absolutePath`.
   - When `isWindows()` is true, keep `return haxe.io.Path.join([Sys.getCwd(), relPath]);`.
   - Otherwise (POSIX), call a private helper `joinPosix(Sys.getCwd(), relPath)`:
     - Concatenate `cwd` and `relPath`, inserting `"/"` only if both are non-empty and `cwd` does not already end with `"/"` (never treating `\` as a trailing slash).
     - Split on `"/"` only, tracking whether the path starts with `"/"` (`isRoot`).
     - Resolve `"."` (skip), `""` (skip to collapse repeated `"/"` and strip trailing `"/"`), and `".."` (pop non-`".."` segment, or stay at `"/"` when `isRoot` and stack is empty).
     - Rejoin with `"/"` and prepend `"/"` when `isRoot`.

2. **Regression test placement (`tests/sys/src/TestFileSystem.hx`):**
   - Extend `testCreateDirectoryBackslashPosix` (under `#if eval` and `Sys.systemName() != "Windows"`) and its `CwdCheck` subprocess (physical `--cwd` ending with `\`) to assert `FileSystem.absolutePath` results for:
     - relative paths when `Sys.getCwd()` contains embedded or trailing `\`,
     - relative paths containing literal `\` (embedded, trailing, repeated `\\`),
     - relative normalization with `.`, `..`, and `//` alongside literal `\`.

## Risks / Trade-offs

- [Risk] Callers passing a POSIX relative filename that happens to satisfy `haxe.io.Path.isAbsolute` (e.g., `c:\nadako` or `\\foo`) receive `relPath` unchanged -> Mitigation: Existing cross-target `TestFileSystem.testAbsolutePath` explicitly asserts `"c:\\nadako" == FileSystem.absolutePath("c:\\nadako")` on all platforms; keeping `Path.isAbsolute` preserves cross-target consistency and literal backslashes in `relPath`.
