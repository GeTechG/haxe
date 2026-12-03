class Invalid {
	static function indirect(type:Class<Shared>) {
		return js.Syntax.dynamicImport(type, () -> 42);
	}
	static function main() indirect(Shared);
}
