{ inputs, ... }:
{
  flake-file.inputs.nixcord.url = "github:kaylorben/nixcord";
  homeManager.modules.gui = {
    imports = [
      inputs.nixcord.homeModules.nixcord
    ];

    programs.nixcord.enable = true;
  };
}
