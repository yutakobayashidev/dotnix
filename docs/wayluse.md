# Wayluse

The desktop profile enables `my.programs.wayluse.enable` on Linux. The feature installs [Wayluse](https://github.com/nakasyou/wayluse) from its flake input, runs `wayluse daemon -q` as the `wayluse.service` systemd user unit bound to `graphical-session.target`, and registers the upstream `wayluse` agent skill from the same revision. The NixOS desktop profile keeps the AT-SPI accessibility bus enabled for accessibility trees.

Check the daemon from inside the graphical session:

```bash
systemctl --user status wayluse.service
wayluse display
wayluse launch -- <app-command>
wayluse list
```

Do not use `wayluse service install`; it writes a mutable unit under `~/.config/systemd/user` with a store path that becomes stale after upgrades.

When Chromium is enabled, the feature also installs the signed Wayluse browser extension from the `extension@0.2.0` GitHub release and the `com.wayluse.browser` native messaging host, which runs `wayluse browser-host`. The extension can then expose Chromium tabs to the daemon as `tab:<id>` surfaces; check them with `wayluse surfaces`. The extension has broad permissions, including `debugger` and access to all URLs. Firefox is not supported because the extension depends on Chrome's `debugger` API. Update the extension version, URL, and hash in the feature module when a new extension release is published.

The feature module is `modules/features/super-intelligence/wayluse/default.nix`; profile defaults are in `modules/profiles/desktop.nix`. Update the pin with `nix flake update wayluse`.
