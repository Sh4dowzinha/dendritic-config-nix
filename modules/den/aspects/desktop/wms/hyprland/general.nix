{
  den.aspects.desktop.hyprland = {
    homeManager.wayland.windowManager.hyprland.settings = {
      monitor = [
        {
          output = "";
          mode = "preferred";
          position = "auto";
          scale = 1;
        }
      ];

      config = {
        input = {
          accel_profile = "flat";
          numlock_by_default = true;
          repeat_delay = 250;
          repeat_rate = 35;
          follow_mouse = 1;
          off_window_axis_events = 2;

          touchpad = {
            natural_scroll = true;
            tap_to_click = true;
            disable_while_typing = true;
            clickfinger_behavior = true;
            scroll_factor = 0.7;
          };
        };

        misc = {
          force_default_wallpaper = 0;
          disable_hyprland_logo = true;
          animate_manual_resizes = false;
          animate_mouse_windowdragging = false;
        };

        xwayland = {
          force_zero_scaling = true;
        };

        general = {
          gaps_in = 5;
          gaps_out = 10;
          gaps_workspaces = 50;
          border_size = 2;
          resize_on_border = true;
          no_focus_fallback = true;
          allow_tearing = false;

          snap = {
            enabled = true;
            window_gap = 4;
            monitor_gap = 5;
            respect_gaps = true;
          };
        };

        decoration = {
          rounding = 20;
          rounding_power = 2;

          dim_inactive = true;
          dim_strength = 0.05;
          dim_special = 0.2;

          blur = {
            enabled = true;
            passes = 2;
            size = 3;
            xray = true;
          };

          shadow = {
            enabled = true;
            range = 20;
            offset = [
              0
              2
            ];
            render_power = 3;
          };
        };

        dwindle = {
          preserve_split = true;
          smart_split = false;
          smart_resizing = false;
        };
      };
    };
  };
}
