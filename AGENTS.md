# haxe — agent guide

Independent fork of `HaxeFoundation/haxe` (the Haxe compiler and standard library). Its consumers pin it by commit; they do not dictate how it is worked on. This file is the source of truth here; `.github/copilot-instructions.md` (upstream's agent guide) describes the code layout, build and tests, with more in `extra/agents/` by area.

## Workflow
No pull requests: this fork is worked on solo. Work lives on branches and lands on `development` by rebase or merge; the only mandatory gate is green checks (see *Checks*) on the exact tree that lands. Work is scheduled by baton — load the `/baton` skill before filing or picking up an issue, or changing an issue's status, labels, `footprint` or blockers.

An issue runs the same seven steps, in order:

1. **OpenSpec change.** Branch `change/<ISSUE-KEY>-<openspec-name>` from `origin/development` — one task, one branch — and create the change with `openspec new change <name>` (or the `openspec-*` skills, which call it), never by hand, so it carries `.openspec.yaml`. Skip the OpenSpec change — here and in step 3 — when the work is mechanical, i.e. nothing the project history needs a record of (docs, renames, config, a bug fix that returns behaviour to what a spec already states). Anything else that touches behaviour is not mechanical — the change is mandatory. A missing spec is never a reason to skip: when `openspec/specs/` does not yet cover the behaviour the task touches, the change adds that spec as a new capability, so the next task has it to work against. A skip is never silent: the report on the issue carries the line `OpenSpec skipped: <reason>`. The other steps stay. An issue labeled `gate:spec` stops here: push the artifacts, post a short plan on the issue, add `needs-human`; continue once the maintainer swaps it for `spec:approved`.
2. **Implement** the tasks.
3. **Test.** Verify the implementation against the change, then sync its specs and archive it as the **last commit of the branch** (never a separate push to `development`), rebase onto current `development` and run the checks. Unless the task is trivial (mechanical, or a few obvious lines), review the whole branch diff with `/ai-brainstorm:ai-review` before running the checks. Follow the skill's rules for judge selection and fallback, and fix or rebut its findings until clean.
4. **Human QA — only if the change has it.** Steps only a human can do are written `- [ ] N.M [human] …` in `tasks.md`; agents never tick them. If there are any, post them on the issue as a checklist a human can follow cold, add `needs-human` and stop; continue once the maintainer removes the label. No `[human]` tasks → skip.
5. **Merge** into `development`: `git merge --ff-only` for a single commit or a short linear series, `git merge --no-ff` for a multi-commit change. Push `development`. If `development` moved since the checks ran, rebase and run them again first.
6. **Clean up**: delete the branch (local and remote) and its worktree.
7. **Set the issue done.**

The maintainer decides architecture and end-user behaviour, nothing else — steps 1 (`gate:spec`) and 4 are the only points where an agent waits for a human. Work without an issue: mechanical edits may go straight to `development`.

## Commits
- Every commit is **code** (compiler and library sources, tests, upstream metadata — anything that exists upstream) or **infrastructure** (the paths listed in `.github/infra-paths`: this file, `openspec/`, our CI and scripts; absent from upstream, except this file). Never both — CI rejects a mixed commit.
- OpenSpec artifacts (proposal, tasks, specs, archive) never share a commit with code.
- Code commit messages are written as for upstream `HaxeFoundation/haxe`: `[area] Imperative summary` where an area applies (`[js]`, `[server]`, `[hlc]`), no mention of consumers or their paths.
- An upstream PR is a cherry-pick of one task's code commits; keep them self-contained — they must build and pass tests without the infrastructure commits.
- Changing the list of infrastructure paths is an infrastructure commit.
- Upstream has its own `AGENTS.md`. On a merge from upstream this path stays ours, and upstream's text goes into `.github/copilot-instructions.md`, in the merge commit.

## Checks
Before pushing:
- `bash .github/scripts/check-commit-kinds-test.sh` — self-test of the commit-kind check.
- `bash .github/scripts/check-commit-kinds.sh origin/development..HEAD` — the check on your branch.
- For changes under `openspec/` or the skills: the checks of the `openspec` CI job (see *Specs*).
- For code commits: build (`make haxe`) and run the tests the change touches, as described in `.github/copilot-instructions.md` and `tests/README.md`; a bug fix comes with a regression test. The full matrix runs in `.github/workflows/main.yml`.

## Builds
`.github/workflows/binaries.yml` publishes a Linux x86_64 compiler for every push to `development`, as `haxe-linux64-<key>.tar.gz` in the single `builds` release. `<key>` is the **build key**: the last commit in the history that touches code or the build recipe `extra/build-linux.sh` — the one infrastructure path that changes the compiler. An infrastructure push keeps the key and builds nothing; `haxe -version` names the key commit. Consumers find a build by computing the same key, and pin the checksum of the file: a published file is never replaced, and the rule changes only through `openspec/specs/binary-builds`.

## Navigation
Serena (MCP; started by `.mcp.json` for Claude Code and `.codex/config.toml` for Codex) navigates by symbol: `ocaml-lsp` for the compiler in `src/`, the Haxe language server for `std/`. Prefer its symbolic tools to a text search there.

Two ways to find code, each for its own question:
- **Serena** — a symbol: its definition, its references, a rename. It knows what a name resolves to.
- **Text search** — a string: comments, documentation, messages, other languages, and the check after a Serena lookup.

Look code up in that order: Serena → text search, the first that answers. Read a file directly only once one of them has located the spot, and then only the range you need — never a whole source file to see what is in it.

Read code with Serena too, not with a text search for the identifier:
- the body of a function or a class — `find_symbol` with `include_body`;
- what a file consists of — `get_symbols_overview`;
- who uses a name — `find_referencing_symbols`.

`ast-grep` is not a step of that order. It is the tool for two jobs:
- **a rewrite by pattern across many files**, instead of `sed -i` — `.ast-grep/ast-grep run -p '<pattern>' -r '<rewrite>' -l haxe <dir>` shows the diff, `-U` applies it.
- **a question about the shape of code** that neither a symbol nor a string names: every `throw new $T($$$A)`, every call with a given argument form, whatever the names in it.

Haxe only (`sgconfig.yml`), and it reads syntax, not types. A pattern that does not parse as a piece of Haxe on its own (`--debug-query=ast` shows `ERROR`) is written as a rule on the node `kind` instead. A file that is not valid Haxe (some of `tests/` on purpose) is searched in part.

`extra/setup-serena.sh` wires all of it to a checkout. Run it once in a new checkout or worktree, and again after adding a file to `std/` or moving to a commit with another build key; then restart Serena. It leaves:
- `_opam` — the opam switch with the compiler's dependencies (shared between checkouts unless the checkout has its own). Build the compiler in it: `opam exec -- make haxe` (dune's release profile, the one the navigation index is built with).
- `.haxe` — the published build for the checkout's build key (see *Builds*), never another one: if the key has no build yet, the command says so and stops. Haxe code is typed with it, against the checkout's `std/`: `HAXE_STD_PATH=$PWD/std .haxe/haxe .serena/display.hxml --no-output`. It is the compiler of the last code commit — to try a change in `src/`, use the `./haxe` you built.
- `.serena/display.hxml` — every `std/` module that types under the interpreter target. The modules of other platforms and `tests/` are not in it, so references from them are not listed; a module that `std/eval/_std/` shadows is typed from there, so look its symbols up in that file.
- `.ast-grep` — the `ast-grep` binary and the Haxe grammar, both at the versions pinned in the script. It is made first: it is there even when the command stops at a build key without a build.

