{
  config,
  pkgs,
  lib,
  inputs,
  self,
  desktopProfile ? { },
  ...
}:
let
  studyPlanner = inputs.study-planner.packages.${pkgs.stdenv.hostPlatform.system}.default;
  studyPlannerEnabled = desktopProfile.studyPlanner or false;
  livaraFirefoxCss = "${config.xdg.stateHome}/livara/theme/browser/firefox.css";
  firefoxProfileUserChrome = ''
    @import url("file://${livaraFirefoxCss}");
  '';
  zenProfileName = "personal";

  amo = slug: "https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi";
  mkExtension = installUrl: {
    inherit installUrl;
    installation_mode = "force_installed";
    default_area = "menupanel";
  };
  mkPinnedExtension = installUrl: {
    inherit installUrl;
    installation_mode = "force_installed";
    default_area = "navbar";
  };
  mozillaExtensionSettings = {
    "uBlock0@raymondhill.net" = mkExtension (amo "ublock-origin");
    "{446900e4-71c2-419f-a6a7-df9c091e268b}" = mkPinnedExtension (amo "bitwarden-password-manager");
    "sponsorBlocker@ajay.app" = mkExtension (amo "sponsorblock");
    "jid1-MnnxcxisBPnSXQ@jetpack" = mkExtension (amo "privacy-badger17");
    "returnytdislike@shand.ch" = mkExtension (amo "return-youtube-dislike-firefox");
    "{2e5ff8c8-32fe-46d0-9fc8-6b8986621f3c}" = mkExtension (amo "search_by_image");
    "{9ed7d361-ccd9-4cad-9846-977da2651fb5}" = {
      installation_mode = "blocked";
    };
    "addon@darkreader.org" = mkExtension (amo "darkreader");
  };
  firefoxExtensionSettings = mozillaExtensionSettings // {
    "ATBC@EasonWong" = mkExtension (amo "adaptive-tab-bar-colour");
  };
  mozillaPolicies = {
    DisableAppUpdate = true;
    DisableTelemetry = true;
    DisableFirefoxStudies = true;
    DisablePocket = true;
    DontCheckDefaultBrowser = true;
    ExtensionSettings = mozillaExtensionSettings;
  };
  firefoxPolicies = mozillaPolicies // {
    ExtensionSettings = firefoxExtensionSettings;
  };
  browserSearch = {
    force = true;
    default = "ddg";
  };

  # One Zen profile owns four Spaces, each with its own container and Essentials.
  # Shared preferences and the shell-generated userChrome import.
  zenProfileSettings = {
    "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
    "layout.css.prefers-color-scheme.content-override" = 2;
    "browser.theme.content-theme" = 2;
    "browser.theme.toolbar-theme" = 2;
    "zen.workspaces.continue-where-left-off" = true;
    "zen.view.compact.enable-at-startup" = true;
    "zen.view.compact.hide-tabbar" = true;
    "zen.view.compact.hide-toolbar" = false;
    "zen.urlbar.behavior" = "float";
    "zen.workspaces.separate-essentials" = true;
    "zen.window-sync.enabled" = true;
    "zen.window-sync.sync-only-pinned-tabs" = true;
  };

  # One profile-local container per Space keeps each Essentials strip isolated.
  zenContainers = {
    Personal = {
      id = 1;
      icon = "fingerprint";
    };
    School = {
      id = 2;
      icon = "briefcase";
    };
    Programming = {
      id = 3;
      icon = "circle";
    };
    Hobby = {
      id = 4;
      icon = "chill";
    };
  };

  # Seed only a valid empty session store; the upstream writer performs the merge.
  zenSessionBootstrap = pkgs.writeShellApplication {
    name = "bootstrap-zen-session-store";
    runtimeInputs = with pkgs; [
      coreutils
      jq
      mozlz4a
      procps
    ];
    text = ''
      set -Eeuo pipefail

      profile="${zenProfileName}"
      profile_dir="${config.xdg.configHome}/zen/$profile"
      sessions_file="$profile_dir/zen-sessions.jsonlz4"

      # Ignore empty or malformed stores after interrupted shutdowns.
      if [[ -s "$sessions_file" ]]; then
        json_tmp="$(mktemp)"
        if mozlz4a -d "$sessions_file" "$json_tmp" >/dev/null 2>&1 \
          && jq -e '(.spaces | type == "array") and (.tabs | type == "array")' "$json_tmp" >/dev/null 2>&1; then
          rm -f "$json_tmp"
          exit 0
        fi
        rm -f "$json_tmp"
      fi

      # Never seed a live profile; close Zen and rerun the switch instead.
      if pgrep -x zen >/dev/null 2>&1 \
        || pgrep -x zen-beta >/dev/null 2>&1 \
        || pgrep -x zen-twilight >/dev/null 2>&1; then
        echo "zen-sessions: Zen appears to be running; bootstrap skipped for '$profile'"
        exit 0
      fi

      install -d "$profile_dir"
      json_tmp="$(mktemp)"
      staging_dir="$(mktemp -d "$profile_dir/.zen-sessions-staging.XXXXXX")"
      trap 'rm -f "$json_tmp"; rm -rf "$staging_dir"' EXIT
      printf '%s\n' '{"spaces":[],"tabs":[],"folders":[],"groups":[],"splitViewData":[]}' > "$json_tmp"
      mozlz4a "$json_tmp" "$staging_dir/zen-sessions.jsonlz4"
      install -m 0600 "$staging_dir/zen-sessions.jsonlz4" "$sessions_file"
      echo "zen-sessions: seeded empty store for '$profile'"
    '';
  };

  xournalppLocalConfig = "${config.xdg.configHome}/xournalpp";
  xournalppSettings = pkgs.writeText "xournalpp-settings.xml" (
    builtins.replaceStrings
      [ "@XOURNALPP_CONFIG_HOME@" "tokyo-night.gpl"
        "name=\"themeVariant\" value=\"useSystem\""
        "name=\"backgroundColor\" value=\"4279900966\""
        "backgroundTypeConfig=f1=#596575,af1=#111318&#10;backgroundColor=#111318" ]
      [ "${config.xdg.configHome}/xournalpp" "livara.gpl"
        "name=\"themeVariant\" value=\"forceDark\""
        "name=\"backgroundColor\" value=\"4278190080\""
        "backgroundTypeConfig=f1=#FFFFFF,af1=#808080&#10;backgroundColor=#000000" ]
      (builtins.readFile "${inputs.xournal-conf}/xournalpp/settings.xml")
  );
  xournalppToolbar = pkgs.writeText "xournalpp-toolbar.ini" (
    builtins.replaceStrings
      [ "toolbarTop1=PEN,ERASER,HIGHLIGHTER" ]
      [ "toolbarTop1=HIGHLIGHTER,ERASER,PEN" ]
      (builtins.readFile "${inputs.xournal-conf}/xournalpp/toolbar.ini")
  );
  xournalppPalette = "${inputs.xournal-conf}/xournalpp/palettes/livara.gpl";

