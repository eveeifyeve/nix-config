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

      # Hermes: OpenCode Go provider for the desktop app. Enabling the
      # service only manages config.yaml/.env on activation here: gateway
      # and backend stay off (their defaults), so the desktop app spawns
      # its own backend against the managed config.
      services.hermes-agent = {
        enable = true;
        settings.model = {
          provider = "opencode-go";
          default = "muse-spark-1.3-contributor";
        };
        environmentFiles = [
          hmArgs.config.sops.templates."hermes-opencode-go-env".path
        ];
      };

      sops.templates."hermes-opencode-go-env".content = ''
        OPENCODE_GO_API_KEY=${hmArgs.config.sops.placeholder."opencode-go-apikey-eveeifyeve"}
      '';
    };
}
