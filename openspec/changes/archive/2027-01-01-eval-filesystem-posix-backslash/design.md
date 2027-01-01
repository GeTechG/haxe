## Context

In eval, `sys.FileSystem.createDirectory` (`src/macro/eval/evalStdLib.ml`) passes `Path.add_trailing_slash (decode_path path)` to `Path.mkdir_from_path_unix_err` (`src/core/path.ml`). Currently:
- `Path.mkdir_from_path_unix_err` splits on `Str.regexp "[\\/]+"` unconditionally.
- `Path.mkdir_recursive` strips trailing `'/'` and `'\\'` unconditionally.
- `Path.add_trailing_slash` and `Path.remove_trailing_slash` treat `'\\'` as a trailing slash unconditionally (and `mkdir_if_missing` calls `remove_trailing_slash` when checking `Sys.is_directory` after `EEXIST`).
- `StdFileSystem.remove_trailing_slash` in `evalStdLib.ml` also strips `'\\'` unconditionally when `patch_path` normalizes paths for `exists`, `isDirectory`, `readDirectory`, and `stat`.

## Goals / Non-Goals

**Goals:**
- On POSIX (`not Globals.is_windows`), treat `\` as an ordinary filename character in `Path.mkdir_from_path_unix_err`, `Path.mkdir_recursive`, `Path.add_trailing_slash`, `Path.remove_trailing_slash`, and `StdFileSystem.remove_trailing_slash`.
- Preserve existing Windows (`Globals.is_windows`) behavior where both `/` and `\` act as directory separators.
- Verify with eval regression tests in `tests/sys/src/TestFileSystem.hx` that fail without the fix and pass with it.

**Non-Goals:**
- Changing `haxe.io.Path` (which is documented as platform-agnostic and intentionally normalizes `\` to `/`).
- Changing other targets' `sys.FileSystem` implementations (which use `haxe.io.Path`).

## Decisions

1. **Gate `\` separator handling on `Globals.is_windows` in `src/core/path.ml`:**
   - Precompile `mkdir_path_sep_regex = Str.regexp (if Globals.is_windows then "[\\/]+" else "/+")` so `mkdir_from_path_unix_err` only splits on `/` on POSIX and avoids recompiling the regexp per call.
   - In `mkdir_recursive`, strip trailing `'\\'` only when `Globals.is_windows`.
   - In `add_trailing_slash` and `remove_trailing_slash`, match `'\\'` only when `Globals.is_windows`.
   - Rationale: `src/core/path.ml` already uses `Globals.is_windows` throughout (`path_sep`, `is_absolute_path`, `get_full_path`, `comparable_path`).

2. **Gate `\` stripping on `Globals.is_windows` in `StdFileSystem.remove_trailing_slash` (`src/macro/eval/evalStdLib.ml`):**
   - Match `'\\'` only when `Globals.is_windows`.
   - Rationale: Without this, `FileSystem.exists`, `isDirectory`, `readDirectory`, and `stat` on a POSIX directory ending in `\` would strip the `\` and query the wrong path.

3. **Regression test placement and cleanup:**
   - Place the test in `tests/sys/src/TestFileSystem.hx` guarded by `#if eval` and `Sys.systemName() != "Windows"`.
   - Clean up created backslash directories explicitly in a `finally` block using string concatenation (`dir + name`) rather than `TestFileSystem.removeDir`, because `removeDir` calls `haxe.io.Path.join` which normalizes `\` to `/`.

## Risks / Trade-offs

- [Risk] Compiler callers of `Path.add_trailing_slash` / `Path.remove_trailing_slash` on POSIX passing Windows-style paths. -> Mitigation: On POSIX, native filesystem paths use `/`; `Path.is_absolute_path`, `Path.get_full_path`, and `Path.comparable_path` already treat `\` as a separator only when `Globals.is_windows`. Running `tests/unit` (macro) and `tests/sys` (eval) verifies compiler and stdlib callers.
