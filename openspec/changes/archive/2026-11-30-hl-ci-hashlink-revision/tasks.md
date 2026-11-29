# Tasks

## 1. HashLink provisioning

- [x] 1.1 Fetch and build the pinned revision in revision-specific directories. Run the HL test runner's dependency setup and check the source commit and installed header against the pin.
- [x] 1.2 Exercise cache reuse and repair with a legacy cache, a stale Git lock, a missing installed library, a no-JIT installation, and a working `hl` on `PATH`.
- [x] 1.3 Verify the existing native regression cases with `haxe --cwd tests/misc run-base.hxml --run Main hlc -D hlgen.makefile=make` using the provisioned HashLink.
- [x] 1.4 Run `python3 tests/runci/test-hl-provisioning.py` to verify concurrent reuse, repair of a missing helper with stale CMake state, and repair of a copied cache with a missing header.

## Workflow follow-up

- Verify, sync, and archive the OpenSpec change before cross-review and landing.