in
{
  programs.nixvim = {
    enable = true;
    nixpkgs.source = inputs.nixpkgs;
    nixpkgs.config.allowUnfreePredicate = pkg: lib.elem (lib.getName pkg) [ "copilot-language-server" ];
    imports = [ inputs.vim-conf.lib.nixvimModule ];
  };

  programs.zen-browser = {
    enable = true;
    policies = mozillaPolicies;

    # One profile contains four Spaces; each maps to one container and four Essentials.
    # Close Zen before switching so the writer can merge session state safely.
    profiles = {
      "${zenProfileName}" = {
        id = 0;
        name = "Personal";
        path = "personal";
        storeId = "f1e6811d";
        isDefault = true;
        spacesForce = true;
        containers = {
          Personal = zenContainers.Personal;
          School = zenContainers.School;
          Programming = zenContainers.Programming;
          Hobby = zenContainers.Hobby;
        };
        containersForce = true;
        spaces = {
          "Personal" = {
            id = "f1e6811d-d3a4-4d65-aa05-6ea5b23e75f3";
            position = 1000;
            icon = "chrome://browser/skin/zen-icons/home.svg";
            container = 1;
            pins = {
              "YouTube" = {
                id = "fb42feb2-aeb4-4c68-b0e6-ec45ad97aef5";
                url = "https://www.youtube.com";
                position = 100;
                isEssential = true;
                container = 1;
              };
              "WhatsApp" = {
                id = "234e1296-1b77-484c-a409-bf50d441adc6";
                url = "https://web.whatsapp.com";
                position = 200;
                isEssential = true;
                container = 1;
              };
              "Discord" = {
                id = "49af7c02-464e-44d4-8a01-f77d90325fb0";
                url = "https://discord.com/app";
                position = 300;
                isEssential = true;
                container = 1;
              };
              "Reddit" = {
                id = "aa126b37-fd04-49a0-be36-ee84fe5454e6";
                url = "https://www.reddit.com";
                position = 400;
                isEssential = true;
                container = 1;
              };
            };
          };
          "School" = {
            id = "4fb4f402-d1f2-44e5-a9ea-c982a2e0a9a8";
            position = 2000;
            icon = "chrome://browser/skin/zen-icons/selectable/briefcase.svg";
            container = 2;
            pins = {
              "Desmos" = {
                id = "022f0024-d7f5-4560-a930-576398b7fe11";
                url = "https://www.desmos.com/calculator";
                position = 100;
                isEssential = true;
                container = 2;
              };
              "Telegram" = {
                id = "8a6ecd1f-22d0-4293-bed9-d5775d4e7cae";
                url = "https://web.telegram.org";
                position = 200;
                isEssential = true;
                container = 2;
              };
              "Wolfram Alpha" = {
                id = "6e06385b-7876-4861-9b02-cb2cdb5e5010";
                url = "https://www.wolframalpha.com";
                position = 300;
                isEssential = true;
                container = 2;
              };
              "Project Euler" = {
                id = "650a2fca-7fef-4f31-86f1-3c6d250c0057";
                url = "https://projecteuler.net/archives";
                position = 400;
                isEssential = true;
                container = 2;
              };
            };
          };
          "Programming" = {
            id = "5abe9e1a-ad06-43e7-b7ce-da15cdc90062";
            position = 3000;
            icon = "chrome://browser/skin/zen-icons/selectable/code.svg";
            container = 3;
            pins = {
              "Alura" = {
                id = "50f9e374-7439-49d3-ae22-5b5ffb24a0bb";
                url = "https://www.alura.com.br/";
                position = 100;
                isEssential = true;
                container = 3;
              };
              "OneCompiler" = {
                id = "b9b80d2d-dba1-41c9-9b76-2f55999670b4";
                url = "https://onecompiler.com";
                position = 200;
                isEssential = true;
                container = 3;
              };
              "DevDocs" = {
                id = "e2c333ea-c821-48ea-aa3e-4ae5def4029f";
                url = "https://devdocs.io";
                position = 300;
                isEssential = true;
                container = 3;
              };
              "GitHub" = {
                id = "e50b518d-73ce-4444-a2ce-90211905ae6a";
                url = "https://github.com";
                position = 400;
                isEssential = true;
                container = 3;
              };
            };
          };
          "Hobby" = {
            id = "87178d47-21ed-4540-9739-9272e6a4ab3c";
            position = 4000;
            icon = "chrome://browser/skin/zen-icons/selectable/game-controller.svg";
            container = 4;
            pins = {
              "Monkeytype" = {
                id = "08d3f6a7-ef95-494c-abe3-a5f16c5c8679";
                url = "https://monkeytype.com";
                position = 100;
                isEssential = true;
                container = 4;
              };
              "NixOS & Flakes" = {
                id = "356cd183-540b-4349-b4cd-a97a9ea52582";
                url = "https://nixos-and-flakes.ieda.me/";
                position = 200;
                isEssential = true;
                container = 4;
              };
              "GTNH Chinese Wiki" = {
                id = "d0d6a55e-7dc0-4c38-8d7b-cd1f3e8f7af9";
                url = "https://gtnh.huijiwiki.com/wiki/%E9%A6%96%E9%A1%B5";
                position = 300;
                isEssential = true;
                container = 4;
              };
              "NEPS Academy" = {
                id = "a2b50703-8af3-4479-9167-4711ce025679";
                url = "https://neps.academy/exercises";
                position = 400;
                isEssential = true;
                container = 4;
              };
            };
          };
        };
        pinsForce = true;
        pinsForceAction = "demote";
        search = browserSearch;
        userChrome = firefoxProfileUserChrome;
        settings = zenProfileSettings;
      };
    };
  };

  # Seed the profile store after the write boundary and before the upstream writer.
  home.activation.bootstrapZenSessionStores =
    lib.hm.dag.entryBetween
      [
        "zen-browser-${zenProfileName}"
      ]
      [
        "writeBoundary"
      ]
      ''
        ${zenSessionBootstrap}/bin/bootstrap-zen-session-store
      '';

  # Shared extension policy for Firefox and Zen; Firefox also gets Adaptive Tab Bar Colour.
  programs.firefox = {
    enable = true;
    policies = firefoxPolicies;
    profiles.default = {
      id = 0;
      isDefault = true;
      search = browserSearch;
      settings = {
        "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
        # 2 means dark; never inherit a possibly-light desktop preference.
        "layout.css.prefers-color-scheme.content-override" = 2;
        "browser.theme.content-theme" = 2;
        "browser.theme.toolbar-theme" = 2;
        "svg.context-properties.content.enabled" = true;
        # Remove shortcuts from the new-tab page.
        "browser.newtabpage.activity-stream.feeds.topsites" = false;
        "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;
        "browser.newtabpage.activity-stream.showSearchShortcuts" = false;
        "browser.newtabpage.activity-stream.default.sites" = "";
        "browser.topsites.contile.enabled" = false;
        "browser.newtabpage.activity-stream.system.showSponsored" = false;
        "browser.newtabpage.activity-stream.showSponsored" = false;
      };
      userChrome = firefoxProfileUserChrome;
    };
  };

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    shellAliases = {
      ll = "ls -l";
      update = "cd ~/.config/nixos && ./install.sh";
    };
    history = {
      size = 10000;
      path = "${config.home.homeDirectory}/.zsh_history";
    };
    oh-my-zsh = {
      enable = true;
      plugins = [
        "git"
        "sudo"
      ];
      theme = "robbyrussell";
    };
  };

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };

  home.packages =
    with pkgs;
    [
      nerd-fonts.jetbrains-mono
      git
      xournalpp
      easyeffects
    ]
    ++ lib.optionals studyPlannerEnabled [ studyPlanner ];

  # Native Xournal++ files are mutable; seed them once after HM links exist and
  # keep only the document-name preference aligned on later activations.
  xdg.configFile."xournalpp/.livara-managed".text = "Managed by Home Manager; missing native files are seeded once and defaultSaveName is aligned during activation.\n";
  xdg.configFile."xournalpp/default_template.tex".source =
    "${inputs.xournal-conf}/xournalpp/default_template.tex";

  home.activation.seedXournalppConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    xournal_dir=${lib.escapeShellArg xournalppLocalConfig}
    if ${pkgs.procps}/bin/pgrep -x xournalpp >/dev/null 2>&1; then
      echo "xournalpp: application is running; skipping configuration activation."
    else
      if [ ! -d "$xournal_dir/palettes" ]; then
        $DRY_RUN_CMD ${pkgs.coreutils}/bin/mkdir -p "$xournal_dir/palettes"
      fi
      if [ ! -e "$xournal_dir/settings.xml" ]; then
        $DRY_RUN_CMD ${pkgs.coreutils}/bin/install -m 0644 ${xournalppSettings} "$xournal_dir/settings.xml"
      fi
      if [ ! -e "$xournal_dir/toolbar.ini" ]; then
        $DRY_RUN_CMD ${pkgs.coreutils}/bin/install -m 0644 ${xournalppToolbar} "$xournal_dir/toolbar.ini"
      fi
      if [ ! -e "$xournal_dir/palettes/livara.gpl" ]; then
        $DRY_RUN_CMD ${pkgs.coreutils}/bin/install -m 0644 ${xournalppPalette} "$xournal_dir/palettes/livara.gpl"
      fi
      if [ -f "$xournal_dir/settings.xml" ] && [ -w "$xournal_dir/settings.xml" ]; then
        $DRY_RUN_CMD ${pkgs.gnused}/bin/sed -E -i 's|(<property name="defaultSaveName" value=")[^"]*(")|\1%F\2|' "$xournal_dir/settings.xml"
        if ! ${pkgs.gnugrep}/bin/grep -q 'name="defaultSaveName"' "$xournal_dir/settings.xml"; then
          $DRY_RUN_CMD ${pkgs.gnused}/bin/sed -i 's|</settings>|  <property name="defaultSaveName" value="%F"/>\n</settings>|' "$xournal_dir/settings.xml"
        fi
      fi
    fi
  '';

  # Okular: dark paper only, without inverting text or embedded images.
  xdg.configFile."okularpartrc".text = ''
    [Document]
    ChangeColors=true
    RenderMode=Paper
    PaperColor=30,30,30
  '';

  # Restore the native Nautilus desktop entry at user priority.
  # DBusActivatable=false keeps launches on the declared executable.
  home.file.".local/share/applications/org.gnome.Nautilus.desktop".text = ''
    [Desktop Entry]
    Name=Files
    Comment=Access and organize files
    Exec=${pkgs.nautilus}/bin/nautilus --new-window %U
    Icon=org.gnome.Nautilus
    Terminal=false
    Type=Application
    StartupNotify=true
    DBusActivatable=false
    Categories=GNOME;GTK;Utility;Core;FileManager;
    MimeType=inode/directory;application/x-7z-compressed;application/zip;application/gzip;
  '';

  xdg.desktopEntries.livara-study-planner = lib.mkIf studyPlannerEnabled {
    name = "Livara Study Planner";
    genericName = "Study Schedule Planner";
    comment = "Plan reusable study blocks and alternating cycles";
    exec = "${studyPlanner}/bin/livara-study-planner gui";
    terminal = false;
    icon = "livara-study-planner";
    type = "Application";
    categories = [
      "Education"
      "Office"
    ];
  };

  xdg.desktopEntries."com.github.xournalpp.xournalpp" = {
    name = "Xournal++";
    genericName = "Handwritten Notes";
    comment = "Open Xournal++ journals";
    exec = "${pkgs.xournalpp}/bin/xournalpp %F";
    terminal = false;
    icon = "com.github.xournalpp.xournalpp";
    type = "Application";
    mimeType = [ "application/x-xopp" ];
    categories = [
      "Education"
      "Office"
    ];
  };

  xdg.desktopEntries.nvim = {
    name = "Neovim (NixVim)";
    genericName = "Editor";
    comment = "Edit text files";
    exec = "wezterm start --always-new-process -- nvim %F";
    terminal = false;
    icon = "nvim";
    type = "Application";
    mimeType = [
      "text/plain"
      "text/x-java"
      "text/x-csrc"
      "text/x-c++src"
      "text/x-python"
      "application/json"
      "text/html"
      "text/css"
      "application/javascript"
    ];
    categories = [
      "Development"
      "Utility"
      "TextEditor"
    ];
  };

  # Keep implementation/configuration helpers out of the application launcher.
  # NoDisplay preserves their desktop entries for MIME/actions and diagnostics.
  xdg.desktopEntries = {
    qt5ct = {
      name = "Qt5 Settings";
      noDisplay = true;
    };
    qt6ct = {
      name = "Qt6 Settings";
      noDisplay = true;
    };
    "gtk3-widget-factory" = {
      name = "GTK Widget Factory";
      exec = "gtk3-widget-factory";
      noDisplay = true;
    };
    "org.gtk.WidgetFactory4" = {
      name = "GTK Widget Factory";
      exec = "gtk4-widget-factory";
      noDisplay = true;
    };
    "gtk3-demo" = {
      name = "GTK Demo";
      exec = "gtk3-demo";
      noDisplay = true;
    };
    "org.gtk.Demo4" = {
      name = "GTK Demo";
      exec = "gtk4-demo";
      noDisplay = true;
    };
    "org.gtk.PrintEditor4" = {
      name = "Print Editor";
      exec = "gtk4-print-editor %f";
      noDisplay = true;
    };
    swappy = {
      name = "Swappy";
      exec = "swappy -f %f";
      noDisplay = true;
    };
    "org.pulseaudio.pavucontrol" = {
      name = "Volume Control";
      exec = "pavucontrol";
      noDisplay = true;
    };
    mpv = {
      name = "mpv Media Player";
      noDisplay = true;
    };
    "nixos-manual" = {
      name = "NixOS Manual";
      noDisplay = true;
    };
    "nixos-manual-html" = {
      name = "NixOS Manual";
      noDisplay = true;
    };
    satty = {
      name = "Satty Image Editor";
      noDisplay = true;
    };
    "org.gtk.Shaper" = {
      name = "Icon Editor";
      exec = "gtk4-icon-editor";
      noDisplay = true;
    };
    jupyterlab = {
      name = "JupyterLab";
      exec = "jupyter-lab %f";
      noDisplay = true;
    };
    "org.gtk.gtk4.NodeEditor" = {
      name = "Node Editor";
      exec = "gtk4-node-editor";
      noDisplay = true;
    };
  };

  xdg.dataFile."icons/hicolor/scalable/apps/livara-study-planner.svg".source =
    ./assets/livara-launcher-logo.svg;

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "application/pdf" = [ "okularApplication_pdf.desktop" ];
      "application/epub+zip" = [ "com.github.johnfactotum.Foliate.desktop" ];
      "application/x-xopp" = [ "com.github.xournalpp.xournalpp.desktop" ];
      "text/plain" = [ "nvim.desktop" ];
      "application/zip" = [ "org.gnome.FileRoller.desktop" ];
      "application/x-7z-compressed" = [ "org.gnome.FileRoller.desktop" ];
      "application/gzip" = [ "org.gnome.FileRoller.desktop" ];
      # Nautilus is the native GTK/GVFS directory opener.
      "inode/directory" = [ "org.gnome.Nautilus.desktop" ];
    };
  };

  xdg.userDirs = {
    enable = true;
    createDirectories = true;
    setSessionVariables = true;
    # niri has no desktop-icons concept; suppress the XDG Desktop dir so
    # Home Manager does not create an empty ~/Desktop every activation.
    desktop = null;
    publicShare = null;
    pictures = "${config.home.homeDirectory}/Pictures";
    music = "${config.home.homeDirectory}/Musics";
  };

}
