{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.modules.home.desktop.compositors.labwc;
  desktop = config.modules.home.desktop;
  apps = desktop.apps;

  outputArgs = output:
    if !output.enable
    then "--off"
    else
      "--on"
      + lib.optionalString (output.mode != null) " --mode ${output.mode}"
      + lib.optionalString (output.position != null)
      " --pos ${toString output.position.x},${toString output.position.y}"
      + lib.optionalString (output.scale != null) " --scale ${toString output.scale}"
      + lib.optionalString (output.transform != null) " --transform ${output.transform}";

  resolveOutput = output:
    if output.serial == null
    then lib.escapeShellArg output.name
    else ''"$(${lib.getExe pkgs.wlr-randr} --json | ${lib.getExe pkgs.jq} -r --arg serial ${lib.escapeShellArg output.serial} '.[] | select(.serial == $serial) | .name' | ${pkgs.coreutils}/bin/head -n1)"'';

  outputCommand = output: ''
    output_name=${resolveOutput output}
    if [ -n "$output_name" ]; then
      ${lib.getExe pkgs.wlr-randr} --output "$output_name" ${outputArgs output} || true
      ${lib.optionalString (output.enable && output.primary) ''
      (
        export DISPLAY="''${DISPLAY:-:0}"
        for _ in $(${pkgs.coreutils}/bin/seq 1 80); do
          ${lib.getExe pkgs.xrandr} --output "$output_name" --primary && exit 0
          ${pkgs.coreutils}/bin/sleep 0.25
        done
      ) >/dev/null 2>&1 &
    ''}
    fi
  '';

  outputsScript = pkgs.writeShellScript "labwc-outputs" (
    lib.concatStringsSep "\n" (map outputCommand desktop.outputs)
  );

  primaryOutputs = lib.filter (output: output.enable && output.primary) desktop.outputs;
in {
  options.modules.home.desktop.compositors.labwc.enable =
    lib.mkEnableOption "labwc for this user";

  config = lib.mkIf cfg.enable {
    wayland.windowManager.labwc = {
      enable = true;
      package = null;

      environment = [
        "XKB_DEFAULT_LAYOUT=${desktop.keyboard.layout}"
      ];

      autostart = lib.optionals (desktop.outputs != []) ["${outputsScript}"];

      rc = {
        core =
          {
            gap = 10;
          }
          // lib.optionalAttrs (primaryOutputs != []) {
            xwaylandPersistence = "yes";
          };

        windowSwitcher = {
          preview = "no";
          outlines = "yes";
        };

        keyboard = {
          default = true;
          keybind = [
            {
              "@key" = "W-Return";
              action = {
                "@name" = "Execute";
                "@command" = apps.terminal;
              };
            }
            {
              "@key" = "W-d";
              action = {
                "@name" = "Execute";
                "@command" = apps.launcher;
              };
            }
            {
              "@key" = "W-l";
              action = {
                "@name" = "Execute";
                "@command" = apps.screenLocker;
              };
            }
          ];
        };
      };
    };

    home.packages =
      lib.optionals (desktop.outputs != []) [pkgs.wlr-randr]
      ++ lib.optionals (primaryOutputs != []) [pkgs.xrandr];

    systemd.user.targets.labwc-session = {
      Unit.PropagatesStopTo = ["graphical-session.target"];
    };
  };
}
