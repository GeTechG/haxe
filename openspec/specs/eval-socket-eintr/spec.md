# eval-socket-eintr Specification

## Purpose
Define how blocking `sys.net.Socket` operations on eval behave when interrupted by operating system signals such as `SIGCHLD` from concurrent `sys.io.Process` activity.

## Requirements

### Requirement: Socket.select retries across signal interruptions
When `sys.net.Socket.select` on eval is interrupted by a signal (`EINTR`), it SHALL retry automatically instead of throwing an interrupted system call error. For positive finite timeouts, it SHALL wait only for the remaining monotonic deadline and check readiness once more if the deadline has elapsed; for negative or zero timeouts, it SHALL retry with the original timeout semantics.

#### Scenario: Positive timeout while child processes exit
- **WHEN** an eval program blocks in `sys.net.Socket.select` with a positive timeout while another thread repeatedly spawns and reaps short `sys.io.Process` children
- **THEN** `Socket.select` returns ready sockets or empty lists upon timeout without throwing an interrupted system call error

#### Scenario: Infinite wait interrupted by a signal
- **WHEN** an eval program waits indefinitely via `sys.net.Socket.select` with a negative timeout (such as `Socket.waitForRead`) and a signal arrives before any socket is ready
- **THEN** the call continues waiting until a socket becomes ready

#### Scenario: Zero-timeout poll interrupted by a signal
- **WHEN** an eval program polls sockets via `sys.net.Socket.select` with a zero or `null` timeout and the call is interrupted by a signal
- **THEN** the call retries the non-blocking poll and returns the ready sockets

#### Scenario: Non-interruption errors still throw
- **WHEN** `sys.net.Socket.select` fails with an operating system error other than `EINTR`
- **THEN** the call still throws a catchable Haxe exception describing that error

### Requirement: Blocking socket accept, receive, and send retry across signal interruptions
When `accept`, `receive`, `receiveChar`, `send`, or `sendChar` on an eval `sys.net.Socket` is interrupted by a signal (`EINTR`), it SHALL resume waiting without throwing an interrupted system call error. Timed `receive`/`send` retries SHALL honor the original `setTimeout` deadline; timed `accept` retries SHALL bound the readiness wait to the remaining deadline without mutating shared socket flags.

#### Scenario: Timed accept, receive, or send interrupted by a child process exit
- **WHEN** an eval program calls `accept`, `input.readBytes`, `input.readByte`, `output.writeBytes`, or `output.writeByte` on a socket with `setTimeout` configured while another thread spawns and reaps child processes
- **THEN** the operation completes once the peer connects, sends data, or drains buffers without throwing an interrupted system call error

#### Scenario: Timed accept or receive still expires when no peer activity occurs
- **WHEN** an eval program sets a finite timeout via `setTimeout` and calls `accept` or reads from an idle socket while signals arrive repeatedly
- **THEN** the call does not reset its timeout indefinitely and fails once the configured timeout elapses

#### Scenario: Contested timed accept after readiness
- **WHEN** a timed `accept` resumes after readiness is reported, but another acceptor consumes or the peer aborts the pending connection before `accept` dequeues it
- **THEN** the retried `accept` may wait up to its configured `setTimeout` rather than mutating shared listening-socket flags

### Requirement: Interrupted socket connect completes asynchronously
When `sys.net.Socket.connect` on eval is interrupted by a signal (`EINTR`), it SHALL wait for the in-progress connection attempt to finish within any configured send timeout and surface either success or the socket's actual connection error, rather than throwing an interrupted system call error.

#### Scenario: Timed connect interrupted while waiting for a listener
- **WHEN** an eval program connects a socket with `setTimeout` configured to a listener whose backlog causes `connect` to block while child processes exit concurrently
- **THEN** `connect` succeeds once the listener accepts the connection without throwing an interrupted system call error

#### Scenario: Interrupted connect reports the underlying connection failure
- **WHEN** an in-progress `connect` that was interrupted by a signal subsequently fails (for example, connection refused or timed out)
- **THEN** `connect` throws a catchable Haxe exception for that connection error
