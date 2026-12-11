# Design

## Context

See `proposal.md` for motivation. In `src/macro/eval/evalStdLib.ml`, `StdSocket` wraps OCaml's `Unix.select`, `Unix.accept`, `Unix.connect`, `Unix.recv`, and `Unix.send` directly in `catch_unix_error`. On Linux, `select(2)` is never restarted by `SA_RESTART`, and `accept(2)`/`connect(2)`/`recv(2)`/`send(2)` are never restarted by `SA_RESTART` once `SO_RCVTIMEO` or `SO_SNDTIMEO` is set. `evalStdLib.ml` already uses `Extc.time ()` (monotonic clock) for deadline accounting in `CountingSemaphore.try_acquire_timeout`.

## Goals / Non-Goals

**Goals:**
- Make `StdSocket.select` resilient to `Unix.EINTR` across positive finite, zero, and negative timeouts using monotonic deadline tracking.
- Make `StdSocket.accept`, `StdSocket.receive`, `StdSocket.receiveChar`, `StdSocket.send`, `StdSocket.sendChar`, and `StdSocket.connect` resilient to `Unix.EINTR` without resetting `SO_RCVTIMEO`/`SO_SNDTIMEO` budgets or mutating socket options.
- Preserve existing `catch_unix_error` error reporting for all non-`EINTR` errors and keep `StdSocket.close` unretried per POSIX/Linux semantics.

**Non-Goals:**
- Changing the existing `StdSocket.setTimeout` millisecond-to-second scaling behavior or non-socket `Unix.*` APIs (such as `Sys.sleep` or `evalSsl.ml`).
- Adding new external opam or system library dependencies (only small POSIX `<poll.h>` / `MSG_DONTWAIT` helpers in `libs/extc/`).

## Decisions

1. **`select_eintr` with monotonic deadline and expiry poll**
   - For `timeout > 0. && Float.is_finite timeout`, compute `deadline = Extc.time () +. timeout` once before calling `Unix.select`. On `EINTR`, recompute `remaining = deadline -. Extc.time ()`. If `remaining > 0.`, retry with `remaining`; otherwise perform a non-blocking poll (`0.`) so descriptors that became ready concurrently with the signal are still reported.
   - For negative, zero, or non-finite timeouts, retry `Unix.select` with the original `timeout` value.
   - *Alternative considered:* Returning `([], [], [])` immediately when `remaining <= 0.`. Rejected because readiness that arrived just before the interrupting signal would be dropped.

2. **Single-socket readiness via `Extc.poll_socket` (`poll(2)` on Unix) and non-blocking `recv`/`send` retries**
   - Record `t0 = Extc.time ()` before the initial blocking syscall. On `EINTR`, read the socket's configured timeout (`Unix.getsockopt_float sock SO_RCVTIMEO` or `SO_SNDTIMEO`, falling back to `0.` if unsupported).
   - If the timeout is `<= 0.`, retry the syscall directly (zero extra syscalls on the common untimed path).
   - If the timeout is `> 0.`, compute `deadline = t0 +. timeout`, wait for readability (`accept`/`recv`) or writability (`send`) via `poll_socket_eintr` (`Extc.poll_socket` backed by POSIX `poll(2)` on Unix, which has no `FD_SETSIZE` 1024 descriptor limit; `select_eintr` on Windows where Winsock2 `select` has no descriptor-number limit), and raise `Unix.Unix_error (Unix.EAGAIN, cmd, "")` if the deadline elapses without readiness.
   - For `recv`/`receiveChar` and `send`/`sendChar` on Unix, perform the post-readiness retry with `Extc.recv_nonblock` / `Extc.send_nonblock` (`MSG_DONTWAIT`) so a partial write or contended read never blocks for another full `SO_RCVTIMEO`/`SO_SNDTIMEO` and never mutates shared socket flags; if `EAGAIN`/`EWOULDBLOCK` is returned, loop back to `poll_socket_eintr` with the same `deadline`.
   - For `accept`, POSIX `accept(2)` has no per-call non-blocking flag (`accept4`'s `SOCK_NONBLOCK` applies only to the accepted peer socket), so after `poll_socket_eintr` reports `POLLIN` we retry `Unix.accept` directly without mutating shared listening-socket flags.
   - *Alternative considered:* Using `Unix.select` for single-socket readiness. Rejected because Linux `select(2)` rejects valid descriptors `>= 1024` with `EINVAL`.
   - *Alternative considered:* Mutating `SO_RCVTIMEO`/`SO_SNDTIMEO` or `O_NONBLOCK` across retries. Rejected because mutating per-socket options is non-atomic across threads and fragile on errors or concurrent close.

3. **Asynchronous completion for interrupted `connect`**
   - On Linux/POSIX, an interrupted `connect(2)` continues asynchronously in the kernel; calling `Unix.connect` a second time fails with `EALREADY` or `EISCONN`.
   - On `EINTR` from `Unix.connect`, wait for completion via `poll_socket_eintr` (using remaining `SO_SNDTIMEO` if `> 0.`, raising `Unix.Unix_error (Unix.EINPROGRESS, "connect", "")` on expiry, or `-1.` if no send timeout is set), then check `Unix.getsockopt_error sock` and raise `Unix.Unix_error (err, "connect", "")` if `Some err`.

4. **Leave `StdSocket.close` unretried**
   - On Linux, `close(2)` always releases the file descriptor before returning `EINTR`; retrying could close a descriptor reused by another thread.

## Risks / Trade-offs

- [POSIX `accept(2)` lacks a per-call non-blocking flag] → After `poll(2)` reports `POLLIN`, `Unix.accept` dequeues the pending connection immediately in single-acceptor code; only a concurrent acceptor racing on the same listening socket could cause `accept` to block again without mutating shared `O_NONBLOCK` flags.
- [Existing `StdSocket.setTimeout` scales its argument by `1000.` in OCaml `Unix.setsockopt_float`] → Tests that exercise timed socket expiry must account for the existing `setTimeout` unit (passing fractional values such as `0.00015` for ~150 ms) so they run quickly without altering `setTimeout` behavior out of scope.
