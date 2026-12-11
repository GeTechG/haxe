package net;

import sys.net.*;
import utest.Assert;

class TestSocket extends utest.Test {
	var registeredSockets:Array<Socket> = [];

	public function register<T:Socket>(socket:T):T {
		registeredSockets.push(socket);
		return socket;
	}

	public function teardown() {
		for(socket in registeredSockets) {
			if(socket == null) continue;
			socket.close();
		}
		registeredSockets = [];
	}

	#if !js // bind is not implemented on nodejs
	public function testBind() {
		var socket = register(new Socket());
		socket.bind(new Host('localhost'), 34567);
		Assert.pass();
	}

	public function testIssue12880_rebindAfterTimeWait() {
		var localhost = new Host("127.0.0.1");
		var server = new Socket();
		server.bind(localhost, 0);
		server.listen(1);
		var port = server.host().port;

		var client = new Socket();
		client.connect(localhost, port);
		var accepted = server.accept();
		// The server's end closes first, so the connection waits in TIME_WAIT on the
		// port, as it does after a server answers a request and is then stopped.
		accepted.close();
		client.close();
		server.close();

		var again = register(new Socket());
		again.bind(localhost, port);
		Assert.pass();
	}
	#end

	#if eval
	public function testShutdownNotConnected() {
		var socket = register(new Socket());
		try {
			socket.shutdown(true, true);
		} catch (e:haxe.Exception) {}
		Assert.pass();
	}

	static function closeQuietly(s:Socket) {
		if (s == null)
			return;
		try {
			s.close();
		} catch (_:haxe.Exception) {}
	}

	static function withProcessChurn(body:(Void->Int)->Void) {
		final started = new sys.thread.Lock();
		final stop = new sys.thread.Lock();
		final countLock = new sys.thread.Mutex();
		var spawnCount = 0;
		var churnErr:String = null;
		function getSpawns():Int {
			countLock.acquire();
			final n = spawnCount;
			countLock.release();
			return n;
		}
		final spawner = new eval.vm.NativeThread(() -> {
			var first = true;
			var prev:sys.io.Process = null;
			try {
				while (!stop.wait(0.0)) {
					final curr = new sys.io.Process("sleep", ["10"]);
					try {
						curr.kill();
					} catch (_:haxe.Exception) {}
					if (prev != null) {
						try {
							prev.exitCode();
						} catch (_:haxe.Exception) {}
						prev.close();
					}
					prev = curr;
					countLock.acquire();
					spawnCount++;
					countLock.release();
					if (first) {
						first = false;
						started.release();
					}
				}
			} catch (e:haxe.Exception) {
				churnErr = e.message;
				if (first) {
					first = false;
					started.release();
				}
			}
			if (prev != null) {
				try {
					prev.exitCode();
				} catch (_:haxe.Exception) {}
				prev.close();
			}
		});
		started.wait();
		if (churnErr != null) {
			stop.release();
			eval.vm.NativeThread.join(spawner);
			Assert.fail('process churn worker failed to start: $churnErr');
			return;
		}
		try {
			body(getSpawns);
		} catch (e:haxe.Exception) {
			stop.release();
			eval.vm.NativeThread.join(spawner);
			throw e;
		}
		stop.release();
		eval.vm.NativeThread.join(spawner);
		Assert.isNull(churnErr, churnErr);
		Assert.isTrue(getSpawns() > 0);
	}

