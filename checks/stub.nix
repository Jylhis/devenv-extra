# Stand-ins for the devenv options the modules set, so tests/*/eval.nix can
# evaluate a module without devenv itself.
{ lib, ... }:
{
  options = {
    packages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
    };
    env = lib.mkOption {
      type = lib.types.attrsOf lib.types.anything;
      default = { };
    };
    enterShell = lib.mkOption {
      type = lib.types.lines;
      default = "";
    };
    processes = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule {
          options.exec = lib.mkOption { type = lib.types.str; };
          # Upstream allocates a free port at runtime; the stub just echoes the base port.
          options.ports = lib.mkOption {
            type = lib.types.attrsOf (
              lib.types.submodule (
                { config, ... }:
                {
                  options.allocate = lib.mkOption { type = lib.types.port; };
                  options.value = lib.mkOption {
                    type = lib.types.port;
                    default = config.allocate;
                  };
                }
              )
            );
            default = { };
          };
        }
      );
      default = { };
    };
    assertions = lib.mkOption {
      type = lib.types.listOf lib.types.unspecified;
      default = [ ];
    };
    claude.code = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
      };
      settingsPath = lib.mkOption {
        type = lib.types.str;
        default = ".claude/settings.json";
      };
      mcpServers = lib.mkOption {
        type = lib.types.attrsOf (lib.types.attrsOf lib.types.anything);
        default = { };
      };
    };
  };
}
