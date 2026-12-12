{
  homeManager.modules.gui = {
    programs.herdr = {
      enable = true;
      # Prevent the first-run flow from rewriting the HM-managed config.toml;
      # the stylix target keys deep-merge with it.
      settings.onboarding = false;
    };

    stylix.targets.herdr.enable = true;
  };
}