	public function testSelectSurvivesProcessSignals() {
		if (Sys.systemName() == "Windows") {
			Assert.pass();
			return;
		}
		final localhost = new Host("127.0.0.1");
		final sockets:Array<Socket> = [];
		function track(s:Socket):Socket {
			sockets.push(s);
			return s;
		}
		function closeTracked(s:Socket) {
			if (s == null)
				return;
			sockets.remove(s);
			closeQuietly(s);
		}
		final server = track(new Socket());
		server.bind(localhost, 0);
		server.listen(4);
		final port = server.host().port;

		// Pre-allocate a connected wakeup pair before process churn so signaling
		// the negative-timeout select never needs to open or connect a new socket.
		final wakeListener = new Socket();
		var wakeWrite:Socket = null;
		var wakeRead:Socket = null;
		try {
			wakeListener.bind(localhost, 0);
			wakeListener.listen(1);
			wakeWrite = track(new Socket());
			wakeWrite.connect(localhost, wakeListener.host().port);
			wakeRead = track(wakeListener.accept());
		} catch (e:haxe.Exception) {
			closeQuietly(wakeListener);
			for (s in sockets)
				closeQuietly(s);
			throw e;
		}
		closeQuietly(wakeListener);

		try {
			withProcessChurn(_ -> {
				// Positive timeout on an idle socket must wait out the timeout without EINTR.
				for (_ in 0...3) {
					final t0 = haxe.Timer.stamp();
					final res = Socket.select([server], [], [], 0.12);
					final elapsed = haxe.Timer.stamp() - t0;
					Assert.equals(0, res.read.length);
					Assert.equals(0, res.write.length);
					Assert.equals(0, res.others.length);
					Assert.isTrue(elapsed >= 0.08, 'select returned too early: $elapsed');
				}

				// Positive timeout returns ready socket when a peer connects mid-wait.
				final client1 = track(new Socket());
				client1.setTimeout(0.002);
				var conn1Err:String = null;
				final connector1 = new eval.vm.NativeThread(() -> {
					try {
						Sys.sleep(0.05);
						client1.connect(localhost, port);
					} catch (e:haxe.Exception) {
						conn1Err = e.message;
					}
				});
				final ready1 = try {
					Socket.select([server], [], [], 0.5);
				} catch (e:haxe.Exception) {
					closeTracked(server);
					eval.vm.NativeThread.join(connector1);
					throw e;
				};
				eval.vm.NativeThread.join(connector1);
				Assert.isNull(conn1Err, conn1Err);
				Assert.equals(1, ready1.read.length);
				if (ready1.read.length == 1) {
					Assert.equals(server, ready1.read[0]);

					// Zero and null timeouts report the already-pending connection.
					final zeroRes = Socket.select([server], null, null, 0);
					Assert.equals(1, zeroRes.read.length);
					final nullRes = Socket.select([server], null, null, null);
					Assert.equals(1, nullRes.read.length);

					track(server.accept());
				}

				// Negative (infinite) timeout resumes across signals until a peer connects.
				final wakeLock = new sys.thread.Mutex();
				var wakeSent = false;
				function wake() {
					wakeLock.acquire();
					final shouldSend = !wakeSent;
					wakeSent = true;
					wakeLock.release();
					if (shouldSend) {
						try {
							wakeWrite.output.writeByte(1);
						} catch (_:haxe.Exception) {}
					}
				}
				final client2 = track(new Socket());
				client2.setTimeout(0.002);
				final done2 = new sys.thread.Lock();
				var conn2Err:String = null;
				var timedOut2 = false;
				final connector2 = new eval.vm.NativeThread(() -> {
					try {
						Sys.sleep(0.06);
						client2.connect(localhost, port);
					} catch (e:haxe.Exception) {
						conn2Err = e.message;
						wake();
					}
				});
				final watchdog2 = new eval.vm.NativeThread(() -> {
					if (!done2.wait(5.0)) {
						timedOut2 = true;
						wake();
					}
				});
				final ready2 = try {
					Socket.select([server, wakeRead], null, null, -1);
				} catch (e:haxe.Exception) {
					done2.release();
					wake();
					closeTracked(server);
					eval.vm.NativeThread.join(connector2);
					eval.vm.NativeThread.join(watchdog2);
					throw e;
				};
				done2.release();
				eval.vm.NativeThread.join(connector2);
				eval.vm.NativeThread.join(watchdog2);
				Assert.isFalse(timedOut2, "negative-timeout select hit watchdog");
				Assert.isNull(conn2Err, conn2Err);
				Assert.equals(1, ready2.read.length);
				if (ready2.read.length == 1 && ready2.read[0] == server) {
					Assert.equals(server, ready2.read[0]);
					track(server.accept());
				} else {
					Assert.fail('expected listening socket to be ready, got ${ready2.read.length} socket(s)');
				}
			});

			// Non-EINTR errors still surface as catchable Haxe exceptions (tested after churn
			// stops so no concurrent subprocess pipe can reuse the closed descriptor).
			final closed = new Socket();
			closed.close();
			var closedErr:String = null;
			try {
				Socket.select([closed], [], [], 0.05);
			} catch (e:haxe.Exception) {
				closedErr = e.message;
			}
			Assert.notNull(closedErr);
			Assert.equals(-1, closedErr.indexOf("Interrupted system call"), closedErr);
		} catch (e:haxe.Exception) {
			for (s in sockets)
				closeQuietly(s);
			throw e;
		}
		for (s in sockets)
			closeQuietly(s);
	}

