{pkgs, ...}:
pkgs.writeShellScriptBin "setup-secrets" ''
  set -euo pipefail
  JQ="${pkgs.jq}/bin/jq"

  SECRETS_FILE="$HOME/.zshrc-secrets"

  echo "Setting up local secrets from Bitwarden..."
  echo ""

  # Check login status
  STATUS=$(bw status 2>/dev/null | $JQ -r '.status' 2>/dev/null || echo "unauthenticated")

  if [ "$STATUS" = "unauthenticated" ]; then
    echo "Not logged in. Starting Bitwarden login..."
    bw login
    STATUS=$(bw status | $JQ -r '.status')
  fi

  # Unlock vault if locked
  if [ "$STATUS" = "locked" ]; then
    echo "Vault is locked. Enter your master password to unlock:"
    export BW_SESSION
    BW_SESSION=$(bw unlock --raw)
  fi

  if [ -z "''${BW_SESSION:-}" ]; then
    echo "Could not unlock vault. Run 'bw login' and try again."
    exit 1
  fi

  # --- Fetch ALL items in ONE bw call (much faster than per-item get) ---
  echo "Fetching items from Bitwarden (one call instead of N)..."
  ITEMS=$(bw list items --session "$BW_SESSION" 2>/dev/null || echo "")
  if [ -z "$ITEMS" ] || [ "$ITEMS" = "null" ]; then
    echo "Failed to fetch items from Bitwarden. Try: bw sync"
    exit 1
  fi

  # Helpers: extract username/password by item name (case-sensitive, first match)
  get_password() {
    printf '%s' "$ITEMS" | $JQ -r --arg n "$1" \
      '.[] | select(.name == $n) | .login.password // ""' | head -n1
  }
  get_username() {
    printf '%s' "$ITEMS" | $JQ -r --arg n "$1" \
      '.[] | select(.name == $n) | .login.username // ""' | head -n1
  }

  ERRORS=""

  # --- Notion API Token ---
  NOTION_TOKEN=$(get_password "Notion API Token")
  if [ -z "$NOTION_TOKEN" ]; then
    ERRORS="$ERRORS\n  - \"Notion API Token\" (Password = ntn_...)"
  fi

  # Kraken-API-Block entfernt 2026-07-16: schrieb config.json fuer den
  # Matrix-Quant-Trading-Bot, der abgeschafft wurde (siehe git log --follow
  # modules/meo/trading-bot.nix). Bitwarden-Item "Kraken API" kann bleiben.

  # --- Obsidian Stack CouchDB → services/.env ---
  OBSIDIAN_USER=$(get_username "Obsidian_Printbrigata")
  OBSIDIAN_PW=$(get_password "Obsidian_Printbrigata")

  if [ -n "$OBSIDIAN_USER" ] && [ -n "$OBSIDIAN_PW" ]; then
    OBSIDIAN_DIR="$HOME/obsidian-stack"
    if [ -d "$OBSIDIAN_DIR" ]; then
      ENV_FILE="$OBSIDIAN_DIR/services/.env"
      # If .env doesn't exist, seed from .env.example so other vars remain
      if [ ! -f "$ENV_FILE" ] && [ -f "$OBSIDIAN_DIR/services/.env.example" ]; then
        cp "$OBSIDIAN_DIR/services/.env.example" "$ENV_FILE"
      fi
      # Idempotent: remove old COUCHDB_* lines, then append fresh
      if [ -f "$ENV_FILE" ]; then
        ${pkgs.gnused}/bin/sed -i -e '/^COUCHDB_USER=/d' -e '/^COUCHDB_PASSWORD=/d' "$ENV_FILE"
      else
        touch "$ENV_FILE"
      fi
      {
        echo "COUCHDB_USER=$OBSIDIAN_USER"
        echo "COUCHDB_PASSWORD=$OBSIDIAN_PW"
      } >> "$ENV_FILE"
      chmod 600 "$ENV_FILE"
      echo "  Obsidian CouchDB credentials → $ENV_FILE"
    fi
  else
    ERRORS="$ERRORS\n  - \"Obsidian_Printbrigata\" (Username = Admin_Pb, Password = <your strong password>)"
  fi

  # --- Syncthing: Verschlüsselungspasswort für "dokumente" ans Handy ---
  # Gelesen von services.syncthing (modules/upstream/core/syncthing.nix).
  # Muss auf beiden Hosts identisch sein; printf ohne Zeilenumbruch, weil
  # Syncthing (jq --rawfile) sonst das \n als Teil des Passworts nimmt.
  ST_PW=$(get_password "Syncthing Dokumente Handy")
  if [ -n "$ST_PW" ]; then
    ST_FILE="$HOME/.config/syncthing/handy-dokumente.passwort"
    mkdir -p "$(dirname "$ST_FILE")"
    (umask 077; printf '%s' "$ST_PW" > "$ST_FILE")
    echo "  Syncthing-Passwort → $ST_FILE"
  else
    ERRORS="$ERRORS\n  - \"Syncthing Dokumente Handy\" (Password = Verschlüsselungspasswort fürs Handy)"
  fi

  # --- Home Assistant: langlebiger Zugangstoken (REST-API, 192.168.68.59) ---
  # Gelesen von Skripten/Claude über ~/.config/ha-token. Ohne Zeilenumbruch,
  # damit "Authorization: Bearer $(cat …)" sauber bleibt.
  HA_TOKEN=$(get_password "Home Assistant Token")
  if [ -n "$HA_TOKEN" ]; then
    HA_FILE="$HOME/.config/ha-token"
    (umask 077; printf '%s' "$HA_TOKEN" > "$HA_FILE")
    echo "  Home-Assistant-Token → $HA_FILE"
  else
    ERRORS="$ERRORS\n  - \"Home Assistant Token\" (Password = langlebiger Token aus HA → Profil → Sicherheit)"
  fi

  # --- FritzBox: eigener Benutzer für Claude (TR-064, 192.168.178.1) ---
  # Format KEY=VALUE, damit Skripte es mit `source` laden können.
  FB_USER=$(get_username "FritzBox Claude")
  FB_PW=$(get_password "FritzBox Claude")
  if [ -n "$FB_USER" ] && [ -n "$FB_PW" ]; then
    FB_FILE="$HOME/.config/fritzbox-claude"
    (umask 077; printf 'FRITZ_USER=%s\nFRITZ_PASSWORD=%s\n' "$FB_USER" "$FB_PW" > "$FB_FILE")
    echo "  FritzBox-Zugang → $FB_FILE"
  else
    ERRORS="$ERRORS\n  - \"FritzBox Claude\" (Username + Password des FritzBox-Benutzers für Claude)"
  fi

  # --- TorBox: rclone-Zugang für den Jellyfin-Mount (modules/meo/jellyfin.nix) ---
  # Liegt unter /var/lib (root-Dienst), darum sudo. Key nur über stdin an
  # `rclone obscure -`, damit er nicht in der Prozessliste auftaucht.
  # Nur auf Hosts mit dem Dienst (meo); sonst still überspringen.
  TORBOX_KEY=$(get_password "Torbox-Api")
  if [ -z "$TORBOX_KEY" ]; then
    # Falls als sichere Notiz statt als Login abgelegt
    TORBOX_KEY=$(printf '%s' "$ITEMS" | $JQ -r --arg n "Torbox-Api" \
      '.[] | select(.name == $n) | .notes // ""' | head -n1)
  fi
  if [ -n "$TORBOX_KEY" ] && systemctl cat torbox-mount.service >/dev/null 2>&1; then
    TB_PASS=$(printf '%s' "$TORBOX_KEY" | ${pkgs.rclone}/bin/rclone obscure -)
    sudo install -d -m 0700 /var/lib/torbox-geheim
    printf '[torbox]\ntype = webdav\nurl = https://webdav.torbox.app\nvendor = other\nuser = torbox\npass = %s\n' "$TB_PASS" \
      | sudo ${pkgs.coreutils}/bin/install -m 0600 /dev/stdin /var/lib/torbox-geheim/rclone.conf
    sudo systemctl restart torbox-mount.service
    echo "  TorBox-Zugang → /var/lib/torbox-geheim/rclone.conf (Mount neu gestartet)"
  elif [ -z "$TORBOX_KEY" ]; then
    ERRORS="$ERRORS\n  - \"Torbox-Api\" (Password = API-Key von torbox.app/settings)"
  fi

  # --- Write shell secrets file ---
  {
    echo "# Local secrets – managed by setup-secrets, do not commit"
    [ -n "$NOTION_TOKEN" ] && echo "export NOTION_TOKEN=\"$NOTION_TOKEN\""
  } > "$SECRETS_FILE"
  chmod 600 "$SECRETS_FILE"
  echo "  Shell secrets → $SECRETS_FILE"

  # --- Report missing items ---
  if [ -n "$ERRORS" ]; then
    echo ""
    echo "Missing Bitwarden items (create them in the Bitwarden app):"
    echo -e "$ERRORS"
  fi

  echo ""
  echo "Done. Restart your shell or run: source $SECRETS_FILE"
''
