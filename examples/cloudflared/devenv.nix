{ config, ... }:
{
  services.cloudflared = {
    enable = true;
    tunnels.my-app = {
      credentialsFile = "${config.devenv.state}/cloudflared/my-app.json";
      ingress."app.example.com" = "http://127.0.0.1:8080";
    };
  };
}
