## Why

The Sprout control spends 207–221 ms in the Genes adapter to generate a split JS build from one typed Haxe graph. A native prototype will test how much of that time the compiler can save while preserving Haxe startup behaviour.

## What Changes

- Add an experimental compiler option that emits an ES module entry and deferred modules from one typed and DCE-processed JS graph.
- Add a typed JS syntax operation that loads a Haxe type's deferred module and runs a callback after the import completes.
- Compare compiler-phase timings with the pinned Sprout control and validate initialization, shared class identity, DCE and source maps.

## Capabilities

### New Capabilities

- `native-js-esm` covers experimental native JS module emission and dynamic loading from one Haxe compilation.

### Modified Capabilities

## Impact

The JS backend, compiler define registry and `js.Syntax` gain an opt-in path. Sprout can evaluate the result with its existing control and startup probe.
