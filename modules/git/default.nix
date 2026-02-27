_: {
  xdg.configFile."lazygit/config.yml".force = true;

  programs = {
    lazygit = {
      enable = true;
      settings = {
        git.paging = {
          colorArg = "always";
          pager = "delta --dark --paging=never";
        };
      };
    };

    git = {
      enable = true;
      settings = {
        user = {
          name = "Felix Zieger";
          email = "67903933+felixzieger@users.noreply.github.com";
        };
        pull.rebase = true;
      };
    };

    delta = {
      enable = true;
      enableGitIntegration = true;
    };
  };
}
