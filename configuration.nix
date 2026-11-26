# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).
{
  config,
  pkgs,
  keycounter,
  # noctalia,
  ...
}: let
  isolateConfigFile = pkgs.writeText "isolate-config.cf" ''
    box_root=/var/lib/isolate/boxes
    lock_root=/run/isolate/locks
    cg_root=auto:/run/isolate/cgroup
    first_uid=60000
    first_gid=60000
    num_boxes=1000
    restricted_init=0
  '';
  isolate' = pkgs.symlinkJoin {
    name = "isolate-wrapped-${pkgs.isolate.version}";

    paths = [pkgs.isolate];

    nativeBuildInputs = [pkgs.makeBinaryWrapper];

    postBuild = ''
      wrapProgram $out/bin/isolate \
        --set ISOLATE_CONFIG_FILE ${isolateConfigFile}

      wrapProgram $out/bin/isolate-cg-keeper \
        --set ISOLATE_CONFIG_FILE ${isolateConfigFile}
    '';
  };
in {
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
  ];

  nix.settings.experimental-features = ["flakes" "nix-command"];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;
  # networking.networkmanager.ensureProfiles.profiles = {
  #   eduroam = {
  #     connection = {
  #       id = "eduroam";
  #       type = "wifi";
  #       interface-name = "wlp0s20f3"; ## replace with your interface-name as displayed by "ip a"
  #     };
  #     wifi = {
  #       mode = "infrastructure";
  #       ssid = "eduroam";
  #     };
  #     wifi-security = {
  #       key-mgmt = "wpa-eap"; ## adapt according to your universities setup
  #       pmf = "1";
  #     };
  #     "802-1x" = {
  #       ## not all or even some additional values may be needed here according to your institution
  #       eap = "peap"; ## adapt according to your universities setup
  #       identity = "matteo.ceccarello@unipd.it";
  #       client-cert = "/etc/ssl/certs/eduroam/cert.pem";
  #       # private-key = "/etc/wpa_supplicant/private.key";
  #       # private-key-password = "p@ssw0rd-of-your-.key-file"; ## warning, this should only be done for testing purposes, as it makes the password world-readable. You should replace this with some form of secrets-management using sops-nix or agenix.
  #       ca-cert = "/home/matteo/.config/cat_installer/ca.pem";
  #     };
  #     ipv4 = {
  #       method = "auto";
  #     };
  #     ipv6 = {
  #       method = "auto";
  #     };
  #   };
  # };

  # Set your time zone.
  time.timeZone = "Europe/Rome";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "it_IT.UTF-8";
    LC_IDENTIFICATION = "it_IT.UTF-8";
    LC_MEASUREMENT = "it_IT.UTF-8";
    LC_MONETARY = "it_IT.UTF-8";
    LC_NAME = "it_IT.UTF-8";
    LC_NUMERIC = "it_IT.UTF-8";
    LC_PAPER = "it_IT.UTF-8";
    LC_TELEPHONE = "it_IT.UTF-8";
    LC_TIME = "it_IT.UTF-8";
  };

  # Enable the X11 windowing system.
  services.xserver.enable = true;

  # Enable the GNOME Desktop Environment.
  services.displayManager.gdm.enable = false;
  services.displayManager.sddm = {
    enable = true;
    theme = "catppuccin-mocha-mauve";
  };
  services.desktopManager.gnome.enable = true;
  services.desktopManager.gnome.sessionPath = [pkgs.gtk3];

  ##########################################################
  # Hyprland
  programs.hyprland.enable = true;

  # Configure keymap in X11
  services.xserver = {
    xkb.layout = "us";
    xkb.variant = "";
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;
  services.printing.drivers = [pkgs.hplip];

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    wireplumber.enable = true;

    # the following two are for using airplay sinks
    raopOpenFirewall = true;
    extraConfig.pipewire = {
      "10-airplay" = {
        "context.modules" = [
          {
            name = "libpipewire-module-raop-discover";

            # increase the buffer size if you get dropouts/glitches
            # args = {
            #   "raop.latency.ms" = 500;
            # };
          }
        ];
      };
    };
  };

  services.avahi.enable = true;

  ########################################################################
  #  Keyboard remapper
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = ["*"];
      settings = {
        main = {
          capslock = "overload(control, esc)";
        };
      };
    };
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.matteo = {
    isNormalUser = true;
    description = "Matteo";
    extraGroups = [
      "networkmanager"
      "wheel"
      "input"
      "audio"
      "libvirtd"
      "vboxusers"
      "dialout" # For Arduino board
    ];
    packages = with pkgs; [
      firefox
      tor-browser
      todoist-cli
      vscode-fhs
      darktable
      audacity
      dropbox-cli
      # frescobaldi
      spotify
      zoom-us
      inkscape
      gnome-tweaks
      gedit
      (pkgs.symlinkJoin {
        # this should fix the crash on save
        name = "kdenlive-wrapped";
        paths = [kdePackages.kdenlive];
        buildInputs = [pkgs.makeWrapper];
        postBuild = ''
          wrapProgram $out/bin/kdenlive \
            --prefix XDG_DATA_DIRS : "${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}" \
            --prefix XDG_DATA_DIRS : "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}"
        '';
      })
      losslesscut-bin
      mlt
      duckdb
      qbittorrent
      zip
      unzip
      hexyl
      hyperfine
      jetbrains-mono
      poppler-utils
      pandoc
      fira-code
      fira-code-symbols
      timidity
      xdg-desktop-portal
      xdg-desktop-portal-gnome
      mpv
      google-chrome
      libreoffice
      slack
      discord
      intel-gpu-tools
      rpi-imager
      scantailor-advanced
      apptainer
      nixos-generators
      gparted
      bitwarden-cli
      calibre
      rnote
      arduino-ide
      fritzing # cad for circuits
      zellij
      charm-freeze

      # command line utils
      gh
      git-filter-repo
      delta
      git-lfs
      ninja
      dust
      ffmpeg-normalize
      ffmpeg
      openssl
      jq
      graphviz
      librsvg
      nil # language server for nix
      jujutsu
      # manim
      rclone
      superhtml
      codegraph
      bubblewrap # for sandboxing claude
      socat

      # Gnome extentions
      gnomeExtensions.bing-wallpaper-changer
      gnomeExtensions.appindicator
      gnomeExtensions.tiling-shell
      # gnomeExtensions.tray-icons-reloaded # Crashes when dropbox is launched

      # Other
      xf86_input_wacom
      libwacom
      opentabletdriver
    ];
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Whitelist some unsecure packages
  nixpkgs.config.permittedInsecurePackages = [
    "electron-25.9.0"
    "python3.12-youtube-dl-2021.12.17"
    # "dotnet-sdk-6.0.428"
  ];

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs;
    [
      # System
      fira-code
      hplip
      sshpass
      keycounter.packages."x86_64-linux".default
      isolate'

      # Tools
      gnumake
      just
      vim
      neovim
      helix
      wget
      kitty
      ghostty
      obsidian
      zoxide
      eza
      lazygit
      bottom
      bat
      nushell
      nushellPlugins.query
      starship
      fd
      imagemagick
      ghostscript
      pdftk
      sqlite-interactive
      perf
      #coz # causal profiling
      fzf
      tree-sitter
      wl-clipboard
      hdf5
      pkg-config
      uv
      go
      rust-script
      usbutils
      podman-compose
      yazi

      elan # lean manager
      alejandra
      libnotify
      watchexec
      ripgrep
      ruff
      stylua
      lua-language-server
      pyright
      rust-analyzer
      tinymist # typst language server
      (
        catppuccin-sddm.override {
          flavor = "mocha";
          accent = "mauve";
          # font = "Noto Sans";
          # fontSize = "9";
          # background = "${./wallpaper.png}";
          # loginBackground = true;
        }
      )
      # languages
      typst
      marksman
      glow # markdown TUI preview
      cmake
      cmakeCurses
      clang
      clang-tools
      llvmPackages.openmp
      gcc
      zig
      zls
      rustup
      cargo-cross
      rust-analyzer
      quarto
      nodejs
      bun
      texliveFull
      texlab
      mold # faster linker
      jdk25
      (python313.withPackages (ps: with ps; [pip dbus-python]))
      # python313Packages.pip

      # Hyprland things
      dunst
      waybar
      polybar
      hyprpaper
      hypridle
      hyprlock
      hyprpolkitagent
      hyprlauncher
      hyprpicker
      # xdg-desktop-portal-hyprland
      hyprland-qt-support
      hyprls
      # noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default
      noctalia
      gpu-screen-recorder
    ]
    ++
    # https://nixos-and-flakes.thiscute.world/best-practices/run-downloaded-binaries-on-nixos#running-downloaded-binaries-on-nixos
    [
      (let
        base = pkgs.appimageTools.defaultFhsEnvArgs;
      in
        pkgs.buildFHSEnv (base
          // {
            name = "fhs";
            targetPkgs = pkgs: (base.targetPkgs pkgs) ++ [pkgs.pkg-config];
            profile = "export FHS=1";
            runScript = "fish";
            extraOutputsToInstall = ["dev"];
          }))
    ];

  virtualisation = {
    podman = {
      enable = true;

      # Create a `docker` alias for podman, to use it as a drop-in replacement
      dockerCompat = true;

      # Required for containers under podman-compose to be able to talk to each other.
      defaultNetwork.settings.dns_enabled = true;
    };
  };
  # virtualisation.docker = {
  #   enable = false;
  #   rootless = {
  #     enable = true;
  #     setSocketVariable = true;
  #   };
  # };

  # virtualisation.virtualbox.host.enable = true;
  # virtualisation.virtualbox.host.enableExtensionPack = true;
  # users.extraGroups.vboxusers.members = ["matteo"];

  #fonts.packages = with pkgs; [ nerdfonts ];
  fonts.packages = [
    pkgs.nerd-fonts.fira-code
    pkgs.nerd-fonts.jetbrains-mono
    pkgs.nerd-fonts.symbols-only
    pkgs.font-awesome
    pkgs.lato
    pkgs.fira
    pkgs.alegreya
    pkgs.xkcd-font
    pkgs.excalifont
    pkgs.fg-virgil
  ];

  programs.bash = {
    blesh.enable = false;
    undistractMe.enable = false;
    # start Fish if the parent shell is not already fish.
    # from https://nixos.wiki/wiki/Fish
    interactiveShellInit = ''
      if [[ $(${pkgs.procps}/bin/ps --no-header --pid=$PPID --format=comm) != "fish" && -z ''${BASH_EXECUTION_STRING} ]]
      then
        shopt -q login_shell && LOGIN_OPTION='--login' || LOGIN_OPTION=""
        exec ${pkgs.fish}/bin/fish $LOGIN_OPTION
      fi
    '';
  };

  # Enables the executions of e.g. uv without fhs
  programs.nix-ld.enable = true;

  programs.command-not-found.enable = false;
  programs.nix-index = {
    enable = true;
    enableBashIntegration = true;
    enableFishIntegration = true;
  };

  programs.starship.enable = true;
  programs.git.enable = true;
  programs.fish.enable = true;
  programs.direnv.enable = true;
  programs.steam.enable = true;

  systemd.services.keycounter = {
    enable = true;
    wantedBy = ["default.target"];
    description = "Counts the keypresses";
    serviceConfig = {
      WorkinDirectory = "%h";
      ExecStart = ''
        /run/current-system/sw/bin/keycounter /var/log/keycounter.csv
      '';
    };
  };

  systemd.user.services.notes-count = {
    enable = true;
    wantedBy = ["default.target"];
    description = "Count the words in the Obsidian valut";
    serviceConfig = {
      WorkingDirectory = "%h/Notes";
      Type = "oneshot";
      ExecStart = ''
        /run/current-system/sw/bin/bash -c 'echo $(date --iso-8601=seconds) $(wc --total=only -w -c **/*.md) | tr " " "," >> notes-wordcount.csv'      '';
    };
  };
  systemd.user.timers.notes-count = {
    enable = true;
    wantedBy = ["timers.target"];
    description = "Count words in the obsidian vault every hour";
    timerConfig = {
      OnBootSec = "10min";
      OnCalendar = "hourly";
      Persistent = "true";
      Unit = "notes-count.service";
    };
  };

  # Backup services
  systemd.user.services.backup = {
    enable = true;
    wantedBy = ["default.target"];
    description = "Backup the home directory using linux-timemachine";
    unitConfig = {
      ConditionPathIsDirectory = "/var/run/media/matteo/matteo-backup/backup";
    };
    serviceConfig = {
      WorkinDirectory = "%h";
      Type = "oneshot";
      ExecStart = ''/usr/local/bin/timemachine /home/matteo/ /var/run/media/matteo/matteo-backup/backup -- --exclude-from=%h/.config/linux-timemachine/exclude.txt'';
    };
  };
  systemd.user.timers.backup = {
    enable = true;
    wantedBy = ["timers.target"];
    description = "Run the backup every hour";
    timerConfig = {
      OnBootSec = "15min";
      OnCalendar = "hourly";
      Persisten = "true";
    };
  };

  # Dropbox service
  systemd.user.services.dropbox = {
    description = "Dropbox";
    wantedBy = ["graphical-session.target"];
    environment = {
      QT_PLUGIN_PATH = "/run/current-system/sw/" + pkgs.qt5.qtbase.qtPluginPrefix;
      QML2_IMPORT_PATH = "/run/current-system/sw/" + pkgs.qt5.qtbase.qtQmlPrefix;
    };
    serviceConfig = {
      ExecStart = "${pkgs.dropbox.out}/bin/dropbox";
      ExecReload = "${pkgs.coreutils.out}/bin/kill -HUP $MAINPID";
      KillMode = "control-group"; # upstream recommends process
      Restart = "on-failure";
      PrivateTmp = true;
      ProtectSystem = "full";
      Nice = 10;
    };
  };

  security.wrappers.isolate = {
    source = "${isolate'}/bin/isolate";
    setuid = true;
    owner = "root";
    group = "root";
  };
  systemd.services.isolate = {
    description = "Isolate control group hierarchy daemon";
    wantedBy = ["multi-user.target"];
    documentation = ["man:isolate(1)"];
    serviceConfig = {
      Type = "notify";
      ExecStart = "${isolate'}/bin/isolate-cg-keeper";
      Slice = "isolate.slice";
      Delegate = true;
    };
  };

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  networking.firewall = {
    allowedTCPPorts = [17500];
    allowedUDPPorts = [17500];
  };
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "23.11"; # Did you read the comment?
}
