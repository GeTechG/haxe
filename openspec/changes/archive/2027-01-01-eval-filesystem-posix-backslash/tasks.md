## 1. Compiler and eval stdlib fix

- [x] 1.1 Update `src/core/path.ml` (`add_trailing_slash`, `remove_trailing_slash`, `mkdir_recursive`, `mkdir_from_path_unix_err`) so `\` is treated as a directory separator only when `Globals.is_windows`.
- [x] 1.2 Update `src/macro/eval/evalStdLib.ml` (`StdFileSystem.remove_trailing_slash`) so trailing `\` is stripped only when `Globals.is_windows`.

## 2. Regression tests and verification

- [x] 2.1 Add eval POSIX regression tests in `tests/sys/src/TestFileSystem.hx` covering embedded backslash, trailing backslash (including idempotent `createDirectory` and `exists`/`isDirectory`/`stat`), nested paths under a backslash directory, and relative paths with a backslash in `Sys.getCwd()`.
- [x] 2.2 Build `./haxe` and verify the new tests fail without the fix and pass with the fix, and run `tests/sys` (eval) and `tests/unit` (macro).
- [x] 2.3 Review the branch diff with `/ai-brainstorm:ai-review`, archive the OpenSpec change, and pass all commit-kind and OpenSpec checks.
