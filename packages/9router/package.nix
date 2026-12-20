{ pkgs, ... }:

let
  version = "0.6.3";
in
pkgs.writeShellScriptBin "9router" ''
  export NODE_OPTIONS="--max-old-space-size=4096"
  exec ${pkgs.nodejs}/bin/npx --yes --package 9router@${version} 9router "$@"
''
