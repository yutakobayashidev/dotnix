# T3 Code Web

UM790-Pro runs the headless [T3 Code](https://t3.codes) server through Home
Manager's `programs.t3code.server`. The package is `llm-agents.t3code`, whose
`t3` wrapper puts Codex, Claude Code, Cursor Agent, Grok and OpenCode on its
`PATH`. The service adds the user's profile and system paths for `git`, `gh` and
other tools, and uses the home directory as its working directory.

`t3code.service` listens on the Tailscale address `100.91.91.87:3773`.
B450M-Pro4 terminates HTTPS with Traefik at `t3.home.yutakobayashi.com` and
allows only Tailnet source addresses, as for [OpenCode Web](opencode-web.md).
Existing wildcard DNS covers the hostname. T3 Connect is not used.

Do not run `t3 up`, `t3 service install` or `t3 update` on this host. They
install a self-managed service and runtime that conflict with the
Home Manager unit. Update T3 Code by updating the `llm-agents` flake input.

## Pairing

T3 Code authenticates clients with one-time pairing links instead of a password.
On UM790-Pro, create a link and open it on the device to pair:

```bash
t3 pair
```

Treat the pairing URL and code as passwords. In the mobile or desktop app, add
the environment `https://t3.home.yutakobayashi.com` if the link does not open
it directly. Revoke clients in **Settings → Sharing & access** or with
`t3 auth session list` and `t3 auth session revoke <id>`.

## Verification

On UM790-Pro:

```bash
systemctl --user status t3code
journalctl --user -u t3code -b -n 50
```

From a Tailnet client, `https://t3.home.yutakobayashi.com` must load the T3 Code
web app and ask for pairing. Pair, open a project under `~/ghq`, and start a
thread to confirm that the provider CLIs and `gh` are found.

## Deployment

Both hosts follow `main` through Comin. Home Manager installs and enables the
user service on UM790-Pro; NixOS installs the Traefik route on B450M-Pro4.
For a manual deployment from a clean checkout, run `nix run .#switch` on each
host.
