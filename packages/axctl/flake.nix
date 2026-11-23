{
  description = "axctl built from the pinned upstream source with a corrected vendor hash";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    axctl-src = {
      url = "github:Axenide/axctl";
      flake = false;
    };
  };

  outputs =
    { self, nixpkgs, axctl-src }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
        in
        {
          default = pkgs.buildGoLatestModule {
            pname = "axctl";
            version = "0.0.21";
            src = axctl-src;
            subPackages = [ "." ];
            ldflags = [
              "-X"
              "main.Version=0.0.21"
            ];
            vendorHash = "sha256-aF1l/9CL2hV2ZLn7OGKoWLC3r/+KU/41/4DXTlEgVSc=";
            meta.mainProgram = "axctl";
          };
        }
      );
    };
}
