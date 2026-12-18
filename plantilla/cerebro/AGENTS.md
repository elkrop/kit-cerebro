# Reglas para agentes

Este repo es el **segundo cerebro de __NOMBRE__**: memoria compartida por todos sus agentes (Claude, ChatGPT/Codex…). Está escrito para que lo lea un agente.

## Al empezar
1. Lee `INDEX.md`. Te dice qué página responde cada pregunta; abre solo esas.
2. Si trabajas en local, haz `git pull` antes de leer.

## Al escribir
- **Lee todo, escribe solo en `buzon/`.** Un archivo por nota: `buzon/AAAA-MM-DD-<agente>-<tema>.md` (plantilla en `buzon/README.md`).
- No edites otras páginas salvo que __NOMBRE__ te lo pida expresamente. Una rutina diaria revisa el buzón, incorpora lo que sea cierto, actualiza `INDEX.md` y apunta el cambio en `registro.md`.
- Commit con tu nombre de agente en el mensaje: `buzon: <tema> (claude-code@<máquina>)`.

## Inicio y cierre de sesión
| Agente | Inicio | Cierre |
|---|---|---|
| Claude Code / Codex CLI (máquinas de __NOMBRE__) | Hook o tú: `git pull` de los dos repos; lee `INDEX.md` | Nota en `buzon/` → commit → `git push` |
| claude.ai / ChatGPT web (con GitHub conectado) | Lee `INDEX.md` del repo conectado | Cuando __NOMBRE__ diga **"cierre"**: devuelve la nota lista para pegar (abajo) |

Formato de la nota para chats web (__NOMBRE__ la pega en `buzon/` en GitHub):
```
Archivo: buzon/AAAA-MM-DD-<agente>-<tema>.md
---
fecha: AAAA-MM-DD
agente: claude-web | chatgpt
seguridad: segura | duda
pagina: <página donde debería ir>
---
<lo aprendido en la conversación, solo lo duradero>
```
Si no hay nada duradero que guardar, dilo: "nada para el buzón".

## Nunca
- Secretos: tokens, contraseñas, claves, números de cuenta, configuraciones de VPN. Ni aquí ni en el buzón.
- Datos financieros o de salud: van en `cerebro-privado`, no en este repo (este está en GitHub).
- Inventar. Si no está en el cerebro, dilo; si lo deduces, márcalo como deducción.

## Parte privada
Existe un segundo repo, `cerebro-privado`, fuera de la nube (ver `sistema/segundo-cerebro.md`). Solo lo leen agentes que corren en las máquinas de __NOMBRE__. Si no puedes llegar a él, no lo menciones como si lo hubieras leído.
