{pkgs, ...}: let
  settings = import ./yazi.nix;
  keymap = import ./keymap.nix;
  theme = import ./theme.nix;

  # ADDED 2026-11-19: Spickzettel in der Kopfzeile von yazi (oben rechts).
  # Jeder Eintrag ist ein Stück Text; unten werden sie mit " · " verbunden.
  # Einträge, die sitzen, hier durch neue ersetzen. Die Zeile muss in die
  # Fensterbreite passen, sonst wird sie abgeschnitten. Alle Tasten: `~` in yazi.
  spickzettel = [
    "~ Hilfe"
    "Leer wählen"
    "y kopieren"
    "x ausschneiden"
    "p einfügen"
    "d Papierkorb"
    "r umbenennen"
    "a neu"
    "/ suchen"
    ", sortieren"
    "i Spalten"
  ];

  # ADDED 2026-12-05: Ordner, in denen das Neueste (zuletzt geändert) oben
  # steht. Pfade relativ zu ~; Unterordner zählen mit. Alle anderen Ordner
  # werden bei jedem Wechsel auf natürliche ABC-Sortierung zurückgesetzt.
  neuesteZuerst = [
    "Downloads"
    "Handy-Fotos"
    "Pictures/ScreenShots" # niri (screenshot-path in modules/meo/niri/default.nix)
    "Pictures/Screenshots" # swappy
  ];

  # Kleines Plugin: hört auf jeden Ordnerwechsel (cd) und setzt die Sortierung.
  # Eine mit `,` von Hand gewählte Sortierung gilt bis zum nächsten Wechsel.
  ordner-sortierung = pkgs.writeTextDir "main.lua" ''
    local home = os.getenv("HOME")
    local neueste = { ${builtins.concatStringsSep ", " (map (p: ''"${p}"'') neuesteZuerst)} }

    local function ist_neueste(pfad)
      for _, rel in ipairs(neueste) do
        local p = home .. "/" .. rel
        if pfad == p or pfad:sub(1, #p + 1) == p .. "/" then
          return true
        end
      end
      return false
    end

    local function setup()
      ps.sub("cd", function()
        local pfad = tostring(cx.active.current.cwd)
        if ist_neueste(pfad) then
          ya.emit("sort", { "mtime", reverse = true, dir_first = false })
        else
          ya.emit("sort", { "natural", reverse = false, dir_first = true, sensitive = false })
        end
      end)
    end

    return { setup = setup }
  '';
in {
  programs.yazi = {
    enable = true;
    enableZshIntegration = true;
    enableBashIntegration = true;
    enableFishIntegration = true;
    shellWrapperName = "yy";
    settings = settings;
    keymap = keymap;
    theme = theme;
    plugins = {
      lazygit = pkgs.yaziPlugins.lazygit;
      full-border = pkgs.yaziPlugins.full-border;
      git = pkgs.yaziPlugins.git;
      smart-enter = pkgs.yaziPlugins.smart-enter;
      glow = pkgs.yaziPlugins.glow;
      # ADDED 2026-08-20: kuratierte Plugin-Erweiterung (Keybinds in keymap.nix,
      # ouch-Previewer in yazi.nix). Alle aus pkgs.yaziPlugins (reproduzierbar).
      jump-to-char = pkgs.yaziPlugins.jump-to-char;
      smart-filter = pkgs.yaziPlugins.smart-filter;
      mount = pkgs.yaziPlugins.mount;
      chmod = pkgs.yaziPlugins.chmod;
      ouch = pkgs.yaziPlugins.ouch;
      bookmarks = pkgs.yaziPlugins.bookmarks;
      # ADDED 2026-11-19: Vorschau maximieren (T), Papierkorb zurückholen (u/U).
      toggle-pane = pkgs.yaziPlugins.toggle-pane;
      restore = pkgs.yaziPlugins.restore;
      # ADDED 2026-12-07: vier weitere aus der offiziellen Sammlung
      # (yazi-rs/plugins). Tasten in keymap.nix: p, + und =, g s, c v.
      smart-paste = pkgs.yaziPlugins.smart-paste;
      zoom = pkgs.yaziPlugins.zoom;
      vcs-files = pkgs.yaziPlugins.vcs-files;
      diff = pkgs.yaziPlugins.diff;
      # ADDED 2026-12-05: Sortierung pro Ordner (Liste `neuesteZuerst` oben).
      ordner-sortierung = ordner-sortierung;
      # what-size ist nicht in nixpkgs, darum direkt von GitHub auf einen festen
      # Stand gepinnt (braucht yazi >= 26.8.15). Taste: i g.
      what-size = pkgs.fetchFromGitHub {
        owner = "pirafrank";
        repo = "what-size.yazi";
        rev = "1cb456f8c428a393a65708b45b8c56404d52f326";
        hash = "sha256-lhanC44L4haM7cgqCOhfxk0Rpi/FueBgIdXDiXuzevc=";
      };
      # MODIFIED: Deprecation-Fix — yatline 0.5.0 ruft in main.lua noch die alte
      # File:icon()-API auf (`hovered:icon().text`) -> Warnung beim yazi-Start.
      # Patch auf die neue th.icon:match(file)-API, mit Leer-Fallback falls eine
      # Datei kein Icon hat. (th ist ein yazi-Runtime-Global.)
      yatline = pkgs.yaziPlugins.yatline.overrideAttrs (o: {
        postInstall = (o.postInstall or "") + ''
          sed -i 's/hovered:icon()/(th.icon:match(hovered) or { text = "" })/' "$out/main.lua"
        '';
      });
    };

    initLua = ''
      require("full-border"):setup()
      require("git"):setup()
      require("ordner-sortierung"):setup()
      require("smart-enter"):setup {
        open_multi = true,
      }
      -- ADDED 2026-08-20: yatline (Lualine-artige Status/Header-Line). Ohne
      -- config-Argument nutzt setup() die eingebauten Defaults (safe).
      -- MODIFIED 2026-11-19: Kopfzeile rechts zeigt den Spickzettel (Liste
      -- `spickzettel` oben in dieser Datei) statt des ausgeschriebenen Datums.
      require("yatline"):setup({
        header_line = {
          left = {
            section_a = { { type = "line", name = "tabs" } },
          },
          right = {
            section_a = { { type = "string", name = "date", params = { "%H:%M" } } },
            section_c = {
              { type = "string", custom = true, name = "${builtins.concatStringsSep " · " spickzettel}" },
            },
          },
        },
      })

      -- ADDED 2026-11-19: Standard-Spalte wie im Windows-Explorer: Grösse und
      -- Änderungsdatum, rechtsbündig, damit die Werte untereinander stehen.
      -- Ordner haben keine Grösse (yazi rechnet sie nicht von sich aus aus).
      function Linemode:groesse_datum()
        local time = math.floor(self._file.cha.mtime or 0)
        local datum = time == 0 and "" or os.date("%d.%m.%Y %H:%M", time)
        local size = self._file:size()
        local groesse = size and ya.readable_size(size) or ""
        return string.format("%8s  %16s", groesse, datum)
      end

      function Linemode:mtime_ch()
        local time = math.floor(self._file.cha.mtime or 0)
        if time == 0 then return "" end
        return os.date(" %d.%m.%Y %H:%M", time)
      end

      function Linemode:btime_ch()
        local time = math.floor(self._file.cha.btime or 0)
        if time == 0 then return "" end
        return os.date(" %d.%m.%Y %H:%M", time)
      end
    '';
  };

  # ADDED 2026-08-20: CLI-Tools, die die yazi-Plugins/Previews brauchen.
  # ouch = Archiv-Handling (ouch-Plugin), chafa = Bild-Preview-Fallback,
  # imagemagick/fd/p7zip = Previews & Suche.
  home.packages = with pkgs; [
    # ADDED 2026-12-07: y kopiert auch ins System-Clipboard (Taste in keymap.nix).
    (import ./yazi-clip.nix {inherit pkgs;})
    ouch
    trash-cli # ADDED 2026-11-19: braucht das restore-Plugin (u/U)
    imagemagick
    chafa
    fd
    p7zip
  ];
}
