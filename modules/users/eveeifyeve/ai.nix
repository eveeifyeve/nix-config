{
  home.gui =
    hmArgs@{ pkgs, lib, ... }:
    let
      # phone-harness: drives the real phone (iPhone via iPhone Mirroring on
      # macOS; never through Herdr) from a Hermes-native plugin. One pinned
      # source feeds both the directory plugin and its Python package.
      phoneHarnessSrc = pkgs.fetchFromGitHub {
        owner = "phone-harness";
        repo = "phone-harness";
        rev = "549d300e317a76ec8f493600cb04c69ba4f9d97d";
        hash = "sha256-pvB1jcJeAXx2SHktOyV1byMASEnjUa3uodBSx00it2Q=";
      };
      # Built with hermes' own interpreter set, as upstream's
      # extraPythonPackages example prescribes, so the sealed venv and this
      # package always share a Python.
      hermesPythonPkgs = hmArgs.config.services.hermes-agent.package.python.pkgs;
      # pyobjc-framework-Vision is absent from hermes' sealed uv2nix set
      # (and from nixpkgs); its CoreML dependency, which Vision imports
      # unconditionally, is absent too. Build both from their PyPI sdists
      # at the version hermes ships for the other frameworks (pyobjc-core),
      # following nixpkgs' pyobjc-framework-* recipe. fetchPypi needs the
      # lowercase_underscore dist name: the hyphenated source path 404s.
      mkPyobjcFramework =
        {
          pname,
          distPname,
          hash,
          dependencies,
        }:
        let
          version = hermesPythonPkgs.pyobjc-core.version;
        in
        hermesPythonPkgs.buildPythonPackage {
          inherit pname version;
          src = pkgs.fetchPypi {
            pname = distPname;
            inherit version hash;
          };
          format = "pyproject";
          build-system = [
            hermesPythonPkgs.setuptools
            hermesPythonPkgs.wheel
          ];
          buildInputs = [ pkgs.darwin.libffi ];
          nativeBuildInputs = [ pkgs.darwin.DarwinTools ];
          inherit dependencies;
          env.NIX_CFLAGS_COMPILE = toString [
            "-I${pkgs.darwin.libffi.dev}/include"
            "-Wno-error=unused-command-line-argument"
          ];
          postPatch = ''
            substituteInPlace pyobjc_setup.py \
              --replace-fail /usr/bin/sw_vers sw_vers \
              --replace-fail /usr/bin/xcrun xcrun
          '';
          pythonImportsCheck = [ (lib.removePrefix "pyobjc-framework-" pname) ];
        };
      pyobjcFrameworkCoreML = mkPyobjcFramework {
        pname = "pyobjc-framework-CoreML";
        distPname = "pyobjc_framework_coreml";
        hash = "sha256-thEvdxSV6vx9u+H9F/5eiaoxW+CcLuziLqSmjhvCRN4=";
        dependencies = [
          hermesPythonPkgs.pyobjc-core
          hermesPythonPkgs.pyobjc-framework-Cocoa
        ];
      };
      pyobjcFrameworkVision = mkPyobjcFramework {
        pname = "pyobjc-framework-Vision";
        distPname = "pyobjc_framework_vision";
        hash = "sha256-46ZpcyTwBPV8MsZEnjYOHRXaqY28pF+F8uB/nBf+9ZM=";
        dependencies = [
          hermesPythonPkgs.pyobjc-core
          hermesPythonPkgs.pyobjc-framework-Cocoa
          hermesPythonPkgs.pyobjc-framework-Quartz
          pyobjcFrameworkCoreML
        ];
      };
      phoneHarness = hermesPythonPkgs.buildPythonPackage {
        pname = "phone-harness";
        version = "0.3.3";
        src = phoneHarnessSrc;
        format = "pyproject";
        build-system = [ hermesPythonPkgs.hatchling ];
        dependencies = lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
          hermesPythonPkgs.pyobjc-framework-Quartz
          pyobjcFrameworkVision
          hermesPythonPkgs.pyobjc-framework-Cocoa
          hermesPythonPkgs.pyobjc-framework-ApplicationServices
        ];
      };
      # extraPlugins needs plugin.yaml + __init__.py at the package root;
      # upstream keeps the Hermes plugin in integrations/hermes/.
      phoneHarnessPlugin = pkgs.runCommand "phone-harness" { } ''
        mkdir -p $out
        cp -r ${phoneHarnessSrc}/integrations/hermes/. $out/
      '';
    in
    lib.mkMerge [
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
            # Primary interactive coding, multi-file debugging, and planning (Pareto-optimal default)
            default = "opencode-go/deepseek-v4.1-flash:high";
            plan = "opencode-go/deepseek-v4.1-flash:high";

            # Subagents and routine/mechanical/lightweight tasks (high throughput, compact reasoning)
            task = "opencode-go/deepseek-v4.1-flash:low";
            smol = "opencode-go/deepseek-v4.1-flash:low";
            tiny = "opencode-go/deepseek-v4.1-flash:low";
            commit = "opencode-go/deepseek-v4.1-flash:low";

            # Hard, short-context escalations (algorithms, concurrency/type bugs, advisor/slow checks)
            slow = "opencode-go/deepseek-v4.1-flash:max";
            advisor = "opencode-go/deepseek-v4.1-flash:max";
          };
        };
      }
      (lib.mkIf (!pkgs.stdenv.hostPlatform.isDarwin) {
        sops.secrets.hermes-ntfy-env-eveeifyeve.sopsFile = ./secrets/hermes-ntfy-env;

        # Hermes: OpenCode Go provider for the desktop app, plus the phone
        # (iPhone Mirroring), GitHub (gh) and Herdr-desktop (hc/herdr-app)
        # tools, and the ntfy gateway for inbound messages. The gateway
        # service runs the ntfy platform and the cron ticker; the desktop
        # app spawns its own backend against the same managed config.
        services.hermes-agent = {
          enable = true;
          gateway.enable = true;
          extraPackages = [
            pkgs.gh
            pkgs.herdr-desktop
            pkgs.herdr-core
          ];
          extraPlugins = [ phoneHarnessPlugin ];
          extraPythonPackages = [ phoneHarness ];
          settings = {
            model = {
              provider = "opencode-go";
              default = "deepseek-v4.1-flash";
            };

            # 2. Default Reasoning Effort (Pareto-optimal default for interactive coding & planning)
            agent = {
              reasoning_effort = "high";
            };

            # 3. Subagents (delegate_task) — kept on low for parallel efficiency & lean context
            delegation = {
              provider = "opencode-go";
              model = "deepseek-v4.1-flash";
              reasoning_effort = "low";
            };

            # 4. Auxiliary Background Tasks — pinned to opencode-go to protect the shared quota pool
            auxiliary = {
              compression = {
                provider = "opencode-go";
                model = "deepseek-v4.1-flash";
                reasoning_effort = "low";
              };
              title_generation = {
                provider = "opencode-go";
                model = "deepseek-v4.1-flash";
                reasoning_effort = "none";
              };
              approval = {
                provider = "opencode-go";
                model = "deepseek-v4.1-flash";
                reasoning_effort = "none";
              };
            };

            # 5. Context Compression — triggers early to stay clear of the ~150k token Go relay limit
            compression = {
              enabled = true;
              threshold = 0.50;
              threshold_tokens = 110000;
              tail_mode = "lean";
            };

            # Bundled ntfy platform plugin: subscribes to NTFY_TOPIC (see the
            # hermes-ntfy-env template below). No other messaging platform.
            platforms.ntfy.enabled = true;
            # Approvals stay on: classifier_auto_run defaults to false.
            plugins.enabled = [ "phone-harness" ];
          };
          environmentFiles = [
            hmArgs.config.sops.templates."hermes-opencode-go-env".path
            hmArgs.config.sops.templates."hermes-ntfy-env".path
          ];
        };

        sops.templates."hermes-opencode-go-env".content = ''
          OPENCODE_GO_API_KEY=${hmArgs.config.sops.placeholder."opencode-go-apikey-eveeifyeve"}
        '';

        # Whole-file secret: NTFY_TOPIC=... + NTFY_SERVER_URL=https://ntfy.sh.
        sops.templates."hermes-ntfy-env".content = ''
          ${hmArgs.config.sops.placeholder."hermes-ntfy-env-eveeifyeve"}
        '';
      })
    ];
}
