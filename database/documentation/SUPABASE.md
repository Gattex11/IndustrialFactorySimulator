# Supabase — Configuración del proyecto

| Dato | Valor |
|---|---|
| Proyecto | `industrial-factory-simulator` |
| Ref | `(SUPABASE_PROJECT_REF del .env local)` |
| Región | `eu-west-1` (Irlanda) |
| URL de la API | https://<project-ref>.supabase.co |
| Panel | https://supabase.com/dashboard/project/<project-ref> |

## Variables de entorno

Las claves viven en el archivo `.env` de la raíz del proyecto, que **está excluido de Git** (`.gitignore`). En el repositorio solo se sube la plantilla `.env.example` con los valores vacíos.

| Variable | Uso |
|---|---|
| `SUPABASE_URL` | URL de la API del proyecto |
| `SUPABASE_PUBLISHABLE_KEY` | Clave pública (cliente, sujeta a RLS) |
| `SUPABASE_PROJECT_REF` | Identificador del proyecto |
| `SUPABASE_SECRET_KEY` | Clave secreta de servidor (salta RLS). **Solo en `.env` local, nunca en el repositorio** |

Para preparar un equipo nuevo: copiar `.env.example` a `.env` y rellenar los valores desde el panel (Project Settings → API Keys).

## Reglas

- 🔒 La clave secreta (`sb_secret_…` / `service_role`) **nunca** se sube a Git, ni se pega en documentación, ni se usa en Godot ni en código cliente.
- El esquema **no** se crea todavía: las tablas llegan en la **Fase 8**.
- Todo cambio de esquema se hará con **migraciones versionadas** en `database/migrations/` (formato `AAAAMMDDHHMMSS_descripcion.sql`), y se documentará en `database/schema/`.
- Las tablas expuestas tendrán **RLS** activado.
- La IA (MCP de Supabase) trabaja sobre desarrollo, sin permisos administrativos ilimitados en producción.
