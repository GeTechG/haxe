class Later {
	static final value = LatePeer.initialize();

	public static function answer():Int return 42;

	public static function check(shared:Shared):Int {
		if (!Std.isOfType(shared, Shared)) throw "split Shared";
		return value;
	}

	public static function fail():Void throw new js.lib.Error("deferred frame");

	public static function unusedMethodMustBeEliminated():Void throw "dead";
}

class LatePeer {
	public static function initialize():Int {
		Events.record("later");
		return Later.answer() + Common.value;
	}
}
