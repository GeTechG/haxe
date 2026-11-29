## 1. Native subprocess launch

- [ ] 1.1 Root the native spawn inputs across the runtime lock transition. Build Haxe with the supported opam dependencies and verify the subprocess results through the eval sys suite.
- [ ] 1.2 Add a regression that checks the child directory under GC pressure and checks the shell command path. Run it against the affected compiler and the fix.

## Workflow follow-up

- Cross-review the branch, run the landing checks, and publish the compiler with a verified checksum.
- Run the Sprout CLI control slice on the corrected compiler and schedule the five consumer pin updates that block SPR-804.
