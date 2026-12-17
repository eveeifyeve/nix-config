{
  nixpkgs.config.allowUnfreePackages = [
    "discord-phoenix"
    "discord-phoenix-unwrapped"
    "insert-dylib"
  ];

  homeManager.modules.gui = {
    programs.nixcord.discord.phoenix.enable = true;
  };
}
