# https://github.com/OpenPrinting/cups
{
  hardware = {
    printers = {
      ensurePrinters = [
        {
          deviceUri = "usb://Printer/USB%20Thermal%20Printer?serial=0.0"; # https://github.com/zimeg/receipt-printer
          model = "raw";
          name = "thermal";
          ppdOptions = {
            printer-is-shared = "false";
            requesting-user-name-allowed = "ez,hermes";
          };
        }
      ];
    };
  };
  services.printing = {
    enable = true;
  };
}
