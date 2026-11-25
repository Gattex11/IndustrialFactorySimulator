# Estado de la FASE 0 — Preparación del entorno

**Última revisión:** 25/11/2026

| Tarea del roadmap | Estado | Detalle |
|---|---|---|
| Instalar y configurar OpenPLC Editor v4 | ✅ Hecho | Editor 4.3.5 + Runtime v4.3.2 (ver `plc/documentation/INSTALACION_OPENPLC.md`) |
| Comprobar posibilidades del Runtime y comunicación externa | 🟡 Parcial | API en 8443 verificada. Modbus TCP (502) pendiente de probar con el primer programa |
| Instalar Python 3 | ✅ Hecho | Python 3.11.3 (`py`, `C:\Python311`). Ojo: `python`/`pip` apuntan a Python 3.9 de la Microsoft Store |
| Preparar Visual Studio Code / Antigravity | ✅ Hecho | VS Code 1.144.0 · Antigravity instalado |
| Instalar Godot 4 | ✅ Hecho | Godot 4.7.2 stable en `D:\Godot\Godot.exe` (no está en el PATH) |
| Configurar Git y GitHub | ✅ Hecho | Repo privado https://github.com/Gattex11/IndustrialFactorySimulator (rama `main`) |
| Preparar el proyecto de Supabase | ✅ Hecho | Proyecto `nhgyzxoetbvsygjprzur` (eu-west-1). Ver `database/documentation/SUPABASE.md` |
| Comprobar la integración existente entre Supabase y n8n | ✅ Hecho | n8n en Railway (`/healthz` OK), conectado a Supabase. Ver `n8n/README.md` |
| Organizar la estructura de directorios | ✅ Hecho | Estructura creada con README, ROADMAP y .gitignore |

## Otras herramientas detectadas

- Node.js v20.12.2 / npx 10.5.2 (útil para servidores MCP y n8n local).
- winget v1.29.380 (para instalar herramientas).
- GitHub CLI 2.103.3 y GitHub Desktop 3.3.5.

## Recomendaciones

- Crear el entorno virtual de Python con `py -3.11 -m venv .venv` dentro de `python/`.
- Usar `D:\Godot\Godot.exe` como ejecutable del editor (o añadirlo al PATH).
