{ self, inputs, ... }:
{
  imports = [
    ./configuration.nix
    ./hardware.nix
  ];

  flake.nixosConfigurations.latitude = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = { inherit inputs self; };
    modules = [
      {
        # Niri exposes a single global XKB layout. Both the built-in and
        # external keyboards use Irish; keyd only adds external-keyboard
        # punctuation and shortcut mappings.
        desktop.profile.keyboardLayout = "ie";
        desktop.profile.keyboardVariant = "";
        desktop.profile.consoleKeyMap = "ie";
        desktop.profile.monitorProfile = "latitude";
        desktop.profile.studyPlanner = true;

        nixpkgs.config.allowUnfree = true;
      }
      self.nixosModules.commonDesktop
      self.nixosModules.development
      self.nixosModules.developmentEmbedded
      self.nixosModules.developmentLanguages
      self.nixosModules.containers
      self.nixosModules.latitudeConfiguration
      inputs.mesa-tomate-driver.nixosModules.default
    ];
  };
}
