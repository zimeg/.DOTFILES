{ config, pkgs, ... }:
{
  system.stateVersion = "25.05";
  nix = {
    gc = {
      automatic = true;
      options = "--delete-older-than 30d";
    };
    settings = {
      experimental-features = [
        "flakes"
        "nix-command"
      ];
    };
  };
  nixpkgs.config = {
    allowUnfreePredicate =
      pkg:
      builtins.elem (pkgs.lib.getName pkg) [
        "cccl"
        "claude-code"
        "cuda_cccl"
        "cuda_crt"
        "cuda_cudart"
        "cuda_cuobjdump"
        "cuda_cupti"
        "cuda_cuxxfilt"
        "cuda_gdb"
        "cuda_nvcc"
        "cuda_nvdisasm"
        "cuda_nvml_dev"
        "cuda_nvprune"
        "cuda_nvrtc"
        "cuda_nvtx"
        "cuda_profiler_api"
        "cuda_sanitizer_api"
        "cuda-merged"
        "cudnn"
        "libcublas"
        "libcufft"
        "libcusparse"
        "libcurand"
        "libcusolver"
        "libnpp"
        "libnvjitlink"
        "libnvvm"
        "minecraft-server"
        "nvidia-settings"
        "nvidia-x11"
        "test-results-parser"
      ];
    cudaCapabilities = [ "8.6" ];
    cudaForwardCompat = true;
    cudaSupport = true;
  };
  imports = [
    ./hardware/configuration
    ./hardware/graphics
    ./hardware/nvidia
    ./programs/git
    ./programs/gnupg
    ./security/polkit
    ./security/rtkit
    ./security/sudo
    ./services/bluesky-pds
    ./services/caddy
    ./services/github-runners
    ./services/hermes-agent
    ./services/interception-tools
    ./services/logrotate
    ./services/minecraft-server
    ./services/ollama
    ./services/openssh
    ./services/pipewire
    ./services/plasma6
    ./services/printing
    ./services/pulseaudio
    ./services/restic
    ./services/sddm
    ./services/soft-serve
    ./services/tailscale
    ./services/tinyproxy
    ./services/xserver
    ./systemd/services
    ./systemd/sockets
    ./systemd/targets
    ./systemd/tmpfiles
  ];
  boot = {
    loader = {
      efi = {
        canTouchEfiVariables = true;
      };
      systemd-boot = {
        enable = true;
        configurationLimit = 12;
      };
    };
    initrd = {
      systemd.services.root-subvolume-reset = {
        description = "Reset the ephemeral root subvolume";
        wantedBy = [ "initrd.target" ];
        after = [ "initrd-root-device.target" ];
        before = [ "sysroot.mount" ];
        unitConfig.DefaultDependencies = false;
        serviceConfig.Type = "oneshot";
        script = builtins.readFile ./start.sh;
      };
    };
  };
  environment.persistence."/persistent" = {
    hideMounts = true;
    directories = [
      "/etc/ollama/models"
      "/srv/minecraft"
      "/var/lib/hermes"
      "/var/lib/nixos"
      "/var/lib/pds"
      "/var/lib/slack"
      "/var/lib/soft-serve"
      "/var/lib/systemd/coredump"
      "/var/log"
    ];
    files = [
      "/etc/machine-id"
      {
        file = "/var/lib/sops-nix/key.txt";
        parentDirectory = {
          mode = "0700";
        };
      }
    ];
    users.default = {
      directories = [
        ".DOTFILES"
        ".local/share/direnv"
        ".ssh"
        "programming"
      ];
      files = [
        ".config/zsh/.zsh_history"
      ];
    };
  };
  environment.systemPackages = with pkgs; [
    addDriverRunpath
    codex # https://github.com/openai/codex
    parted
    restic
    unzip
    zip
    cudaPackages.cuda_cudart
    cudaPackages.cudatoolkit
    linuxPackages.nvidia_x11
  ];
  i18n = {
    defaultLocale = "en_US.UTF-8";
    extraLocaleSettings = {
      LC_ADDRESS = "en_US.UTF-8";
      LC_IDENTIFICATION = "en_US.UTF-8";
      LC_MEASUREMENT = "en_US.UTF-8";
      LC_MONETARY = "en_US.UTF-8";
      LC_NAME = "en_US.UTF-8";
      LC_NUMERIC = "en_US.UTF-8";
      LC_PAPER = "en_US.UTF-8";
      LC_TELEPHONE = "en_US.UTF-8";
      LC_TIME = "en_US.UTF-8";
    };
  };
  networking = {
    hostName = "tom";
    networkmanager = {
      enable = true;
    };
    firewall = {
      enable = true;
      allowedTCPPorts = [
        80 # HTTP
        443 # HTTPS
        3000 # Development
        4321 # Blog
        5000 # Quintus
        8082 # Todo's Guide
        8083 # Endpoints
        8084 # Coffee production
        8085 # Coffee development
        23231 # Soft Serve
        25565 # Minecraft
      ];
      allowedUDPPorts = [
        123 # NTP
        51820 # Wireguard
      ];
      interfaces = {
        wg0 = {
          allowedTCPPorts = [
            2583 # Bluesky PDS
          ];
        };
      };
    };
    wireguard = {
      interfaces.wg0 = {
        ips = [ "10.100.0.2/32" ];
        listenPort = 51820;
        privateKeyFile = config.sops.secrets."tom/wireguard/private".path;
        peers = [
          {
            publicKey = "welnsS1YyVGjciqlyx8w5GlmTz/x25LQlVkQMFzr6zE=";
            allowedIPs = [ "10.100.0.1/32" ];
            endpoint = "tom.o526.net:51820";
            dynamicEndpointRefreshSeconds = 25;
            persistentKeepalive = 25;
          }
        ];
      };
    };
  };
  sops = {
    defaultSopsFile = ./secrets/vault.yaml;
    defaultSopsFormat = "yaml";
    age = {
      generateKey = false;
      keyFile = "/persistent/var/lib/sops-nix/key.txt";
    };
    secrets = {
      "aws/credentials" = {
        owner = config.users.users.default.name;
        group = "wheel";
        format = "json";
        key = "";
        sopsFile = ./programs/awscli/vault.json;
      };
      "aws/iam/git" = {
        format = "dotenv";
        owner = "git";
        group = "git";
        sopsFile = ./services/restic/vault.git.env;
      };
      "aws/iam/minecraft" = {
        format = "dotenv";
        owner = "minecraft";
        group = "minecraft";
        sopsFile = ./services/restic/vault.minecraft.env;
      };
      "aws/iam/pds" = {
        format = "dotenv";
        owner = "pds";
        group = "pds";
        sopsFile = ./services/restic/vault.pds.env;
      };
      "bluesky-pds/env" = {
        format = "dotenv";
        owner = "pds";
        group = "pds";
        mode = "0400";
        restartUnits = [ "bluesky-pds.service" ];
        sopsFile = ./services/bluesky-pds/vault.env;
      };
      "coffee/env" = {
        format = "dotenv";
        owner = "coffee";
        group = "coffee";
        mode = "0400";
        restartUnits = [ "coffee.service" ];
        sopsFile = ./systemd/services/coffee/vault.env;
      };
      "github/oauth" = {
        owner = config.users.users.default.name;
        group = "wheel";
      };
      "github/runners/blog" = {
        owner = "blog";
        group = "blog";
      };
      "github/runners/coffee/affogato" = {
        owner = "coffee";
        group = "coffee";
      };
      "github/runners/coffee/americano" = {
        owner = "coffee";
        group = "coffee";
      };
      "github/runners/coffee/cappuccino" = {
        owner = "coffee";
        group = "coffee";
      };
      "github/runners/coffee/cortado" = {
        owner = "coffee";
        group = "coffee";
      };
      "github/runners/coffee/espresso" = {
        owner = "coffee";
        group = "coffee";
      };
      "github/runners/coffee/latte" = {
        owner = "coffee";
        group = "coffee";
      };
      "github/runners/dotfiles/zero" = {
        owner = "dotfiles";
        group = "dotfiles";
      };
      "github/runners/dotfiles/one" = {
        owner = "dotfiles";
        group = "dotfiles";
      };
      "github/runners/endpoints" = {
        owner = "endpoints";
        group = "endpoints";
      };
      "github/runners/etime/negative" = {
        owner = "etime";
        group = "etime";
      };
      "github/runners/etime/positive" = {
        owner = "etime";
        group = "etime";
      };
      "github/runners/coverage" = {
        owner = "git-coverage";
        group = "git-coverage";
      };
      "github/runners/newsflash" = {
        owner = "newsflash";
        group = "newsflash";
      };
      "github/runners/proximity" = {
        owner = "proximity";
        group = "proximity";
      };
      "github/runners/quintus" = {
        owner = "quintus";
        group = "quintus";
      };
      "github/runners/slacks/mercury" = {
        owner = "slacks";
        group = "slacks";
      };
      "github/runners/slacks/venus" = {
        owner = "slacks";
        group = "slacks";
      };
      "github/runners/slacks/earth" = {
        owner = "slacks";
        group = "slacks";
      };
      "github/runners/slacks/mars" = {
        owner = "slacks";
        group = "slacks";
      };
      "github/runners/slacks/jupiter" = {
        owner = "slacks";
        group = "slacks";
      };
      "github/runners/slacks/saturn" = {
        owner = "slacks";
        group = "slacks";
      };
      "github/runners/slacks/uranus" = {
        owner = "slacks";
        group = "slacks";
      };
      "github/runners/slacks/neptune" = {
        owner = "slacks";
        group = "slacks";
      };
      "github/runners/slacks/pluto" = {
        owner = "slacks";
        group = "slacks";
      };
      "hermes/age" = {
        format = "yaml";
        owner = "hermes";
        group = "hermes";
        key = "age/private";
        path = "/var/lib/hermes/.config/sops/age/keys.txt";
        mode = "0600";
        sopsFile = ./services/hermes-agent/vault.yaml;
      };
      "hermes/env" = {
        format = "yaml";
        owner = "hermes";
        group = "hermes";
        key = "hermes-env";
        sopsFile = ./services/hermes-agent/vault.yaml;
      };
      "hermes/github" = {
        format = "binary";
        owner = "hermes";
        group = "hermes";
        sopsFile = ./services/hermes-agent/github.yaml;
      };
      "hermes/ssh/private" = {
        format = "yaml";
        owner = "hermes";
        group = "hermes";
        key = "ssh/private";
        path = "/var/lib/hermes/.ssh/id_ed25519";
        mode = "0600";
        sopsFile = ./services/hermes-agent/vault.yaml;
      };
      "hermes/ssh/signers" = {
        format = "yaml";
        owner = "hermes";
        group = "hermes";
        key = "ssh/signers";
        path = "/var/lib/hermes/.ssh/allowed_signers";
        mode = "0644";
        sopsFile = ./services/hermes-agent/vault.yaml;
      };
      "restic/git" = {
        owner = "git";
        group = "git";
      };
      "restic/minecraft" = {
        owner = "minecraft";
        group = "minecraft";
      };
      "restic/pds" = {
        owner = "pds";
        group = "pds";
      };
      "slack/begut/env" = {
        format = "dotenv";
        owner = "begut";
        group = "begut";
        sopsFile = ./systemd/services/slack/begut/vault.env;
      };
      "slack/begut/ssh/hosts" = {
        format = "yaml";
        key = "ssh/hosts";
        owner = "begut";
        group = "begut";
        mode = "0644";
        sopsFile = ./systemd/services/slack/begut/vault.yaml;
      };
      "slack/begut/ssh/private" = {
        format = "yaml";
        key = "ssh/private";
        owner = "begut";
        group = "begut";
        mode = "0600";
        sopsFile = ./systemd/services/slack/begut/vault.yaml;
      };
      "slack/snaek" = {
        format = "dotenv";
        owner = "snaek";
        group = "snaek";
        sopsFile = ./systemd/services/slack/snaek/vault.env;
      };
      "slack/tails" = {
        format = "dotenv";
        owner = "tails";
        group = "tails";
        sopsFile = ./systemd/services/slack/tails/vault.env;
      };
      "slack/todos" = {
        format = "dotenv";
        owner = "todos";
        group = "todos";
        sopsFile = ./systemd/services/slack/todos/vault.env;
      };
      "tailscale/auth" = {
        owner = "root";
        group = "root";
      };
      "tom/sops/private" = {
        owner = config.users.users.default.name;
        group = "wheel";
        path = "${config.users.users.default.home}/.config/sops/age/keys.txt";
      };
      "tom/ssh/public" = {
        owner = config.users.users.default.name;
        group = "wheel";
        mode = "0644";
        path = "${config.users.users.default.home}/.ssh/id_ed25519.pub";
      };
      "tom/ssh/private" = {
        owner = config.users.users.default.name;
        group = "wheel";
        path = "${config.users.users.default.home}/.ssh/id_ed25519";
      };
      "tom/ssh/host/ed25519/public" = {
        owner = "root";
        group = "root";
        mode = "0644";
        path = "/etc/ssh/ssh_host_ed25519_key.pub";
      };
      "tom/ssh/host/ed25519/private" = {
        owner = "root";
        group = "root";
        path = "/etc/ssh/ssh_host_ed25519_key";
      };
      "tom/ssh/host/rsa/public" = {
        owner = "root";
        group = "root";
        mode = "0644";
        path = "/etc/ssh/ssh_host_rsa_key.pub";
      };
      "tom/ssh/host/rsa/private" = {
        owner = "root";
        group = "root";
        path = "/etc/ssh/ssh_host_rsa_key";
      };
      "tom/wireguard/private" = {
        mode = "0400";
        owner = "root";
        group = "root";
        path = "/run/secrets/wg.key";
      };
    };
    templates = {
      "coffee" = {
        content = ''
          access-tokens = github.com=${config.sops.placeholder."github/runners/coffee/affogato"}
        '';
        group = "coffee";
        mode = "0400";
        owner = "coffee";
        restartUnits = [ "coffee.service" ];
      };
    };
  };
  time = {
    timeZone = "America/Los_Angeles";
  };
  users = {
    users = {
      default = {
        isNormalUser = true;
        name = "ez";
        description = "eden";
        extraGroups = [
          "networkmanager"
          "wheel"
        ];
        linger = true;
        packages = with pkgs; [
          fastfetch # https://github.com/fastfetch-cli/fastfetch
          wireguard-tools # https://git.zx2c4.com/wireguard-tools
        ];
      };
      begut = {
        isSystemUser = true;
        group = "begut";
        home = "/var/cache/begut";
      };
      blog = {
        isSystemUser = true;
        group = "blog";
      };
      coffee = {
        isSystemUser = true;
        group = "coffee";
      };
      dotfiles = {
        isSystemUser = true;
        group = "dotfiles";
      };
      endpoints = {
        isSystemUser = true;
        group = "endpoints";
      };
      etime = {
        isSystemUser = true;
        group = "etime";
      };
      git = {
        isSystemUser = true;
        group = "git";
      };
      git-coverage = {
        isSystemUser = true;
        group = "git-coverage";
      };
      hermes = {
        isSystemUser = true;
        group = "hermes";
        home = "/var/lib/hermes";
        linger = true;
      };
      newsflash = {
        isSystemUser = true;
        group = "newsflash";
      };
      proximity = {
        isSystemUser = true;
        group = "proximity";
      };
      quintus = {
        isSystemUser = true;
        group = "quintus";
      };
      slacks = {
        isSystemUser = true;
        group = "slacks";
      };
      snaek = {
        isSystemUser = true;
        group = "snaek";
        home = "/var/cache/snaek";
      };
      tails = {
        isSystemUser = true;
        group = "tails";
        home = "/var/cache/tails";
      };
      todos = {
        isSystemUser = true;
        group = "todos";
        home = "/var/cache/todos";
      };
    };
    groups = {
      begut = { };
      blog = { };
      coffee = { };
      dotfiles = { };
      endpoints = { };
      etime = { };
      git = { };
      git-coverage = { };
      hermes = { };
      newsflash = { };
      proximity = { };
      quintus = { };
      slacks = { };
      snaek = { };
      tails = { };
      todos = { };
    };
  };
}
