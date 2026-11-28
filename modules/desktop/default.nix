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
  # Transparent DPI bypass for Turkey ISP blocks (Discord & Roblox)
  services.zapret = {
    enable = true;
    # Two nfqws profiles: TCP via hostlist, Discord voice UDP (IP-only, no hostname).
    # Old fake/ttl3/md5sig strategy got RST on Turkcell; multisplit works.
    params = let
      hostlist = pkgs.writeText "zapret-hostlist" (pkgs.lib.concatStringsSep "\n" [
        "discord.com" "discord.gg" "discordapp.com" "discordapp.net" "discord.media"
        "roblox.com" "rbxcdn.com" "robloxlabs.com" "setup.rbxcdn.com"
      ]);
    in [
      "--dpi-desync-fwmark=0x40000000"
      "--filter-tcp=80,443" "--hostlist=${hostlist}"
      "--dpi-desync=multisplit" "--dpi-desync-split-pos=1"
      "--new"
      "--filter-udp=50000-65535"
      "--dpi-desync=fake" "--dpi-desync-any-protocol"
      "--dpi-desync-repeats=6" "--dpi-desync-cutoff=n3"
    ];
    udpSupport = true;
    udpPorts = [ "50000:65535" ];
  };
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
