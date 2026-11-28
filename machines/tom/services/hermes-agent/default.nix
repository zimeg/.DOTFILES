# https://github.com/NousResearch/hermes-agent
{ config, pkgs, ... }:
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
    hermesHomeFiles = {
      "SOUL.md" = ./SOUL.md;
    };
    settings = {
      model = {
        default = "gpt-6.2-sol";
        provider = "openai-api";
      };
      # https://hermes-agent.nousresearch.com/docs/user-guide/features/browser
      browser = {
        executable_path = "${pkgs.chromium}/bin/chromium";
        user_data_dir = "/var/lib/hermes/.hermes/browser";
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
      # https://hermes-agent.nousresearch.com/docs/user-guide/messaging/slack
      platforms.slack = {
        require_mention = false;
        extra = {
          native_task_cards = true;
          rich_blocks = true;
        };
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
