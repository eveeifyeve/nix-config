{ inputs, lib, ... }: {
  flake-file.inputs.hermes-agent.url = "github:NousResearch/hermes-agent";

  # Upstream pins a single pnpmDeps hash (nix/pnpm-deps-hash, computed on
  # Linux CI); on aarch64-darwin pnpm materialises different optional deps
  # and the fixed-output check fails for every frontend consumer
  # (tui/web/webapp/desktop, and the agent bundle that embeds them).
  # Correct the hash at the fetchPnpmDeps seam, which upstream's lib.nix
  # auto-discovers via callPackage, so all of them pick it up.
  # Drop this once upstream hashes per-platform.
  nixpkgs.overlays = [
    (_final: prev: {
      fetchPnpmDeps = lib.makeOverridable (
        args:
        prev.fetchPnpmDeps (
          args
          //
            lib.optionalAttrs
              ((args.pname or null) == "hermes-agent" && prev.stdenv.hostPlatform.system == "aarch64-darwin")
              {
                hash = "sha256-3SikeidJH6lIOpni6QpL/5zg8ttYnU5B/nB/uqzjb4Y=";
              }
        )
      );
    })
  ];

  homeManager.modules.gui =
    { pkgs, lib, ... }:
    let
      # Rebuild the agent package with this flake's pkgs so the overlay
      # above reaches upstream's internal lib.nix; upstream's own
      # package is built with unpatched pkgs. Mirrors upstream
      # nix/packages.nix (`minimal` plus the `full` dependency groups).
      # Set at the services level so BOTH the service units and the
      # desktop backend (via programs.hermes-agent.package's default,
      # effectivePackage = services package + extraPythonPackages)
      # build with the patched pkgs, making the fetchPnpmDeps overlay
      # reach upstream's lib.nix on both paths.
      customPackage =
        let
          pmPackages = lib.filterAttrs (_: lib.isDerivation) (
            pkgs.callPackage (inputs.hermes-agent + "/nix/pm-packages.nix") { }
          );
          minimal = pkgs.callPackage (inputs.hermes-agent + "/nix/hermes-agent.nix") {
            inherit (inputs.hermes-agent.inputs) uv2nix pyproject-nix pyproject-build-systems;
            inherit pmPackages;
            rev = inputs.hermes-agent.rev or null;
            branch = null;
            dirty = false;
            lastModified = inputs.hermes-agent.lastModified or null;
            extraDependencyGroups = [ ];
          };
        in
        minimal.override (_prev: {
          defaultDependencyGroups = [
            "anthropic"
            "azure-identity"
            "bedrock"
            "daytona"
            "edge-tts"
            "exa"
            "fal"
            "feishu"
            "firecrawl"
            "messaging"
            "modal"
            "parallel-web"
            "tts-premium"
            "vercel"
            "voice"
          ]
          ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
            "matrix"
            "matrix-e2ee"
          ];
        });
    in
    {
      imports = [ inputs.hermes-agent.homeManagerModules.default ];

      config = lib.mkIf (!pkgs.stdenv.hostPlatform.isDarwin) {
        programs.hermes-agent = {
          # Desktop application instead of the CLI/TUI.
          enable = false;
          desktop.enable = true;
        };

        services.hermes-agent.package = lib.mkIf (
          pkgs.stdenv.hostPlatform.system == "aarch64-darwin"
        ) customPackage;
      };
    };
}
