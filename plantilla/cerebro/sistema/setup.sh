#!/usr/bin/env bash
# Prepara una máquina Linux o Mac para el segundo cerebro (también vale en Git Bash de Windows,
# aunque allí es mejor setup.ps1). Se puede ejecutar varias veces: cada paso comprueba si ya está hecho.
#
#   bash ~/cerebro/cerebro/sistema/setup.sh
#
# Requisitos: git, gh (con sesión iniciada), ssh, jq. Llegar al servidor del repo privado.

set -u
BASE="$HOME/cerebro"
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$AQUI/cerebro.conf"
KEY="$HOME/.ssh/id_ed25519_cerebro"
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) SO=windows ;;
  Darwin) SO=mac ;;
  *) SO="$(. /etc/os-release 2>/dev/null; echo "${ID:-linux}")" ;;
esac
MAQUINA="$(hostname | tr '[:upper:]' '[:lower:]')-$SO"
export GIT_SSH_COMMAND="ssh -o ConnectTimeout=15 -o StrictHostKeyChecking=accept-new -i $KEY"

ok()   { echo "  ✓ $*"; }
paso() { echo; echo "▸ $*"; }
fallo(){ echo "  ✗ $*"; exit 1; }

paso "Herramientas"
falta=()
for c in git gh ssh ssh-keygen jq; do command -v "$c" >/dev/null || falta+=("$c"); done
[ ${#falta[@]} -eq 0 ] || fallo "Faltan: ${falta[*]}. Arch: sudo pacman -S git github-cli openssh jq · Debian/Ubuntu: sudo apt install git gh openssh-client jq · Mac: brew install git gh jq"
ok "git, gh, ssh, jq"

paso "GitHub"
gh auth status >/dev/null 2>&1 || fallo "Inicia sesión primero: gh auth login --hostname github.com --git-protocol https --web"
gh auth setup-git
ok "sesión de gh y git configurado para usarla"
if ! git config --global user.name >/dev/null;  then read -rp "  Tu nombre para git: " v;  git config --global user.name "$v"; fi
if ! git config --global user.email >/dev/null; then read -rp "  Tu email para git: " v;   git config --global user.email "$v"; fi
ok "identidad de git: $(git config --global user.name) <$(git config --global user.email)>"

paso "Repo general"
mkdir -p "$BASE"
[ -d "$BASE/cerebro/.git" ] && ok "cerebro ya clonado" || { gh repo clone "$REPO_GITHUB" "$BASE/cerebro" -- -q && ok "cerebro clonado"; }

paso "Repo privado"
if [ -d "$BASE/cerebro-privado/.git" ]; then ok "cerebro-privado ya está en $BASE/cerebro-privado"
elif [ -z "$PRIVADO_URL" ]; then
  echo "  ! cerebro-privado es solo local (PRIVADO_URL vacío en sistema/cerebro.conf) y no está en esta máquina."
  echo "    Esta máquina tendrá solo la parte general. Para compartirlo, ver el README del kit (opciones A/B)."
else
  mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
  if [ -f "$KEY" ]; then ok "ya existe $KEY"; else
    ssh-keygen -q -t ed25519 -f "$KEY" -N "" -C "$MAQUINA-cerebro" && ok "creada $KEY"
  fi
  if git ls-remote "$PRIVADO_URL" >/dev/null 2>&1; then
    git clone -q "$PRIVADO_URL" "$BASE/cerebro-privado" || fallo "no pude clonar $PRIVADO_URL"
    git -C "$BASE/cerebro-privado" config core.sshCommand "ssh -i $KEY"
    ok "cerebro-privado clonado"
  else
    echo
    echo "  El servidor privado todavía no acepta esta máquina. Añade esta clave pública:"
    echo
    echo "    $(cat "$KEY.pub")"
    echo
    echo "  · Forgejo/Gitea: Ajustes → Claves SSH/GPG → Añadir clave (título: $MAQUINA)"
    echo "  · Repo bare por SSH: añádela a ~/.ssh/authorized_keys del servidor (ssh-copy-id -i $KEY.pub usuario@servidor)"
    echo
    fallo "Después vuelve a ejecutar este script. (Si ya la añadiste: ¿estás en casa o con la VPN?)"
  fi
fi

paso "Claude Code"
mkdir -p "$HOME/.claude"
if [ -f "$HOME/.claude/CLAUDE.md" ] && grep -q "Segundo cerebro de $NOMBRE" "$HOME/.claude/CLAUDE.md"; then ok "~/.claude/CLAUDE.md ya apunta al cerebro"; else
  { [ -s "$HOME/.claude/CLAUDE.md" ] && echo; cat "$AQUI/agente-global.md"; } >> "$HOME/.claude/CLAUDE.md"
  ok "~/.claude/CLAUDE.md"
fi
S="$HOME/.claude/settings.json"
[ -s "$S" ] || echo '{}' > "$S"
cp "$S" "$S.antes-cerebro"
tmp="$(mktemp)"
jq '
  def anade(ev; cmd):
    if ([.hooks[ev][]?.hooks[]?.command] | index(cmd)) then .
    else .hooks[ev] += [{hooks: [{type: "command", command: cmd, timeout: 60}]}] end;
  anade("SessionStart"; "bash ~/cerebro/cerebro/sistema/cerebro-sync.sh pull")
  | anade("SessionEnd"; "bash ~/cerebro/cerebro/sistema/cerebro-sync.sh push")
' "$S" > "$tmp" && mv "$tmp" "$S" || fallo "no pude actualizar $S (copia en $S.antes-cerebro)"
cmp -s "$S" "$S.antes-cerebro" && rm "$S.antes-cerebro"
ok "hooks de inicio y cierre en ~/.claude/settings.json"

paso "Codex (si lo usas)"
mkdir -p "$HOME/.codex"
if [ -f "$HOME/.codex/AGENTS.md" ] && grep -q "Segundo cerebro de $NOMBRE" "$HOME/.codex/AGENTS.md"; then ok "~/.codex/AGENTS.md ya apunta al cerebro"; else
  { [ -s "$HOME/.codex/AGENTS.md" ] && echo; sed 's/claude-code@/codex@/' "$AQUI/agente-global.md"; } >> "$HOME/.codex/AGENTS.md"
  ok "~/.codex/AGENTS.md"
fi

paso "Prueba"
bash "$AQUI/cerebro-sync.sh" pull
echo
echo "Listo. Pídele a Claude que apunte esta máquina ($MAQUINA) en sistema/segundo-cerebro.md."
