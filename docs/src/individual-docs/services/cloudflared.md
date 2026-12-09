Runs each configured Cloudflare Tunnel as the process `cloudflared-<name>`, with a
generated configuration file and its metrics endpoint on an allocated local port.
`cloudflared` is also put on `PATH`.

Create the tunnel once, outside devenv's processes:

```shell
cloudflared tunnel login
cloudflared tunnel create my-app
cloudflared tunnel route dns my-app app.example.com
```

`cloudflared tunnel create` writes a credentials JSON file. Move it out of the repository,
for example into devenv's state directory, and point `credentialsFile` at it. The file is
read at runtime and never copied into the Nix store.

```nix
{ config, ... }:
{
  services.cloudflared = {
    enable = true;
    tunnels.my-app = {
      credentialsFile = "${config.devenv.state}/cloudflared/my-app.json";
      ingress = {
        "app.example.com" = "http://127.0.0.1:8080";
        "api.example.com" = {
          service = "http://127.0.0.1:3000";
          path = "/v1/.*";
        };
      };
    };
  };
}
```

Requests that match no ingress rule get the tunnel's `default` service,
`http_status:404` unless set. For a throwaway public URL without an account, use the
quick tunnel of the [Cloudflare integration](../../integrations/cloudflare/) instead.

[comment]: # (Please add your documentation on top of this line)

@AUTOGEN_OPTIONS@
