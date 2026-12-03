## Context

The stock JS generator receives the complete post-DCE typed graph. It emits declarations, class initialization, static field initialization and main in phases. Its source maps are recorded while writing JavaScript. The Sprout control and startup probe exercise the same typed graph through a macro adapter.

## Decisions

- Register `-D js-esm` in the compiler define registry. Use `.mjs` for the entry and emitted modules so browsers and Node can recognize and load them directly.
- Add `js.Syntax.dynamicImport(type, callback)` as a JS emitter intrinsic. The type reference and callback remain typed through DCE. The emitter can distinguish this operation from an eager reference and can report invalid operands at the Haxe call site. Adapt the pinned probe and benchmark call sites to the intrinsic in temporary copies used for verification.
- Identify eager and deferred runtime dependencies in the existing post-DCE graph. Assign each type to one emitted group. Keep cyclic groups together and reuse earlier groups through module bindings. Preserve declaration and initializer phases within each group using the stock JS emitter and its ordered types.
- Install first-access initialization for a deferred static initializer that directly references another type in its dependency cycle. Use the stock initialization sequence for the eager group and for ordinary deferred statics.
- Use the existing source-map recorder for each output and emit relative module specifiers. Check emitted stack locations at runtime, including frames from deferred files.

## Risks / Trade-offs

Initialization can make graph partitioning observable. Start with the control and startup probe, exercise shared and cyclic cases, and report the tested coverage of the experimental mode with the timing results. The classic timing control uses a static call. Compare the native dynamic build directly with the dynamically loaded Genes build, and use the classic result as a lower-work reference.

Partitioning walks the reachable graph for each deferred root and may emit a group for each distinct combination of roots. The single-root timing control covers per-build emitter overhead. Projects with many roots may see different costs and chunk counts.
