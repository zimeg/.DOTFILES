# https://github.com/sddm/sddm
{
  services = {
    displayManager = {
      autoLogin = {
        enable = true;
        user = "ez";
      };
      sddm = {
        enable = true;
      };
    };
  };
}
