{ config, pkgs, ... }:

let
  # Busca o repositório oficial do DriftWM
  driftwm-flake = builtins.getFlake "github:malbiruk/driftwm";

  vm-curator-src = builtins.fetchTarball {
    url = "https://github.com/mroboff/vm-curator/archive/refs/heads/main.tar.gz";
  };

  vm-curator = pkgs.rustPlatform.buildRustPackage {
    pname = "vm-curator";
    version = "1.5.0";

    src = vm-curator-src;

    cargoLock = {
      lockFile = "${vm-curator-src}/Cargo.lock";
    };

    nativeBuildInputs = with pkgs; [
      pkg-config
      rustfmt
    ];

    buildInputs = with pkgs; [
      udev
    ];

    doCheck = false;
  };

in
{
  imports = [
    ./hardware-configuration.nix
    driftwm-flake.nixosModules.default
  ];

  # Necessário para o builtins.getFlake funcionar sem Flakes no sistema
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Boot
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Rede e Bluetooth
  networking.hostName = "nixos";
  networking.networkmanager.enable = true;
  hardware.bluetooth.enable = true;

  # Idioma e horário
  time.timeZone = "America/Sao_Paulo";
  i18n.defaultLocale = "pt_BR.UTF-8";

  # Áudio (PipeWire)
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # Ambiente Gráfico: DriftWM + Noctalia Greeter
  
  programs.driftwm.enable = true;

  services.displayManager.noctalia-greeter = {
    enable = true;
    settings = {
      cursor = {
        theme = "Bibata-Modern-Ice";
        size = 24;
        path = pkgs.bibata-cursors;
      };
    };
  };

  # Portais XDG e GVFS
  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gnome
      xdg-desktop-portal-gtk
    ];
  };
  services.gvfs.enable = true;

  # Usuário
  users.users.vibewill = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
      "kvm"
      "libvirtd"
    ];
  };

  # Virtualização
  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;

  # Polkit
  security.polkit.enable = true;

  # Pacotes
  environment.systemPackages = with pkgs; [
    vm-curator

    noctalia
    noctalia-greeter

    qemu
    swtpm
    virt-viewer
    OVMF

    kitty
    xwayland-satellite
    wl-clipboard

    vim
    wget
    git
  ];

  # Versão da instalação NixOS
  system.stateVersion = "24.11";
}

