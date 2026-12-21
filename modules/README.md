# NixOS and Home Manager modules

This directory contains the evaluated NixOS and flake-parts modules for the repository. The root [README](../README.md) describes the user-facing workflow, while [ARCHITECTURE.md](../ARCHITECTURE.md) records broader architectural decisions and validation rules.

| Path | Responsibility |
|---|---|
| `flake/` | flake-parts definitions, checks and devShells. |
| `nixos/` | Reusable NixOS modules grouped by domain (`core/`, `desktop/`, `development/`, `hardware/`, `security/`, `virtualization/`). |
| `../hosts/` | Machine composition roots (`latitude`, `my-machine`, `common/desktop.nix`), hardware declarations, locale and identity. |
| `../pkgs/` | Custom packages, SDDM theme (`clockwork-sddm-theme`) and local patches. |

The root `flake.nix` imports the evaluated module surface explicitly. A reusable feature must expose a stable `flake.nixosModules.<name>` or `flake.homeModules.<name>` contract at the layer where its options are evaluated.

## Shared desktop profile

`hosts/common/desktop.nix` is a composition module. It imports Home Manager, the Niri system module, the Ambxst shell integration, Stylix and NixVim. The `home/livara/` profile is split by ownership (`apps/`, `desktop/`, `services/`):

| File | Owner |
|---|---|
| `default.nix` | Thin profile entrypoint, identity, imports and stable user preferences. |
| `desktop/niri.nix` | Niri input, navigation, workspace actions, compositor policy and Ambxst lifecycle. |
| `desktop/monitors.nix` | Host-specific output rules; `myMachine` intentionally uses runtime monitor discovery. |
| `desktop/session.nix` | Session directories and user-session boundaries; shell idle/lock policy belongs to Ambxst. |
| `desktop/themes.nix` | Stylix cursor boundary, Kora icon policy and stable desktop appearance. |
| `apps/applications.nix` | Applications, XDG associations, NixVim, browser profile contracts and Xournal++ activation. |
| `services/sync.nix` | Independent Vault synchronization service and timer; wallpapers remain local Ambxst data. |

## Ambxst and visual API

Ambxst is the sole user-facing shell, started exactly once by Niri through `spawn-at-startup`. The `ambxst-conf` flake owns the pinned runtime package and mutable-runtime directory contract; `shell-conf` supplies shell-independent application adapters through `homeModules.default`. Noctalia is not imported into the active Home Manager composition.

The central theme flow is:

> Ambxst `~/.cache/ambxst/colors.json` → `ambxst-conf` semantic palette bridge → `$XDG_STATE_HOME/livara/theme/palette.dark.json` → shell-conf application adapters.

`shell-conf` owns native GTK, Qt, Firefox, Zen Browser, WezTerm, Fastfetch, btop and KDE contracts, plus formats not covered by those adapters, including Freesm Launcher, Heroic, Foliate, Xournal++, Vesktop and the Hydra export staging tree. Android Studio is installed without a repository-owned theme plugin or editor color scheme. Hydra's Appearance database remains application-owned and is not mutated by the adapter. The Livara Home Manager profile provides Nautilus and the configured desktop applications. Generated state is mutable runtime data and is never copied into the source tree.

Ambxst owns its pinned upstream runtime and capture UI; `shell-conf` contributes only shell-independent adapters. The active composition does not import a compatibility shell or a Noctalia plugin set. Plugin source is immutable; plugin settings and runtime state remain user data.

`vim-conf` owns the Nixvim editor, Markdown rendering, Mermaid/LaTeX workflow and keymaps; Nautilus owns native desktop file browsing. The `Vault` repository owns plain Markdown and Xournal++ notes; `nix-conf` owns its generic Git synchronization, while `shell-conf` supplies shared palette and application adapters without writing editor state into the Vault. Tablet presence is reported from the physical USB identity and remains separate from the driver/udev module. Battery, Bluetooth, NVIDIA, audio, portals, keyd and power profiles remain host/system responsibilities.

`stylix` is intentionally narrow: it provides the Bibata-Modern-Classic cursor and stable session variables. It is not treated as a universal application theme engine; color ownership remains centralized in Ambxst and each adapter follows its target application's documented format.

## Input and rebuild boundaries

The XKB of Niri, system locale, console keymap and keyd are separate layers. Niri applies one global XKB layout to every keyboard; `nixos/hardware/keyd.nix` owns additional shortcuts/punctuation for the external Aitek Delta TM6101. Niri owns compositor navigation and Ambxst lifecycle. The modules must not redefine the same physical key in unrelated layers without an explicit host condition.

`install.sh` owns the normal workflow. It refuses to run as root, checks Git permissions and conflict state, validates or reuses hardware, and invokes `nixos-rebuild` with the locked flake. The low-cost flake, module-parse and Niri validation gates are documented operator checks and are not silently executed by the installer. The hardware generator supports ext4 and Btrfs without formatting, repartitioning, guessing devices or changing ACPI parameters.

## Validation

The minimum gate for a feature or host change is:

```bash
git diff --check
find scripts -maxdepth 1 -type f -name '*.sh' -print0 | xargs -0 -n1 bash -n
nix-instantiate --parse home/livara/default.nix
nix-instantiate --parse home/livara/desktop/niri.nix
nix-instantiate --parse hosts/common/desktop.nix
nix build .#checks.x86_64-linux.niri-window-contract
```

Then evaluate or build each affected host on a machine with sufficient Nix store capacity:

```bash
nix eval .#nixosConfigurations.latitude.config.system.stateVersion
nix eval .#nixosConfigurations.myMachine.config.system.stateVersion
nix build .#nixosConfigurations.latitude.config.system.build.toplevel
nix build .#nixosConfigurations.myMachine.config.system.build.toplevel
```

On the real host, run `niri validate`, verify one Ambxst process and no Noctalia process, check the generated palette/application contracts, run `keyd check`, and execute the hardware/audio/portal checks. A constrained sandbox can establish syntax and graph consistency but cannot prove visual behavior, GPU capture, monitor discovery or lock/suspend behavior on physical hardware; use direct read-only commands for those checks rather than a repository-specific collector.
