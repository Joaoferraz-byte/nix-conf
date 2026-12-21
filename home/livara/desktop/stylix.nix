# With home-manager.useGlobalPkgs, HM shares the NixOS package set. Stylix's
# NixOS module already applies its overlays there, so re-enabling the overlay
# injection in HM would define `nixpkgs.*` twice. Keep HM theming derived from
# the system config and let the global packages provide the themed packages.
{
  stylix.overlays.enable = false;
  stylix.targets.gtk.enable = false;
  stylix.targets.qt.enable = false;
}
