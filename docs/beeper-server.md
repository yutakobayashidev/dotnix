# Beeper Server on UM790-Pro

The CLI is installed only on UM790-Pro. The headless Server is pinned in
`nur-packages/pkgs/beeper-server` and managed by the Home Manager user service
`beeper-server`. It listens only on `127.0.0.1:23373`; no firewall port is opened.
Do not run `setup --server --install` or `targets enable`: Nix manages the binary
and systemd service, not the CLI installer.

## Initial deployment

The dotnix lock file pins nur-packages with the `beeper-server` package
(nightly `4.3.373`). For local package changes, test with
`--override-input nur-packages path:../nur-packages` before publishing.
UM790's user must have linger enabled for operation without a GUI login.

## One-time login

On UM790 in an interactive terminal:

```sh
beeper-cli setup --remote http://127.0.0.1:23373 --target um790 --email YOUR_EMAIL
beeper-cli status --target um790 --json
beeper-cli chats list --target um790 --limit 1
```

Complete email/device verification in the terminal, never in chat or Nix files.
Do not create a new account unintentionally if the login flow offers registration.
The CLI target is `remote` to avoid managing the already-running systemd process.
Server data lives in `~/.local/state/beeper-server` (0700). CLI credentials live
under `~/.beeper` by default. Preserve both on persistent storage and in protected
backups; never put either in the Nix store or a temporary directory.

```sh
systemctl --user status beeper-server
journalctl --user -u beeper-server
systemctl --user restart beeper-server
```

The initial test uses a transient systemd unit; it is not a reboot-persistent
deployment. Apply the Home Manager service with `nix run .#switch` or comin.
Before applying it, stop the transient unit and reload the user manager.

The binary is a nightly distribution; check actual chat retrieval, not only
process health, after updating it.

## Shared MCP endpoint

The shared MCP module points `beeper` at
`https://um790-pro.tail29d068.ts.net/v0/mcp`. On UM790-Pro, Tailscale Serve
proxies that route to the loopback Beeper Server. Keep it tailnet-only (do not
use Funnel). Grok Bot does not register this endpoint.

The endpoint requires a Beeper bearer token. Configure the token at runtime in
your MCP client; the shared URL does not supply credentials. For example, Codex
can use `bearer_token_env_var = "BEEPER_ACCESS_TOKEN"` in its `beeper` MCP server
entry. Never put the token itself in dotnix or the Nix store.

## Runtime compatibility

The UM790 service builds the pinned Beeper Server with stable nixpkgs'
`stdenv`, `stdenvNoCC`, and `autoPatchelfHook` together. The unstable glibc
2.44-57 build crashes in the ELF loader before opening the Client API port.
Keep this override until a replacement build passes both systemd startup and
authenticated chat retrieval; a successful Nix build alone is insufficient.

Ori only watches chats with unexpired MCP Events subscriptions. Check both
Beeper availability and subscription expiry when events stop. Expired callbacks
must pass the normal signed verification challenge before renewal; never extend
expiry directly in SQLite or disable the expiry check. The receiving client is
responsible for refreshing subscriptions before `refreshBefore`.
