{
  config,
  pkgs,
  lib,
  ...
}: let
  sunshineConfig =
    (pkgs.formats.keyValue {}).generate "sunshine.conf"
    (builtins.removeAttrs config.services.sunshine.settings ["output_name"]);

  sunshineWrapper = pkgs.writeShellScript "sunshine-wrapper" ''
    cfg="$HOME/.config/sunshine/sunshine.conf"
    ${pkgs.coreutils}/bin/mkdir -p "$HOME/.config/sunshine"
    ${pkgs.coreutils}/bin/cp ${sunshineConfig} "$cfg"
    ${pkgs.coreutils}/bin/chmod u+w "$cfg"
    if [ -z "''${WAYLAND_DISPLAY:-}" ]; then
      for socket in "''${XDG_RUNTIME_DIR:-/run/user/$(${pkgs.coreutils}/bin/id -u)}"/wayland-*; do
        if [ -S "$socket" ]; then
          export WAYLAND_DISPLAY="''${socket##*/}"
          break
        fi
      done
    fi
    output_name=""
    for _ in 1 2 3 4 5; do
      output_name="$(${lib.getExe pkgs.wlr-randr} --json 2>/dev/null | ${lib.getExe pkgs.jq} -r '.[] | select(.serial == "YPPY099C001L") | .name' | ${pkgs.coreutils}/bin/head -n1)"
      if [ -z "$output_name" ]; then
        output_name="$(${lib.getExe pkgs.wlr-randr} --json 2>/dev/null | ${lib.getExe pkgs.jq} -r '.[] | select(.name | startswith("DP-")) | .name' | ${pkgs.coreutils}/bin/head -n1)"
      fi
      [ -n "$output_name" ] && break
      ${pkgs.coreutils}/bin/sleep 1
    done
    if [ -n "$output_name" ]; then
      printf '\noutput_name = %s\n' "$output_name" >> "$cfg"
    fi
    exec ${
      if config.services.sunshine.capSysAdmin
      then "${config.security.wrapperDir}/sunshine"
      else lib.getExe config.services.sunshine.package
    } "$cfg"
  '';
in {
  imports = [
    ./hardware.nix
    ./disks.nix
    ../../hardware/graphics/nvidia
    ../../modules/desktop
    ../../modules/gaming
    ../../modules/obs-studio
    ../../modules/secureboot
    ../../modules/ssh-server
    ../../modules/virtualisation
    ../../shares/tower
    ../../users/francesco/nixos.nix
  ];

  networking.hostName = "midgar";

  nixpkgs.config.allowUnfree = true;

  modules.hardware.graphics.nvidia = {
    enable = true;
    open = true;
    useBinaryCache = true;
  };

  modules.desktop = {
    compositors.labwc.enable = true;
    shells.noctalia.enable = true;

    greeter = {
      enable = true;
      defaultSession = "labwc";
      keyboard.layout = "it";
    };
  };

  modules.gaming = {
    enable = true;
    steam.enable = true;
    gamemode.enable = true;
    hardware.logitech = true;
    hardware.xbox360 = true;
    sunshine.enable = true;
  };

  systemd.user.services.sunshine.serviceConfig.ExecStart = lib.mkForce "${sunshineWrapper}";

  modules.obs-studio.enable = true;

  modules.users.francesco.enable = true;

  modules.ssh-server = {
    enable = true;
    allowUsers = ["francesco"];
    passwordAuthentication.enable = true;
  };

  modules.virtualisation = {
    enable = true;
    podman.enable = true;
  };

  environment.persistence."/persist" = {
    hideMounts = true;
    directories = [
      "/var/lib/bluetooth"
      "/var/lib/nixos"
      "/var/lib/systemd/coredump"
      "/etc/NetworkManager/system-connections"
      "/etc/secureboot"
      "/var/lib/sbctl"
    ];
    files = [
      "/etc/machine-id"
    ];
  };

  # Test current NVIDIA 620.85.02 with Linux 7.3.11 to isolate the gen 52
  # Xid 109/31 regression. 595 does not compile against Linux 7.4.
  boot.kernelPackages = pkgs.linuxPackages_7_3;
  hardware.nvidia.package = pkgs.linuxPackages_7_3.nvidiaPackages.production;

  hardware.enableRedistributableFirmware = true;

  users.users.francesco.extraGroups = ["gamemode" "podman" "docker" "video" "uinput"];
  users.users.francesco.shell = pkgs.zsh;

  home-manager.users.francesco = {
    modules.home.coding = {
      enable = true;
      github.enable = true;
      dotnet.enable = true;
      vscodium.enable = true;
      opencode = {
        enable = true;
        desktop.enable = true;
      };
    };

    modules.home.gaming = {
      enable = true;
      lutris.enable = true;
      mangohud.enable = true;
      steam-tinker-launch.enable = true;
      vkbasalt.enable = true;
    };

    modules.home.desktop = {
      keyboard.layout = "it";
      apps.enable = true;
      compositors.labwc.enable = true;
      shells.noctalia.enable = true;

      outputs = [
        {
          name = "DP-1";
          serial = "YPPY099C001L";
          mode = "1920x1200";
          primary = true;
          position = {
            x = 0;
            y = 360;
          };
        }
        {
          name = "HDMI-A-1";
          serial = "0FFXD48F1MPL";
          mode = "1920x1200";
          position = {
            x = 1920;
            y = 0;
          };
          transform = "90";
        }
      ];
    };

    modules.home.persistence = {
      enable = true;
      path = "/persist";
    };
  };

  services.xserver.enable = true;
  services.xserver.xkb.layout = "it";

  hardware.uinput.enable = true;

  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
  };

  hardware.ckb-next.enable = true;

  services.hardware.openrgb = {
    enable = true;
    package = pkgs.openrgb-with-all-plugins;
    motherboard = "amd";
    server.port = 6742;
  };

  programs.nix-ld.enable = true;

  programs.zsh.enable = true;

  boot.supportedFilesystems = ["nfs"];

  shares.tower = {
    darktable.enable = true;
    francesco.enable = true;
  };

  system.stateVersion = "26.05";
}
