{ inputs, ... }: {
  flake.nixosModules.corePackages =
    { pkgs, ... }:
    let
      system = pkgs.stdenv.hostPlatform.system;
      curseforge = pkgs.callPackage (inputs.curseforge + "/nix/package.nix") {
        inherit (inputs.curseforge) appimage;
      };
      _9router = pkgs.callPackage ../../packages/9router/package.nix { };
    in
    {
      nixpkgs.config.allowUnfree = true;

      # Antigravity downloads its native `agy` backend outside the Nix store.
      # nix-ld provides the loader expected by that generic Linux binary.
      programs.nix-ld.enable = true;

      environment.systemPackages = with pkgs; [
        git
        gh
        spring-boot-cli
        androidStudioPackages.dev
        manim
        manim-slides
        claude-code
        _9router
        mcp-nixos
        antigravity-cli
        antigravity-ide
        obsidian

        bitwarden-desktop
        bitwarden-cli
        nautilus
        vesktop
        kdePackages.okular
        foliate
        telegram-desktop
        localsend
        kdePackages.kdenlive

        hydralauncher
        heroic

        mpv
        file-roller
        btop

        kora-icon-theme
        bibata-cursors
        wl-clipboard
        cliphist
        xwayland-satellite
        zip
        gnutar
        gtk3
        gtk4
        adw-gtk3
        libsForQt5.qt5ct
        qt6Packages.qt6ct
        wezterm
        inotify-tools
        fastfetch
        curseforge
      ];
    };
}
