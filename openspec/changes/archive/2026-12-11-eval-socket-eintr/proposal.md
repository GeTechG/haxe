# Proposal

## Why

On Linux, eval runs `sys.io.Process` via libuv (`Luv.Process.spawn`), which installs a `SIGCHLD` signal handler. Because Linux never restarts `select(2)` or timed socket syscalls under `SA_RESTART`, concurrent child process exits interrupt blocking `sys.net.Socket` operations (`select`, `accept`, `connect`, `recv`, `send`) with `Unix.EINTR` and surface `"Interrupted system call(...)"` exceptions to Haxe code.

## What Changes

- Retry `Unix.EINTR` in eval's `StdSocket.select`, recomputing the remaining monotonic deadline for positive finite timeouts (with a final non-blocking poll at expiry) and preserving negative (infinite) and zero timeout semantics.
- Retry `Unix.EINTR` in eval's other blocking `StdSocket` operations (`accept`, `receive`, `receiveChar`, `send`, `sendChar`, and `connect`), preserving `SO_RCVTIMEO`/`SO_SNDTIMEO` deadlines without mutating socket options and using writability + `SO_ERROR` inspection to complete an interrupted `connect`.
- Add regression tests in the eval `sys` test suite exercising `Socket.select` and timed blocking socket operations under concurrent `sys.io.Process` spawns and exits.

## Capabilities

### New Capabilities

- `eval-socket-eintr`: Handling of `EINTR` signal interruptions in eval's blocking `sys.net.Socket` operations, including timeout accounting and asynchronous `connect` completion.

### Modified Capabilities

None.

## Impact

Affects eval's native socket implementation in `src/macro/eval/evalStdLib.ml`, POSIX socket polling/non-blocking helpers in `libs/extc/`, and regression coverage in `tests/sys/src/net/TestSocket.hx`.
