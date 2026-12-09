{
  pkgs,
  lib,
  stub,
}:
let
  evalWith =
    settings:
    (lib.evalModules {
      modules = [
        stub
        ../../src/modules/services/cloudflared.nix
        { _module.args = { inherit pkgs; }; }
        { services.cloudflared = settings; }
      ];
    }).config;

  off = evalWith { };
  base = evalWith { enable = true; };
  full = evalWith {
    enable = true;
    tunnels.demo = {
      credentialsFile = "/run/demo.json";
      ingress = {
        "app.example.com" = "http://127.0.0.1:8080";
        "api.example.com" = {
          service = "http://127.0.0.1:3000";
          path = "/v1/.*";
        };
      };
    };
  };

  tunnel = full.services.cloudflared.tunnels.demo;
  inherit (tunnel) settings;
  proc = full.processes.cloudflared-demo;
in
assert off.packages == [ ] && off.processes == { };
assert lib.length base.packages == 1 && base.processes == { };
assert lib.attrNames full.processes == [ "cloudflared-demo" ];
assert proc.ports.metrics.allocate == 20241;
assert lib.hasSuffix "-cloudflared-demo.yaml run" proc.exec;
assert settings.tunnel == "demo";
assert settings.credentials-file == "/run/demo.json";
assert settings.metrics == "127.0.0.1:20241";
assert
  settings.ingress == [
    {
      hostname = "api.example.com";
      service = "http://127.0.0.1:3000";
      path = "/v1/.*";
    }
    {
      hostname = "app.example.com";
      service = "http://127.0.0.1:8080";
    }
    { service = "http_status:404"; }
  ];
true
