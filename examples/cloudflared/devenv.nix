{ config, ... }:
{
  services.cloudflared = {
    enable = true;
    tunnels.my-app = {
      credentialsFile = "${config.devenv.state}/cloudflared/my-app.json";
      ingress."app.example.com" = "http://127.0.0.1:8080";
    };
  };

  # The tunnel needs the credentials `cloudflared tunnel create my-app` writes; drop this line
  # once they exist. Until then it can be started from the `devenv up` TUI.
  processes.cloudflared-my-app.start.enable = false;

  enterTest = ''
    cloudflared tunnel --config ${config.services.cloudflared.tunnels.my-app.configFile} \
      ingress validate
  '';
}
