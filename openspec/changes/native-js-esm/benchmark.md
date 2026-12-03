## SPR-832 control

The input retains the pinned control's 100 modules, 2,000 live methods, shared class and late class. Stock makes a synchronous call. Genes and native both request the late class using a dynamic import. Every run checks that all three programs print the same `ready <sum>` result and that the late code sees the same `Shared` class as the entry.

| Mode | JS generation median | Typing median | Compiler total median |
| --- | ---: | ---: | ---: |
| Published Haxe, stock JS | <10 ms | 41 ms | 153 ms |
| Published Haxe, pinned Genes | 273 ms | 46 ms | 557 ms |
| HX-30, native ESM | <10 ms | 45 ms | 159 ms |

Nine invocations per mode, with rotated order, on Linux x86_64 with an Intel i7-13700F and Node 24.15.0. These are Haxe `--times` durations with source maps disabled. The compiler suppresses individual timers below 10 ms. Genes generation ranged from 236 to 288 ms. Eight native invocations were below the reporting threshold and one took 11 ms. The control measures emitter cost on the 100-module typed graph.

## Reproduction

1. Use the Sprout control `spike/web-modular-delivery/native-emitter-control.mjs` and `tools/esm/` from Sprout commit `85695e092d5faf33f706832df34daad62c5b65e6`. Provision Genes `069b0de27cf8a035a630d7326d385e7580cdd3dc` and helder.set 0.3.1 through that commit's `tools/esm/prepare.sh`, which checks their archive digests and applies both Sprout patches.
2. Run the control with Sprout's published Haxe build `f43da1307f0e6029f2262bb329e590c9e1510caf` and its bundled standard library for the stock and Genes modes. The Linux archive SHA-256 is `beb80ec742ce413e2e38c9cdaae9d7d7ebf07a3411087a660013cb7bdc641c17`. Build HX-30 with `opam exec -- make haxe` and use its `std/` for native mode.
3. In a temporary copy of the control, add an `#if js_esm` branch above `#if split` and change the latter to `#elseif split`. Put `js.Syntax.dynamicImport(Later, () -> Later.check(shared, sum));` in the native branch. Keep all common flags and use `-D js-esm -js <native-dir>/boot.mjs` with the HX-30 compiler. Record the `generate`, `typing` and `total` rows from `--times` and compare Node stdout across the three modes. [Pinned control](https://github.com/GeTechG/sprout/blob/85695e092d5faf33f706832df34daad62c5b65e6/spike/web-modular-delivery/native-emitter-control.mjs)

## Startup probe

Use `tests/fixtures/genes-startup/` and the defines in `tools/esm/check-generator.sh` from the same Sprout commit. For the native build, use the split probe branch and replace `genes.Genes.dynamicImport(Type -> expression)` with `js.Syntax.dynamicImport(Type, () -> expression)` in a temporary copy. Replace the Genes generator flags with `-D js-esm -D source-map` and use an `.mjs` output. The probe reports `cycle:class,late,sibling,main`, `GENERATOR_PROBE_OK`, `5 class-init,module,field`, and `scope-ok entry,peer` across the three modes. The native probe also reports `GENERATOR_PROBE_OK` after esbuild 0.28.2 bundles it with splitting enabled. The compiler regression fixture checks independent late loads, a shared late dependency, a source-mapped stack frame, and DCE. [Pinned startup probe](https://github.com/GeTechG/sprout/tree/85695e092d5faf33f706832df34daad62c5b65e6/tests/fixtures/genes-startup)
