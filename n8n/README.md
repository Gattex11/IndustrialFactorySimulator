# n8n — Automatizaciones

| Dato | Valor |
|---|---|
| Alojamiento | Railway (nube) |
| URL | https://primary-production-70723.up.railway.app |
| Estado (25/11/2026) | ✅ `GET /healthz` → `{"status":"ok"}` |
| Conexión con Supabase | ✅ Configurada por David desde la interfaz de n8n (credencial guardada en n8n, no en este repo) |

## Reglas

- Las credenciales (Supabase, correo, IA…) se guardan **solo en n8n**, nunca en este repositorio.
- Los flujos se exportan desde n8n en JSON y se guardan en esta carpeta (`n8n/workflows/NN_nombre.json`). Antes de subir un flujo, revisar que no contiene claves en texto plano.
- n8n automatiza y notifica; **no** sustituye la lógica del PLC (ver principios de arquitectura).

## Automatizaciones previstas (Fase 15)

- Notificar alarmas.
- Informes de producción diarios.
- Detectar órdenes retrasadas.
- Avisar de falta de materias primas.
- Enviar información a sistemas de IA.
