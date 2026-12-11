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
- Adding new native C stubs or dependencies; everything uses OCaml's `Unix` module and `Extc.time ()`.

## Decisions

1. **`select_eintr` with monotonic deadline and expiry poll**
   - For `timeout > 0. && Float.is_finite timeout`, compute `deadline = Extc.time () +. timeout` once before calling `Unix.select`. On `EINTR`, recompute `remaining = deadline -. Extc.time ()`. If `remaining > 0.`, retry with `remaining`; otherwise perform a non-blocking poll (`0.`) so descriptors that became ready concurrently with the signal are still reported.
   - For negative, zero, or non-finite timeouts, retry `Unix.select` with the original `timeout` value.
   - *Alternative considered:* Returning `([], [], [])` immediately when `remaining <= 0.`. Rejected because readiness that arrived just before the interrupting signal would be dropped.

2. **Timed `accept`/`recv`/`send` retry via `select_eintr` on `EINTR` without mutating `SO_RCVTIMEO`/`SO_SNDTIMEO`**
   - Record `t0 = Extc.time ()` before the initial blocking syscall. On `EINTR`, read the socket's configured timeout (`Unix.getsockopt_float sock SO_RCVTIMEO` or `SO_SNDTIMEO`, falling back to `0.` if unsupported).
   - If the timeout is `<= 0.`, retry the syscall directly (zero overhead and no `FD_SETSIZE` dependency when no timeout is set).
   - If the timeout is `> 0.`, compute `deadline = t0 +. timeout`, wait for readability (`accept`/`recv`) or writability (`send`) via `select_eintr` for `remaining = deadline -. Extc.time ()`, and raise `Unix.Unix_error (Unix.EAGAIN, cmd, "")` if the deadline elapses without readiness.
   - *Alternative considered:* Calling `Unix.setsockopt_float` to shrink `SO_RCVTIMEO`/`SO_SNDTIMEO` before each retry and restoring it afterward. Rejected because mutating socket options is non-atomic across threads and fragile on errors or concurrent close.
   - *Alternative considered:* Naively looping on `EINTR` without deadline tracking. Rejected because repeated signals shorter than `SO_RCVTIMEO`/`SO_SNDTIMEO` would reset the kernel timer forever and prevent timeouts from firing.

3. **Asynchronous completion for interrupted `connect`**
   - On Linux/POSIX, an interrupted `connect(2)` continues asynchronously in the kernel; calling `Unix.connect` a second time fails with `EALREADY` or `EISCONN`.
   - On `EINTR` from `Unix.connect`, wait for the socket to become writable using `select_eintr` (using remaining `SO_SNDTIMEO` if `> 0.`, raising `Unix.Unix_error (Unix.EINPROGRESS, "connect", "")` on expiry, or `-1.` if no send timeout is set), then check `Unix.getsockopt_error sock` and raise `Unix.Unix_error (err, "connect", "")` if `Some err`.

4. **Leave `StdSocket.close` unretried**
   - On Linux, `close(2)` always releases the file descriptor before returning `EINTR`; retrying could close a descriptor reused by another thread.

## Risks / Trade-offs

- [Using `Unix.select` for timed `accept`/`recv`/`send`/`connect` fallback on `EINTR` is bounded by `FD_SETSIZE` (1024 on Linux)] → Only triggered when `EINTR` actually occurs on a socket that has `SO_RCVTIMEO`/`SO_SNDTIMEO` set (or during interrupted `connect`), matching OCaml `Unix`'s existing `select`-only multiplexing model. If `Unix.select` raises an error for any reason, `catch_unix_error` surfaces it cleanly as a Haxe exception.
- [Existing `StdSocket.setTimeout` scales its argument by `1000.` in OCaml `Unix.setsockopt_float`] → Tests that exercise timed socket expiry must account for the existing `setTimeout` unit (passing fractional values such as `0.0002` for ~200 ms) so they run quickly without altering `setTimeout` behavior out of scope.
