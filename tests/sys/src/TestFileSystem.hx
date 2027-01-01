import sys.FileSystem;
import utest.Assert;
using StringTools;

class TestFileSystem extends utest.Test {
	/**
		Recursively remove a given directory.
	*/
	static function removeDir(dir:String):Void {
		if (FileSystem.exists(dir)) {
			for (item in FileSystem.readDirectory(dir)) {
				item = haxe.io.Path.join([dir, item]);
				if (FileSystem.isDirectory(item)) {
					removeDir(item);
				} else {
					FileSystem.deleteFile(item);
				}
			}
			FileSystem.deleteDirectory(dir);
		}
	}

	var dir = "temp/TestFileSystem/";
	var tailingSlashes = switch (Sys.systemName()) {
		case "Windows": ["", "/", "\\"];
		case _: ["", "/"];
	}

	public function setup() {
		removeDir(dir);
		FileSystem.createDirectory(dir);
	}

	public function teardown() {
		removeDir(dir);
	}

	function testReadDirectory():Void {
		for (tailingSlash in tailingSlashes) {
			Assert.equals(0, FileSystem.readDirectory(dir).length);
			for (name in FileNames.names) {
				var path = dir + name + tailingSlash;
				FileSystem.createDirectory(path);
				var files = FileSystem.readDirectory(path);
				Assert.equals(0, files.length);
			}
			var files = FileSystem.readDirectory(dir);
			for (name in FileNames.names) {
				Assert.isTrue(files.indexOf(name) > -1);
			}
			Assert.equals(FileNames.names.length, files.length);
			for (name in FileNames.names) {
				FileSystem.deleteDirectory(dir + name);
			}

			//read current directory
			Assert.isTrue(FileSystem.readDirectory("." + tailingSlash).indexOf("compile.hxml") > -1);
			//read parent directory
			Assert.isTrue(FileSystem.readDirectory(".." + tailingSlash).indexOf("sys") > -1);
			//read directory with complex path
			Assert.isTrue(FileSystem.readDirectory("../sys/./.." + tailingSlash).indexOf("sys") > -1);
		}
		// should throw if directory doesn't exist
		try {
			FileSystem.readDirectory("non-existant");
			Assert.isFalse(true);
		} catch (_) {
			Assert.isTrue(true);
		}
	}

	function testCreateDirectory():Void {
		for (tailingSlash in tailingSlashes) {
			Assert.equals(0, FileSystem.readDirectory(dir).length);
			for (name in FileNames.names) {
				FileSystem.createDirectory(dir + name + tailingSlash);
			}
			var files = FileSystem.readDirectory(dir);
			for (name in FileNames.names) {
				Assert.isTrue(files.indexOf(name) > -1);
			}
			Assert.equals(FileNames.names.length, files.length);
			for (name in FileNames.names) {
				FileSystem.deleteDirectory(dir + name);
			}

			//create deep directory
			var path = dir + "1/2/3" + tailingSlash;
			FileSystem.createDirectory(path);
			Assert.isTrue(FileSystem.isDirectory(path));

			//create directory in complex path
			var path = dir + "1/../1/./../complex" + tailingSlash;
			FileSystem.createDirectory(path);
			Assert.isTrue(FileSystem.readDirectory(dir).indexOf("complex") > -1);

			FileSystem.deleteDirectory(dir + "1/2/3");
			FileSystem.deleteDirectory(dir + "1/2");
			FileSystem.deleteDirectory(dir + "1");
			FileSystem.deleteDirectory(dir + "complex");
		}
	}

	function testRootExists() {
		Assert.isTrue(FileSystem.exists("/"));
		Assert.isTrue(FileSystem.stat("/") != null);
	}

	function testWindowsSpecialCases() {
		if (Sys.systemName() != "Windows" #if python || true #end) {
			Assert.isTrue(true);
			return;
		}
		var withSlash = "C:/";
		var withBackslash = "C:\\";
		var without = "C:";

		for (path in [withSlash, withBackslash, without]) {
			Assert.isTrue(FileSystem.exists(path));
			Assert.isTrue(FileSystem.isDirectory(path));
			Assert.isTrue(FileSystem.stat(path) != null);
			Assert.isTrue(FileSystem.readDirectory(path) != null);
		}
	}

