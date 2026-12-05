{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.power-profile-auto;

  powerprofilesctl = "${config.services.power-profiles-daemon.package}/bin/powerprofilesctl";

  setProfile = pkgs.writeShellScript "power-profile-auto" ''
    set -eu

    # Overridable for testing without touching real hardware.
    supply_dir="''${POWER_SUPPLY_DIR:-/sys/class/power_supply}"
    ctl="${powerprofilesctl}"

    ac_online=0
    has_battery=0
    capacity=100

    for supply in "$supply_dir"/*; do
      [ -d "$supply" ] || continue
      type=$(cat "$supply/type" 2>/dev/null) || continue

      case "$type" in
        Mains|USB|USB_C)
          if [ "$(cat "$supply/online" 2>/dev/null || echo 0)" = 1 ]; then
            ac_online=1
          fi
          ;;
        Battery)
          has_battery=1
          supply_capacity=$(cat "$supply/capacity" 2>/dev/null || echo 100)
          if [ "$supply_capacity" -lt "$capacity" ]; then
            capacity=$supply_capacity
          fi
          ;;
      esac
    done

    # Desktops have no battery; leave the user's profile alone.
    [ "$has_battery" -eq 1 ] || exit 0

    if [ "$ac_online" -eq 1 ]; then
      target=${lib.escapeShellArg cfg.acProfile}
    elif [ "$capacity" -le ${toString cfg.lowBatteryThreshold} ]; then
      target=${lib.escapeShellArg cfg.lowBatteryProfile}
    else
      target=${lib.escapeShellArg cfg.batteryProfile}
    fi

    current=$("$ctl" get 2>/dev/null || true)
    if [ "$current" != "$target" ]; then
      "$ctl" set "$target"
    fi
  '';
in
{
  options.services.power-profile-auto = {
    enable = lib.mkEnableOption "automatic power profile switching based on AC and battery state";

    acProfile = lib.mkOption {
      type = lib.types.enum [
        "performance"
        "balanced"
        "power-saver"
      ];
      default = "performance";
      description = "Profile to use while the AC adapter is connected.";
    };

    batteryProfile = lib.mkOption {
      type = lib.types.enum [
        "performance"
        "balanced"
        "power-saver"
      ];
      default = "balanced";
      description = "Profile to use while running on battery above the low-battery threshold.";
    };

    lowBatteryProfile = lib.mkOption {
      type = lib.types.enum [
        "performance"
        "balanced"
        "power-saver"
      ];
      default = "power-saver";
      description = "Profile to use while on battery at or below the low-battery threshold.";
    };

    lowBatteryThreshold = lib.mkOption {
      type = lib.types.ints.between 0 100;
      default = 20;
      description = "Battery percentage at or below which lowBatteryProfile is used.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.services.power-profiles-daemon.enable;
        message = "services.power-profile-auto requires services.power-profiles-daemon.enable.";
      }
    ];

    # Plugging/unplugging the adapter and every battery percentage change
    # re-runs the oneshot; it exits immediately when the target is unchanged.
    services.udev.extraRules = ''
      SUBSYSTEM=="power_supply", ACTION=="change", TAG+="systemd", ENV{SYSTEMD_WANTS}+="power-profile-auto.service"
    '';

    systemd.services.power-profile-auto = {
      description = "Set power profile from AC/battery state";
      wantedBy = [ "multi-user.target" ];
      after = [ "power-profiles-daemon.service" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = setProfile;
      };
    };
  };
}
