self: super: let
  # ADDED 2026-10-08: ArtCraft Suite (github.com/storytold, Apache-2.0) —
  # native Linux-Alternative zu Affinity/Adobe, in Rust geschrieben, ohne
  # Wine. Zuordnung zu Affinity:
  #   photocraft  ≙ Affinity Photo     (Photoshop-Nachbau, PSD/PSB nativ)
  #   vectorcraft ≙ Affinity Designer  (Illustrator-Nachbau)
  #   designcraft ≙ Affinity Publisher (InDesign-Nachbau)
  # Zusaetzlich: lightcraft (Lightroom), filmcraft (Premiere),
  # effectcraft (After Effects), pdfcraft (Acrobat; Asset heisst bei v0.2.1
  # noch "printcraft", Repo wurde gerade umbenannt).
  # ADDED 2026-10-15: Office-/Audio-/CAD-Teil der Suite:
  #   wordcraft  ≙ Word, gridcraft ≙ Excel, deckcraft ≙ PowerPoint,
  #   soundcraft ≙ Pro Tools (DAW), cadcraft ≙ AutoCAD (2D-Zeichnen).
  # Gleiche Release-Struktur (AppImage + SHA256SUMS.txt), gleicher mkCraft.
  #
  # STATUS: "early alpha" laut Upstream-Badge (Stand 2026-10-08). Erwartbar:
  # fehlende Werkzeuge, Abstuerze, haeufige Releases. Dafuer startet es in
  # <2 s nativ unter niri/Wayland (getestet: PhotoCraft 0.3.0 via appimage-run).
  #
  # Die AppImages buendeln KEINE Libs (kein usr/lib), nur das Rust-Binary —
  # wrapType2 liefert libc/Mesa/Vulkan/Wayland aus der FHS-Sandbox. Dieselbe
  # Basis wie appimage-run, deshalb keine extraPkgs noetig.
  #
  # VERSIONEN: stehen NICHT hier, sondern in artcraft-versions.json
  # (version + sha256 pro App). Gepflegt vom Skript `artcraft-update`
  # (modules/meo/scripts/artcraft-update.nix): holt pro App das neueste
  # GitHub-Release + Hash aus dessen SHA256SUMS.txt. Laeuft automatisch in
  # `fu` und im naechtlichen update-prewarm, d.h. ArtCraft folgt immer Latest,
  # aber nur, wenn das System damit auch baut (fu rollt sonst zurueck).
  # Von Hand: `artcraft-update` (ohne Argument -> ~/nixos-config).
  versions = builtins.fromJSON (builtins.readFile ./artcraft-versions.json);

  # ADDED 2026-11-03: Control-Ports je App (gemeinsam mit claude-code.nix).
  # Der Starter `<app>` haengt `--control <port>` an, damit Claude Code sich
  # jederzeit an die laufende GUI haengen kann (Dokument live bearbeiten).
  control = import ./artcraft-control.nix;

  mkCraft = {
    pname,
    version ? versions.${pname}.version,
    sha256 ? versions.${pname}.sha256,
    description,
    # ADDED 2026-11-13: GitHub-Konto des Herstellers. Default storytold;
    # solidcraft kommt von tangency-labs (siehe unten).
    owner ? "storytold",
    repo ? pname,
    asset ? pname,
    homepage ? "https://github.com/${owner}/${repo}",
    launchArgs ? control.${pname}.launchArgs or null,
    controlPort ? control.${pname}.port or null,
  }:
    super.appimageTools.wrapType2 rec {
      inherit pname version;

      src = super.fetchurl {
        url = "https://github.com/${owner}/${repo}/releases/download/v${version}/${asset}-${version}-linux-x86_64.AppImage";
        inherit sha256;
      };

      # Desktop-Datei + Icon liegen im AppImage-Root (wrapType2 installiert nur
      # $out/bin/${pname}). Dateinamen variieren (ai.storyteller.<name>.*,
      # bei pdfcraft noch ...printcraft...), daher per Glob. Exec= zeigt auf
      # den Upstream-Binary-Namen und wird auf unseren Wrapper umgebogen.
      extraInstallCommands = let
        contents = super.appimageTools.extract {inherit pname version src;};
      in ''
        for f in ${contents}/*.desktop; do
          install -Dm444 "$f" "$out/share/applications/$(basename "$f")"
          sed -i 's|^Exec=.*|Exec=${pname} %F|; s|^TryExec=.*|TryExec=${pname}|' \
            "$out/share/applications/$(basename "$f")"
        done
        for f in ${contents}/*.png; do
          install -Dm444 "$f" "$out/share/pixmaps/$(basename "$f")"
        done
        # ADDED 2026-10-15: Jedes AppImage bringt unter usr/bin auch `<app>-cli`
        # mit (Headless-Engine, Skripte, MCP-Server fuer Claude Code:
        # `<app>-cli mcp`, bzw. `--connect 7979` gegen die mit
        # `<app> --control 7979` gestartete GUI). Das CLI braucht keine
        # FHS-Sandbox: reines Rust-Binary, laeuft dank nix-ld direkt.
        if [ -e "${contents}/usr/bin/${pname}-cli" ]; then
          ln -s "${contents}/usr/bin/${pname}-cli" "$out/bin/${pname}-cli"
        fi
      ''
      + super.lib.optionalString (launchArgs != null) ''
        # ADDED 2026-11-03: Starter umhuellen, damit die GUI immer mit
        # `${launchArgs}` laeuft (Ports: artcraft-control.nix). Eigenes
        # --control auf der Kommandozeile gewinnt. Ist der Port schon belegt
        # (zweite Instanz, z.B. zweite Datei aus dem Dateimanager), startet
        # die GUI ohne Control-Port, statt am belegten Port zu scheitern.
        real=$(readlink -f "$out/bin/${pname}")
        rm "$out/bin/${pname}"
        {
          echo '#!${super.runtimeShell}'
          echo "real=$real"
          cat <<'EOF'
for a in "$@"; do
  case "$a" in --control|--control=*) exec "$real" "$@" ;; esac
done
if ${super.iproute2}/bin/ss -ltnH "sport = :${toString controlPort}" 2>/dev/null | ${super.gnugrep}/bin/grep -q . ; then
  exec "$real" "$@"
fi
exec "$real" ${launchArgs} "$@"
EOF
        } > "$out/bin/${pname}"
        chmod 555 "$out/bin/${pname}"
      '';

      meta = with super.lib; {
        inherit description homepage;
        license = licenses.asl20;
        platforms = ["x86_64-linux"];
        mainProgram = pname;
      };
    };
in {
  photocraft = mkCraft {
    pname = "photocraft";
    description = "Image editor (Photoshop reimplementation in Rust, PSD/PSB)";
  };

  vectorcraft = mkCraft {
    pname = "vectorcraft";
    description = "Vector graphics editor (Illustrator reimplementation in Rust)";
  };

  designcraft = mkCraft {
    pname = "designcraft";
    # 0.9.0 (2026-10-18): Create Guides nimmt die Seite in Ansicht und hat
    # "Apply to: This page / Spread" (vorher immer Seite 1, Workaround war das
    # spread-Feld). Parent-Page-Guides werden auf Body-Seiten noch NICHT
    # gezeichnet (inherited_guides fehlt im Release).
    description = "Page layout and publishing (InDesign reimplementation in Rust)";
  };

  lightcraft = mkCraft {
    pname = "lightcraft";
    description = "Photo library and raw developer (Lightroom reimplementation in Rust)";
  };

  filmcraft = mkCraft {
    pname = "filmcraft";
    description = "Video editor (Premiere Pro reimplementation in Rust)";
  };

  effectcraft = mkCraft {
    pname = "effectcraft";
    description = "Motion graphics and VFX (After Effects reimplementation in Rust)";
  };

  pdfcraft = mkCraft {
    pname = "pdfcraft";
    # Seit v0.6.0 heisst auch das Asset pdfcraft (vorher printcraft).
    description = "PDF workbench (Acrobat reimplementation in Rust)";
  };

  wordcraft = mkCraft {
    pname = "wordcraft";
    description = "Word processor (Microsoft Word reimplementation in Rust, DOCX)";
  };

  gridcraft = mkCraft {
    pname = "gridcraft";
    description = "Spreadsheet (Microsoft Excel reimplementation in Rust, XLSX)";
  };

  deckcraft = mkCraft {
    pname = "deckcraft";
    description = "Presentations (Microsoft PowerPoint reimplementation in Rust, PPTX)";
  };

  soundcraft = mkCraft {
    pname = "soundcraft";
    description = "Digital audio workstation (Avid Pro Tools reimplementation in Rust)";
  };

  cadcraft = mkCraft {
    pname = "cadcraft";
    description = "2D CAD and drafting (AutoCAD reimplementation in Rust, DXF/DWG)";
  };

  # ADDED 2026-11-02: Craft Anything (Repo storytold/craft-anything, MIT oder
  # Apache-2.0) — Reverse-Engineering-Werkbank: analysiert Websites, Apps,
  # Spiele, Firmware und Dateien mit eigenen Decodern/Disassembler und laesst
  # einen Coding-Agenten (zuerst Claude Code) eine eigene Version nachbauen.
  # Gleiche Release-Struktur wie die Suite (AppImage + SHA256SUMS.txt), daher
  # derselbe mkCraft und dieselbe Auto-Update-Kette (artcraft-update).
  # pname hat einen Bindestrich; Repo, Asset und usr/bin-Name heissen gleich.
  craft-anything = mkCraft {
    pname = "craft-anything";
    description = "Reverse-engineering workbench: study any software and rebuild it with a coding agent (Rust)";
  };

  # ADDED 2026-11-11, hierher verschoben 2026-11-13: SolidCraft
  # (github.com/tangency-labs/solidcraft, Apache-2.0) — parametrisches 3D-CAD
  # in Rust (SolidWorks/Fusion-Richtung). Anderer Hersteller als die Suite,
  # aber gleiche Release-Struktur (AppImage + SHA256SUMS.txt, `<app>-cli` unter
  # usr/bin, GUI mit `--control PORT`), daher derselbe mkCraft statt des
  # frueheren eigenen Overlays (modules/meo/solidcraft.nix, geloescht).
  # Damit laeuft es in derselben Kette wie die Suite:
  #   - Version/Hash in artcraft-versions.json (Feld "owner": "tangency-labs"),
  #     gepflegt von artcraft-update, also automatisch in `fu` und im Pre-warm.
  #     Nur stabile Releases; Upstream markiert Release Candidates und
  #     Nightlies als Pre-release, releases/latest liefert sie nicht.
  #   - Starter mit Control-Port, MCP-Server fuer Claude Code
  #     (artcraft-control.nix, claude-code.nix).
  solidcraft = mkCraft {
    pname = "solidcraft";
    owner = "tangency-labs";
    homepage = "https://solidcraft.io";
    description = "Parametric 3D CAD in pure Rust (desktop, web, MCP automation)";
  };

  # ADDED 2026-12-23: restliche Apps der Suite mit stabilem Linux-Release.
  # Gleiche Release-Struktur, also derselbe mkCraft und dieselbe Update-Kette
  # (Eintrag in artcraft-versions.json genuegt, artcraft-update zieht nach).
  # Bewusst NICHT dabei: craft-launcher (laedt Apps selbst nach, also
  # imperativ am Nix-Store vorbei; Asset heisst zudem artcraft-launcher) und
  # loopcraft/boxcraft/autocraft/tokencraft (noch kein Release).
  figcraft = mkCraft {
    pname = "figcraft";
    description = "Interface design and prototyping (Figma-style, in Rust)";
  };

  anicraft = mkCraft {
    pname = "anicraft";
    description = "2D animation editor (Adobe Animate style, in Rust)";
  };

  texturecraft = mkCraft {
    pname = "texturecraft";
    description = "3D texture painting (Substance Painter style, in Rust)";
  };

  materialcraft = mkCraft {
    pname = "materialcraft";
    description = "Node-based material designer (Substance Designer style, in Rust)";
  };

  fontcraft = mkCraft {
    pname = "fontcraft";
    description = "Font manager for the Craft apps";
  };

  stencilcraft = mkCraft {
    pname = "stencilcraft";
    description = "Cutting prep tool (very early development)";
  };

  # tangency-labs (Hersteller von solidcraft), Feld "owner" in
  # artcraft-versions.json wie dort.
  pcbcraft = mkCraft {
    pname = "pcbcraft";
    owner = "tangency-labs";
    description = "Electronics design (schematic and PCB, KiCad compatible, in Rust)";
  };

  fieldcraft = mkCraft {
    pname = "fieldcraft";
    owner = "tangency-labs";
    description = "Simulation for structures, heat and fluids (FEM, in Rust)";
  };
}
