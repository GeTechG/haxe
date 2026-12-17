package ssl;

import sys.ssl.*;
import utest.Assert;

class TestSocket extends utest.Test {
	function testImmediateClose() {
		try {
			final socket = new Socket();
			socket.close();
			Assert.pass();
		} catch (e) {
			Assert.fail('Closing unused socket failed: ${e}');
		}
	}

	#if eval
	static final TEST_CERT_PEM = "-----BEGIN CERTIFICATE-----
MIIC/TCCAeWgAwIBAgICA+owDQYJKoZIhvcNAQELBQAwKDESMBAGA1UEAwwJbG9j
YWxob3N0MRIwEAYDVQQKDAlIYXhlIFRlc3QwIBcNMjAwMTAxMDAwMDAwWhgPMjA5
OTAxMDEwMDAwMDBaMCgxEjAQBgNVBAMMCWxvY2FsaG9zdDESMBAGA1UECgwJSGF4
ZSBUZXN0MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAs1A2uF3ljKJW
XlTlOON9fjw74SLmtYO6pK1zdI5JBaANi1nWNv6nhEAnq+tkaEID8Mm8msH67h3W
2kYsp1ctqJkc1bYaWBKLpXWDVHNWxT2r6WcnIYQNRSBmULU0l0liQftQ3BdXcUnh
3gXmDcYC3DcaqptJ4YysbO6F7mz/NsBLNUSJc7PKfYuTseLa2jLP4RiI67BD/283
20FuhqSCVQfYwZmNONnVjVTkHUX621Jl0ksGAilRIrwwbtlzkU5pspWxxQBKkPLr
Fvg89KplC99xE3nZGuJ3KprDvnf0BDE3O6Pqtg66zVACP9Ebw1GCYGZc+8QF+EyE
2y4FNfEPWQIDAQABoy8wLTAPBgNVHRMBAf8EBTADAQH/MBoGA1UdEQQTMBGCCWxv
Y2FsaG9zdIcEfwAAATANBgkqhkiG9w0BAQsFAAOCAQEAHqZZYPmelfYd0NIyhcDW
0rMWQA90JYyxPbQ/YGLGLng8q9zSe+XjPlMi1HKh4DWn3RKM9mISrHo65u99XoRL
aGR9mcjoOuwoAA9mkinzei2PexTxWyWUnaVJ2OmVZNNezqR/UX2e8aAtmSiTw+d0
9hECgvkdVn21b5TmHo/AedrOrHTpdjAkZD6RpwwyFV2bVY0YMZv8FVHfVE5lcIDe
026zNL/n2H01dTB9/DH868wKRVkojMC6g0csiIwpRsSkXF2ZU+gIZrHSNtJIVKnr
qyXvLsAEXsXT2W6F05YTyfPa3XaqNvo1umUv2J73hzrJdnGKRpwymDxkiqiHe005
mQ==
-----END CERTIFICATE-----
";

