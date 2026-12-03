import js.Syntax;
import Shared.SharedContract;

class Main {
	static function main() {
		if (Early.value != 42 || Events.trace() != "class,sibling,early")
			throw Events.trace();
		Events.record("main");
		final shared = new Shared();
		if (!Std.isOfType(shared, SharedContract) || RuntimeFields.increment() != 1)
			throw "entry runtime setup";
		#if js_esm
		if (!Syntax.code("globalThis.nativeEsmShared === {0}", Shared))
			throw "ESM exposure";
		if (Type.resolveClass("Later") != null || Type.resolveClass("then") != null)
			throw "late classes visible before import";
		if (Type.resolveEnum("LateValue") != null || Syntax.code("globalThis.externalLoads") != null)
			throw "late dependency loaded early";
		var callbackPrepared = false;
		var callbackRan = false;
		function prepareCallback(): () -> Void {
			callbackPrepared = true;
			return () -> {
				if (Syntax.code("arguments.length") != 0 || Type.resolveClass("then") == null)
					throw "computed callback ran early or received an argument";
				callbackRan = true;
			};
		}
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
			Later.checkRuntime(shared);
			Later.fail();
		})).then(_ -> {
			throw "expected a deferred stack frame";
		}, error -> {
			if (!Syntax.code("{0}.message === 'deferred frame' && String({0}.stack).includes('Later.hx:')", error))
				throw error;
			final loading = Syntax.dynamicImport(Other, prepareCallback());
			if (!callbackPrepared || callbackRan)
				throw "computed callback preparation order";
			return loading.then(_ -> {
				if (!callbackRan) throw "computed callback was skipped";
				return Syntax.dynamicImport(Other, () -> {
					if (Type.resolveClass("then") != Other || Other.value != 42
						|| Events.trace() != "class,sibling,early,main,common,later,other")
						throw Events.trace();
				});
			});
		}).then(_ -> Syntax.dynamicImport(Later, () -> {
			if (Later.check(shared) != 42 || RuntimeFields.counter != 2
				|| Events.trace() != "class,sibling,early,main,common,later,other")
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
