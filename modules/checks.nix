{ inputs, ... }: {
  perSystem = { pkgs, ... }: {
    checks.niri-window-contract = pkgs.runCommand "livara-niri-window-contract" { } ''
      config=${../home/livara/niri.nix}
      grep -Fq 'prefer-no-csd' "$config"
      grep -Fq 'default-column-width { proportion 0.5; }' "$config"
      grep -Fq 'match app-id=r#"^com\.github\.xournalpp\.xournalpp$"#' "$config"
      grep -Fq 'open-maximized-to-edges true' "$config"
      grep -Fq 'open-fullscreen false' "$config"
      grep -Fq 'geometry-corner-radius 12' "$config"
      if grep -Fq 'geometry-corner-radius 0' "$config" || grep -Fq 'clip-to-geometry false' "$config"; then
        exit 1
      fi
      grep -Fq 'match app-id=r#"^org\.wezfurlong\.wezterm$"#' "$config"
      grep -Fq 'default-window-height { proportion 1.0; }' "$config"
      grep -Fq 'match app-id=r#"^org\.vinegarhq\.Sober$"#' "$config"
      grep -Fq 'offset 3.0' "$config"
      grep -Fq 'spawn-at-startup "''${startAmbxst}/bin/livara-start-ambxst"' "$config"
      grep -Fq 'include optional=true "''${config.xdg.configHome}/niri/axctl.generated.kdl"' "$config"
      grep -Fq 'Mod+Shift+S repeat=false { spawn "ambxst" "run" "screenshot"; }' "$config"
      grep -Fq 'Mod+Shift+L repeat=false { spawn "ambxst" "run" "lens"; }' "$config"
      grep -Fq 'Mod+Shift+W repeat=false { spawn "ambxst" "run" "wallpapers"; }' "$config"
      grep -Fq 'playerctl' ${./features/niri.nix}
      ! grep -Eiq 'noctalia|run" "ocr|run" "qr' "$config"
      if grep -Fq 'open-maximized true' "$config" || grep -Eiq 'initial_cols|initial_rows' "$config"; then
        exit 1
      fi
      xournal_settings=${inputs.xournal-conf}/xournalpp/settings.xml
      hardening=${./features/system-hardening.nix}
      latitude=${./hosts/latitude/configuration.nix}
      my_machine=${./hosts/my-machine/configuration.nix}
      themes=${../home/livara/themes.nix}
      stylix=${../home/livara/stylix.nix}
      audiorelay=${./features/audiorelay.nix}
      home_module=${../home/livara/home.nix}
      xournal_sync=${../scripts/sync-xournalpp-config.sh}
      applications=${../home/livara/applications.nix}
      grep -Fq 'name="menubarVisible" value="false"' "$xournal_settings"
      grep -Fq 'name="defaultViewModeAttributes" value="showToolbar,showSidebar"' "$xournal_settings"
      grep -Fq 'system.stateVersion = "26.05"' "$latitude"
      grep -Fq 'system.stateVersion = "26.05"' "$my_machine"
      ! grep -Fq 'services.tlp.pd' "$latitude"
      grep -Fq 'gtk4.enable = false;' "$themes"
      grep -Fq 'stylix.targets.gtk.enable = false;' "$stylix"
      grep -Fq 'stylix.targets.qt.enable = false;' "$stylix"
      ! grep -Fq 'open,openat' "$hardening"
      ! grep -Fq '"livara"' "$hardening" || exit 1
      ! grep -Fq 'NOPASSWD' "$hardening" || exit 1
      grep -Fq 'default = false;' "$audiorelay"
      grep -Fq '$DRY_RUN_CMD mkdir -p' "$home_module"
      grep -Fq 'xdg.configFile."xournalpp/.livara-managed"' "$applications"
      grep -Fq 'entryAfter [ "linkGeneration" ]' "$applications"
      grep -Fq 'required_files=(settings.xml toolbar.ini)' "$xournal_sync"
      grep -Fq 'optional_files=(palettes/livara.gpl default_template.tex)' "$xournal_sync"
      grep -Fq 'userChrome = firefoxProfileUserChrome;' "$applications"
      grep -Fq '"org.gtk.WidgetFactory4"' "$applications"
      grep -Fq '"org.gtk.PrintEditor4"' "$applications"
      grep -Fq '"org.gtk.Shaper"' "$applications"
      grep -Fq 'exec = "jupyter-lab %f"' "$applications"
      ! grep -Fq 'name = "Brandia"' "$applications" || exit 1
      ! grep -Fq 'include optional=true "''${home}/.config/niri/axctl.generated.kdl"' "$config" || exit 1
      grep -Fq ':(glob)**/*.md' ${../home/livara/sync.nix}
      if grep -Fq 'git} -C "$directory" add -A' ${../home/livara/sync.nix}; then
        exit 1
      fi
      bash -n ${../scripts/sync-xournalpp-config.sh}
      touch "$out"
    '';
  };
}
