{ curseforge, ... }: {
  flake.nixosModules.corePackages =
    { pkgs, ... }:
    let
    in
    {
      nixpkgs.config.allowUnfree = true;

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
