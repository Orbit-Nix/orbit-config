{ pkgs, inputs, ... }:

# MATERIAL CURSORS IMPORT
let
  bibata-material-cursors = pkgs.stdenvNoCC.mkDerivation {
    pname = "bibata-material-cursors";
    version = "1.0.0";
    src = pkgs.fetchurl {
      url = "https://github.com/SakibShahariar/material-bibata-cursor/releases/download/v1.0.0/bibata-material-v1.0.0.tar.gz";
      hash = "sha256-oNf/+xff0yko4P9H99eq+PDqx91sD9LHZ/CekQJWJTI=";
    };
    sourceRoot = "bibata-material-v1.0.0";
    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/icons
      cp -r Bibata-Material-* $out/share/icons/
      runHook postInstall
    '';
    meta = with pkgs.lib; {
      description = "Material Design Bibata Cursor Theme Collection (28 variants)";
      homepage = "https://github.com/SakibShahariar/material-bibata-cursor";
      license = licenses.gpl3;
      platforms = platforms.linux;
    };
  };

in
{
  imports = [
    ./shells.nix
  ];

  # --- DISPLAY & DESKTOP MANAGERS ---
  services.xserver.enable = true;
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;
  programs.hyprland = {
    enable = true;
    withUWSM = true;
  };
  programs.driftwm.enable = true;
  programs.dconf.enable = true;
  environment.systemPackages = [
    pkgs.nwg-displays
    pkgs.wlr-randr
    bibata-material-cursors
  ];

  # --- DESKTOP SERVICES & INTEGRATIONS ---
  # Transparent DPI bypass for Turkey ISP blocks (Discord & Roblox).
  # TCP and Discord voice UDP run as separate nfqws instances on separate queues.
  # The single-process --new profile setup broke on mobile data; this matches the
  # manual fix that worked (zapret-tmp q200 + zapret-voice q201).
  services.zapret = {
    enable = true;
    qnum = 200;
    params = let
      hostlist = pkgs.writeText "zapret-hostlist" (pkgs.lib.concatStringsSep "\n" [
        "discord.com" "discord.gg" "discordapp.com" "discordapp.net" "discord.media"
        "roblox.com" "rbxcdn.com" "robloxlabs.com" "setup.rbxcdn.com"
      ]);
    in [
      "--dpi-desync-fwmark=0x40000000"
      "--filter-tcp=80,443" "--hostlist=${hostlist}"
      "--dpi-desync=multisplit" "--dpi-desync-split-pos=1"
    ];
  };

  # Discord voice/media UDP bypass (separate queue, same strategy as old manual fix).
  systemd.services.zapret-discord-voice = {
    description = "DPI bypass for Discord voice UDP";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.zapret}/bin/nfqws --pidfile=/run/nfqws-discord-voice.pid --dpi-desync-fwmark=0x40000000 --filter-udp=50000-65535 --dpi-desync=fake --dpi-desync-any-protocol --dpi-desync-repeats=6 --dpi-desync-cutoff=n3 --qnum=201";
      Type = "simple";
      PIDFile = "/run/nfqws-discord-voice.pid";
      Restart = "always";
      RuntimeMaxSec = "1h";
      DevicePolicy = "closed";
      KeyringMode = "private";
      PrivateTmp = true;
      PrivateMounts = true;
      ProtectHome = true;
      ProtectHostname = true;
      ProtectKernelModules = true;
      ProtectKernelTunables = true;
      ProtectSystem = "strict";
      ProtectProc = "invisible";
      RemoveIPC = true;
      RestrictNamespaces = true;
      RestrictRealtime = true;
      RestrictSUIDSGID = true;
      SystemCallArchitectures = "native";
    };
  };

  networking.firewall.extraCommands = ''
    ip46tables -t mangle -A POSTROUTING -p udp -m multiport --dports 50000:65535 -m mark ! --mark 0x40000000/0x40000000 -j NFQUEUE --queue-num 201 --queue-bypass
  '';
  services.geoclue2.enable = true;
  services.upower.enable = true;
  services.gvfs.enable = true;
  services.gnome.gnome-keyring.enable = true;
  services.gnome.gnome-online-accounts.enable = true;
  programs.seahorse.enable = true;
  security.pam.services.login.enableGnomeKeyring = true;

  # --- POLKIT AUTH AGENT ---
  security.polkit.enable = true;
  systemd.user.services.polkit-gnome-authentication-agent-1 = {
    description = "polkit-gnome-authentication-agent-1";
    wantedBy = [ "graphical-session.target" ];
    wants = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
      Restart = "on-failure";
      RestartSec = 1;
      TimeoutStopSec = 10;
    };
  };

  # --- AUDIO ---
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # --- PORTALS & PACKAGE COMPATIBILITY ---
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk inputs.loaf-fm.packages.${pkgs.system}.default ];
    config = {
      common = {
        default = [ "gtk" ];
      };
      hyprland = {
        default = [ "hyprland" "gtk" ];
        "org.freedesktop.impl.portal.ScreenCast" = [ "hyprland" ];
        "org.freedesktop.impl.portal.Screenshot" = [ "hyprland" ];
        "org.freedesktop.impl.portal.FileChooser" = [ "loaf" ];
      };
    };
  };
  services.flatpak = {
    enable = true;
    remotes = [
      {
        name = "flathub";
        location = "https://dl.flathub.org/repo/flathub.flatpakrepo";
      }
    ];
  };
  programs.appimage.binfmt = true;

  # --- FONTS ---
  fonts.packages = with pkgs; [
    rubik
    nerd-fonts.jetbrains-mono
    nerd-fonts.ubuntu
    noto-fonts-color-emoji
    material-symbols
  ];
}
