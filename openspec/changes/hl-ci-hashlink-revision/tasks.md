# Tasks

## 1. HashLink provisioning

- [ ] 1.1 Fetch and build the pinned revision in revision-specific directories. Run the HL test runner's dependency setup and check the source commit and installed header against the pin.
- [ ] 1.2 Reuse complete installs and rebuild interrupted ones. Exercise the dependency setup with a legacy cache, an incomplete pinned install, a completed pinned install, and a working `hl` on `PATH`.
- [ ] 1.3 Verify the existing native regression cases with `haxe --cwd tests/misc run-base.hxml --run Main hlc -D hlgen.makefile=make` using the provisioned HashLink.

## Workflow follow-up

- Verify, sync, and archive the OpenSpec change before cross-review and landing.
