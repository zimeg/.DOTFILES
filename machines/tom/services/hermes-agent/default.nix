# https://github.com/NousResearch/hermes-agent
{ config, options, pkgs, ... }:
{
  services.hermes-agent = {
    enable = true;
    addToSystemPackages = true;
    group = "hermes";
    user = "hermes";
    workingDirectory = "/var/lib/hermes/workspace";
    documents = {
      "AGENTS.md" = ./AGENTS.md;
    };
    environmentFiles = [
      config.sops.secrets."hermes/env".path
    ];
    extraPackages = [
      pkgs.claude-code # https://github.com/anthropics/claude-code
      pkgs.curl # https://github.com/curl/curl
      pkgs.fd # https://github.com/sharkdp/fd
      pkgs.gh # https://github.com/cli/cli
      pkgs.git # https://github.com/git/git
      pkgs.jq # https://github.com/jqlang/jq
      pkgs.ripgrep # https://github.com/BurntSushi/ripgrep
      pkgs.sops # https://github.com/getsops/sops
    ];
    extraPlugins = [
      (pkgs.runCommand "advanced-delegation" {
        src = pkgs.fetchFromGitHub {
          owner = "NousResearch";
          repo = "hermes-official-plugins";
          rev = "a2cd37a61a887b9f82125be046bb7e096e349610";
          hash = "sha256-qf8kYy+2cY9/fK4lZZkymNTcrUxJ9PZukwF5b2MdlOo=";
        };
      } ''
        cp -r "$src/advanced-delegation" "$out"
      '')
    ];
    hermesHomeFiles = {
      "SOUL.md" = ./SOUL.md;
    };
    # Advanced Delegation requires Hermes >= 0.22.5. Use a verified release floor
    # while the upstream Nix package still reports the placeholder 0.0.0.
    package =
      let
        upstream = options.services.hermes-agent.package.default;
      in
      if upstream.version == "0.0.0" then
        upstream.override { version = "0.23.0"; }
      else
        upstream;
    settings = {
      model = {
        default = "gpt-6.2-sol";
        provider = "openai-api";
      };
      fallback_providers = [
        {
          model = "claude-opus-5-5";
          provider = "anthropic";
        }
        {
          model = "gemma4:26b";
          provider = "ollama";
        }
      ];
      # https://hermes-agent.nousresearch.com/docs/user-guide/features/browser
      browser = {
        executable_path = "${pkgs.chromium}/bin/chromium";
        user_data_dir = "/var/lib/hermes/.hermes/browser";
      };
      # https://hermesagent.com/marketplace/advanced-delegation
      delegation = {
        backend = "model_map";
        backends = {
          model_map = {
            options = [
              {
                description = "Design architecture and implementation plans. Compare tradeoffs and define verification steps; leave code changes to the code route.";
                model = "gpt-6.3-astra";
                name = "architect";
                provider = "openai-api";
              }
              {
                description = "Implement scoped code changes and run relevant tests. Follow the architecture plan when one is provided.";
                model = "claude-opus-5-5";
                name = "code";
                provider = "anthropic";
                reasoning_effort = "high";
              }
            ];
          };
        };
      };
      # https://hermes-agent.nousresearch.com/docs/user-guide/messaging/slack
      platforms.slack = {
        require_mention = false;
        extra = {
          native_task_cards = true;
          rich_blocks = true;
        };
      };
      plugins = {
        enabled = [
          "advanced-delegation"
        ];
      };
      providers = {
        ollama = {
          api = "http://localhost:11434/v1";
          default_model = "gemma4:26b";
        };
      };
    };
  };
  systemd = {
    services = {
      hermes-agent = {
        serviceConfig = {
          ExecStartPre = [
            "${pkgs.coreutils}/bin/install -m 0600 ${
              config.sops.secrets."hermes/github".path
            } /var/lib/hermes/.config/gh/hosts.yml"
          ];
          ReadWritePaths = [
            "/var/log/coffee" # https://github.com/maintainersdotcoffee/shop
          ];
        };
      };
    };
    tmpfiles = {
      rules = [
        "d /var/lib/hermes/.config 0700 hermes hermes -"
        "d /var/lib/hermes/.config/gh 0700 hermes hermes -"
        "d /var/lib/hermes/.ssh 0700 hermes hermes -"
        "L+ /var/lib/hermes/.gitconfig - - - - ${./gitconfig}"
      ];
    };
  };
}
