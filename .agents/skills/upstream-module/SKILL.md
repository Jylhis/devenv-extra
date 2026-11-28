---
name: upstream-module
description: This skill should be used when the user asks to "upstream a module", "cherry-pick a module into devenv", "send a module to cachix/devenv", "prepare a PR for cachix/devenv", or "contribute this language upstream". Covers which files move to a cachix/devenv checkout, what to change on the way and how to test there.
argument-hint: [module-name]
---

# Upstream a devenv-extra Module

This skill moves a finished module from this repository into a cachix/devenv checkout. Read `CONTRIBUTING.md`
section "Files per module" and the upstream `CLAUDE.md` and `CONTRIBUTING` docs in the checkout first. Do not push or
open a PR unless the owner asks.

## Before you start

- Confirm the module is one commit of the form `feat(<kind>): add <n>`, touching only its own files. Run
  `nix run .#check-commits -- origin/main..HEAD`.
- Check `vanillaAllowlist` in `checks/default.nix` and "Known upstreaming blockers" in `CONTRIBUTING.md`. If the
  module is listed, its default config needs a package that is only in nixpkgs-extra. Upstream has no nixpkgs-extra, so
  the blocker must go first: land the package in nixpkgs, bump the input, then remove the allowlist entry and the
  `CONTRIBUTING.md` row in a commit of their own. Optional features that need nixpkgs-extra are not blockers, but
  either drop them from the upstream copy or make sure the docs say so.
- Run `nix flake check -L` here and fix anything failing.

## Files

Copy these, at the same relative paths:

- `src/modules/languages/<n>.nix` or `src/modules/integrations/<n>.nix`
- `tests/<n>/devenv.nix` and `tests/<n>/devenv.yaml`
- `docs/src/individual-docs/languages/<n>.md` or `docs/src/content/docs/integrations/<n>.md`

Leave these behind, they are local only:

- `<n>/devenv.nix` and `<n>/devenv.yaml` (the import dir)
- `tests/<n>/eval.nix`
- `examples/<n>/`
- `checks/`, `rules/`, `sgconfig.yml`, `tools/`

Upstream discovers modules by path, so a language needs no registration. Check the upstream docs for anything that
lists modules (a sidebar or index) and add the entry if one exists.

## Adjust on the way

- The 100-character line limit is local. Upstream has no limit, so you may join wrapped lines but need not.
- `tests/<n>/devenv.yaml` here imports `../../<n>`. Upstream tests do not use the import dir, so match a sibling
  upstream test such as `tests/<other-language>/` and keep the same `devenv.nix` with its `enterTest`.
- A feature that works only on some systems needs `supported_systems` in the test's `.test-config.yml`, and the docs
  must say so. Upstream CI also runs on aarch64-darwin.
- A change to an existing upstream module that alters behaviour or breaks something adds an entry to the `changelogs`
  option, as the upstream contributing guide describes (date, title, `when`, description). A new module needs none.
  Upstream `CLAUDE.md` skips `CHANGELOG.md` for `src/modules/*` and `docs/*`.
- Upstream `CLAUDE.md` (section Docs) asks for a `VersionCompatibility` notice on documentation that is new or
  changed. Docs pages there are MDX: import `VersionCompatibility` from `@cachix/site-kit/ui/VersionCompatibility.astro`
  and add `<VersionCompatibility version="X.Y.Z" />`, with the version taken from `Cargo.toml`. Use
  `kind="changed"` plus explanatory text for a change to existing behaviour. Check the page extension and an existing
  page in the checkout for how it is done there.
- Language docs keep the marker lines (`[comment]: # (Please add your documentation on top of this line)`, a blank
  line and `@AUTOGEN_OPTIONS@`) at the end.
- Remove anything that names this repository, nixpkgs-extra, home paths or private repos.

## Test and format upstream

In the cachix/devenv checkout:

```bash
devenv-run-tests run tests --only <n>
```

Then run the upstream formatters. Its `devenv.nix` configures git-hooks with nixfmt for Nix (excluding the module
path, which uses nixpkgs-fmt) and markdownlint with MD013 at 120. Run the hooks as the checkout's docs describe, for
example by committing with the hooks installed in `devenv shell`. Fix what they report and run the test again.

## Commit upstream

Follow the upstream commit style from its `CLAUDE.md` and contributing guide, not this repository's. Keep one module
per commit. Report the commit and the test result. Do not push.
