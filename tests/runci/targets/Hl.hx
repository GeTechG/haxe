package runci.targets;

import sys.FileSystem;
import sys.io.File;
import sys.io.Process;
import sys.net.Host;
import sys.net.Socket;
import runci.System.*;
import runci.Config.*;

using StringTools;
using haxe.io.Path;

class Hl {
	// First upstream revision with the x86-64 JIT fix for UI8/UI16 comparisons.
	static final hlRevision = "dd22f0d3de7ae977384b93c17ef069d0013b343f";
	static final hlCacheName = 'hashlink-$hlRevision';
	static final hlSrc = Path.join([getDownloadPath(), hlCacheName]);
	static final hlHaxelib = Path.join([hlSrc, "other/haxelib"]);

	static final hlBuild = Path.join([getDownloadPath(), '$hlCacheName-build']);
	static final hlInstallManifest = Path.join([hlBuild, "install_manifest.txt"]);
	static final managedHlInstallDir = Path.join([getInstallPath(), hlCacheName]);
	static final managedHlBinary = Path.join([managedHlInstallDir, systemName == "Windows" ? "hl.exe" : "bin/hl"]);

	static final preinstalledHl = if (commandSucceed("hl", ["--version"])) {
		final binary = commandResult(systemName == "Windows" ? "where" : "which", ["hl"]).stdout.split("\n")[0].trim();
		FileSystem.exists(binary) ? binary : null;
	} else null;
	static final hlBinary = preinstalledHl ?? managedHlBinary;

	static final hlInstallBinDir = hlBinary.directory();
	static final hlInstallDir = if (systemName == "Windows") hlInstallBinDir else hlInstallBinDir.directory();
	static final hlInstallLibDir = if (systemName == "Windows") hlInstallDir else Path.join([hlInstallDir, "lib"]);

	static var withJitTests = true;
	static var withHlcTests = true;

	static var msbuildPlatform:String = 'x64';

	static public function getHlDependencies() {
		Sys.putEnv("HASHLINK", hlInstallDir);
		if (systemName == "Windows") {
			Sys.putEnv("HASHLINK_SRC", hlInstallDir);
			Sys.putEnv("HASHLINK_BIN", hlInstallBinDir);
		}

		if (preinstalledHl != null) {
			infoMsg('hl has already been installed at $hlBinary.');
			return;
		}

		if (hasCompleteHashLinkInstall()) {
			infoMsg('Reusing HashLink installation at $hlInstallDir.');
		} else {
			provisionHashLink();
		}

		addToPATH(hlInstallBinDir);
		if (withJitTests) {
			runCommand(hlBinary, ["--version"]);
		}
		haxelibDev("hashlink", hlHaxelib);
	}

	static function hasCompleteHashLinkInstall():Bool {
		if (withJitTests && !FileSystem.exists(managedHlBinary))
			return false;
		if (!FileSystem.exists(hlSrc))
			return false;
		// CMake writes the list of installed files after a successful install.
		final manifest = try File.getContent(hlInstallManifest) catch (_:Dynamic) return false;
		final prefix = Path.addTrailingSlash(Path.normalize(managedHlInstallDir));
		final paths = manifest.trim().split("\n");
		return Lambda.foreach(paths, path -> {
			final installedFile = Path.normalize(path.trim());
			return installedFile.startsWith(prefix) && FileSystem.exists(installedFile);
		}) && commandSucceed("git", ["--no-optional-locks", "-C", hlSrc, "diff", "--quiet", hlRevision, "--", "other/haxelib"]);
	}

