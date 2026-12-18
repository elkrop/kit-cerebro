# Cómo está montado el segundo cerebro

Montado el __FECHA__ con el kit. Dos repos git de Markdown, sin base de datos ni servidor propio.

| Repo | Dónde | Quién llega | Contenido |
|---|---|---|---|
| `cerebro` | GitHub privado `__REPO_GITHUB__` | Todos: Claude Code, claude.ai, ChatGPT/Codex | Perfil, casa, aficiones, este sistema |
| `cerebro-privado` | `PRIVADO_URL` de `sistema/cerebro.conf` (fuera de la nube) | Solo agentes en las máquinas de __NOMBRE__ | Finanzas, salud |

## En cada máquina
- Copia local en `~/cerebro/cerebro` y `~/cerebro/cerebro-privado`, sincronizada con git (`pull` al empezar, `push` al terminar). **No** trabajar directamente sobre una carpeta compartida de red (SMB): corrompe git.
- Una clave SSH por máquina para el repo privado (`~/.ssh/id_ed25519_cerebro`). Si se pierde una máquina, se borra solo su clave en el servidor.
- GitHub por HTTPS con `gh` como gestor de credenciales.
- `~/.claude/CLAUDE.md` global (plantilla: `sistema/agente-global.md`) y hooks en `~/.claude/settings.json`:
  - `SessionStart`: `bash ~/cerebro/cerebro/sistema/cerebro-sync.sh pull`
  - `SessionEnd`: `bash ~/cerebro/cerebro/sistema/cerebro-sync.sh push` (solo hace commit automático de `buzon/`)
- Registro de sincronizaciones: `~/.cache/cerebro-sync.log`.

| Máquina | Estado |
|---|---|
| (primera máquina) | ✅ __FECHA__ |

## Añadir una máquina
1. Instalar git, `gh`, `jq` y Claude Code (en Windows: `winget install Git.Git GitHub.cli jqlang.jq`).
2. `gh auth login --hostname github.com --git-protocol https --web`
3. `gh repo clone __REPO_GITHUB__ ~/cerebro/cerebro`
4. Linux/Mac: `bash ~/cerebro/cerebro/sistema/setup.sh` · Windows: `powershell -ExecutionPolicy Bypass -File $HOME\cerebro\cerebro\sistema\setup.ps1`
5. Si el script lo pide, añadir la clave pública que muestra al servidor del repo privado y repetir el paso 4.

## Rutina diaria del buzón
- `sistema/rutina-buzon.sh` + instrucciones en `sistema/rutina-buzon.md`. Incorpora las notas `seguridad: segura`, lo apunta en `registro.md`, borra la nota y sube el cambio. Las `duda` esperan a __NOMBRE__.
- Si no hay notas seguras no llama a Claude. No pasa si un repo tiene cambios sin guardar.
- Instalar: `bash ~/cerebro/cerebro/sistema/rutina-buzon.sh --instalar` (a diario a las 08:30). **Solo en una máquina.**
- Registro: `~/.cache/cerebro-rutina.log`. Pasarla a mano: `bash ~/cerebro/cerebro/sistema/rutina-buzon.sh`.
- Depende de la sesión de Claude Code de esa máquina: si caduca, la rutina falla y el buzón se acumula (el aviso "buzón: N nota(s) esperando" al abrir sesión lo delata).
