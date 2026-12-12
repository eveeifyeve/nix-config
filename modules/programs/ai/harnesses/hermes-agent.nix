{ inputs, ... }: {
  flake-file.inputs.hermes-agent.url = "github:NousResearch/hermes-agent";

  homeManager.modules.gui = {
    imports = [ inputs.hermes-agent.homeManagerModules.default ];

    # Desktop application instead of the CLI/TUI.
    programs.hermes-agent = {
      enable = false;
      desktop.enable = true;
    };
  };
}
