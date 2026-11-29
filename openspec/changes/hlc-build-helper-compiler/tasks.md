# Tasks

## 1. Compiler lookup in the HL/C build helper

- [ ] 1.1 Scope the invoking compiler's PATH precedence to the Unix HL/C helper. Build the compiler and reproduce the mixed-version invocation with the HashLink haxelib.
- [ ] 1.2 Add a HashLink runner regression with a competing `haxe` on PATH. Confirm failure on the base compiler and success on the rebuilt compiler, including C and JSON output.

## Workflow follow-up

- Review the full branch diff with the cross-model judge and run the repository checks before landing.
