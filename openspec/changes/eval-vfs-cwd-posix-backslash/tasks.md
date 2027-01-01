## 1. Compiler and eval stdlib fix with regression tests

- [ ] 1.1 Update `src/core/vfs.ml` (`Vfs.full_path` and `Vfs.parent_key`) so trailing `\` stripping and drive-root (`len = 3 && path.[1] = ':'`) checks are gated on `Globals.is_windows`, and verify `./haxe` builds with `make haxe`.
- [ ] 1.2 Update `src/macro/eval/evalStdLib.ml` (`StdSys.getCwd`) so trailing `\` matching is gated on `Globals.is_windows`, and add eval POSIX regression tests in `tests/sys/src/TestFileSystem.hx` covering `Sys.setCwd` / `Sys.getCwd` and relative `FileSystem` operations on a directory ending with `\`, verifying the test fails before the fix and passes after.

## 2. Suite verification

- [ ] 2.1 Run `tests/sys` (eval) and `tests/unit` (macro) to verify all tests pass without regressions.

## Workflow follow-up

- Review the branch diff with `/ai-brainstorm:ai-review`, sync and archive the OpenSpec change as the last commit on the branch, and run commit-kind and OpenSpec checks before merging to `development`.
