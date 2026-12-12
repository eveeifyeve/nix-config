{
  homeManager.modules.gui =
    { pkgs, ... }:
    {
      # Desktop app instead of the herdr TUI (`programs.herdr` / `pkgs.herdr`)
      # and the Ghostty + zellij pairing it replaces.
      home.packages = [ pkgs.herdr-desktop ];
    };
}
