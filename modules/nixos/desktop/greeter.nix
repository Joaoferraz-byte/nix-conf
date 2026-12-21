{ self, inputs, ... }: {
  flake.nixosModules.greeter = { pkgs, lib, ... }:
    let
      clockworkTheme = pkgs.stdenv.mkDerivation {
        name = "clockwork-sddm-theme";
        src = ../../../pkgs/clockwork-sddm-theme;
        installPhase = ''
          mkdir -p $out/share/sddm/themes/clockwork
          cp -aR $src/* $out/share/sddm/themes/clockwork/
        '';
      };
      sddmDependencies = with pkgs.kdePackages; [
        qt5compat
        qtdeclarative
        qtmultimedia
        qtsvg
        qtvirtualkeyboard
      ];
    in {
      services.displayManager.sddm = {
        enable = true;
        wayland.enable = true;
        theme = "clockwork";
        extraPackages = sddmDependencies ++ [ pkgs.bibata-cursors ];
        settings = {
          Theme = {
            CursorTheme = "Bibata-Modern-Classic";
          };
        };
      };
      environment.systemPackages = [
        clockworkTheme
        pkgs.bibata-cursors
      ];

      services.accounts-daemon.enable = true;
    };
}
