# Hardware comune: grafica, firmware, input, batteria, swap compressa e TRIM.
_: {
  hardware.graphics.enable = true;

  # Firmware ridistribuibile (linux-firmware + sof-firmware + regulatory db):
  # indispensabile su gerry per Wi-Fi/BT Realtek RTL8821CE (rtw88/rtl_bt),
  # grafica e audio Intel Tiger Lake.
  hardware.enableRedistributableFirmware = true;

  # Swap in RAM compressa (zram), senza partizione swap su disco.
  zramSwap.enable = true;

  services = {
    libinput.enable = true;
    upower.enable = true;
    fstrim.enable = true;
  };
}
