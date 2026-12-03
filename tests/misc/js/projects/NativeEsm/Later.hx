import Shared.SharedContract;

class Later {
	static final value = LatePeer.initialize();

	public static function answer():Int return 42;

	public static function check(shared:Shared):Int {
		if (!Std.isOfType(shared, Shared)) throw "split Shared";
		return value;
	}

	public static function checkRuntime(shared:Shared):Void {
		if (!Std.isOfType(shared, SharedContract) || RuntimeFields.increment() != 2)
			throw "split interface or module field";
		var numbers:Dynamic = [20, 22];
		var iterator:Iterator<Int> = numbers.iterator();
		var sum = 0;
		while (iterator.hasNext()) sum += iterator.next();
		final payload = LateValue.Payload(RuntimeExtern.answer());
		if (sum != 42 || !Type.enumEq(payload, LateValue.Payload(sum))
			|| Type.resolveEnum("LateValue") != LateValue || js.Syntax.code("globalThis.externalLoads") != 1)
			throw "deferred iterator, enum, or external import";
	}

	public static function fail():Void throw new js.lib.Error("deferred frame");

	public static function unusedMethodMustBeEliminated():Void throw "dead";
}

enum LateValue {
	Payload(value:Int);
}

@:js.import("../external.mjs", "answer")
extern class RuntimeExtern {
	@:selfCall public static function answer():Int;
}

class LatePeer {
	public static function initialize():Int {
		Events.record("later");
		return Later.answer() + Common.value;
	}
}
