# https://github.com/nix-community/home-manager
{
  imports = [
    ./programs/git
  ];
  home.homeDirectory = "/root";
  home.username = "root";
}
