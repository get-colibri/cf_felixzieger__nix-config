{
  config,
  pkgs,
  ...
}:
let
  immichHost = "immich.sonnenhof-zieger.de";
in
{
  # Hardware acceleration for AMD Ryzen APU
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      rocmPackages.clr # AMD OpenCL
      vaapiVdpau
      libvdpau-va-gl
    ];
  };

  services = {
    nginx.virtualHosts."${immichHost}" = {
      forceSSL = true;
      enableACME = true;
      http3 = true;
      quic = true;
      # Immich requires large file uploads for photos/videos
      clientMaxBodySize = "50G";
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString config.services.immich.port}";
        proxyWebsockets = true;
      };
    };

    # PostgreSQL dedicated to Immich with vector extension for AI search
    postgresql = {
      enable = true;
      package = pkgs.postgresql_18;

      # Enable pgvecto-rs extension for AI-powered search
      extensions = ps: [ ps.pgvecto-rs ];

      # Performance tuning for ZFS and Immich workload
      # Immich is read-heavy with vector similarity searches
      settings = {
        shared_buffers = "1GB"; # 25% of dedicated RAM to Postgres
        effective_cache_size = "3GB"; # Assume 4GB total for Postgres
        work_mem = "32MB"; # For complex queries
        maintenance_work_mem = "256MB";
        random_page_cost = 1.1; # SSDs
        effective_io_concurrency = 200;

        # Optimize for read-heavy workload
        max_connections = 100;

        # ZFS optimizations (CoW makes these redundant/harmful)
        full_page_writes = "off";
        wal_init_zero = "off";
        wal_recycle = "off";
      };

      ensureDatabases = [ "immich" ];
      ensureUsers = [
        {
          name = "immich";
          ensureDBOwnership = true;
        }
      ];
    };

    # Redis instance for Immich
    redis.servers.immich = {
      enable = true;
      port = 6380;
    };

    immich = {
      enable = true;
      host = "127.0.0.1";
      port = 2283;

      # ZFS dataset mounted at /var/lib/immich
      mediaLocation = "/var/lib/immich";

      database = {
        enable = true;
        createDB = false; # We create it via postgresql.ensureDatabases
      };

      redis = {
        enable = true;
        inherit (config.services.redis.servers.immich) port;
      };

      machine-learning = {
        enable = true;
      };

      environment = {
        IMMICH_TRUSTED_PROXIES = "127.0.0.1";
      };
    };

    fail2ban = {
      enable = true;
      jails = {
        immich.settings = {
          enabled = true;
          filter = "immich[journalmatch='_SYSTEMD_UNIT=immich-server.service']";
          backend = "systemd";
          banaction = "%(banaction_allports)s";
          maxretry = 10;
        };
      };
    };

    # restic.backups = {
    #   immich = {
    #     initialize = true;
    #
    #     paths = [ config.services.immich.mediaLocation ];
    #
    #     repository = "b2:immich-sonnenhof-zieger-de";
    #     environmentFile = config.age.secrets.immich-sonnenhof-zieger-de-restic-environment.path;
    #     passwordFile = config.age.secrets.immich-sonnenhof-zieger-de-restic-password.path;
    #
    #     timerConfig = {
    #       OnCalendar = "03:00";
    #       RandomizedDelaySec = "15min";
    #     };
    #
    #     pruneOpts = [
    #       "--keep-daily 7"
    #       "--keep-weekly 5"
    #       "--keep-monthly 12"
    #     ];
    #   };
    # };
  };

  # # Immich fail2ban filter for failed login attempts
  # # Example log entry pattern to be determined after deployment
  # environment.etc."fail2ban/filter.d/immich.local".text = ''
  #   [INCLUDES]
  #   before = common.conf
  #
  #   [Definition]
  #   # TODO: Adjust pattern based on actual Immich logs
  #   failregex = ^.*Failed login attempt.*from.*<ADDR>.*$
  #   ignoreregex =
  # '';

  # age.secrets = {
  #   immich-sonnenhof-zieger-de-restic-environment.file = ../secrets/immich-sonnenhof-zieger-de-restic-environment.age;
  #   immich-sonnenhof-zieger-de-restic-password.file = ../secrets/immich-sonnenhof-zieger-de-restic-password.age;
  # };
}
