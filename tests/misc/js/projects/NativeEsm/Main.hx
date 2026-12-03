import js.Syntax;

class Main {
	static function main() {
		if (Early.value != 42 || Events.trace() != "class,sibling,early")
			throw Events.trace();
		Events.record("main");
		#if js_esm
		final shared = new Shared();
		if (Type.resolveClass("Later") != null || Type.resolveClass("then") != null)
			throw "late classes visible before import";
		Syntax.dynamicImport(Early, () -> {
			if (Early.value != 42 || Type.resolveClass("Early") != Early)
				throw "eager class identity";
		}).then(_ -> Syntax.dynamicImport(Later, () -> {
			if (Events.trace() != "class,sibling,early,main,common")
				throw "cyclic initializer ran before first access";
			if (Later.check(shared) != 42 || Events.trace() != "class,sibling,early,main,common,later")
				throw Events.trace();
			if (Type.resolveClass("then") != null)
				throw "independent class loaded early";
			Later.fail();
		})).then(_ -> {
			throw "expected a deferred stack frame";
		}, error -> {
			if (!Syntax.code("{0}.message === 'deferred frame' && String({0}.stack).includes('Later.hx:')", error))
				throw error;
			return Syntax.dynamicImport(Other, () -> {
				if (Type.resolveClass("then") != Other || Other.value != 42
					|| Events.trace() != "class,sibling,early,main,common,later,other")
					throw Events.trace();
			});
		}).then(_ -> Syntax.dynamicImport(Later, () -> {
			if (Later.check(shared) != 42 || Events.trace() != "class,sibling,early,main,common,later,other")
				throw "late initializers ran twice";
			Syntax.code("console.log('native esm ok')");
		}));
		#else
		Syntax.code("console.log({0})", Events.trace());
		#end
	}
}

class Early {
	public static final value = Sibling.value + Events.record("early");
	public static function answer() return 42;
	static function __init__() Events.record("class");
}

class Sibling {
	public static final value = Early.answer() + Events.record("sibling");
}
