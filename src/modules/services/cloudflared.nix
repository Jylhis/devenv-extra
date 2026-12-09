{ pkgs, lib, config, ... }:

let
  cfg = config.services.cloudflared;
  # The tunnel submodule shadows `config`.
  processes = config.processes;
  types = lib.types;
  yaml = pkgs.formats.yaml { };

  # cloudflared's own metrics ports start here.
  baseMetricsPort = 20241;

  processName = name: "cloudflared-${name}";

  ingressRule = types.submodule {
    options = {
      service = lib.mkOption {
        type = types.str;
        description = ''
          Origin that receives the traffic, for example `http://127.0.0.1:8080`,
          `tcp://127.0.0.1:5432`, `unix:/path/to/socket` or `http_status:404`.
        '';
        example = "http://127.0.0.1:8080";
      };

      path = lib.mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Regular expression the request path must match. `null` matches every path.";
        example = "/api/.*";
      };
    };
  };

  tunnelModule = { name, config, ... }: {
    options = {
      credentialsFile = lib.mkOption {
        type = types.str;
        description = ''
          Path to the credentials JSON that `cloudflared tunnel create` writes. It is read at
          runtime and never copied into the Nix store. Keep it out of git, for example under
          `config.devenv.state`.
        '';
        example = lib.literalExpression ''"''${config.devenv.state}/cloudflared/credentials.json"'';
      };

      ingress = lib.mkOption {
        type = types.attrsOf (types.either types.str ingressRule);
        default = { };
        description = ''
          Ingress rules keyed by public hostname. A value is either the origin service or an
          attribute set with `service` and `path`.
        '';
        example = lib.literalExpression ''
          {
            "app.example.com" = "http://127.0.0.1:8080";
            "api.example.com" = { service = "http://127.0.0.1:3000"; path = "/v1/.*"; };
          }
        '';
      };

      default = lib.mkOption {
        type = types.str;
        default = "http_status:404";
        description = "Catch-all service for requests that match no ingress rule.";
      };

      settings = lib.mkOption {
        type = yaml.type;
        readOnly = true;
        description = "The cloudflared configuration generated for this tunnel.";
      };

      configFile = lib.mkOption {
        type = types.path;
        readOnly = true;
        description = "The generated cloudflared configuration file for this tunnel.";
      };
    };

    config.configFile = yaml.generate "cloudflared-${name}.yaml" config.settings;

    config.settings = {
      tunnel = name;
      credentials-file = config.credentialsFile;
      metrics = "127.0.0.1:${toString processes.${processName name}.ports.metrics.value}";
      no-autoupdate = true;
      ingress =
        lib.mapAttrsToList
          (hostname: rule:
            let
              r = if lib.isString rule then { service = rule; } else rule;
            in
            lib.filterAttrs (_: v: v != null) (r // { inherit hostname; }))
          config.ingress
        ++ [{ service = config.default; }];
    };
  };
in
{
  options.services.cloudflared = {
    enable = lib.mkEnableOption "cloudflared, running Cloudflare Tunnels as processes";

    package = lib.mkOption {
      type = types.package;
      default = pkgs.cloudflared;
      defaultText = lib.literalExpression "pkgs.cloudflared";
      description = "The cloudflared package to use.";
    };

    tunnels = lib.mkOption {
      type = types.attrsOf (types.submodule tunnelModule);
      default = { };
      description = ''
        Named tunnels, keyed by tunnel name or UUID. Each one runs as the process
        `cloudflared-<name>`. Create the tunnel and its credentials first with
        `cloudflared tunnel login` and `cloudflared tunnel create <name>`.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    packages = [ cfg.package ];

    processes = lib.mapAttrs'
      (name: tunnel: lib.nameValuePair (processName name) {
        ports.metrics.allocate = baseMetricsPort;
        exec = "exec ${cfg.package}/bin/cloudflared tunnel --config ${tunnel.configFile} run";
      })
      cfg.tunnels;
  };
}
