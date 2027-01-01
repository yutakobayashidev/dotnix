# Documentation

### System Installation Guides

- [installer-iso.md](installer-iso.md) - Build and write the custom NixOS installer ISO
- [systems/B450M-Pro4.md](systems/B450M-Pro4.md) - NixOS installation guide
- [systems/UM790Pro.md](systems/UM790Pro.md) - NixOS installation guide
- [systems/ThinkPad-X1-Carbon-Gen13.md](systems/ThinkPad-X1-Carbon-Gen13.md) - NixOS dual-boot installation guide
- [systems/X870-Steel-Legend-WiFi.md](systems/X870-Steel-Legend-WiFi.md) - NixOS dual-boot installation guide
- [systems/X870-Steel-Legend-WiFi-WSL.md](systems/X870-Steel-Legend-WiFi-WSL.md) - NixOS-WSL installation guide
- [systems/M2-MacBook-Air.md](systems/M2-MacBook-Air.md) - nix-darwin installation guide for macOS
- [systems/Galaxy-S23FE.md](systems/Galaxy-S23FE.md) - nix-on-droid installation guide for Android
- [systems/Muse.md](systems/Muse.md) - Nix and Home Manager on the VM of Meta's Muse agent

### Operations

- [tailscale-initrd.md](tailscale-initrd.md) - Initrd ACL, enrollment rotation and SSH key preparation
- [tailnet-lock.md](tailnet-lock.md) - Tailnet Lock rollout, CI credentials and recovery
- [sunshine.md](sunshine.md) - Stream games from X870 to Moonlight clients
- [home-assistant.md](home-assistant.md) - Lapis Matter pairing, history, metrics and Restic backups
- [remote-build.md](remote-build.md) - Build B450M and ThinkPad packages on UM790 over Tailscale
- [rsshub.md](rsshub.md) - RSSHub private routes and the DISTANCE MEDIA feed
- [pocket-id.md](pocket-id.md) - Pocket ID, Cloudflare Tunnel, and account recovery
- [octo-sts.md](octo-sts.md) - Self-hosted Octo STS for short-lived GitHub App tokens in Actions
- [B450M-Pro4-HDD-service-storage.md](B450M-Pro4-HDD-service-storage.md) - B450M-Pro4 HDD service storage setup
- [B450M-Pro4-s3s.md](B450M-Pro4-s3s.md) - s3s (Splatoon 3 stats uploader) workflow
- [hermes-agent-discord.md](hermes-agent-discord.md) - Discord setup for the UM790-Pro Hermes Agent microVM

### Other

- [ctf-tools.md](ctf-tools.md) - CTF toolkit, workflows, and reference resources
- [music-workflow.md](music-workflow.md) - CD ripping and music library management

### Configuration and development

- [Hardware development templates](diy-template.md) — firmware, CAD, PCB design, printing, and project-local agent skills
- [Android development template](mobile-template.md) — Android SDK, analysis tools, and project-local agent skills

- [Configuration reference](configuration.md) — hosts, modules, and managed tools
- [Firefox](firefox.md) — bookmarks, search engines, and Parfait
- [Agent skills](agent-skills.md) — source maintenance and local development
- [Wayluse](wayluse.md) — Wayland desktop automation daemon and agent skill
- [Beeper Server](beeper-server.md)
- [GitHub authentication](github-auth.md)
- [Ghidra CLI](ghidra-cli.md)
- [Local MCP tunnel](local-mcp-tunnel.md)

## Network topology

- [Home network baseline and plan](network-investigation-2026-11-12.md) — observed topology, 5 Gbps contract, and staged router/VLAN plan
- [Experimental IPv4 router](experimental-router.md) — isolated trial, validation status, and rollback

- [Main topology](topology/main.svg)
- [Network overview](topology/network.svg)

Generate the diagrams with [nix-topology](https://github.com/oddlama/nix-topology):

```sh
nix build .#topology.x86_64-linux.config.output --out-link result
```

- [Codex account advice](codex-usage-advisor.md) — multi-account quota, expiry and Tibo forecast recommendations to Discord; no automatic switching.

- [Monitoring](monitoring.md) — unified metrics, infrastructure and room alerts, Claude/Codex telemetry, and migration.

- [UniFi Network](unifi.md) — controller on B450M-Pro4 and management access
