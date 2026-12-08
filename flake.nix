{
  description = "Stack growth in loops through *> on monad-logger's LoggingT";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      repro = pkgs: haskellPackages: pkgs.runCommand "monad-logger-repro" {
        nativeBuildInputs = [ (haskellPackages.ghcWithPackages (p: [ p.monad-logger p.transformers ])) ];
      } ''
        mkdir -p $out/bin
        ghc -O2 -rtsopts '-with-rtsopts=-K1m' -outputdir . ${./Repro.hs} -o $out/bin/monad-logger-repro
      '';

      patchedHaskellPackages = pkgs: pkgs.haskellPackages.override {
        overrides = self: super: {
          monad-logger = pkgs.haskell.lib.dontCheck (self.callCabal2nix "monad-logger" (pkgs.fetchFromGitHub {
            owner = "codedownio";
            repo = "monad-logger";
            rev = "a0ecc68003783854593deb1b591ac363f85a52ea";
            hash = "sha256-gJ0bhxuERET9Up/IFqUCLO5r8ekFQwBKTGEcbDhqPfk=";
          }) {});
        };
      };
    in {
      packages = forAllSystems (pkgs: {
        default = repro pkgs pkgs.haskellPackages;
        patched = repro pkgs (patchedHaskellPackages pkgs);
      });
    };
}
