# https://github.com/bluesky-social/pds
{ config, ... }:
{
  services.bluesky-pds = {
    enable = true;
    environmentFiles = [
      config.sops.secrets."bluesky-pds/env".path
    ];
    settings = {
      PDS_HOSTNAME = "pds.o526.net";
      PDS_INVITE_REQUIRED = "true";
      PDS_PORT = 2583;
      PDS_SERVICE_HANDLE_DOMAINS = ".o526.net";
    };
  };
}
