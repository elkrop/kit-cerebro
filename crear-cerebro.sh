#!/usr/bin/env bash
# Crea el segundo cerebro desde cero, UNA sola vez, en la primera máquina.
# (Para el resto de máquinas: sistema/setup.sh o setup.ps1 dentro del repo ya creado.)
#
#   bash crear-cerebro.sh
#
# Linux, Mac o Git Bash en Windows. Requisitos: git, gh (con sesión iniciada), ssh, jq, perl.

set -u
KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE="$HOME/cerebro"
KEY="$HOME/.ssh/id_ed25519_cerebro"

ok()   { echo "  ✓ $*"; }
paso() { echo; echo "▸ $*"; }
fallo(){ echo "  ✗ $*"; exit 1; }

paso "Comprobaciones"
falta=()
for c in git gh ssh ssh-keygen jq perl; do command -v "$c" >/dev/null || falta+=("$c"); done
[ ${#falta[@]} -eq 0 ] || fallo "Faltan: ${falta[*]} (mira el README, apartado 'Antes de empezar')"
gh auth status >/dev/null 2>&1 || fallo "Inicia sesión en GitHub primero: gh auth login --hostname github.com --git-protocol https --web"
[ -e "$BASE/cerebro" ] || [ -e "$BASE/cerebro-privado" ] && fallo "Ya existe $BASE/cerebro o $BASE/cerebro-privado. Este script es solo para crear el cerebro la primera vez."
if ! git config --global user.name >/dev/null;  then read -rp "  Tu nombre para git: " v;  git config --global user.name "$v"; fi
if ! git config --global user.email >/dev/null; then read -rp "  Tu email para git: " v;   git config --global user.email "$v"; fi
ok "herramientas, GitHub ($(gh api user --jq .login)) e identidad de git"

paso "Tres preguntas"
read -rp "  ¿Cómo te llamas? (así te nombrarán los agentes): " NOMBRE
[ -n "$NOMBRE" ] || fallo "hace falta un nombre"
def="$(gh api user --jq .login)/cerebro"
read -rp "  Repo privado de GitHub para la parte general [$def]: " REPO_GITHUB
REPO_GITHUB="${REPO_GITHUB:-$def}"
echo
echo "  ¿Dónde vivirá cerebro-privado (finanzas y salud, nunca en la nube)?"
echo "    · Forgejo/Gitea en tu NAS:  ssh://git@nas.local:2222/usuario/cerebro-privado.git"
echo "    · Repo bare por SSH:        usuario@servidor:/ruta/cerebro-privado.git"
echo "    · Vacío: solo en este ordenador (lo puedes mover a un servidor más adelante)"
echo "  El repo tiene que existir ya y estar vacío (README, apartado 'La parte privada')."
read -rp "  URL: " PRIVADO_URL

paso "Copiar las plantillas a $BASE"
mkdir -p "$BASE"
cp -R "$KIT/plantilla/cerebro" "$KIT/plantilla/cerebro-privado" "$BASE/"
export NOMBRE REPO_GITHUB PRIVADO_URL FECHA="$(date +%F)"
find "$BASE/cerebro" "$BASE/cerebro-privado" -type f -exec perl -pi -e \
  's/__NOMBRE__/$ENV{NOMBRE}/g; s/__REPO_GITHUB__/$ENV{REPO_GITHUB}/g; s/__PRIVADO_URL__/$ENV{PRIVADO_URL}/g; s/__FECHA__/$ENV{FECHA}/g' {} +
chmod +x "$BASE"/cerebro/sistema/*.sh
ok "plantillas personalizadas para $NOMBRE"

paso "Repo general → GitHub ($REPO_GITHUB, privado)"
cd "$BASE/cerebro" || exit 1
git init -q -b main && git add -A && git commit -q -m "Primera versión del segundo cerebro"
if gh repo view "$REPO_GITHUB" >/dev/null 2>&1; then
  git remote add origin "https://github.com/$REPO_GITHUB.git"
  git push -q -u origin main || fallo "el repo $REPO_GITHUB ya existe y no acepta el push (¿no está vacío?)"
else
  gh repo create "$REPO_GITHUB" --private --source=. --remote=origin --push >/dev/null || fallo "no pude crear $REPO_GITHUB en GitHub"
fi
ok "subido a https://github.com/$REPO_GITHUB"

paso "Repo privado"
cd "$BASE/cerebro-privado" || exit 1
git init -q -b main && git add -A && git commit -q -m "Primera versión de la parte privada"
if [ -z "$PRIVADO_URL" ]; then
  ok "creado solo en este ordenador ($BASE/cerebro-privado)"
else
  mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
  [ -f "$KEY" ] || ssh-keygen -q -t ed25519 -f "$KEY" -N "" -C "$(hostname | tr '[:upper:]' '[:lower:]')-cerebro"
  git config core.sshCommand "ssh -i $KEY"
  git remote add origin "$PRIVADO_URL"
  export GIT_SSH_COMMAND="ssh -o ConnectTimeout=15 -o StrictHostKeyChecking=accept-new -i $KEY"
  if git push -q -u origin main 2>/dev/null; then
    ok "subido a $PRIVADO_URL"
  else
    echo "  ! El servidor no acepta todavía esta máquina (o el repo no existe). Añade esta clave pública:"
    echo
    echo "    $(cat "$KEY.pub")"
    echo
    echo "    · Forgejo/Gitea: Ajustes → Claves SSH/GPG → Añadir clave"
    echo "    · Repo bare por SSH: ssh-copy-id -i $KEY.pub usuario@servidor"
    echo
    echo "    Y luego súbelo con:  git -C ~/cerebro/cerebro-privado push -u origin main"
    echo "    Mientras tanto funciona igual, como 'solo local'."
  fi
fi

paso "Configurar esta máquina (Claude Code, Codex, hooks)"
bash "$BASE/cerebro/sistema/setup.sh" || exit 1

cat <<FIN

────────────────────────────────────────────────────────────
Cerebro creado. Siguientes pasos:

 1. Rellénalo: abre Claude Code en ~/cerebro y pega el texto de
      ~/cerebro/cerebro/sistema/entrevista.md
 2. Programa la rutina diaria del buzón (solo en esta máquina):
      bash ~/cerebro/cerebro/sistema/rutina-buzon.sh --instalar
 3. Otras máquinas: README del kit, apartado "Añadir otra máquina".
────────────────────────────────────────────────────────────
FIN
