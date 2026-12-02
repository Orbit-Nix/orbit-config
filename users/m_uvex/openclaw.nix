{ config, lib, osConfig, ... }:

{
  config = lib.mkIf (osConfig.networking.hostName == "lt-loq15-nix") {
    programs.openclaw = {
      enable = true;

      workspace.bootstrapFiles = {
        agents = ./openclaw/workspace/AGENTS.md;
        soul = ./openclaw/workspace/SOUL.md;
        tools = ./openclaw/workspace/TOOLS.md;
        identity = ./openclaw/workspace/IDENTITY.md;
        user = ./openclaw/workspace/USER.md;
      };

      # Gateway token lives in private, never in nix store.
      environment = {
        OPENCLAW_GATEWAY_TOKEN = "/home/m_uvex/.config/pluto/private/openclaw-gateway-token";
      };

      config = {
        gateway = {
          mode = "local";
          auth = {
            mode = "token";
          };
        };

        # Load Pluto skills into OpenClaw.
        skills = {
          load = {
            extraDirs = [
              "/home/m_uvex/.local/share/pluto/skills"
            ];
          };
        };
      };
    };
  };
}
