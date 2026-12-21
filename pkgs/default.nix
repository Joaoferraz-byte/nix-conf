{
  perSystem = { pkgs, ... }: {
    packages._9router = pkgs.callPackage ./9router/package.nix { };
    packages.clockwork-sddm-theme = pkgs.stdenv.mkDerivation {
      name = "clockwork-sddm-theme";
      src = ./clockwork-sddm-theme;
      installPhase = ''
        mkdir -p $out/share/sddm/themes/clockwork
        cp -aR $src/* $out/share/sddm/themes/clockwork/
      '';
    };
  };
}