	function testStatDirectory() {
		var stat = FileSystem.stat(dir);
		Assert.isTrue(stat != null);
	}

	function testStatFile() {
		var path = dir + "statFile.txt";
		var before = Date.now().getTime();
		sys.io.File.saveContent(path, "hello");
		var stat = FileSystem.stat(path);
		Assert.equals(5, stat.size);
		Assert.isTrue(Math.abs(stat.mtime.getTime() - before) < 10000);
	}

	#if eval
	function testStatModeLinux() {
		if (Sys.systemName() != "Linux")
			return;

		var file = dir + "statMode.txt";
		var fifo = dir + "statFifo";
		var link = dir + "statLink";
		sys.io.File.saveContent(file, "hello");
		Assert.equals(0, Sys.command("chmod", ["1751", file]));
		Assert.equals(0, Sys.command("mkfifo", [fifo]));
		Assert.equals(0, Sys.command("ln", ["-s", "statMode.txt", link]));

		var fileMode = FileSystem.stat(file).mode;
		Assert.equals(0x8000, fileMode & 0xF000);
		Assert.equals(0x3E9, fileMode & 0xFFF); // octal 1751
		Assert.equals(0x4000, FileSystem.stat(dir).mode & 0xF000);
		Assert.equals(0x1000, FileSystem.stat(fifo).mode & 0xF000);
		Assert.equals(fileMode, FileSystem.stat(link).mode);
		Assert.raises(() -> FileSystem.stat(dir + "missing"));
		FileSystem.deleteFile(file);
		Assert.raises(() -> FileSystem.stat(link));
		FileSystem.deleteFile(link);
	}
	#end

	#if ((hl && hl_ver >= version("2.0.0")) || eval || jvm || python)
	function testStatSubSecond() {
		// a file written on an exact second is possible, so try a few
		var subSecond = false;
		for (i in 0...5) {
			var path = dir + "statSubSecond" + i + ".txt";
			sys.io.File.saveContent(path, "hello");
			if (FileSystem.stat(path).mtime.getTime() % 1000 != 0) {
				subSecond = true;
				break;
			}
			Sys.sleep(0.01);
		}
		Assert.isTrue(subSecond);
	}
	#end

	function testCreateExistingDirectory() {
		var testDir = dir + "exists";
		FileSystem.createDirectory(testDir);
		FileSystem.createDirectory(testDir); // shouldn't throw
		Assert.isTrue(FileSystem.isDirectory(testDir));
	}

