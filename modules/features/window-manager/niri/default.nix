{ inputs, ... }:

let
  palette = import ../../../../lib/desktop-palette.nix;
in
{
  flake.modules.homeManager.niri =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.my.programs.niri;
    in
    {
      imports = [ inputs.niri-flake.homeModules.niri ];

      options.my.programs.niri.enable = lib.mkEnableOption "Niri";

      config = lib.mkIf cfg.enable {
        programs.niri.package = pkgs.niri;

        home.sessionVariables._JAVA_AWT_WM_NONREPARENTING = "1";

        programs.niri.settings = {
          # タイトルバーを非表示
          prefer-no-csd = true;

          # X11 アプリを Xwayland 経由で表示
          xwayland-satellite.path = lib.getExe pkgs.xwayland-satellite;

          # 入力設定
          input = {
            keyboard.xkb.layout = "us";
            touchpad = {
              tap = true;
            };
            mouse.accel-speed = 0.0;
          };

          # 出力設定（モニター）
          outputs."eDP-1".scale = 1.5;

          # レイアウト設定
          layout = {
            gaps = 12;
            center-focused-column = "never";
            preset-column-widths = [
              { proportion = 0.33333; }
              { proportion = 0.5; }
              { proportion = 0.66667; }
            ];
            default-column-width = {
              proportion = 0.5;
            };

            # フォーカスリング（アクティブウィンドウを強調）
            focus-ring = {
              width = 2;
              active.color = "#${palette.mauve}";
              inactive.color = "#${palette.surface1}";
            };

            # ボーダー
            border.enable = false;
          };

          # 環境変数
          environment.XCURSOR_SIZE = "24";

          # 自動起動
          spawn-at-startup = [
            {
              command = [
                "fcitx5"
                "-d"
              ];
            }
            {
              command = [ "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1" ];
            }
            { command = [ "spotify" ]; }
          ];

          # ウィンドウルール
          window-rules = [
            {
              geometry-corner-radius = {
                top-left = 12.0;
                top-right = 12.0;
                bottom-right = 12.0;
                bottom-left = 12.0;
              };
              clip-to-geometry = true;
            }

            # Picture-in-Picture (Firefox / Chromium / Google Chrome)
            {
              matches = [
                {
                  app-id = "firefox$";
                  title = "^Picture-in-Picture$";
                }
                {
                  app-id = "^(chromium-browser|google-chrome)$";
                  title = "^Picture in picture$";
                }
              ];
              open-floating = true;
              default-column-width.fixed = 480;
              default-window-height.fixed = 270;
            }
          ];

          # キーバインド
          binds = {
            "Mod+Q".action.spawn = [ "ghostty" ];
            "Mod+T" = {
              action.spawn = "ghostty";
              hotkey-overlay.title = "Open a Terminal: ghostty";
            };
            "Mod+C".action.close-window = { };
            "Mod+M".action.quit = { };
            "Mod+E" = {
              action.spawn = [
                "nautilus"
                "--new-window"
              ];
              hotkey-overlay.title = "Open File Manager: nautilus";
            };
            "Mod+V".action.spawn = [
              "vicinae"
              "vicinae://launch/clipboard/history?toggle=true"
            ];
            "Mod+D".action.spawn = [
              "vicinae"
              "toggle"
            ];
            # niri does not deliver Handy's own global hotkey, so drive it via signals.
            # Match by "bin/handy" because the Nix wrapper renames the process to .handy-wrapped.
            "Mod+Space" = {
              action.spawn = [
                "pkill"
                "-USR2"
                "-f"
                "bin/handy"
              ];
              hotkey-overlay.title = "Toggle Handy Recording";
            };
            "Mod+Grave" = {
              action.spawn = [
                "ghostty"
                "+toggle-quick-terminal"
              ];
              hotkey-overlay.title = "Toggle Quick Terminal: ghostty";
            };
            "Mod+Ctrl+Space".action.spawn = [
              "pkill"
              "-USR1"
              "-f"
              "bin/handy"
            ];
            "Mod+F".action.maximize-column = { };
            "Mod+Shift+F".action.toggle-window-floating = { };

            # フォーカス移動
            "Mod+Left".action.focus-column-left = { };
            "Mod+Right".action.focus-column-right = { };
            "Mod+H".action.focus-column-left = { };
            "Mod+L" = {
              action.spawn = [
                (lib.getExe' pkgs.systemd "loginctl")
                "lock-session"
              ];
              hotkey-overlay.title = "Lock the Screen";
            };

            # モニターフォーカス移動
            "Mod+Shift+Left" = {
              action.focus-monitor-left = [ ];
              hotkey-overlay.title = "Focus Monitor Left";
            };
            "Mod+Shift+Right" = {
              action.focus-monitor-right = [ ];
              hotkey-overlay.title = "Focus Monitor Right";
            };
            "Mod+Shift+Up" = {
              action.focus-monitor-up = [ ];
              hotkey-overlay.title = "Focus Monitor Up";
            };
            "Mod+Shift+Down" = {
              action.focus-monitor-down = [ ];
              hotkey-overlay.title = "Focus Monitor Down";
            };

            # ウィンドウ移動
            "Mod+Shift+H".action.move-column-left = { };
            "Mod+Shift+L".action.move-column-right = { };
            "Mod+Shift+Ctrl+Left" = {
              action.move-window-to-monitor-left = [ ];
              hotkey-overlay.title = "Move Window to Monitor Left";
            };
            "Mod+Shift+Ctrl+Right" = {
              action.move-window-to-monitor-right = [ ];
              hotkey-overlay.title = "Move Window to Monitor Right";
            };
            "Mod+Shift+Ctrl+Up" = {
              action.move-window-to-monitor-up = [ ];
              hotkey-overlay.title = "Move Window to Monitor Up";
            };
            "Mod+Shift+Ctrl+Down" = {
              action.move-window-to-monitor-down = [ ];
              hotkey-overlay.title = "Move Window to Monitor Down";
            };

            # ウィンドウサイズ調整
            "Mod+Ctrl+Left".action.set-column-width = "-10%";
            "Mod+Ctrl+Right".action.set-column-width = "+10%";

            # ワークスペース移動
            "Mod+1".action.focus-workspace = 1;
            "Mod+2".action.focus-workspace = 2;
            "Mod+3".action.focus-workspace = 3;
            "Mod+4".action.focus-workspace = 4;
            "Mod+5".action.focus-workspace = 5;

            # ウィンドウをワークスペースに移動
            "Mod+Shift+1".action.move-column-to-workspace = 1;
            "Mod+Shift+2".action.move-column-to-workspace = 2;
            "Mod+Shift+3".action.move-column-to-workspace = 3;
            "Mod+Shift+4".action.move-column-to-workspace = 4;
            "Mod+Shift+5".action.move-column-to-workspace = 5;

            # スクリーンショット
            "Mod+Shift+S".action.screenshot = { };

            # メディアキー
            "XF86AudioRaiseVolume".action.spawn = [
              "noctalia"
              "msg"
              "volume-up"
            ];
            "XF86AudioLowerVolume".action.spawn = [
              "noctalia"
              "msg"
              "volume-down"
            ];
            "XF86AudioMute".action.spawn = [
              "noctalia"
              "msg"
              "volume-mute"
            ];
            "XF86AudioMicMute".action.spawn = [
              "noctalia"
              "msg"
              "mic-mute"
            ];
            "XF86MonBrightnessUp".action.spawn = [
              "noctalia"
              "msg"
              "brightness-up"
            ];
            "XF86MonBrightnessDown".action.spawn = [
              "noctalia"
              "msg"
              "brightness-down"
            ];
          };
        };

        # 必要なパッケージ
        home.packages = with pkgs; [
          brightnessctl
          playerctl
        ];
      };
    };
}
