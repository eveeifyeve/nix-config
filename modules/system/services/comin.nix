{ inputs, ... }:
let
  remotes = [
    {
      name = "origin";
      url = "https://github.com/eveeifeyve/Nix-Config.git";
      branches = {
        testing.name = "";
      };
    }
  ];
in
{
  flake-file.inputs.comin.url = "github:nlewo/comin";
  nixpkgs.overlays = [ inputs.comin.overlays.default ];

  nixos.modules.nixos = {
    imports = [ inputs.comin.nixosModules.comin ];
    services.comin = {
      enable = true;
      desktop.enable = true;
      inherit remotes;
    };
  };

  darwin.modules.base = {
    imports = [ inputs.comin.darwinModules.comin ];
    services.comin = {
      enable = true;
      inherit remotes;
    };
  };
}