	static final TEST_KEY_PEM = "-----BEGIN PRIVATE KEY-----
MIIEvQIBADANBgkqhkiG9w0BAQEFAASCBKcwggSjAgEAAoIBAQCzUDa4XeWMolZe
VOU4431+PDvhIua1g7qkrXN0jkkFoA2LWdY2/qeEQCer62RoQgPwybyawfruHdba
RiynVy2omRzVthpYEouldYNUc1bFPavpZychhA1FIGZQtTSXSWJB+1DcF1dxSeHe
BeYNxgLcNxqqm0nhjKxs7oXubP82wEs1RIlzs8p9i5Ox4traMs/hGIjrsEP/bzfb
QW6GpIJVB9jBmY042dWNVOQdRfrbUmXSSwYCKVEivDBu2XORTmmylbHFAEqQ8usW
+Dz0qmUL33ETedka4ncqmsO+d/QEMTc7o+q2DrrNUAI/0RvDUYJgZlz7xAX4TITb
LgU18Q9ZAgMBAAECggEARiHS7SQocmtR7X410xzCyftEDkeoxYi6mMsQU5+M9urF
MWIXMxZBraur+IVOFarwQJ6eqkbBXp2EGYYF1AN4Y69TBFE/l3/VZ4cBMSgVYXrA
AL9sIiM0T3ufGOTup1c324ewdgyZEkGr2jsjYfK2zqusvdqTuGhdThOyhXDTFvXS
MlFDqZ3mF/F3+PesdgoGZj8sKqJ+4b+UHH/TUKjCRDyjnEf3FzlHxryWZMO03U/b
6jA8ZUoWyM5/9l14uZKlgIW4oFL0pVSliOEaHWjEU41Te1/adR6JrZo1B1Ev/AVF
6J5NJlm9ja/6uZfU87oRdA7P1YHW/nTNqAS3Wv3NUwKBgQDawV7GTz8M5/G8ENp6
VyYXHNetXA4hb/1/JpjUVAE8amAkiFF4YMUQY+4alZwdGgsb3iXU6GUYZStwhgpT
M4cJdpHLDCC5RngVmgDt7ZKVINjuHXYA6uplGzhbsRXi2d3F0uhAv2ksgZbIIHIj
J3s6vUeD4VNv+JnHBO+281QzWwKBgQDR17stMadVkCHcR1129ha6ypRgo5ir/lBZ
q6poKp4Csm6yqVqBGtANajIT7U2ya3mkhzof16FvYI5ACHl7+DbLMSRNux6gtqeR
iL6mk5Ijt+8Lx8Fhax51dmZXFB4Lnsumrryx5uC4wKt0lSVZTObsAduKIqXLGnsy
KTbdzQfKWwKBgA8uRCl27mUy42+tq7u5uIb6FW2OadygLPNZ9lkly0AqEan3W9AC
xyowBSILJ95NJGA2tmFkDz/2JWGVq7nCZaieddela8/vt/2nxlC8n+OBeAxuNvYx
VzrU/MBANcicXeuQi1WS8vWHuLMCrWkLIF4fLItWY7fthJ5vFUOY90rpAoGAFE5y
GI+Dh+4ouK5XRxnNXUoZTbjHH22+zM6l8Oqe29f0immFDpVPqNyr9+2w5SEtZlSH
tWkigCqx2VR4nRyKAOPChZsj/Z1vXdAD0w7Yx4gXI+ayugCps+g/QxH5TlqRjpG+
ROD4wigy71c3hArDFfegDSAJNzxay6HdY11h8Z0CgYEAwEwNUakwvXi7xzVxPilB
dpA31yDLQ0sSJTF/iNJyQt3Hqeuo1/fRLjXvKoglV6qxuIkjmCwbBh5BpJvk+h2p
cHL6xS6qmKcb3+L7/kqImCDCqF6l9IWGItAWB2pjLk95p2Q1TC+DINICCI1FPJn2
A2+qU6LPmLT/9bCjBoCfrvM=
-----END PRIVATE KEY-----
";

