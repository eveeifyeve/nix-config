{
  homeManager.modules.gui = {
    # Herdr desktop app (HM module also installs herdr-core, the terminal
    # daemon behind it), replacing the Ghostty + zellij pairing. Both Herdr
    # programs (this app and the `programs.herdr` TUI in `tools/herdr.nix`)
    # are installed and Stylix-themed; this app remains the Alt+T launch
    # target in `tiling.nix`.
    programs.herdr.desktop.enable = true;

    stylix.targets.herdr-app = {
      enable = true;
      # Package-managed GUI builds must not self-update.
      settings.updates = "off";
    };
  };
}