	#if eval
	function testCreateDirectoryBackslashPosix() {
		if (Sys.systemName() == "Windows") {
			Assert.isTrue(true);
			return;
		}
		var absBase = FileSystem.fullPath(dir);
		if (!absBase.endsWith("/")) {
			absBase += "/";
		}
		var embeddedName = "game\\one";
		var embeddedPath = absBase + embeddedName;
		var nestedChild = embeddedPath + "/sub";
		var trailingName = "game\\";
		var trailingPath = absBase + trailingName;
		var cwdChild = "rel\\dir";
		var isolatedDir = absBase + "drive_like";
		var isolatedMain = isolatedDir + "/DriveLike.hx";
		var cwdCheckMain = isolatedDir + "/CwdCheck.hx";
		var driveLikeFile = isolatedDir + "/C:\\";
		var driveLikeDir = isolatedDir + "/\\:";
		var driveLikeCwdDir = isolatedDir + "/X:\\";
		var oldCwd = Sys.getCwd();
		var oldPath = Sys.getEnv("PATH");
		var cleanup = function() {
			Sys.putEnv("PATH", oldPath);
			Sys.setCwd(oldCwd);
			for (f in [driveLikeFile, isolatedMain, cwdCheckMain]) {
				try FileSystem.deleteFile(f) catch (_:Dynamic) {}
			}
			for (p in [
				driveLikeCwdDir + "/sub",
				driveLikeCwdDir,
				driveLikeDir,
				isolatedDir,
				embeddedPath + "/" + cwdChild,
				embeddedPath + "/rel/dir",
				embeddedPath + "/rel",
				nestedChild,
				embeddedPath,
				trailingPath + "/child",
				trailingPath,
				absBase + "game/child",
				absBase + "game/one",
				absBase + "game"
			]) {
				try FileSystem.deleteDirectory(p) catch (_:Dynamic) {}
			}
		};
		try {
			// Drive-like relative paths on POSIX in a fresh eval process with physical --cwd (no virtual VFS cwd)
			FileSystem.createDirectory(isolatedDir);
			sys.io.File.saveContent(isolatedMain, [
				"import sys.FileSystem;",
				"import sys.io.File;",
				"class DriveLike {",
				"\tstatic function main() {",
				"\t\tvar f = \"C:\\\\\";",
				"\t\tvar d = \"\\\\:\";",
				"\t\tFile.saveContent(f, \"data\");",
				"\t\tif (!FileSystem.exists(f)) throw \"exists(C:\\\\) was false\";",
				"\t\tif (FileSystem.isDirectory(f)) throw \"isDirectory(C:\\\\) was true\";",
				"\t\tif (FileSystem.stat(f).size != 4) throw \"stat(C:\\\\).size != 4\";",
				"\t\tFileSystem.createDirectory(d);",
				"\t\tif (!FileSystem.isDirectory(d)) throw \"isDirectory(\\\\:) was false\";",
				"\t\tvar xd = \"X:\\\\\";",
				"\t\tFileSystem.createDirectory(xd);",
				"\t\tSys.setCwd(xd);",
				"\t\tif (!StringTools.endsWith(Sys.getCwd(), \"X:\\\\/\")) throw \"bad X:\\\\ cwd: \" + Sys.getCwd();",
				"\t\tFileSystem.createDirectory(\"sub\");",
				"\t\tif (!FileSystem.isDirectory(\"sub\")) throw \"isDirectory(sub) under X:\\\\ was false\";",
				"\t}",
				"}"
			].join("\n"));
			var haxeBin = eval.luv.Path.exePath().resolve().toString();
			var proc = new sys.io.Process(haxeBin, ["--cwd", isolatedDir, "--run", "DriveLike"]);
			var stderr = proc.stderr.readAll().toString();
			var exitCode = proc.exitCode();
			proc.close();
			Assert.equals(0, exitCode, stderr);
			Assert.isTrue(FileSystem.exists(driveLikeFile));
			Assert.isTrue(FileSystem.isDirectory(driveLikeDir));

			// Embedded backslash (absolute path)
			FileSystem.createDirectory(embeddedPath);
			Assert.isTrue(FileSystem.exists(embeddedPath));
			Assert.isTrue(FileSystem.isDirectory(embeddedPath));
			Assert.isTrue(FileSystem.readDirectory(absBase).indexOf(embeddedName) > -1);
			Assert.isFalse(FileSystem.exists(absBase + "game"));

			// Nested directory under a parent containing a backslash
			FileSystem.createDirectory(nestedChild);
			Assert.isTrue(FileSystem.isDirectory(nestedChild));

			// Trailing backslash: create, idempotent recreate, exists/isDirectory/readDirectory/stat
			FileSystem.createDirectory(trailingPath);
			FileSystem.createDirectory(trailingPath);
			Assert.isTrue(FileSystem.exists(trailingPath));
			Assert.isTrue(FileSystem.isDirectory(trailingPath));
			Assert.equals(0, FileSystem.readDirectory(trailingPath).length);
			Assert.isTrue(FileSystem.stat(trailingPath) != null);
			Assert.isTrue(FileSystem.readDirectory(absBase).indexOf(trailingName) > -1);

			// Relative path when Sys.getCwd() contains an embedded backslash
			Sys.setCwd(embeddedPath);
			FileSystem.createDirectory(cwdChild);
			Assert.isTrue(FileSystem.isDirectory(embeddedPath + "/" + cwdChild));
			Assert.isFalse(FileSystem.exists(embeddedPath + "/rel"));
			Assert.equals(embeddedPath + "/child", FileSystem.absolutePath("child"));
			Assert.equals(embeddedPath + "/" + cwdChild, FileSystem.absolutePath(cwdChild));

			// Relative path and Sys.getCwd() when cwd ends with a backslash
			Sys.setCwd(absBase);
			Sys.setCwd(trailingName);
			Assert.equals(trailingPath + "/", Sys.getCwd());
			FileSystem.createDirectory("child");
			Assert.isTrue(FileSystem.isDirectory(trailingPath + "/child"));
			Assert.isTrue(FileSystem.exists("child"));
			Assert.isTrue(FileSystem.isDirectory("child"));
			Assert.isTrue(FileSystem.readDirectory(".").indexOf("child") > -1);
			Assert.isTrue(FileSystem.readDirectory(Sys.getCwd()).indexOf("child") > -1);
			Assert.isTrue(FileSystem.stat("child") != null);
			Assert.isFalse(FileSystem.exists(absBase + "game"));
			Assert.equals(trailingPath + "/child", FileSystem.absolutePath("child"));
			Assert.equals(trailingPath + "/child", FileSystem.absolutePath("./child"));
			Assert.equals(trailingPath + "/sub\\", FileSystem.absolutePath("sub\\"));
			Assert.equals(trailingPath + "/a\\\\b", FileSystem.absolutePath("a\\\\b"));
			Assert.equals(trailingPath + "/c\\d", FileSystem.absolutePath("a\\b/../c\\d"));
			Assert.equals(trailingPath + "/c\\d", FileSystem.absolutePath("a\\b//../c\\d"));
			Assert.equals(trailingPath + "/a\\..\\b", FileSystem.absolutePath("a\\..\\b"));
			Assert.equals(trailingPath, FileSystem.absolutePath(""));
			Assert.equals(trailingPath, FileSystem.absolutePath("."));
			Assert.equals(absBase.substr(0, absBase.length - 1), FileSystem.absolutePath(".."));

			// Physical --cwd ending with a backslash (Vfs.macro_cwd = None) and PATH without uname
			sys.io.File.saveContent(cwdCheckMain, [
				"import sys.FileSystem;",
				"class CwdCheck {",
				"\tstatic function main() {",
				"\t\tvar absChild = FileSystem.absolutePath(\"child\");",
				"\t\tif (!StringTools.endsWith(absChild, \"game\\\\/child\")) throw \"bad physical absolutePath: \" + absChild;",
				"\t\tvar cwd = Sys.getCwd();",
				"\t\tif (!StringTools.endsWith(cwd, \"game\\\\/\")) throw \"bad physical cwd: \" + cwd;",
				"\t\tif (!FileSystem.isDirectory(\"child\")) throw \"isDirectory(child) failed\";",
				"\t}",
				"}"
			].join("\n"));
			Sys.putEnv("PATH", isolatedDir);
			var cwdProc = new sys.io.Process(haxeBin, ["--cwd", trailingPath, "-p", isolatedDir, "--run", "CwdCheck"]);
			var cwdStderr = cwdProc.stderr.readAll().toString();
			var cwdExitCode = cwdProc.exitCode();
			cwdProc.close();
			Sys.putEnv("PATH", oldPath);
			Assert.equals(0, cwdExitCode, cwdStderr);
		} catch (e:Dynamic) {
			cleanup();
			throw e;
		}
		cleanup();
	}
	#end

	function testAbsolutePath() {
		var cwd = Sys.getCwd();
		var relExpected = function(name:String) {
			#if eval
			if (Sys.systemName() != "Windows") {
				var base = StringTools.endsWith(cwd, "/") ? cwd.substr(0, cwd.length - 1) : cwd;
				return base + "/" + name;
			}
			#end
			return haxe.io.Path.join([cwd, name]);
		};
		var paths = [
			{ input: "c:\\nadako",   expected: "c:\\nadako" },
			{ input: "nadako.js",    expected: relExpected("nadako.js") },
			{ input: "./nadako.js",  expected: relExpected("nadako.js") },
			{ input: "/nadako",      expected: "/nadako" }
		];
		for (path in paths) {
			Assert.equals(normPath(path.expected), normPath(FileSystem.absolutePath(path.input)));
		}
	}

	static function normPath(p:String, properCase = false):String {
		if (Sys.systemName() == "Windows") {
			// on windows, haxe returns lowercase paths with backslashes, drive letter uppercased
			p = p.substr(0, 1).toUpperCase() + p.substr(1);
			p = p.replace("/", "\\");
		}
		return p;
	}
}