	public function testTimedBlockingSocketOpsSurviveProcessSignals() {
		if (Sys.systemName() == "Windows") {
			Assert.pass();
			return;
		}
		final localhost = new Host("127.0.0.1");
		final sockets:Array<Socket> = [];
		function track(s:Socket):Socket {
			sockets.push(s);
			return s;
		}
		function closeTracked(s:Socket) {
			if (s == null)
				return;
			sockets.remove(s);
			closeQuietly(s);
		}
		final server = track(new Socket());
		server.bind(localhost, 0);
		server.listen(1);
		final port = server.host().port;

		try {
			withProcessChurn(getSpawns -> {
				// Timed accept expires instead of throwing EINTR or resetting indefinitely.
				server.setTimeout(0.00015);
				final acceptStart = haxe.Timer.stamp();
				var acceptErr:String = null;
				try {
					track(server.accept());
				} catch (e:haxe.Exception) {
					acceptErr = e.message;
				}
				final acceptElapsed = haxe.Timer.stamp() - acceptStart;
				Assert.notNull(acceptErr);
				Assert.equals(-1, acceptErr.indexOf("Interrupted system call"), acceptErr);
				Assert.isTrue(acceptElapsed >= 0.08 && acceptElapsed < 2.0, 'unexpected accept timeout duration: $acceptElapsed');

				// Timed accept, receiveChar/receive, and sendChar/send succeed across signals.
				server.setTimeout(0.002);
				final client = track(new Socket());
				client.setTimeout(0.002);
				var clientError:String = null;
				var echoed:String = null;
				final peer = new eval.vm.NativeThread(() -> {
					try {
						Sys.sleep(0.08);
						client.connect(localhost, port);
						Sys.sleep(0.08);
						client.output.writeByte("h".code);
						client.output.writeString("ello");
						final buf = haxe.io.Bytes.alloc(5);
						var got = 0;
						while (got < 5)
							got += client.input.readBytes(buf, got, 5 - got);
						echoed = buf.toString();
					} catch (e:haxe.Exception) {
						clientError = e.message;
					}
				});
				final accepted = try {
					track(server.accept());
				} catch (e:haxe.Exception) {
					closeTracked(server);
					eval.vm.NativeThread.join(peer);
					throw e;
				};
				try {
					accepted.setTimeout(0.002);
					final firstByte = accepted.input.readByte();
					Assert.equals("h".code, firstByte);
					final rest = haxe.io.Bytes.alloc(4);
					var got = 0;
					while (got < 4)
						got += accepted.input.readBytes(rest, got, 4 - got);
					Assert.equals("ello", rest.toString());
					accepted.output.writeByte(firstByte);
					accepted.output.writeFullBytes(rest, 0, 4);
				} catch (e:haxe.Exception) {
					closeTracked(accepted);
					eval.vm.NativeThread.join(peer);
					throw e;
				}
				eval.vm.NativeThread.join(peer);
				Assert.isNull(clientError, clientError);
				Assert.equals("hello", echoed);

				// Timed recv on an idle connected socket expires without EINTR.
				accepted.setTimeout(0.00015);
				final recvStart = haxe.Timer.stamp();
				var recvErr:String = null;
				try {
					accepted.input.readBytes(haxe.io.Bytes.alloc(1), 0, 1);
				} catch (e:haxe.Exception) {
					recvErr = e.message;
				}
				final recvElapsed = haxe.Timer.stamp() - recvStart;
				Assert.notNull(recvErr);
				Assert.equals(-1, recvErr.indexOf("Interrupted system call"), recvErr);
				Assert.isTrue(recvElapsed >= 0.08 && recvElapsed < 2.0, 'unexpected recv timeout duration: $recvElapsed');

				// Timed connect completes across signals while waiting for a full backlog to drain.
				final backlogServer = track(new Socket());
				backlogServer.bind(localhost, 0);
				backlogServer.listen(1);
				backlogServer.setTimeout(0.002);
				final backlogPort = backlogServer.host().port;
				for (_ in 0...2) {
					final s = track(new Socket());
					s.connect(localhost, backlogPort);
				}
				var acceptLoopErr:String = null;
				final accepter = new eval.vm.NativeThread(() -> {
					try {
						Sys.sleep(0.15);
						for (_ in 0...3) {
							final a = backlogServer.accept();
							a.close();
						}
					} catch (e:haxe.Exception) {
						acceptLoopErr = e.message;
					}
				});
				final blockedClient = track(new Socket());
				blockedClient.setTimeout(0.002);
				try {
					blockedClient.connect(localhost, backlogPort);
				} catch (e:haxe.Exception) {
					closeTracked(backlogServer);
					eval.vm.NativeThread.join(accepter);
					throw e;
				}
				eval.vm.NativeThread.join(accepter);
				Assert.isNull(acceptLoopErr, acceptLoopErr);

				// Timed connect expires cleanly (without EINTR) when the backlog never drains.
				final stalledServer = track(new Socket());
				stalledServer.bind(localhost, 0);
				stalledServer.listen(1);
				final stalledPort = stalledServer.host().port;
				for (_ in 0...2) {
					final s = track(new Socket());
					s.connect(localhost, stalledPort);
				}
				final stalledClient = track(new Socket());
				stalledClient.setTimeout(0.00015);
				final connectStart = haxe.Timer.stamp();
				var connectErr:String = null;
				try {
					stalledClient.connect(localhost, stalledPort);
				} catch (e:haxe.Exception) {
					connectErr = e.message;
				}
				final connectElapsed = haxe.Timer.stamp() - connectStart;
				Assert.notNull(connectErr);
				Assert.equals(-1, connectErr.indexOf("Interrupted system call"), connectErr);
				Assert.isTrue(connectElapsed >= 0.08 && connectElapsed < 2.0, 'unexpected connect timeout duration: $connectElapsed');

				// Interrupted connect reports asynchronous SO_ERROR when the listener closes.
				for (_ in 0...2) {
					final refusedServer = new Socket();
					final refusedPending:Array<Socket> = [];
					var refusedPort = 0;
					try {
						refusedServer.bind(localhost, 0);
						refusedServer.listen(1);
						refusedPort = refusedServer.host().port;
						for (_ in 0...2) {
							final s = new Socket();
							s.connect(localhost, refusedPort);
							refusedPending.push(s);
						}
					} catch (e:haxe.Exception) {
						closeQuietly(refusedServer);
						for (s in refusedPending)
							closeQuietly(s);
						throw e;
					}
					final armClose = new sys.thread.Lock();
					final closer = new eval.vm.NativeThread(() -> {
						armClose.wait();
						Sys.sleep(0.12);
						closeQuietly(refusedServer);
						for (s in refusedPending)
							closeQuietly(s);
					});
					final refusedClient = track(new Socket());
					refusedClient.setTimeout(0.002);
					final spawnsBefore = getSpawns();
					final refusedStart = haxe.Timer.stamp();
					var refusedErr:String = null;
					armClose.release();
					try {
						refusedClient.connect(localhost, refusedPort);
					} catch (e:haxe.Exception) {
						refusedErr = e.message;
					}
					final refusedElapsed = haxe.Timer.stamp() - refusedStart;
					final spawnsDuring = getSpawns() - spawnsBefore;
					eval.vm.NativeThread.join(closer);
					Assert.isTrue(spawnsDuring > 0, "expected child process churn while connect was pending");
					Assert.notNull(refusedErr, "expected SO_ERROR after listener closed");
					if (refusedErr != null) {
						Assert.equals(-1, refusedErr.indexOf("Interrupted system call"), refusedErr);
						Assert.isTrue(
							refusedErr.indexOf("Connection refused") >= 0 || refusedErr.indexOf("Connection reset") >= 0,
							'expected connection failure from SO_ERROR, got: $refusedErr'
						);
					}
					Assert.isTrue(
						refusedElapsed >= 0.08 && refusedElapsed < 1.5,
						'unexpected interrupted-connect refusal timing: $refusedElapsed'
					);
				}

				// Timed send survives signals when the send buffer fills before the peer drains it.
				final sendServer = track(new Socket());
				sendServer.bind(localhost, 0);
				sendServer.listen(1);
				final sendPort = sendServer.host().port;
				final sender = track(new Socket());
				sender.connect(localhost, sendPort);
				final receiver = track(sendServer.accept());
				receiver.setTimeout(0.002);
				sender.setTimeout(0.002);
				final totalBytes = 8 * 1024 * 1024;
				var receivedBytes = 0;
				var receiverErr:String = null;
				final drainer = new eval.vm.NativeThread(() -> {
					try {
						Sys.sleep(0.08);
						final rbuf = haxe.io.Bytes.alloc(65536);
						while (receivedBytes < totalBytes) {
							final n = receiver.input.readBytes(rbuf, 0, rbuf.length);
							if (n <= 0)
								break;
							receivedBytes += n;
						}
					} catch (e:haxe.Exception) {
						receiverErr = e.message;
					}
				});
				final chunk = haxe.io.Bytes.alloc(65536);
				var sent = 0;
				try {
					while (sent < totalBytes) {
						final toWrite = Std.int(Math.min(chunk.length, totalBytes - sent));
						sender.output.writeFullBytes(chunk, 0, toWrite);
						sent += toWrite;
					}
				} catch (e:haxe.Exception) {
					closeTracked(sender);
					eval.vm.NativeThread.join(drainer);
					throw e;
				}
				eval.vm.NativeThread.join(drainer);
				Assert.isNull(receiverErr, receiverErr);
				Assert.equals(totalBytes, receivedBytes);
			});
		} catch (e:haxe.Exception) {
			for (s in sockets)
				closeQuietly(s);
			throw e;
		}
		for (s in sockets)
			closeQuietly(s);
	}

