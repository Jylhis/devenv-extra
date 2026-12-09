{
  services.cloudflared.enable = true;

  enterTest = ''
    cloudflared --version
  '';
}
