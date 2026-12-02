{ inputs, ... }: {
  flake.nixosModules.flatpak = { ... }: {
      imports = [
        inputs.nix-flatpak.nixosModules.nix-flatpak
      ];

      services.flatpak = {
        enable = true;

        remotes = [
          {
            name = "flathub";
            location = "https://dl.flathub.org/repo/flathub.flatpakrepo";
          }
          {
            name = "flatpark";
            location = "https://dl.flatpark.org/flatpark.flatpakrepo";
          }
          {
            name = "freesmlauncher";
            location = "https://flatpak.freesmlauncher.org/freesmlauncher.flatpakrepo";
          }
        ];

        packages = [
          {
            appId = "org.vinegarhq.Sober";
            origin = "flathub";
          }
          {
            appId = "net.audiorelay.AudioRelay";
            origin = "flathub";
          }
          {
            appId = "ai.storyteller.wordcraft";
            origin = "flatpark";
          }
          {
            appId = "org.freesmlauncher.FreesmLauncher";
            origin = "freesmlauncher";
          }
          { appId = "ai.storyteller.soundcraft"; origin = "flatpark"; }
          { appId = "ai.storyteller.vectorcraft"; origin = "flatpark"; }
          { appId = "ai.storyteller.photocraft"; origin = "flatpark"; }
          { appId = "ai.storyteller.deckcraft"; origin = "flatpark"; }
          { appId = "ai.storyteller.pdfcraft"; origin = "flatpark"; }
          { appId = "ai.storyteller.designcraft"; origin = "flatpark"; }
          { appId = "ai.storyteller.effectcraft"; origin = "flatpark"; }
        ];

        # Keep declarative installs convergent without deleting unrelated apps
        # that the user installed manually (for example additional Flatpaks).
        uninstallUnmanaged = false;
        update.onActivation = true;
        update.auto.enable = false;

        overrides.global = {
          Environment = {
            XCURSOR_PATH = "/run/host/user-share/icons:/run/host/share/icons";
            XDG_DATA_DIRS = "/run/host/usr/share:/run/host/share:/var/lib/flatpak/exports/share:$HOME/.local/share/flatpak/exports/share";
          };
        };
      };
    };
}
