# Cómo contribuir

¡Gracias por querer echar una mano! 🏭 Forks, issues y pull requests son bienvenidos.

## Flujo

1. Haz un **fork** del repositorio y crea una rama desde `main` (`git checkout -b mi-mejora`).
2. Haz cambios pequeños y enfocados; un tema por pull request.
3. Prueba lo que toques: si cambias el juego, ábrelo en Godot 4.7 y comprueba que no hay errores; si cambias un programa PLC, súbelo al OpenPLC Runtime y verifica la misión.
4. Abre el **pull request** explicando qué cambia y por qué (capturas si es algo visual).

## Normas del proyecto

- **El PLC decide, Godot solo representa.** La lógica de control va en los programas de `plc/`, no en GDScript.
- **Nunca subas secretos.** Las credenciales van en el `.env` local (ignorado por Git); usa `.env.example` como plantilla.
- **Rutas relativas.** Nada de rutas absolutas de tu PC en el código.
- Documentación y comentarios en **español** (se aceptan PRs en inglés).
- Las misiones nuevas siguen la estructura de `plc/missions/<id>/` (README + `editor_project` + `solution.st`).

## ¿Ideas o bugs?

Abre un **issue** describiendo qué pasa, qué esperabas y cómo reproducirlo. El [roadmap](documentation/ROADMAP.md) y el [progreso por hitos](documentation/PROGRESS.md) tienen lo pendiente, por si buscas por dónde empezar.

---

*Contributions in English are welcome too: fork, branch, PR.*
