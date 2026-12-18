# Buzón

Aquí escriben los agentes. Un archivo por nota, nombre `AAAA-MM-DD-<agente>-<tema>.md`.

```markdown
---
fecha: AAAA-MM-DD
agente: claude-code
seguridad: segura | duda      # segura = lo ha dicho __NOMBRE__ o está verificado
pagina: yo/perfil.md          # dónde debería ir (si lo sabes)
---

Qué se ha aprendido, en una o pocas frases. De dónde sale.
```

La rutina diaria incorpora las notas `segura` a su página, borra la nota del buzón y lo anota en `registro.md`. Las `duda` esperan a que __NOMBRE__ las confirme.
