# Configuration audit — 2026-11-18

Scope: `nix-conf` composition, host builds, Home Manager activation and user-facing contracts.

## Build repair

- `axctl` was failing on inconsistent vendoring. It is now pinned as a non-flake input at upstream revision `982538d` and built by `packages/axctl/flake.nix` with `buildGoLatestModule` and vendor hash `sha256-aF1l/9CL2hV2ZLn7OGKoWLC3r/+KU/41/4DXTlEgVSc=`.
- The root flake overrides `ambxst-conf`'s nested `axctl` input so Ambxst 1.4.1 uses the repaired package. `flake.lock` records the local path input and the follows relationships.
- Both `latitude` and `myMachine` toplevels evaluate and build from the locked flake.

## Correctness fixes

- Firefox and Zen share one extension/policy definition; Zen keeps the shell `userChrome` import and Firefox additionally gets Adaptive Tab Bar Colour.
- Zen session bootstrap is one small script that seeds only a missing or invalid `zen-sessions.jsonlz4`, skips a running browser and preserves valid state. The redundant verification/reset helpers and status file were removed.
- Xournal++ activation is restored after `linkGeneration`: it seeds missing `settings.xml`, `toolbar.ini` and the fallback palette, and aligns `defaultSaveName=%F` without overwriting other UI-editable settings. It uses absolute store paths and skips writes while Xournal++ is running.
- Niri reload uses the store `niri` binary instead of relying on the activation PATH. Duplicate Zen/Neovim binds were removed.
- PipeWire now has a single RTKit owner in `commonDesktop` (`security.rtkit.enable = true`).
- Dead `libdisplay-info_0_2` and `gradience` overlays were removed. `pkgs.system` was replaced with `pkgs.stdenv.hostPlatform.system`.
- Duplicate Java, Firefox, keyd, TLP, thermald, clipboard and Xwayland packages were removed from `corePackages`/the Niri feature where the owning module already installs them.
- The stale `WLR_NO_HARDWARE_CURSORS` variable was removed from the NVIDIA host module, and the redundant `services.blueman.enable = false` line was removed from the Latitude host.
- The hardware fallback generator ignores `/dev/zram*` entries from `/proc/swaps`; zram is owned by `zramSwap`.
- WordCraft (`ai.storyteller.wordcraft`) is published by the FlatPark remote, not Flathub. The bogus app-named remote was removed and the package origin corrected to `flatpark`.

## Documentation corrections

- The Latitude uses one global Irish XKB layout for every keyboard. keyd only adds external-keyboard shortcuts/punctuation; it does not switch external keyboards to Brazilian ABNT2.
- README, architecture notes and module docs now reference Ambxst 1.4.1, the local axctl package, the Xournal++ activation contract and current validation commands.
- The obsolete Spicetify/Spotify ownership claim was removed.

## Validation performed

```bash
nix build .#nixosConfigurations.latitude.config.system.build.toplevel
nix build .#nixosConfigurations.myMachine.config.system.build.toplevel
nix build .#checks.x86_64-linux.niri-window-contract
nix flake check --no-update-lock-file
niri validate --config ~/.config/niri/config.kdl
```

Home Manager activation order was inspected in the built generation, and the Xournal++ seed/convergence script and Zen bootstrap were exercised against temporary directories. Visual behavior, hardware capture, suspend/lock and GPU paths still require validation on the physical hosts.
