package runci.targets;

import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;
import runci.Config.*;
import runci.System.*;

@:access(runci.targets.Hl)
class HlCompatibilityTest {
	public static function run() {
		if (!Hl.classifyBytecodeProbe(0, "") || Hl.classifyBytecodeProbe(1, "Unsupported bytecode version"))
			throw "Incorrect HashLink probe classification";
		var failed = false;
		try {
			Hl.classifyBytecodeProbe(1, "unrelated runtime failure");
		} catch (_:Dynamic) {
			failed = true;
		}
		if (!failed)
			throw "An unrelated HashLink probe failure was ignored";
		final dir = Path.join([unitDir, 'bin/hl-compat-test-${Std.random(0x3fffffff)}']);
		FileSystem.createDirectory(dir);
		try {
			final unit = Path.join([dir, "unit.hl"]);
			final sys = Path.join([dir, "sys.hl"]);
			var launched:Array<String> = [];
			function check(path:String, version:Int, supportsV7:Bool, shouldRun:Bool) {
				File.saveBytes(path, haxe.io.Bytes.ofString("HLB" + String.fromCharCode(version)));
				final before = launched.length;
				Hl.runCompatibleBytecode(path, supportsV7, () -> launched.push(path), false);
				if (launched.length != before + (shouldRun ? 1 : 0))
					throw 'Unexpected launch decision for $path version $version, supportsV7=$supportsV7';
			}
			// Unit rows and caller-selected sys versions use the emitted header.
			check(unit, 6, false, true);
			check(unit, 7, false, false);
			check(unit, 7, true, true);
			check(unit, 6, true, true);
			check(sys, 6, false, true);
			check(sys, 7, false, false);
			check(sys, 7, true, true);
			check(sys, 6, true, true);
			if (launched.join(",") != [unit, unit, unit, sys, sys, sys].join(","))
				throw 'Unexpected HashLink launches: $launched';
		} catch (e) {
			deleteDirectoryRecursively(dir);
			throw e;
		}
		deleteDirectoryRecursively(dir);
	}
}
