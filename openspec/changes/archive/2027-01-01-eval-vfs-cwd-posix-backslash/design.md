# Design

## Context

See `proposal.md` for motivation. Currently:
- `Vfs.full_path` (`src/core/vfs.ml:54-57`) calls `Path.get_full_path path` and then checks `if len > 1 && (path.[len - 1] = '/' || path.[len - 1] = '\\') && not (len = 3 && path.[1] = ':') then String.sub path 0 (len - 1) else path`. Because `Vfs.setcwd`, `Vfs.stat`, `Vfs.readdir`, and `Vfs.invalidate` all pass paths through `Vfs.full_path`, any POSIX directory ending with `\` is silently truncated.
- `StdSys.getCwd` (`src/macro/eval/evalStdLib.ml:3038-3048`) matches `dir.[l - 1]` against `'/' | '\\'` unconditionally, so on POSIX it omits the trailing `'/'` when `Vfs.getcwd ()` ends with `'\\'`.

## Goals / Non-Goals

**Goals:**
- On POSIX (`not Globals.is_windows`), treat `\` as an ordinary filename character in `Vfs.full_path` and `StdSys.getCwd`, and gate Windows drive-root checks (`len = 3 && path.[1] = ':'`) on `Globals.is_windows`.
- Preserve existing Windows (`Globals.is_windows`) behavior.
- Add eval POSIX regression tests in `tests/sys/src/TestFileSystem.hx` that fail without the fix and pass with it.

**Non-Goals:**
- Changing `Vfs.key_of_full` or `Vfs.parent_key` Windows behavior.
- Changing `eval.luv.Path.cwd()` contract (it returns the raw `Vfs.getcwd ()` path without a trailing `/`, unlike `Sys.getCwd()`).

## Decisions

1. **Gate trailing `\` stripping and drive-root check on `Globals.is_windows` in `Vfs.full_path` (`src/core/vfs.ml`):**
   - Check `(path.[len - 1] = '/' || (Globals.is_windows && path.[len - 1] = '\\'))` and `not (Globals.is_windows && len = 3 && path.[1] = ':')`.
   - Also check `Vfs.parent_key` (`src/core/vfs.ml:67`) `Some 2 when Globals.is_windows && key.[1] = ':'` so POSIX paths like `/:/foo` are not misclassified as Windows drive roots.

2. **Gate trailing `\` matching on `Globals.is_windows` in `StdSys.getCwd` (`src/macro/eval/evalStdLib.ml`):**
   - Match `| '/' -> create_unknown dir` and `| '\\' when Globals.is_windows -> create_unknown dir` and `| _ -> create_unknown (dir ^ "/")`.

3. **Regression test placement:**
   - Extend `testCreateDirectoryBackslashPosix` in `tests/sys/src/TestFileSystem.hx` (inside the existing `#if eval` / `Sys.systemName() != "Windows"` test) to call `Sys.setCwd(trailingPath)`, assert `Sys.getCwd()` ends with `"\\/"`, create and inspect a child directory inside `trailingPath` via relative `FileSystem` calls, and verify cleanup.

## Risks / Trade-offs

- [Risk] Callers of `Vfs.full_path` on POSIX assuming Windows `\` normalization -> Mitigation: On POSIX, native paths use `/` and `Path.get_full_path` already treats `\` literally; `tests/sys` (eval) and `tests/unit` (macro) verify compiler and eval behavior.
