# Game streaming with Sunshine and Moonlight

X870-Steel-Legend-WiFi runs Sunshine through `my.services.sunshine.enable`. It captures the desktop session with `wlr-screencopy` and encodes with NVENC (H.264, HEVC, and AV1). The ThinkPad has `moonlight-qt`; install the Moonlight app on phones and tablets.

Sunshine is a user service that starts with the graphical session. After a reboot, unlock LUKS and log in on the X870 before connecting. The monitor must stay connected because Sunshine captures a real output.

## First setup

The web UI accepts connections only from the X870 itself. Forward it over SSH:

```sh
ssh -L 47990:localhost:47990 yuta@<X870_ADDRESS>
```

1. Open `https://localhost:47990`, accept the self-signed certificate, and set a username and password.
2. In Moonlight, select `X870-Steel-Legend-WiFi`. If it is not listed, add the address manually.
3. Enter the PIN shown by Moonlight on the **PIN** page of the web UI.

Credentials and paired clients are stored in `~/.config/sunshine`. Applications and settings are declared in `modules/features/media/sunshine.nix` and cannot be changed in the web UI.

## Connecting

- **LAN**: the firewall opens TCP 47984, 47989, 47990, and 48010, and UDP 47998-48000, 48002, and 48010.
- **Tailnet**: add the Tailscale address of the X870 in Moonlight. Discovery does not work over Tailscale.

Start at 1080p 60 fps and 20 Mbps, then raise the resolution and bitrate while the network latency in the Moonlight statistics overlay stays stable.

The session locks after 15 minutes without keyboard or mouse input. Gamepad input does not reset this timer. Unlock it with the keyboard in Moonlight.

## Troubleshooting

```sh
systemctl --user status sunshine
journalctl --user -u sunshine -b
```

`Found H.264 encoder: h264_nvenc` confirms that hardware encoding works.
