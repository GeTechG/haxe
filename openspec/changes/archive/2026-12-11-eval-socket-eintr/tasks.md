# Tasks

## 1. Eval Socket EINTR Handling

- [x] 1.1 Add `EINTR` retry with monotonic deadline tracking to `StdSocket.select` in `src/macro/eval/evalStdLib.ml`, and verify the compiler builds with `make haxe` and an eval reproducer spawning concurrent `sys.io.Process` children no longer throws `Interrupted system call(select, )`.
- [x] 1.2 Add `EINTR` retry handling to `StdSocket.accept`, `StdSocket.receive`, `StdSocket.receiveChar`, `StdSocket.send`, `StdSocket.sendChar`, and asynchronous completion on `EINTR` to `StdSocket.connect` in `src/macro/eval/evalStdLib.ml` (honoring `SO_RCVTIMEO`/`SO_SNDTIMEO` deadlines without mutating socket options and keeping `close` unretried); verify with `make haxe`.
- [x] 1.3 Add regression tests in `tests/sys/src/net/TestSocket.hx` covering `Socket.select` (positive timeout, zero/negative timeout) and timed blocking socket operations (`accept`, `recv`, `send`, `connect`, and timeout expiry) under concurrent `sys.io.Process` spawns/exits; verify the new tests fail before the fix and pass after the fix under the eval `sys` suite (`compile-eval-hxb.hxml` + `--run Main`) and `tests/misc/eval` `Issue13219`.

## Workflow follow-up

- Run cross-model review (`/ai-brainstorm:ai-review`) over the whole branch diff and resolve all findings until clean.
- Sync and archive the `eval-socket-eintr` change as the final commit of the branch, rebase onto current `development`, run commit-kind checks, OpenSpec CI checks, compiler build, and test suites, then merge and push to `development`.