	static function provisionHashLink() {
		FileSystem.createDirectory(getDownloadPath());
		final lock = Path.join([getDownloadPath(), '$hlCacheName.lock']);
		final script = Path.join([getDownloadPath(), 'hashlink-provision-${Std.random(0x3fffffff)}.cmake']);
		// CMake holds the lock until the provisioning process exits.
		File.saveContent(script, "
# Let a waiting runner outlast one provisioning attempt.
file(LOCK \"${CACHE_LOCK}\" GUARD PROCESS TIMEOUT 960)
execute_process(COMMAND haxe --run runci.targets.Hl ${JIT_ARG}
    WORKING_DIRECTORY \"${TEST_DIR}\" RESULT_VARIABLE result TIMEOUT 900)
if(NOT result EQUAL 0)
    message(FATAL_ERROR \"HashLink provisioning failed: ${result}\")
endif()
");
		try {
			runCommand("cmake", ['-DCACHE_LOCK=$lock', '-DTEST_DIR=$cwd', '-DJIT_ARG=${withJitTests ? "" : "--skip-hl-jit"}', "-P", script]);
		} catch (e) {
			FileSystem.deleteFile(script);
			throw e;
		}
		FileSystem.deleteFile(script);
	}

	// Entry point for the process launched under the provisioning lock.
	static function main() {
		withJitTests = !Sys.args().contains("--skip-hl-jit");
		if (!hasCompleteHashLinkInstall())
			installHashLink();
	}

	static function installHashLink() {
		// Repair starts without stale Git locks or CMake cache entries.
		for (dir in [hlBuild, hlSrc]) {
			if (FileSystem.exists(dir) && deleteDirectoryRecursively(dir) != 0)
				throw 'Could not remove HashLink cache at $dir';
		}
		runCommand("git", ["init", "--quiet", hlSrc]);
		runNetworkCommand("git", ["-C", hlSrc, "fetch", "--depth=1", "https://github.com/HaxeFoundation/hashlink.git", hlRevision]);
		runCommand("git", ["-C", hlSrc, "checkout", "--detach", hlRevision]);

		switch (systemName) {
			case "Linux":
				Linux.requireAptPackages(["libpng-dev", "libjpeg-turbo8-dev", "libturbojpeg", "zlib1g-dev", "libvorbis-dev", "libsqlite3-dev"]);
			case "Mac":
			case "Windows":
				//pass
		}

		FileSystem.createDirectory(hlBuild);
		final args = systemName == "Windows" ? ["-DCMAKE_SYSTEM_VERSION=10.0.19041.0"] : ["-GNinja"];
		if (systemName == "Mac") {
			args.push("-DDOWNLOAD_DEPENDENCIES=ON");
		}
		runCommand("cmake", args.concat([
			"-DBUILD_TESTING=OFF",
			"-DWITH_DIRECTX=OFF",
			"-DWITH_FMT=ON",
			"-DWITH_OPENAL=OFF",
			"-DWITH_SDL=OFF",
			"-DWITH_SQLITE=ON",
			"-DWITH_SSL=ON",
			"-DWITH_UI=OFF",
			"-DWITH_UV=OFF",
			"-DWITH_VIDEO=OFF",
			"-DCMAKE_INSTALL_PREFIX=" + managedHlInstallDir,
			"-B" + hlBuild,
			"-H" + hlSrc
		]));
		runCommand("cmake", [
			"--build", hlBuild
		]);
		runCommand("cmake", ["--build", hlBuild, "--target", "install"]);
	}

	static function buildHlcThroughServer(compiler:String, env:Array<String>, project:String) {
		final listener = new Socket();
		listener.bind(new Host("127.0.0.1"), 0);
		listener.listen(1);
		final server = new Process("env", env.concat([compiler, "--server-connect", '127.0.0.1:${listener.host().port}']));
		var connection:Null<Socket> = null;
		try {
			if (Socket.select([listener], [], [], 5).read.length == 0)
				throw "Timed out waiting for the HL/C compilation server";
			connection = listener.accept();
			connection.setTimeout(5);
			final request = haxe.io.Bytes.ofString('--cwd $project\n-main Main\n-hl main.c\n');
			connection.output.writeInt32(request.length);
			connection.output.write(request);
			connection.output.flush();
			final response = connection.input.readString(connection.input.readInt32());
			if (response.contains("\x02"))
				throw response;
		} catch (error) {
			if (connection != null)
				connection.close();
			listener.close();
			server.kill();
			server.close();
			throw error;
		}
		connection.close();
		listener.close();
		server.close();
	}

	static function testHlcBuildHelperCompiler() {
		if (systemName == "Windows")
			return;

		final haxe = FileSystem.absolutePath(commandResult("which", ["haxe"]).stdout.trim());
		final std = FileSystem.fullPath(Path.join([unitDir, "../../std"]));
		final bin = Path.join([unitDir, "bin"]);
		FileSystem.createDirectory(bin);
		final temp = commandResult("mktemp", ["-d", Path.join([bin, "hlc build helper.XXXXXX"])]);
		if (temp.exitCode != 0)
			throw temp.stderr;
		final dir = temp.stdout.trim();
		final caller = Path.join([dir, "caller"]);
		final compilerDir = Path.join([dir, "compiler %HLC_TEST_PATH%"]);
		final project = Path.join([dir, "project"]);
		FileSystem.createDirectory(caller);
		FileSystem.createDirectory(compilerDir);
		FileSystem.createDirectory(project);
		final compiler = Path.join([compilerDir, "haxe-preview"]);
		final siblingHaxe = Path.join([compilerDir, "haxe"]);
		final callerHaxe = Path.join([caller, "haxe"]);
		final siblingHaxelib = Path.join([compilerDir, "haxelib"]);
		final projectHaxelib = Path.join([project, "haxelib"]);
		final helperVersion = Path.join([project, "helper-version.txt"]);
		final fail = "#!/bin/sh\nexit 99\n";
		runCommand("cp", [haxe, compiler]);
		runCommand("ln", ["-s", "haxe-preview", siblingHaxe]);
		File.saveContent(callerHaxe, fail);
		File.saveContent(siblingHaxelib, fail);
		File.saveContent(projectHaxelib, "#!/bin/sh\n"
			+ "[ \"$1\" = run ] && [ \"$2\" = hashlink ] && [ \"$3\" = build ] && [ -f \"$4\" ] && [ -f hlc.json ] || exit 1\n"
			+ "[ \"$HAXE_STD_PATH\" = \"$EXPECTED_HAXE_STD_PATH\" ] || exit 1\n"
			+ "exec haxe -version > helper-version.txt\n");
		runCommand("chmod", ["+x", compiler, callerHaxe, siblingHaxelib, projectHaxelib]);
		File.saveContent(Path.join([project, "Main.hx"]), "class Main { static function main() trace(42); }\n");

		final env = ['PATH=:$caller:${Sys.getEnv("PATH")}', 'HAXE_STD_PATH=$std', 'EXPECTED_HAXE_STD_PATH=$std', "HLC_TEST_PATH=expanded"];
		function checkHelper(throughServer = false) {
			if (throughServer)
				buildHlcThroughServer(compiler, env, project);
			else
				runCommand("env", env.concat([compiler, "--cwd", project, "-main", "Main", "-hl", "main.c"]));
			if (!FileSystem.exists(helperVersion) || File.getContent(helperVersion) != commandResult(compiler, ["-version"]).stdout)
				throw "The HL/C build helper did not run with the invoking compiler";
			for (file in [helperVersion, Path.join([project, "main.c"]), Path.join([project, "hlc.json"])])
				FileSystem.deleteFile(file);
		}

		checkHelper();
		checkHelper(true);
		FileSystem.deleteFile(siblingHaxe);
		FileSystem.deleteFile(callerHaxe);
		File.saveContent(siblingHaxe, fail);
		runCommand("chmod", ["+x", siblingHaxe]);
		runCommand("ln", ["-s", compiler, callerHaxe]);
		checkHelper();
		deleteDirectoryRecursively(dir);
	}

	static function buildAndRunHlc(dir:String, filename:String, ?run) {
		if (run == null) run = runCommand;

		final compiler = if (systemName == "Mac") "clang" else "gcc";
		final extraCompilerFlags = switch (systemName) {
			case "Windows": ["-ldbghelp", "-municode"];
			case "Mac": ["-rpath", hlInstallLibDir];
			case _: ['-Wl,-rpath,$hlInstallLibDir'];
		};

		runCommand(compiler, [
			"-o", '$dir/$filename.exe',
			'$dir/$filename.c',
			'-I$dir',
			'-I$hlInstallDir/include',
			'-L$hlInstallLibDir',
			'$hlInstallLibDir/fmt.hdll',
			'$hlInstallLibDir/ssl.hdll',
			'$hlInstallLibDir/sqlite.hdll',
			"-lm",
			"-lhl"
		].concat(extraCompilerFlags));

		run('$dir/$filename.exe', []);

		// Run with MSBuild
		if (systemName == "Windows") {
			runCommand("MSBuild.exe", [
				'$dir/$filename.sln',
				'-nologo', '-verbosity:minimal',
				'-t:$filename',
				'-property:Configuration=Release',
				'-property:Platform=$msbuildPlatform'
			]);
			run('$dir${msbuildPlatform == 'x64' ? '/x64' : ''}/Release/$filename.exe', []);
		}
	}

	static function buildAndRun(hxml:String, target:String, ?args:Array<String>) {
		if (args == null) args = [];

		if (withJitTests) {
			runCommand("haxe", [hxml, "-hl", '$target/hl-jit.hl'].concat(args));
			runCommand(hlBinary, ['$target/hl-jit.hl']);
		}

		if (withHlcTests) {
			runCommand("haxe", [hxml, "-hl", '$target/hlc.c', "-D", "hlgen.makefile=ci"].concat(args));
			buildAndRunHlc(target, "hlc");
		}
	}

	static function supportsBytecodeV7():Bool {
		// Probe the selected runtime rather than assuming support from its version string.
		final dir = Path.join([unitDir, 'bin/hl-v7-probe-${Std.random(0x3fffffff)}']);
		FileSystem.createDirectory(dir);
		final source = Path.join([dir, "HlV7Probe.hx"]);
		final bytecode = Path.join([dir, "probe.hl"]);
		File.saveContent(source, "class HlV7Probe { static function main() {} }\n");
		try {
			runCommand("haxe", ["-cp", dir, "-main", "HlV7Probe", "-hl", bytecode, "-D", "hl-ver=2.0.0"]);
			final result = commandResult(hlBinary, [bytecode]);
			final supported = classifyBytecodeProbe(result.exitCode, result.stdout + result.stderr);
			deleteDirectoryRecursively(dir);
			return supported;
		} catch (e) {
			deleteDirectoryRecursively(dir);
			throw e;
		}
	}

	static function classifyBytecodeProbe(exitCode:Int, output:String):Bool {
		if (exitCode == 0)
			return true;
		if (output.contains("Unsupported bytecode version"))
			return false;
		throw 'HashLink bytecode v7 probe failed: $output';
	}

	static function bytecodeVersion(path:String):Int {
		final input = File.read(path, true);
		try {
			if (input.readString(3) != "HLB")
				throw 'Invalid HashLink bytecode header: $path';
			final version = input.readByte();
			input.close();
			return version;
		} catch (e) {
			input.close();
			throw e;
		}
	}

	static function runCompatibleBytecode(path:String, supportsV7:Bool, run:Void->Void, reportSkip = true) {
		if (supportsV7 || bytecodeVersion(path) <= 6)
			run();
		else if (reportSkip)
			infoMsg('Skipping unsupported HashLink bytecode: $path');
	}

	static public function run(testArgs:Array<String>, haxeArgs:Array<String>) {
		HlCompatibilityTest.run();
		final msbuildPlatformArgIndex = testArgs.lastIndexOf("--msbuild-platform");
		if (msbuildPlatformArgIndex != -1) {
			msbuildPlatform = testArgs[msbuildPlatformArgIndex + 1] ?? throw "--msbuild-platform needs an argument";
			testArgs.splice(msbuildPlatformArgIndex, 2);
		}
		withJitTests = !testArgs.remove("--skip-hl-jit");
		withHlcTests = !testArgs.remove("--skip-hlc");

		haxeArgs = haxeArgs.concat(testArgs);
		if (withHlcTests)
			testHlcBuildHelperCompiler();

		getHlDependencies();
		final supportsV7 = !withJitTests || supportsBytecodeV7();
		if (!supportsV7)
			infoMsg("HashLink does not support bytecode v7; version 7 or later JIT binaries will not be run.");

		final extraArgsList = [
			for (analyzerArgs in [[], ["--undefine", "analyzer-optimize"]])
				for (versionArgs in [["-D", "hl-ver=1.16.0"], ["-D", "hl-ver=1.16.0", "-D", "hl_legacy32"], ["-D", "hl-ver=2.0.0"]])
					analyzerArgs.concat(versionArgs)
		];
		for (extraArgs in extraArgsList) {
			if (Hl.withJitTests) {
				runCommand("haxe", ["compile-hl.hxml"].concat(extraArgs).concat(haxeArgs));
				runCompatibleBytecode("bin/unit.hl", supportsV7, () -> runCommand(hlBinary, ['bin/unit.hl']));
			}
			if (Hl.withHlcTests) {
				runCommand("haxe", ["compile-hlc.hxml"].concat(extraArgs).concat(haxeArgs));
				buildAndRunHlc("bin/hlc", "unit", runCommand);
			}
		}

		changeDirectory(threadsDir);
		buildAndRun("build.hxml", "export/threads");

		changeDirectory(sysDir);
		if (Hl.withJitTests) {
			runCommand("haxe", haxeArgs.concat(["compile-hl.hxml"]));
			runCompatibleBytecode("bin/hl/sys.hl", supportsV7, () -> runSysTest(hlBinary, ["bin/hl/sys.hl"]));
		}
		if (Hl.withHlcTests) {
			runCommand("haxe", haxeArgs.concat(["compile-hlc.hxml"]));
			function dontRun(cmd,?args) {}
			buildAndRunHlc("bin/hlc/testArguments", "TestArguments", dontRun);
			buildAndRunHlc("bin/hlc/exitCode", "ExitCode", dontRun);
			buildAndRunHlc("bin/hlc/utilityProcess", "UtilityProcess", dontRun);
			buildAndRunHlc("bin/hlc/sys", "sys", (cmd, ?args) -> runSysTest(FileSystem.fullPath(cmd), args));
		}

		changeDirectory(getMiscSubDir("cross", "eventLoop"));
		buildAndRun("build-hl.hxml", "bin/eventLoop");

		// these are generic tests for genhl which shouldn't actually execute the .hl using hl jit,
		// so they are not skipped with --skip-hl-jit
		changeDirectory(hlcodeDir);
		runCommand("haxe", ["compile.hxml"]);

		changeDirectory(getMiscSubDir(""));
		runCommand("haxe", ["run-base.hxml", "--run", "Main", "hl"]);

		if (Hl.withHlcTests) {
			final hlcTemplateDefine = systemName == "Windows" ? "hlgen.makefile=vs2026" : "hlgen.makefile=make";
			runCommand("haxe", ["run-base.hxml", "--run", "Main", "hlc", "-D", hlcTemplateDefine].concat(haxeArgs));
		}
	}
}
