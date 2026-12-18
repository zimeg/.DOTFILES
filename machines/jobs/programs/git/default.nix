# https://github.com/git/git
{ lib, ... }:
{
  programs.git = {
    signing = {
      signByDefault = lib.mkForce false;
    };
  };
}