The Haxe server types the modules listed when the command ran. If one of them stops compiling, reference lists turn partial without saying so: before a rename or a removal, compare with a text search.

## Specs
`openspec/` holds this fork's own specs (`openspec/specs/`). Behaviour or rule changes go through `openspec/changes/`.

The OpenSpec CLI is pinned: `openspec/cli.pin` holds its exact version. It is installed globally on the machine, one version for Sprout and all its forks (`npm i -g @fission-ai/openspec@$(cat openspec/cli.pin)` or standalone `openspec install $(cat openspec/cli.pin)`); CI runs `npm exec --yes --package=@fission-ai/openspec@$(cat openspec/cli.pin) -- openspec …`. Its skills are machine-wide (`openspec init --scope global` / `openspec update` globally), not committed in `.claude/skills/` or `.agents/skills/`.

The `openspec` CI job (`.github/workflows/ci.yml`) checks, with the pinned version: `openspec validate --all --strict` without findings; no main spec with the Purpose `TBD - created by archiving change`; `.openspec.yaml` in every active change; no project-local OpenSpec skills or `.openspec-target` committed under `.claude/skills/` or `.agents/skills/`; no `- [ ]` without `[human]` in an archived change. Its `run` block works as it is in a shell at the repository root: run it before pushing a change under `openspec/`.

Raising the version is one infrastructure commit, in this order: install the new version globally, refresh global skills with `openspec update`, write the version to `openspec/cli.pin`, then run the `openspec` checks and fix what the new version finds in the same change.
