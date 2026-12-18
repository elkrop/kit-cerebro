# Kit del segundo cerebro

Esto te monta un **segundo cerebro**: una memoria que comparten todos tus agentes de IA (Claude Code, claude.ai, ChatGPT, Codex…). En vez de repetirle a cada chat quién eres, cómo trabajas o cómo está tu casa, lo leen de aquí, y lo que aprenden lo dejan apuntado para el siguiente.

Viene vacío y listo para ti.

## Cómo funciona

- **Dos repos git con archivos Markdown** en `~/cerebro`:
  - `cerebro` — lo general (quién eres, cómo te gusta trabajar, tu casa, tus aficiones). Vive en **GitHub, privado**, para que también lo lean claude.ai o ChatGPT.
  - `cerebro-privado` — finanzas y salud. **Nunca va a la nube**: vive en tu NAS, en otro ordenador tuyo o solo en tu máquina.
- **Cada repo tiene un `INDEX.md`** (qué página responde qué pregunta) y un `AGENTS.md` (las reglas para los agentes).
- **Los agentes leen todo pero solo escriben en `buzon/`**: una nota por cosa aprendida. Así ningún agente te estropea una página.
- **Una rutina diaria** (Claude Code en modo automático, a las 08:30) pasa las notas marcadas `segura` a su página, lo apunta en `registro.md` y borra la nota. Las marcadas `duda` esperan a que las confirmes.
- **Hooks de Claude Code**: al abrir sesión hace `git pull` de los dos repos; al cerrarla sube lo que haya en el buzón.

```
 Claude Code / Codex ──lee──▶ INDEX.md ─▶ páginas
        │
        └─escribe──▶ buzon/nota.md ──rutina diaria──▶ página + registro.md
```

## Qué hay en el kit

| Archivo | Para qué |
|---|---|
| `crear-cerebro.sh` | Lo ejecutas **una vez** en tu primer ordenador: crea los dos repos, los sube y configura esa máquina. |
| `plantilla/cerebro/` | El repo general, con páginas de ejemplo para rellenar. |
| `plantilla/cerebro-privado/` | El repo privado (finanzas, salud). |
| `plantilla/cerebro/sistema/setup.sh` · `setup.ps1` | Para añadir otras máquinas (Linux/Mac · Windows). |
| `plantilla/cerebro/sistema/cerebro-sync.sh` | Lo llaman los hooks: `pull` al empezar, `push` al terminar. |
| `plantilla/cerebro/sistema/rutina-buzon.sh` + `.md` | La rutina diaria del buzón. |
| `plantilla/cerebro/sistema/entrevista.md` | Texto para que Claude te entreviste y rellene el cerebro la primera vez. |

## Antes de empezar

1. **Cuenta de GitHub** (gratis).
2. **Claude Code** con tu suscripción de Claude (Pro o Max): <https://claude.com/claude-code>. Abre `claude` una vez para iniciar sesión.
3. **Herramientas**:
   - Windows: `winget install Git.Git GitHub.cli jqlang.jq` (y usa **Git Bash** para `crear-cerebro.sh`).
   - Mac: `brew install git gh jq`
   - Linux (Arch/Manjaro): `sudo pacman -S git github-cli openssh jq` · (Debian/Ubuntu): `sudo apt install git gh openssh-client jq`
4. Inicia sesión en GitHub desde la terminal:
   ```
   gh auth login --hostname github.com --git-protocol https --web
   ```

## La parte privada: decide dónde vive

Elige una antes de ejecutar el script:

- **A. Forgejo o Gitea en tu NAS**. Crea en su web un repo **vacío** llamado `cerebro-privado` (sin README). La URL será algo como `ssh://git@nas.local:2222/tuusuario/cerebro-privado.git`.
- **B. Cualquier máquina con SSH** (NAS Synology/QNAP con SSH, una Raspberry, un servidor en casa). Crea un repo vacío allí:
  ```
  ssh usuario@servidor git init --bare /ruta/cerebro-privado.git
  ```
  URL: `usuario@servidor:/ruta/cerebro-privado.git`
- **C. Solo en tu ordenador.** Deja la URL vacía. Es lo más simple; el inconveniente es que tus otras máquinas no verán la parte privada. Cuando montes A o B, lo pasas con `git -C ~/cerebro/cerebro-privado remote add origin <URL>` y `git -C ~/cerebro/cerebro-privado push -u origin main`, y escribe la URL en `~/cerebro/cerebro/sistema/cerebro.conf`.

Para llegar al NAS desde fuera de casa necesitas una VPN (WireGuard, Tailscale…). Sin ella, fuera de casa los agentes usan la última copia local y lo suben al volver.