	public function testHighFdTimedAcceptSurvivesProcessSignals() {
		if (Sys.systemName() != "Linux") {
			Assert.pass();
			return;
		}
		// Allocate >= 1025 dummy descriptors plus headroom BEFORE starting process churn
		// so the signal worker never competes with descriptor exhaustion.
		final fillers:Array<sys.io.FileInput> = [];
		var highServer:Socket = null;
		var hasCapacity = true;
		try {
			for (_ in 0...1025)
				fillers.push(sys.io.File.read("/dev/null", true));
			highServer = new Socket();
			for (_ in 0...32)
				fillers.push(sys.io.File.read("/dev/null", true));
		} catch (_:haxe.Exception) {
			hasCapacity = false;
			closeQuietly(highServer);
			highServer = null;
		}
		for (f in fillers)
			try f.close() catch (_:haxe.Exception) {}
		if (!hasCapacity || highServer == null) {
			Assert.pass("skipped: file descriptor limit does not leave headroom above 1024");
			return;
		}
		try {
			highServer.bind(new Host("127.0.0.1"), 0);
			highServer.listen(1);
			highServer.setTimeout(0.00015);
			withProcessChurn(_ -> {
				final t0 = haxe.Timer.stamp();
				var highAcceptErr:String = null;
				try {
					final accepted = highServer.accept();
					closeQuietly(accepted);
				} catch (e:haxe.Exception) {
					highAcceptErr = e.message;
				}
				final elapsed = haxe.Timer.stamp() - t0;
				Assert.notNull(highAcceptErr);
				if (highAcceptErr != null) {
					Assert.equals(-1, highAcceptErr.indexOf("Interrupted system call"), highAcceptErr);
					Assert.equals(-1, highAcceptErr.indexOf("Invalid argument"), highAcceptErr);
				}
				Assert.isTrue(elapsed >= 0.08 && elapsed < 2.0, 'unexpected high-fd accept timeout duration: $elapsed');
			});
		} catch (e:haxe.Exception) {
			closeQuietly(highServer);
			throw e;
		}
		closeQuietly(highServer);
	}
	#end

	function testImmediateClose() {
		try {
			final socket = new Socket();
			socket.close();
			Assert.pass();
		} catch (e) {
			Assert.fail('Closing unused socket failed: ${e}');
		}
	}
}
