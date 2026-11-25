# Abrir y depurar 01_start_stop en el OpenPLC Editor 4.3.5

Proyecto del Editor v4 con el POU `main` en **Structured Text** (misma lógica que `../start_stop.st`). Formato tomado de los fixtures oficiales del Editor 4.3.5: `project.json` + `pous/programs/main.st` + `devices/`.

> No hace falta iniciar sesión con "Autonomy Edge": esa cuenta es para la nube y es opcional.

## Regla del Editor v4: toda dirección necesita un "productor"

El Editor aborta la compilación si una variable con dirección no tiene nada detrás ("Nothing produces %IX on this target").

- `%QX` y `%MW` → los "produce" el servidor **Modbus TCP** del proyecto: `devices/servers/modbus_lab.json` (puerto 502, mismo mapa que usa el MCP).
- `%IX` → **solo** lo producen pines físicos o dispositivos remotos. En Windows no hay pines, por eso `PB_Start` y `PB_Stop` no tienen dirección (ver la sección *PB_ vs CMD_* del [README](../README.md)).

## 1. Abrir

1. **Un solo** Runtime arrancado (menú Inicio → *Start OpenPLC Runtime*).
2. Editor → **Open** → `D:\IndustrialFactorySimulator\plc\programs\01_start_stop\editor_project`.

## 2. Conectar, subir y depurar

1. Dispositivo: **OpenPLC Runtime v4** en `localhost`. Usuario **`claude_mcp`**, contraseña en `OPENPLC_PASSWORD` del `.env`.
2. **Upload** → la consola debe acabar sin errores.
3. **Debug** (icono 🐞 de la barra izquierda).

## 3. Pulsar Start / Stop desde el Editor

En la tabla de variables, columna **Debug**, pulsa el 🐞 de la variable → aparece en **Debugger → Variables** → clic derecho → **Force Value**.

| Acción | Variable | Force Value | Después |
|---|---|---|---|
| Marcha | `CMD_Start` | 1 | **Release Force** (= soltar el botón) |
| Paro | `CMD_Stop` | 1 | **Release Force** |

También valen los botones **START / STOP** de Godot o pedírselo a Claude (MCP `openplc`).

Resultado esperado: `Motor` y `Run_Lamp` pasan a TRUE con Start y **se quedan** así al soltar (enclavamiento); con Stop pasan a FALSE y no rearrancan solos.
