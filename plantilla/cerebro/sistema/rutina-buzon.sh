#!/usr/bin/env bash
# Rutina diaria: incorpora las notas del buzón a las páginas del cerebro.
# Corre en una máquina propia (necesita llegar al repo privado) con Claude Code con sesión iniciada.
# Si no hay notas "seguras" no llama a Claude y no gasta nada.
#
#   rutina-buzon.sh            → pasa la rutina
#   rutina-buzon.sh --instalar → la programa a diario a las 08:30
#                                (Linux: temporizador de systemd · Mac: launchd · Windows: Programador de tareas)
# Instálala SOLO en una máquina, para que dos rutinas no pisen la misma nota.

set -u
BASE="${CEREBRO_DIR:-$HOME/cerebro}"
REPOS=(cerebro cerebro-privado)
AQUI="$BASE/cerebro/sistema"
LOG="${XDG_CACHE_HOME:-$HOME/.cache}/cerebro-rutina.log"
KEY="$HOME/.ssh/id_ed25519_cerebro"
export PATH="$HOME/.local/bin:$HOME/.claude/local:/opt/homebrew/bin:/usr/local/bin:$PATH"
export GIT_SSH_COMMAND="ssh -o ConnectTimeout=15 -o BatchMode=yes$([ -f "$KEY" ] && echo " -i $KEY")" GIT_TERMINAL_PROMPT=0
command -v timeout >/dev/null || timeout() { shift; "$@"; }

if [ "${1:-}" = "--instalar" ]; then
  case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*)
      bash_win="$(cygpath -w "$(command -v bash)")"
      schtasks //Create //F //SC DAILY //ST 08:30 //TN cerebro-rutina \
        //TR "\"$bash_win\" -lc 'bash ~/cerebro/cerebro/sistema/rutina-buzon.sh'" && echo "Tarea 'cerebro-rutina' creada (08:30)."
      ;;
    Darwin)
      pl="$HOME/Library/LaunchAgents/cerebro.rutina.plist"; mkdir -p "$(dirname "$pl")"
      cat > "$pl" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>cerebro.rutina</string>
  <key>ProgramArguments</key><array><string>/bin/bash</string><string>$AQUI/rutina-buzon.sh</string></array>
  <key>StartCalendarInterval</key><dict><key>Hour</key><integer>8</integer><key>Minute</key><integer>30</integer></dict>
</dict></plist>
PL
      launchctl unload "$pl" 2>/dev/null; launchctl load "$pl" && echo "launchd: cerebro.rutina (08:30)."
      ;;
    *)
      U="$HOME/.config/systemd/user"; mkdir -p "$U"
      cat > "$U/cerebro-rutina.service" <<UNIT
[Unit]
Description=Segundo cerebro: incorporar el buzón
After=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/bin/env bash $AQUI/rutina-buzon.sh
UNIT
      cat > "$U/cerebro-rutina.timer" <<UNIT
[Unit]
Description=Segundo cerebro: rutina diaria del buzón

[Timer]
OnCalendar=*-*-* 08:30
Persistent=true
RandomizedDelaySec=5min

[Install]
WantedBy=timers.target
UNIT
      systemctl --user daemon-reload && systemctl --user enable --now cerebro-rutina.timer
      systemctl --user list-timers cerebro-rutina.timer --no-pager | head -3
      ;;
  esac
  exit 0
fi

mkdir -p "$(dirname "$LOG")"
di() { echo "$(date '+%F %T') $*" | tee -a "$LOG"; }

# Un solo pase a la vez (flock no existe en todos los sistemas)
if command -v flock >/dev/null; then
  exec 9>"${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/cerebro-rutina.lock"
  flock -n 9 || { di "ya hay una rutina en marcha; salgo"; exit 0; }
fi

for r in "${REPOS[@]}"; do
  [ -d "$BASE/$r/.git" ] || { di "$r no está clonado"; exit 1; }
  if git -C "$BASE/$r" rev-parse -q --verify '@{u}' >/dev/null 2>&1 &&
     ! timeout 60 git -C "$BASE/$r" pull -q --rebase --autostash >>"$LOG" 2>&1; then
    di "no puedo actualizar $r (¿sin red o sin servidor?); lo dejo para el próximo pase"; exit 0
  fi
  if [ -n "$(git -C "$BASE/$r" status --porcelain)" ]; then
    di "$r tiene cambios sin guardar; no paso la rutina para no mezclarlos"; exit 0
  fi
done

seguras=$(grep -lsE '^seguridad:[[:space:]]*segura' "$BASE"/cerebro/buzon/*.md "$BASE"/cerebro-privado/buzon/*.md 2>/dev/null | grep -vc 'README.md$')
if [ "$seguras" -eq 0 ]; then di "nada que incorporar"; exit 0; fi
di "incorporando $seguras nota(s)…"

cd "$BASE" || exit 1
if ! CEREBRO_SYNC_OFF=1 timeout 900 claude -p "$(cat "$AQUI/rutina-buzon.md")" \
      --allowedTools "Read,Edit,Write,Glob,Grep,Bash(git -C cerebro rm:*),Bash(git -C cerebro-privado rm:*)" \
      < /dev/null > "$LOG.ultimo" 2>&1; then
  di "Claude falló; deshago lo que haya quedado a medias (detalle en $LOG.ultimo)"
  for r in "${REPOS[@]}"; do git -C "$BASE/$r" reset -q --hard; git -C "$BASE/$r" clean -qfd; done
  exit 1
fi
sed 's/^/    /' "$LOG.ultimo" >> "$LOG"

for r in "${REPOS[@]}"; do
  d="$BASE/$r"
  [ -n "$(git -C "$d" status --porcelain)" ] || continue
  git -C "$d" add -A
  git -C "$d" commit -q -m "rutina: incorporar el buzón ($(date +%F))"
  if ! git -C "$d" rev-parse -q --verify '@{u}' >/dev/null 2>&1; then di "$r: incorporado (solo local)"
  elif timeout 60 git -C "$d" push -q >>"$LOG" 2>&1; then di "$r: incorporado y subido"
  else di "$r: incorporado, pendiente de subir"; fi
done
