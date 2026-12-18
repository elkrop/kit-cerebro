#!/usr/bin/env bash
# Sincroniza los dos repos del segundo cerebro. Lo llaman los hooks de Claude Code.
#   cerebro-sync.sh pull   → al empezar sesión: git pull de los dos repos
#   cerebro-sync.sh push   → al cerrar sesión: guarda lo pendiente del buzón y hace push
# Solo hace commit automático de buzon/; el resto de cambios los commitea el agente.
# Nunca bloquea: si no hay red o no llega al servidor privado, lo dice y sigue.

# La rutina diaria hace su propia sincronización y desactiva los hooks con esta variable.
[ -n "${CEREBRO_SYNC_OFF:-}" ] && exit 0

BASE="${CEREBRO_DIR:-$HOME/cerebro}"
REPOS=(cerebro cerebro-privado)
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) SO=windows ;;
  Darwin) SO=mac ;;
  *) SO="$(. /etc/os-release 2>/dev/null; echo "${ID:-linux}")" ;;
esac
AGENTE="claude-code@$(hostname)-$SO"
LOG="${XDG_CACHE_HOME:-$HOME/.cache}/cerebro-sync.log"
KEY="$HOME/.ssh/id_ed25519_cerebro"
export GIT_SSH_COMMAND="ssh -o ConnectTimeout=15 -o BatchMode=yes$([ -f "$KEY" ] && echo " -i $KEY")"
export GIT_TERMINAL_PROMPT=0
command -v timeout >/dev/null || timeout() { shift; "$@"; }

mkdir -p "$(dirname "$LOG")"
estado=()

for r in "${REPOS[@]}"; do
  d="$BASE/$r"
  [ -d "$d/.git" ] || { estado+=("$r: no clonado"); continue; }
  if ! git -C "$d" rev-parse -q --verify '@{u}' >/dev/null 2>&1; then
    # Sin remoto (cerebro-privado solo local): basta con guardar el buzón
    if [ "$1" = push ] && [ -n "$(git -C "$d" status --porcelain -- buzon)" ]; then
      git -C "$d" add -- buzon && git -C "$d" commit -q -m "buzon: autoguardado al cerrar sesión ($AGENTE)" >>"$LOG" 2>&1
    fi
    estado+=("$r: solo local"); continue
  fi
  case "$1" in
    pull)
      if timeout 40 git -C "$d" pull -q --rebase --autostash >>"$LOG" 2>&1; then
        estado+=("$r ✓")
      else
        estado+=("$r ✗ sin acceso (se usa la copia local)")
      fi
      ;;
    push)
      if [ -n "$(git -C "$d" status --porcelain -- buzon)" ]; then
        git -C "$d" add -- buzon
        git -C "$d" commit -q -m "buzon: autoguardado al cerrar sesión ($AGENTE)" >>"$LOG" 2>&1
      fi
      if [ -n "$(git -C "$d" log '@{u}..' --oneline 2>/dev/null)" ]; then
        if timeout 30 git -C "$d" push -q >>"$LOG" 2>&1; then
          estado+=("$r: subido")
        else
          estado+=("$r: pendiente de subir (sin acceso)")
        fi
      else
        estado+=("$r: nada que subir")
      fi
      ;;
    *) echo "uso: $0 pull|push" >&2; exit 2 ;;
  esac
done

msg="Cerebro ($1): $(printf '%s; ' "${estado[@]}")"
if [ "$1" = pull ]; then
  # Notas que la rutina diaria no ha incorporado (dudas que esperan, o rutina sin pasar)
  n=$(find "$BASE"/cerebro/buzon "$BASE"/cerebro-privado/buzon -name '*.md' ! -name README.md 2>/dev/null | wc -l | tr -d ' ')
  [ "$n" -gt 0 ] && msg="$msg buzón: $n nota(s) esperando."
fi
echo "$(date '+%F %T') $msg" >>"$LOG"
echo "$msg"
exit 0
