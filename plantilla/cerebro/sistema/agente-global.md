# Segundo cerebro de __NOMBRE__

Tu memoria compartida con el resto de agentes de __NOMBRE__ está en `~/cerebro`:
- `~/cerebro/cerebro` — parte general (GitHub `__REPO_GITHUB__`).
- `~/cerebro/cerebro-privado` — finanzas y salud (fuera de la nube; solo local).

Al empezar la sesión un hook hace `git pull` de los dos (verás una línea "Cerebro (pull): …"). Si no la ves, hazlo tú: `bash ~/cerebro/cerebro/sistema/cerebro-sync.sh pull`.

- Antes de responder sobre __NOMBRE__, su casa, su dinero o su salud, lee el `INDEX.md` del repo que toque y abre solo las páginas necesarias. Sigue el `AGENTS.md` de cada repo.
- Si aprendes algo duradero sobre __NOMBRE__ (preferencia, decisión, dato de la casa, cambio en algo suyo), **déjalo en el `buzon/` del repo que corresponda** antes de terminar (financiero o de salud → `cerebro-privado`), haz commit con `(claude-code@<máquina>)` y `git push`. No edites otras páginas del cerebro salvo que __NOMBRE__ te lo pida.
- Nada de `cerebro-privado` pasa a `cerebro` ni a ningún servicio en la nube.
