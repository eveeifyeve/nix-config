{
  home.gui =
    hmArgs@{ pkgs, ... }:
    {
      sops.secrets.opencode-go-apikey-eveeifyeve.sopsFile = ./secrets/opencode-go-apikey;

      home.file.".omp/agent/models.yml".source = (pkgs.formats.yaml { }).generate "models.yml" {
        providers.opencode-go.apiKey = "!cat ${hmArgs.config.sops.secrets.opencode-go-apikey-eveeifyeve.path}";
      };

      programs.omp.settings = {
        theme.dark = "dark-catppuccin"; # TODO: switch to stylix once added a pr.
        computer.enable = true;
        github.enable = true;
        modelRoles = {
          default = "opencode-go/muse-ember-1.1-free:max";
          glm = "opencode-go/glm-5.3-flash:max";
          open-compact = "opencode-go/muse-spark-1.3-contributor:max";
          open = "opencode-go/muse-spark-1.3-contributor:xhigh";
        };
      };
    };
}
