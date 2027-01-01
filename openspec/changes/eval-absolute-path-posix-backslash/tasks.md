## 1. Eval stdlib fix with regression tests

- [ ] 1.1 Add eval POSIX regression tests in `tests/sys/src/TestFileSystem.hx` for `sys.FileSystem.absolutePath` with `\` in `Sys.getCwd()` and `relPath` (including physical `--cwd` via `CwdCheck`), and verify the new assertions fail before the fix (`cd tests/sys && haxe compile-eval-hxb.hxml && EXISTS=1 haxe --hxb-lib bin/eval/sys.hxb --run Main`).
- [ ] 1.2 Update `sys.FileSystem.absolutePath` in `std/eval/_std/sys/FileSystem.hx` with POSIX slash-only join and normalization while preserving `haxe.io.Path.isAbsolute` and Windows behavior, and verify the regression tests pass.

## 2. Suite verification

- [ ] 2.1 Run `tests/sys` (eval) and `tests/unit` (macro) to verify all tests pass without regressions (`cd tests/sys && haxe compile-eval-hxb.hxml && EXISTS=1 haxe --hxb-lib bin/eval/sys.hxb --run Main` and `haxe --cwd tests/unit compile-macro.hxml`).

## Workflow follow-up

- Review the branch diff with `/ai-brainstorm:ai-review`, sync and archive the OpenSpec change as the last commit on the branch, and run commit-kind and OpenSpec checks before merging to `development`.
