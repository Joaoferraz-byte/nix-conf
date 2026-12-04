{ pkgs, ... }:

let
  version = "0.5.123";
in
pkgs.stdenv.mkDerivation {
  pname = "9router";
  inherit version;

  src = pkgs.fetchFromGitHub {
    owner = "decolua";
    repo = "9router";
    rev = "v${version}";
    sha256 = "sha256-b8k96jsSgAlPosSPclRfHFBY2zjhMDqdrjLBIKzjgG4=";
  };

  nativeBuildInputs = [ pkgs.nodejs ];

  buildPhase = "npm install --prefer-offline";
  installPhase = ''
    mkdir -p $out/bin
    cp -r node_modules/.bin/9router $out/bin/9router
    chmod +x $out/bin/9router
  '';

  meta.mainProgram = "9router";
}
