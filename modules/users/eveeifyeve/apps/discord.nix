{ lib, ... }: {
  home.gui =
    { pkgs, ... }:
    let
      wasm = pkgs.pkgsCross.wasm32-unknown-none;
      wasmStdenv = pkgs.stdenv.override { targetPlatform = wasm.stdenv.hostPlatform; };
      wasmRustPlatform = pkgs.makeRustPlatform {
        inherit (pkgs) rustc cargo;
        stdenv = wasmStdenv;
      };
    in
    {
      nixpkgs.config.allowUnfreePackages = [ "fake-mute-discord" ];

      programs.nixcord = {
        discord.phoenix = {
          clientMod = "sunbird";
          sunbird.userPlugins = {
            fake-mute = "${
              wasm.callPackage ../_packages/fake-mute-discord.nix {
                inherit (pkgs) lld;
                wasmTools = pkgs.wasm-tools;
                rustPlatform = wasmRustPlatform;
              }
            }/fake-mute.wasm";
          };
        };
        config.plugins.sunbird =
          lib.genAttrs
            [
              "game-activity-toggle" # Useful for private work
              "no-blocked-messages"
              #"native-titlebar"
              "message-logger"
              "silent-typing"
              "fake-mute"
              "fakenitro"
              "read-all"
            ]
            (_: {
              enable = true;
            });
      };
    };
}
