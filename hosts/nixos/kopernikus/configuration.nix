{
  config,
  lib,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
  ];

  boot = {
    loader = {
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };
    supportedFilesystems = [ "zfs" ];
    zfs.forceImportRoot = false;
    # Blank slate on boot - rollback root to clean snapshot
    initrd.postDeviceCommands = lib.mkAfter ''
      zfs rollback -r rpool/nixos/empty@start
    '';
  };

  networking = {
    # Required for ZFS - generate with: head -c4 /dev/urandom | od -A none -t x4 | tr -d ' '
    hostId = "1fc95a01";
    hostName = "kopernikus";
    firewall.allowedTCPPorts = config.services.openssh.ports;
  };

  services = {
    zfs = {
      autoScrub = {
        enable = true;
        pools = [ "rpool" ];
        interval = "monthly";
      };
      autoSnapshot = {
        enable = true;
        frequent = 4; # Keep 4 15-minute snapshots
        hourly = 24;
        daily = 7;
        weekly = 4;
        monthly = 12;
      };
    };
    openssh.ports = [ 33111 ];
  };

  # Impermanence - persist essential files across reboots
  environment.persistence."/persist" = {
    hideMounts = true;
    files = [
      "/etc/machine-id"
      "/etc/ssh/ssh_host_ed25519_key"
      "/etc/ssh/ssh_host_ed25519_key.pub"
      "/etc/ssh/ssh_host_rsa_key"
      "/etc/ssh/ssh_host_rsa_key.pub"
    ];
  };

  fileSystems."/persist".neededForBoot = true;

  time.timeZone = "Europe/Berlin";

  # Tmux with distinctive color scheme
  programs.tmux = {
    enable = true;
    extraConfig = ''
      set -g status-bg purple
      set -g status-fg white
    '';
  };

  # User configuration
  home-manager.users.felix = {
    programs.btop = {
      enable = true;
      settings = {
        color_theme = "nord";
      };
    };
  };

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It's perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.05"; # Did you read the comment?
}