	static final TEST_KEY_DER_B64 = "MIIEvQIBADANBgkqhkiG9w0BAQEFAASCBKcwggSjAgEAAoIBAQCzUDa4XeWMolZeVOU4431+PDvhIua1g7qkrXN0jkkFoA2LWdY2/qeEQCer62RoQgPwybyawfruHdbaRiynVy2omRzVthpYEouldYNUc1bFPavpZychhA1FIGZQtTSXSWJB+1DcF1dxSeHeBeYNxgLcNxqqm0nhjKxs7oXubP82wEs1RIlzs8p9i5Ox4traMs/hGIjrsEP/bzfbQW6GpIJVB9jBmY042dWNVOQdRfrbUmXSSwYCKVEivDBu2XORTmmylbHFAEqQ8usW+Dz0qmUL33ETedka4ncqmsO+d/QEMTc7o+q2DrrNUAI/0RvDUYJgZlz7xAX4TITbLgU18Q9ZAgMBAAECggEARiHS7SQocmtR7X410xzCyftEDkeoxYi6mMsQU5+M9urFMWIXMxZBraur+IVOFarwQJ6eqkbBXp2EGYYF1AN4Y69TBFE/l3/VZ4cBMSgVYXrAAL9sIiM0T3ufGOTup1c324ewdgyZEkGr2jsjYfK2zqusvdqTuGhdThOyhXDTFvXSMlFDqZ3mF/F3+PesdgoGZj8sKqJ+4b+UHH/TUKjCRDyjnEf3FzlHxryWZMO03U/b6jA8ZUoWyM5/9l14uZKlgIW4oFL0pVSliOEaHWjEU41Te1/adR6JrZo1B1Ev/AVF6J5NJlm9ja/6uZfU87oRdA7P1YHW/nTNqAS3Wv3NUwKBgQDawV7GTz8M5/G8ENp6VyYXHNetXA4hb/1/JpjUVAE8amAkiFF4YMUQY+4alZwdGgsb3iXU6GUYZStwhgpTM4cJdpHLDCC5RngVmgDt7ZKVINjuHXYA6uplGzhbsRXi2d3F0uhAv2ksgZbIIHIjJ3s6vUeD4VNv+JnHBO+281QzWwKBgQDR17stMadVkCHcR1129ha6ypRgo5ir/lBZq6poKp4Csm6yqVqBGtANajIT7U2ya3mkhzof16FvYI5ACHl7+DbLMSRNux6gtqeRiL6mk5Ijt+8Lx8Fhax51dmZXFB4Lnsumrryx5uC4wKt0lSVZTObsAduKIqXLGnsyKTbdzQfKWwKBgA8uRCl27mUy42+tq7u5uIb6FW2OadygLPNZ9lkly0AqEan3W9ACxyowBSILJ95NJGA2tmFkDz/2JWGVq7nCZaieddela8/vt/2nxlC8n+OBeAxuNvYxVzrU/MBANcicXeuQi1WS8vWHuLMCrWkLIF4fLItWY7fthJ5vFUOY90rpAoGAFE5yGI+Dh+4ouK5XRxnNXUoZTbjHH22+zM6l8Oqe29f0immFDpVPqNyr9+2w5SEtZlSHtWkigCqx2VR4nRyKAOPChZsj/Z1vXdAD0w7Yx4gXI+ayugCps+g/QxH5TlqRjpG+ROD4wigy71c3hArDFfegDSAJNzxay6HdY11h8Z0CgYEAwEwNUakwvXi7xzVxPilBdpA31yDLQ0sSJTF/iNJyQt3Hqeuo1/fRLjXvKoglV6qxuIkjmCwbBh5BpJvk+h2pcHL6xS6qmKcb3+L7/kqImCDCqF6l9IWGItAWB2pjLk95p2Q1TC+DINICCI1FPJn2A2+qU6LPmLT/9bCjBoCfrvM=";
	static final TEST_PUB_DER_B64 = "MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAs1A2uF3ljKJWXlTlOON9fjw74SLmtYO6pK1zdI5JBaANi1nWNv6nhEAnq+tkaEID8Mm8msH67h3W2kYsp1ctqJkc1bYaWBKLpXWDVHNWxT2r6WcnIYQNRSBmULU0l0liQftQ3BdXcUnh3gXmDcYC3DcaqptJ4YysbO6F7mz/NsBLNUSJc7PKfYuTseLa2jLP4RiI67BD/28320FuhqSCVQfYwZmNONnVjVTkHUX621Jl0ksGAilRIrwwbtlzkU5pspWxxQBKkPLrFvg89KplC99xE3nZGuJ3KprDvnf0BDE3O6Pqtg66zVACP9Ebw1GCYGZc+8QF+EyE2y4FNfEPWQIDAQAB";

	function testKeyLoadFileDerPrivate() {
		final tmpDir = 'temp_ssl_key_${Std.int(Sys.time() * 1000)}_${Std.random(100000)}';
		sys.FileSystem.createDirectory(tmpDir);
		final derPath = '$tmpDir/priv.der';
		try {
			sys.io.File.saveBytes(derPath, haxe.crypto.Base64.decode(TEST_KEY_DER_B64));
			final priv = Key.loadFile(derPath, false);
			final pub = Key.readDER(haxe.crypto.Base64.decode(TEST_PUB_DER_B64), true);
			final data = haxe.io.Bytes.ofString("hello der key");
			final sig = Digest.sign(data, priv, SHA256);
			Assert.isTrue(Digest.verify(data, sig, pub, SHA256));
		} catch (e) {
			Assert.fail('Key.loadFile on DER private key failed: $e');
		}
		try {
			sys.FileSystem.deleteFile(derPath);
			sys.FileSystem.deleteDirectory(tmpDir);
		} catch (_:Dynamic) {}
	}

