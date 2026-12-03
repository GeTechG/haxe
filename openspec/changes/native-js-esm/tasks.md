## 1. Native module emission

- [ ] 1.1 Register the opt-in JS define and document the typed `js.Syntax.dynamicImport` operation. Compile an `.mjs` entry and check the reported diagnostic for an invalid import operand.
- [ ] 1.2 Partition the typed graph and emit the entry and deferred modules. Run the regression fixture to verify that eager types initialize before main, independent late code loads on demand, cyclic and shared initializers run once, and class identity survives the module boundary.
- [ ] 1.3 Preserve DCE and source maps in split output. Check that a dead field is absent and that a deferred stack frame resolves to its original Haxe line.

## 2. Sprout controls

- [ ] 2.1 Run the pinned startup probe in stock, Genes and native modes with the native import calls adapted for the prototype. Compare the eager trace and check deferred behavior.
- [ ] 2.2 Measure the pinned 100-module control and report compiler phases for stock, Genes and native modes with the exact baseline, commands and observed timer precision.

## Workflow follow-up

- Verify and archive the change, run the required cross-review and landing checks, and share a reproduction or compiler pin on HX-30.