Si eliges A o B, la primera vez el script te enseñará una **clave pública SSH** (`id_ed25519_cerebro.pub`): pégala en Forgejo/Gitea (*Ajustes → Claves SSH/GPG*) o añádela al servidor con `ssh-copy-id`, y sube con el comando que te indique.

## Montarlo (primera máquina)

```
gh repo clone elkrop/kit-cerebro
cd kit-cerebro
bash crear-cerebro.sh
```

Te pregunta tu nombre, el nombre del repo de GitHub y la URL de la parte privada. Después:

1. **Rellénalo.** Abre Claude Code en `~/cerebro` y pega el texto de `~/cerebro/cerebro/sistema/entrevista.md`. Te entrevista por bloques y escribe las páginas. Lleva media hora y es lo que hace que sirva para algo.
2. **Programa la rutina diaria** (solo en una máquina, la que más tiempo esté encendida):
   ```
   bash ~/cerebro/cerebro/sistema/rutina-buzon.sh --instalar
   ```
3. **Comprueba**: abre una sesión nueva de Claude Code en cualquier carpeta. Tienes que ver una línea `Cerebro (pull): cerebro ✓; …`. Pregúntale "¿cómo te gusta que te hable?" y debería contestarlo desde tu perfil.

## Añadir otra máquina

1. Instala las herramientas y Claude Code, y `gh auth login` (apartado "Antes de empezar").
2. `gh repo clone TUUSUARIO/cerebro ~/cerebro/cerebro`
3. Linux/Mac: `bash ~/cerebro/cerebro/sistema/setup.sh`
   Windows (PowerShell): `powershell -ExecutionPolicy Bypass -File $HOME\cerebro\cerebro\sistema\setup.ps1`
4. Si te muestra una clave pública, añádela al servidor privado y repite el paso 3.

## Uso diario

- **Claude Code / Codex**: no haces nada. Al terminar una sesión en la que haya aprendido algo de ti, deja la nota en el buzón y la sube.
- **Pedirle que recuerde algo**: "apúntalo en el cerebro". Si es dinero o salud, irá al privado.
- **claude.ai o ChatGPT web**: conecta GitHub (en claude.ai: un *Project* con el repo `cerebro` como conocimiento; en ChatGPT: el conector de GitHub). Dile "lee el INDEX.md de mi cerebro" al empezar y **"cierre"** al terminar: te devuelve la nota lista para pegarla en `buzon/` desde la web de GitHub. Los chats web nunca ven la parte privada.
- **Notas en duda**: al abrir sesión verás "buzón: N nota(s) esperando". Revísalas con Claude ("revisa las notas en duda del buzón") y dile cuáles son ciertas.
- **Editar a mano**: puedes. Son Markdown. Haz commit y push, o pídeselo a Claude.

## Reglas de oro

- **Nunca secretos** en ningún repo: contraseñas, tokens, PIN, claves. Tampoco en el privado.
- **Finanzas y salud solo en `cerebro-privado`.** Nada de ahí se copia al general ni a la nube, ni en resumen.
- **No trabajes sobre una carpeta compartida de red** (SMB) con git dentro: corrompe el repo. Cada máquina tiene su copia en `~/cerebro` y sincroniza con git.
- **La rutina, en una sola máquina.**

## Problemas frecuentes

| Síntoma | Causa y arreglo |
|---|---|
| No aparece la línea `Cerebro (pull)` al abrir Claude Code | Los hooks no están: repite `setup.sh` / `setup.ps1`. En Windows hace falta Git for Windows (Git Bash). |
| `cerebro-privado ✗ sin acceso` | Fuera de casa sin VPN, o el NAS apagado. Se usa la copia local; se sube al volver. |
| `buzón: N nota(s) esperando` y no baja | La rutina no corre o la sesión de Claude Code de esa máquina caducó: abre `claude` allí para iniciar sesión. Mira `~/.cache/cerebro-rutina.log`. |
| La rutina dice "tiene cambios sin guardar" | Alguien editó sin commit. `git -C ~/cerebro/cerebro status`, haz commit o descarta. |
| El script pide la clave otra vez | El servidor no tiene la clave de **esta** máquina. Cada máquina tiene la suya; si pierdes una, borra solo su clave en el servidor. |

Registros: `~/.cache/cerebro-sync.log` (hooks) y `~/.cache/cerebro-rutina.log` (rutina).

## Actualizar el kit

Si el kit mejora, `git pull` en la carpeta `kit-cerebro`. Los scripts de `sistema/` de tu cerebro ya creado no se tocan solos: copia los que cambien a `~/cerebro/cerebro/sistema/` (sin pisar `cerebro.conf`) o pídeselo a Claude.
