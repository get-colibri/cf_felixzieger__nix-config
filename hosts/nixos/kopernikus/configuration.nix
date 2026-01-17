{
  config,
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
  };

  networking = {
    hostName = "kopernikus";
    firewall.allowedTCPPorts = config.services.openssh.ports;
  };

  services = {
    openssh.ports = [ 33111 ];
  };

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

  system.stateVersion = "25.05";
}
