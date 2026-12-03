import js.Syntax;

class Events {
	static function values():Array<String> return Syntax.code("globalThis.events || (globalThis.events = [])");

	public static function record(event:String):Int {
		values().push(event);
		return 0;
	}

	public static function trace():String return values().join(",");
}
