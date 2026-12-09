---
name: create-integration
description: This skill should be used when the user asks to "create an integration module", "add a new integration", "write an integration for", "wrap a tool as a devenv module", "add tooling for a platform", or wants to add a new module to src/modules/integrations/. Provides the patterns and conventions for devenv-extra integration modules.
argument-hint: [integration-name]
---

# Create a devenv-extra Integration Module

This skill guides the creation of a new module under `src/modules/integrations/`. An integration wraps tooling for a
platform or product (Cloudflare is the reference) rather than a language or a daemon. Use `create-language` for a
language toolchain and `create-service` for a long-running service.

## Workflow

1. Read `AGENTS.md`, `CONTRIBUTING.md` and the reference module `src/modules/integrations/cloudflare.nix`, with its
   `tests/cloudflare/`, `cloudflare/`, `examples/cloudflare/` and `docs/src/content/docs/integrations/cloudflare.md`.
2. Research the tool: which packages are in nixpkgs, which are only in nixpkgs-extra, which environment variables it
   reads, and which of them are secrets.
3. Create the files listed below. Modules are auto-discovered from `src/modules/integrations/`.
4. Verify and commit as described below.

## Module shape

The option path is `<n>` at the top level (for example `cloudflare.enable`), not under `languages` or `services`.

```nix
{ lib, pkgs, config, ... }:
let
  cfg = config.<n>;
in
{
  options.<n> = {
    enable = lib.mkEnableOption "<Name> tooling";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.<pkg>;
      defaultText = lib.literalExpression "pkgs.<pkg>";
      description = "The <tool> CLI to put on PATH.";
    };

    extras.enable = lib.mkEnableOption "an opt-in extra tool";
  };

  config = lib.mkIf cfg.enable {
    packages = [ cfg.package ] ++ lib.optional cfg.extras.enable pkgs.<extra>;
  };
}
```

- Everything defaults off. The base config is `enable = true` and nothing more, and it contains only packages that
  are in plain nixpkgs. Put every other package behind its own `enable` option.
- Package options use `lib.mkOption` with `defaultText`, or `lib.mkPackageOption`. Every option has a description.
- Set only non-secret environment variables. Tokens and credentials are out of scope: document the variable and let
  the user supply it.
- Add a short comment above the module for a non-obvious constraint, such as a version that must match another
  package. Do not narrate the code.
- Companion tools that depend on another module use `lib.mkDefault`, so users can override.

## File set

Each integration `<n>` needs these files. The `layout` check fails when one is missing.

- `src/modules/integrations/<n>.nix`: the module.
- `<n>/devenv.nix` and `<n>/devenv.yaml`: the import dir. `devenv.nix` imports `../src/modules/integrations/<n>.nix`.
  `devenv.yaml` declares the `nixpkgs-extra` input and overlays that a local-path import needs.
- `tests/<n>/devenv.nix` and `tests/<n>/devenv.yaml`: the smoke test. `devenv.nix` sets `<n>.enable = true;` and an
  `enterTest` that runs the tool, as in `tests/cloudflare/devenv.nix`.
- `tests/<n>/eval.nix`: a pure eval test taking `{ pkgs, lib, stub }` and returning `true`. Cover defaults off, the
  base config and each optional feature.
- `examples/<n>/devenv.nix` and `examples/<n>/devenv.yaml`: a consumer that imports `devenv-extra/<n>` through the
  `devenv-extra` input.
- `docs/src/content/docs/integrations/<n>.md`: the docs page. It starts with `title:` front matter, then prose, a
  Nix example and a note on which packages need nixpkgs-extra. Unlike language pages it needs no autogen marker.
  Keep it in step with the options. markdownlint limits lines to 120 characters.

## Conventions

- The base config evaluates against plain nixpkgs (the `vanilla-<n>` check). A module that cannot meet this goes into
  `vanillaAllowlist` in `checks/default.nix` and the "Known upstreaming blockers" list in `CONTRIBUTING.md`.
- A package missing from nixpkgs belongs in nixpkgs-extra, never vendored here. The docs say which options need it.
- Lines are at most 100 characters. Format `src/modules/**/*.nix` with nixpkgs-fmt and all other Nix with nixfmt.
  `nix fmt` does both.
- Tests are pure eval against `checks/stub.nix`. Extend the stub only when the module needs an option it lacks.
- Generic by default: no home paths, hostnames, private repo names or secrets.

## Commit

One module per commit, touching only that module's files. Use the subject `feat(integrations): add <n>` and a short
body that says why. `check-commits` enforces both.

## Verify

```bash
nix fmt
nix flake check -L
nix build .#options-doc
cd tests/<n> && devenv test
nix run .#check-commits -- origin/main..HEAD
```
