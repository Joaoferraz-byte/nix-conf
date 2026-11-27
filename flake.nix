{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";

    # Upstream axctl ships an outdated vendor hash, so ambxst builds from
    # this local wrapper until the fix is available upstream.
    axctl-src = {
      url = "github:Axenide/axctl/982538d5f2257adeaf17880b7a7309c057f868e7";
      flake = false;
    };

    axctl = {
      url = "path:./packages/axctl";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.axctl-src.follows = "axctl-src";
    };
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=v0.7.0";

    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    biblio-ai = {
      url = "github:joaoferraz4986-dot/biblio-ai";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    vim-conf = {
      url = "github:Joaoferraz-byte/vim-conf";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    shell-conf = {
      url = "github:Joaoferraz-byte/shell-conf";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    ambxst-conf = {
      url = "github:Joaoferraz-byte/ambxst-conf";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.ambxst.inputs.axctl.follows = "axctl";
    };

    xournal-conf = {
      url = "github:Joaoferraz-byte/xournal-conf";
      flake = false;
    };

    study-planner = {
      url = "github:Joaoferraz-byte/livara-study-planner";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvim.follows = "vim-conf/nixvim";

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mesa-tomate-driver = {
      url = "github:Joaoferraz-byte/mesa-tomate-driver";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    curseforge = {
      url = "github:spitfire05/curseforge-appimage-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{ self, ... }:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        inputs.home-manager.flakeModules.home-manager
        ./modules/parts.nix
        ./modules/features/appimage.nix
        ./modules/features/audiorelay.nix
        ./modules/features/desktop-portals.nix
        ./modules/features/development.nix
        ./modules/features/embedded.nix
        ./modules/features/languages
        ./modules/features/firejail.nix
        ./modules/features/flatpak.nix
        ./modules/features/greeter.nix
        ./modules/features/niri.nix
        ./modules/features/keyd.nix
        ./modules/features/nvidia.nix
        ./modules/features/system-hardening.nix
        ./modules/features/containers.nix
        ./modules/features/virtualization.nix
        ./modules/packages/core-packages.nix
        ./modules/hosts/common-desktop.nix
        ./modules/hosts/my-machine
        ./modules/hosts/latitude
      ];

      perSystem =
        { system, ... }:
        let
          pkgs = import inputs.nixpkgs {
            inherit system;
            config.allowUnfree = true;
            overlays = [
              (final: prev: {
                curseforge = inputs.curseforge.packages.${system}.curseforge;
              })
            ];
          };
        in
        {
          _module.args.pkgs = pkgs;
          checks.niri-window-contract = pkgs.runCommand "livara-niri-window-contract" { } ''
            config=${./home/livara/niri.nix}
            grep -Fq 'prefer-no-csd' "$config"
            grep -Fq 'default-column-width { proportion 0.5; }' "$config"
            grep -Fq 'match app-id=r#"^com\.github\.xournalpp\.xournalpp$"#' "$config"
            grep -Fq 'open-maximized-to-edges true' "$config"
            grep -Fq 'open-fullscreen false' "$config"
            grep -Fq 'geometry-corner-radius 12' "$config"
            if grep -Fq 'geometry-corner-radius 0' "$config" || grep -Fq 'clip-to-geometry false' "$config"; then
              exit 1
            fi
            grep -Fq 'match app-id=r#"^org\.wezfurlong\.wezterm$"#' "$config"
            grep -Fq 'default-window-height { proportion 1.0; }' "$config"
            grep -Fq 'match app-id=r#"^org\.vinegarhq\.Sober$"#' "$config"
            grep -Fq 'offset 3.0' "$config"
            grep -Fq 'spawn-at-startup "''${startAmbxst}/bin/livara-start-ambxst"' "$config"
            grep -Fq 'include optional=true "''${config.xdg.configHome}/niri/axctl.generated.kdl"' "$config"
            grep -Fq 'Mod+Shift+S repeat=false { spawn "ambxst" "run" "screenshot"; }' "$config"
            grep -Fq 'Mod+Shift+L repeat=false { spawn "ambxst" "run" "lens"; }' "$config"
            grep -Fq 'Mod+Shift+W repeat=false { spawn "ambxst" "run" "wallpapers"; }' "$config"
            grep -Fq 'playerctl' ${./modules/features/niri.nix}
            ! grep -Eiq 'noctalia|run" "ocr|run" "qr' "$config"
            if grep -Fq 'open-maximized true' "$config" || grep -Eiq 'initial_cols|initial_rows' "$config"; then
              exit 1
            fi
            xournal_settings=${inputs.xournal-conf}/xournalpp/settings.xml
            hardening=${./modules/features/system-hardening.nix}
            latitude=${./modules/hosts/latitude/configuration.nix}
            my_machine=${./modules/hosts/my-machine/configuration.nix}
            themes=${./home/livara/themes.nix}
            stylix=${./home/livara/stylix.nix}
            audiorelay=${./modules/features/audiorelay.nix}
            home_module=${./home/livara/home.nix}
            xournal_sync=${./scripts/sync-xournalpp-config.sh}
            applications=${./home/livara/applications.nix}
            grep -Fq 'name="menubarVisible" value="false"' "$xournal_settings"
            grep -Fq 'name="defaultViewModeAttributes" value="showToolbar,showSidebar"' "$xournal_settings"
            grep -Fq 'system.stateVersion = "26.05"' "$latitude"
            grep -Fq 'system.stateVersion = "26.05"' "$my_machine"
            ! grep -Fq 'services.tlp.pd' "$latitude"
            grep -Fq 'gtk4.enable = false;' "$themes"
            grep -Fq 'stylix.targets.gtk.enable = false;' "$stylix"
            grep -Fq 'stylix.targets.qt.enable = false;' "$stylix"
            ! grep -Fq 'open,openat' "$hardening"
            ! grep -Fq '"livara"' "$hardening" || exit 1
            ! grep -Fq 'NOPASSWD' "$hardening" || exit 1
            grep -Fq 'default = false;' "$audiorelay"
            grep -Fq '$DRY_RUN_CMD mkdir -p' "$home_module"
            grep -Fq 'xdg.configFile."xournalpp/.livara-managed"' "$applications"
            grep -Fq 'entryAfter [ "linkGeneration" ]' "$applications"
            grep -Fq 'required_files=(settings.xml toolbar.ini)' "$xournal_sync"
            grep -Fq 'optional_files=(palettes/livara.gpl default_template.tex)' "$xournal_sync"
            grep -Fq 'userChrome = firefoxProfileUserChrome;' "$applications"
            grep -Fq '"org.gtk.WidgetFactory4"' "$applications"
            grep -Fq '"org.gtk.PrintEditor4"' "$applications"
            grep -Fq '"org.gtk.Shaper"' "$applications"
            grep -Fq 'exec = "jupyter-lab %f"' "$applications"
            ! grep -Fq 'name = "Brandia"' "$applications" || exit 1
            ! grep -Fq 'include optional=true "''${home}/.config/niri/axctl.generated.kdl"' "$config" || exit 1
            grep -Fq ':(glob)**/*.md' ${./home/livara/sync.nix}
            if grep -Fq 'git} -C "$directory" add -A' ${./home/livara/sync.nix}; then
              exit 1
            fi
            bash -n ${./scripts/sync-xournalpp-config.sh}
            touch "$out"
          '';
          devShells.default = pkgs.mkShell {
            packages = with pkgs; [
              btrfs-progs
              dmidecode
              git
              kmod
              lshw
              nix
              nixos-install-tools
              nixos-rebuild
              pciutils
              usbutils
              util-linux
            ];
            shellHook = ''
              export NIX_CONFIG="''${NIX_CONFIG:-}
              experimental-features = nix-command flakes"
            '';
          };

          devShells.c-cpp = pkgs.mkShell {
            packages = with pkgs; [
              gcc
              binutils
              clang
              clang-tools
              cmake
              meson
              ninja
              gnumake
              pkg-config
              gdb
              lldb
              cppcheck
              bear
              valgrind
              strace
            ];
            shellHook = ''
              export CC="''${CC:-gcc}"
              export CXX="''${CXX:-g++}"
              export CMAKE_GENERATOR="''${CMAKE_GENERATOR:-Ninja}"
            '';
          };

          devShells.python = pkgs.mkShell {
            packages = with pkgs; [
              python3
              uv
              ruff
              pyright
              python3Packages.jupyterlab
            ];
            shellHook = ''
              export VIRTUAL_ENV="''${VIRTUAL_ENV:-$PWD/.venv}"
              if [ ! -d "$VIRTUAL_ENV" ]; then
                uv venv "$VIRTUAL_ENV" --python ${pkgs.python3}/bin/python3
              fi
              export PATH="$VIRTUAL_ENV/bin:$PATH"
              export PYTHONDONTWRITEBYTECODE=1
              export UV_LINK_MODE=copy
            '';
          };

          devShells.science = pkgs.mkShell {
            packages = with pkgs; [
              python3
              python3Packages.manim
              texliveBasic
              imagemagick
            ];
            shellHook = ''
              export MPLBACKEND="''${MPLBACKEND:-Agg}"
              export TEXMFHOME="''${TEXMFHOME:-$PWD/.texmf}"
            '';
          };

          devShells.java = pkgs.mkShell {
            packages = with pkgs; [
              jdk21
              maven
              gradle
              spring-boot-cli
              lombok
            ];
            shellHook = ''
              export JAVA_HOME="${pkgs.jdk21}"
              export MAVEN_OPTS="''${MAVEN_OPTS:--Xmx1g -Dfile.encoding=UTF-8}"
              export GRADLE_USER_HOME="''${GRADLE_USER_HOME:-$PWD/.gradle}"
            '';
          };

          devShells.node = pkgs.mkShell {
            packages = with pkgs; [
              nodejs
              pnpm
              yarn
              typescript
              typescript-language-server
            ];
            shellHook = ''
              export COREPACK_HOME="''${COREPACK_HOME:-$PWD/.corepack}"
              export npm_config_cache="''${npm_config_cache:-$PWD/.npm-cache}"
              export PNPM_HOME="''${PNPM_HOME:-$PWD/.pnpm}"
              export PATH="$PNPM_HOME:$PATH"
            '';
          };

          devShells.rust = pkgs.mkShell {
            packages = with pkgs; [
              rustc
              cargo
              rust-analyzer
              rustfmt
              clippy
              pkg-config
              openssl
            ];
            shellHook = ''
              export CARGO_HOME="''${CARGO_HOME:-$PWD/.cargo}"
              export RUSTUP_HOME="''${RUSTUP_HOME:-$PWD/.rustup}"
              export CARGO_TARGET_DIR="''${CARGO_TARGET_DIR:-$PWD/target}"
            '';
          };

          devShells.go = pkgs.mkShell {
            packages = with pkgs; [
              go
              gopls
              delve
              gotools
              golangci-lint
            ];
            shellHook = ''
              export GOPATH="''${GOPATH:-$PWD/.go}"
              export GOMODCACHE="''${GOMODCACHE:-$PWD/.gomodcache}"
              export GOCACHE="''${GOCACHE:-$PWD/.gocache}"
              export PATH="$GOPATH/bin:$PATH"
            '';
          };

          devShells.docker = pkgs.mkShell {
            packages = with pkgs; [
              docker
              docker-compose
              docker-buildx
              lazydocker
            ];
            shellHook = ''
              if [ -z "''${DOCKER_HOST:-}" ] && [ -S "$XDG_RUNTIME_DIR/docker.sock" ]; then
                export DOCKER_HOST="unix://$XDG_RUNTIME_DIR/docker.sock"
              fi
              docker context ls >/dev/null 2>&1 || true
            '';
          };

          devShells.embedded = pkgs.mkShell {
            packages = with pkgs; [
              gcc-arm-embedded
              cmake
              ninja
              gdb
              arduino-cli
              avrdude
              dfu-util
              openocd
              platformio
              probe-rs-tools
              stlink
            ];
          };
        };
    };
}
