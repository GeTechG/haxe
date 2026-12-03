# native-js-esm Specification

## Purpose
Allow downstream builds to evaluate native, on-demand JavaScript module delivery from a single Haxe compilation.

## Requirements

### Requirement: Opt-in ES module output

The JS target SHALL produce native ES modules when compiled with `-D js-esm`.

#### Scenario: Compile and run the entry module

- **WHEN** a supported program is compiled to an `.mjs` entry with `-D js-esm` and `-D js-es=6`
- **THEN** a JavaScript runtime can import the entry and execute the Haxe main program and its eager initializers

#### Scenario: JavaScript interop with ESM output

- **WHEN** an ESM build uses `@:js.import` or `@:expose`
- **THEN** external dependencies use native imports and exposed names are published to `globalThis`

### Requirement: Typed deferred imports

`js.Syntax.dynamicImport` SHALL accept a Haxe class and a typed callback and return a promise for the callback result.

#### Scenario: Load a late-only class

- **WHEN** a program reaches `js.Syntax.dynamicImport(Later, callback)` and `Later` has no eager reference
- **THEN** a native `import()` loads the code for `Later` on demand and the callback runs after its module is initialized

#### Scenario: Reuse an eagerly referenced class

- **WHEN** a class is also reachable from the entry through an ordinary typed runtime reference
- **THEN** the dynamic import callback observes the same class identity that the entry uses

#### Scenario: Pass a computed callback

- **WHEN** a program supplies a callback through a function call or a function-valued expression
- **THEN** the expression is evaluated before loading, and the resulting callback is invoked without arguments after loading

### Requirement: Preserve initialization order

The generated modules SHALL run eager initializers in stock JS order and defer a late static field initializer that directly references another type in its dependency cycle until first access.

#### Scenario: Eager initializers form a dependency cycle

- **WHEN** the entry needs types involved in a cycle of eager class or static initialization
- **THEN** the initializer trace before main matches the stock JS build

#### Scenario: Deferred types have a shared or cyclic dependency

- **WHEN** deferred types share initializers or are imported more than once
- **THEN** each initializer executes once, including cyclic static field initializers that first run when the callback accesses the field

### Requirement: Apply DCE across the build

The emitted modules SHALL reflect dead code elimination for the complete typed program.

#### Scenario: Used and unused fields on a deferred class

- **WHEN** `-dce full` is enabled and a callback calls one of several otherwise unused fields on a deferred class
- **THEN** the called field executes successfully and the unused fields are absent from the emitted files

### Requirement: Map generated code to Haxe sources

Each emitted module SHALL carry a valid source map when source maps are enabled.

#### Scenario: Stack frame from a deferred module

- **WHEN** a program compiled with source maps enabled throws in a deferred module
- **THEN** a runtime with source-map support can report the original Haxe source location
