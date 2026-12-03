class Modes {
	static function main() {
		#if mode_require
		if (NodePath.delimiter == null) throw "missing CommonJS import";
		#end
	}

	#if macro
	public static function customGenerator() {
		haxe.macro.Compiler.setCustomJSGenerator(_ -> {});
	}
	#end
}

#if mode_require
@:jsRequire("node:path")
extern class NodePath {
	static final delimiter:String;
}
#end