	static function withProcessChurn(body:(Void->Int)->Void) {
		final started = new sys.thread.Lock();
		final stop = new sys.thread.Lock();
		final countLock = new sys.thread.Mutex();
		var spawnCount = 0;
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
			} catch (_:haxe.Exception) {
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
		try {
			body(() -> {
				countLock.acquire();
				final n = spawnCount;
				countLock.release();
				return n;
			});
		} catch (e) {
			stop.release();
			eval.vm.NativeThread.join(spawner);
			throw e;
		}
		stop.release();
		eval.vm.NativeThread.join(spawner);
	}

	function testHandshakeErrorMessageOnPlaintextPeer() {
		final listener = new sys.net.Socket();
		listener.bind(new sys.net.Host("127.0.0.1"), 0);
		listener.listen(1);
		final port = listener.host().port;
		final server = new eval.vm.NativeThread(() -> {
			try {
				final conn = listener.accept();
				conn.output.writeString("HTTP/1.1 200 OK\r\n\r\n");
				conn.output.flush();
				conn.close();
			} catch (_:Dynamic) {}
		});
		final client = new Socket();
		client.verifyCert = false;
		var errMsg:String = null;
		try {
			client.connect(new sys.net.Host("127.0.0.1"), port);
		} catch (e:Dynamic) {
			errMsg = Std.string(e);
		}
		try { client.close(); } catch (_:Dynamic) {}
		try { listener.close(); } catch (_:Dynamic) {}
		eval.vm.NativeThread.join(server);
		Assert.notNull(errMsg);
		// Must not pass SSL_get_error() enum (e.g. 00000001 / 00000005) to ERR_error_string_n
		Assert.isFalse(errMsg.indexOf("error:00000001:") >= 0);
		Assert.isFalse(errMsg.indexOf("error:00000005:") >= 0);
	}

