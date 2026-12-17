{
  homeManager.modules.gui = { config, ... }: {
    programs.nixcord.discord.electron = {
      enable = true;
      settings.arRPC = builtins.elem config.programs.discord.electron.clientMod [
        "vesktop"
        "equibop"
      ];
    };
  };
}