	function testTlsNonBlockingAndBlockingEintr() {
		if (Sys.systemName() != "Linux") {
			Assert.pass();
			return;
		}
		// Check if python3 is available
		var hasPython = false;
		try {
			final p = new sys.io.Process("python3", ["--version"]);
			hasPython = p.exitCode() == 0;
			p.close();
		} catch (_:Dynamic) {}
		if (!hasPython) {
			Assert.pass();
			return;
		}

		final tmpDir = 'temp_ssl_tls_${Std.int(Sys.time() * 1000)}_${Std.random(100000)}';
		sys.FileSystem.createDirectory(tmpDir);
		final certPath = '$tmpDir/cert.pem';
		final keyPath = '$tmpDir/key.pem';
		final scriptPath = '$tmpDir/server.py';
		sys.io.File.saveContent(certPath, TEST_CERT_PEM);
		sys.io.File.saveContent(keyPath, TEST_KEY_PEM);
		sys.io.File.saveContent(scriptPath, '
import socket, ssl, sys, time
ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
ctx.load_cert_chain(sys.argv[1], sys.argv[2])
srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
srv.bind(("127.0.0.1", 0))
srv.listen(8)
port = srv.getsockname()[1]
print(port, flush=True)
# Connection 1: delayed echo (blocking EINTR test)
c1, _ = srv.accept()
with ctx.wrap_socket(c1, server_side=True) as s1:
    data = s1.recv(64)
    time.sleep(0.25)
    s1.sendall(b"echo:" + data)
# Connection 2: delayed handshake to exercise WANT_READ retry with verifyCert = false
c2, _ = srv.accept()
time.sleep(0.12)
with ctx.wrap_socket(c2, server_side=True) as s2:
    data = s2.recv(64)
    s2.sendall(b"nb:" + data)
# Connection 3: idle peer (timed blocking read must expire under EINTR churn)
c3, _ = srv.accept()
with ctx.wrap_socket(c3, server_side=True) as s3:
    time.sleep(1.5)
srv.close()
');
		final srvProc = new sys.io.Process("python3", [scriptPath, certPath, keyPath]);
		try {
			final port = Std.parseInt(StringTools.trim(srvProc.stdout.readLine()));
			final caCert = Certificate.fromString(TEST_CERT_PEM);

			// 1. Blocking TLS handshake/write/read under concurrent SIGCHLD churn
			withProcessChurn(getSpawns -> {
				final before = getSpawns();
				final client = new Socket();
				client.verifyCert = true;
				client.setCA(caCert);
				client.setHostname("localhost");
				client.setTimeout(0.003);
				client.connect(new sys.net.Host("127.0.0.1"), port);
				client.output.writeString("ping");
				client.output.flush();
				final buf = haxe.io.Bytes.alloc(9);
				final got = client.input.readBytes(buf, 0, 9);
				Assert.equals(9, got);
				Assert.equals("echo:ping", buf.toString());
				Assert.equals("localhost", client.peerCertificate().commonName);
				Assert.isTrue(getSpawns() > before);
				client.close();
			});

			// 2. Non-blocking / timed WANT_READ handshake with verifyCert = false against untrusted cert
			final nbClient = new Socket();
			nbClient.verifyCert = false;
			nbClient.setBlocking(false);
			nbClient.setTimeout(0.00003);
			nbClient.connect(new sys.net.Host("127.0.0.1"), port);
			final deadline = haxe.Timer.stamp() + 3.0;
			var done = false;
			var blockedCount = 0;
			while (!done && haxe.Timer.stamp() < deadline) {
				try {
					nbClient.handshake();
					done = true;
				} catch (e:haxe.io.Error) {
					if (e == haxe.io.Error.Blocked) {
						blockedCount++;
						Sys.sleep(0.01);
					} else {
						throw e;
					}
				}
			}
			Assert.isTrue(blockedCount > 0);
			Assert.isTrue(done);
			nbClient.setBlocking(true);
			nbClient.setTimeout(0.002);
			nbClient.output.writeString("ok");
			nbClient.output.flush();
			final nbBuf = haxe.io.Bytes.alloc(5);
			Assert.equals(5, nbClient.input.readBytes(nbBuf, 0, 5));
			Assert.equals("nb:ok", nbBuf.toString());
			nbClient.close();

			// 3. Timed blocking SSL read expires on idle peer despite SIGCHLD churn
			withProcessChurn(_ -> {
				final tClient = new Socket();
				tClient.verifyCert = true;
				tClient.setCA(caCert);
				tClient.setHostname("localhost");
				tClient.setTimeout(0.002);
				tClient.connect(new sys.net.Host("127.0.0.1"), port);
				tClient.setTimeout(0.00015);
				final t0 = haxe.Timer.stamp();
				var blocked = false;
				try {
					tClient.input.readByte();
				} catch (e:haxe.io.Error) {
					blocked = (e == haxe.io.Error.Blocked);
				}
				final elapsed = haxe.Timer.stamp() - t0;
				Assert.isTrue(blocked);
				Assert.isTrue(elapsed >= 0.08 && elapsed < 1.2, 'unexpected ssl read timeout duration: $elapsed');
				tClient.close();
			});
		} catch (e) {
			try { srvProc.kill(); } catch (_:Dynamic) {}
			try { srvProc.close(); } catch (_:Dynamic) {}
			try {
				sys.FileSystem.deleteFile(certPath);
				sys.FileSystem.deleteFile(keyPath);
				sys.FileSystem.deleteFile(scriptPath);
				sys.FileSystem.deleteDirectory(tmpDir);
			} catch (_:Dynamic) {}
			throw e;
		}
		try { srvProc.kill(); } catch (_:Dynamic) {}
		try { srvProc.exitCode(); } catch (_:Dynamic) {}
		try { srvProc.close(); } catch (_:Dynamic) {}
		try {
			sys.FileSystem.deleteFile(certPath);
			sys.FileSystem.deleteFile(keyPath);
			sys.FileSystem.deleteFile(scriptPath);
			sys.FileSystem.deleteDirectory(tmpDir);
		} catch (_:Dynamic) {}
	}
	#end
}
