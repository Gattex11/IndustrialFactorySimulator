# Godot — Demo cinta transportadora conectada al PLC

Proyecto Godot 4.7 (`project.godot` en esta carpeta). Escena `scenes/main.tscn`, construida por código en `scripts/main.gd` con primitivas (sin assets externos).

```
OpenPLC Runtime (01_start_stop)  ⇄ Modbus TCP 502 ⇄  python/gateway/gateway.py  ⇄ WebSocket 8765 (JSON) ⇄  Godot
```

## ▶ Antes de jugar: encender el laboratorio

El juego necesita **3 piezas encendidas** en tu PC (se apagan al reiniciar el ordenador):

| Pieza | Qué hace | Cómo se enciende |
|---|---|---|
| **OpenPLC Runtime** (puerto 8443) | El PLC virtual: ejecuta tu programa | Botón **▶ Arrancar OpenPLC Runtime** del juego, o menú Inicio → *Start OpenPLC Runtime*. **Solo uno a la vez.** |
| **Pasarela Python** (`ws://localhost:8765`) | Une el juego con el PLC (Modbus) y carga los programas de las misiones | Botón **▶ Arrancar pasarela** del juego, o doble clic en `lanzar_demo.bat` |
| **PLC respondiendo** (Modbus 502) | Datos en vivo del programa cargado | Se pone en verde solo cuando lo anterior funciona |

Si falta algo, el juego abre solo el panel **🔌 Estado del laboratorio** (✅/❌ por pieza, con su explicación y los botones para arrancarla). También se abre en cualquier momento haciendo clic en **● PLC OFFLINE ⓘ**. Nunca se queda esperando para siempre: si falta la pasarela, la misión espera sin bloquear nada y carga el programa en cuanto conecta; si la carga tarda más de 40 s, se desbloquea y te dice qué revisar.

El Runtime se encuentra solo (registro de Windows, o la variable `OPENPLC_RUNTIME_DIR`); la pasarela es `lanzar_demo.bat` de la raíz del proyecto (ruta relativa).

## Qué se ve

- Cinta con banda, rodillos, patas y 3 piezas que avanzan y se reciclan.
- Motor verde con eje que gira (`Motor`, `%QX10.0`).
- Piloto verde en un poste (`Run_Lamp`, `%QX10.1`) y, encima, baliza naranja que parpadea durante el aviso de arranque (`Warning_Horn`, `%QX10.3`, programa 02).
- Cuenta atrás "WARNING: starting in 3…2…1" en el HUD (`Warning_ET_ms`, `%MW110`, programa 02).
- HUD: estado de conexión, estado del motor, valores de `CMD_Start`/`CMD_Stop`/`Run_Permit` y botones **START** / **STOP**. Textos del HUD en inglés.

- **Cuadro eléctrico** junto a la cinta (`scripts/cabinet.gd`): Q0, F0, F1, KM1, T1, K0, PLC A1 con LEDs de salida y bornero X1. Cables con colores normativos que **brillan cuando tienen tensión** (los del motor solo con KM1 cerrado). El contactor hace "clac" al cerrar/abrir.
- Panel **ELECTRICAL** (abajo a la derecha): carga de la fuente de 24 V, corriente del motor por fase (con pico de arranque), potencia total y estado de KM1. Datos del modelo `python/electrical/model.py` (bloque `electrical` del JSON).
- Botón **VIEW** o teclas **C / Tab**: cambia entre la vista de la cinta y la del cuadro (con leyenda de cada aparato).

![Vista cinta](../electrical/img/godot_conveyor.png)

**Godot solo representa**: la cinta se mueve únicamente si el PLC informa `motor = true`. Los botones envían una orden a la pasarela, que da un pulso en `CMD_Start` (`%MW100`) o `CMD_Stop` (`%MW101`); el PLC decide.

## Modo técnico: misiones de programación

Al abrir el juego aparece el **selector de misiones** (ver `plc/missions/README.md`). Elige una, lee el encargo y pulsa **▶ Comenzar misión**: la pasarela carga el programa de partida en el PLC. Después, en el OpenPLC Editor, abre la carpeta de la misión, arréglala y haz **Upload**. Botones: ☰ Misiones · 📋 Misión · 📋 Variables · 💡 Pista · 📖 Solución · ⟲ Reiniciar. Para pruebas: `Godot.exe --path . -- --mission=m01b_find_bug` empieza directamente esa misión.

## Misión 01 — Puesta en marcha de la línea 01 · Fase 1 (Hito A)

Arriba a la izquierda, el **checklist** se valida solo **observando las señales reales del PLC** (no por pulsar botones):

| Prueba | Se supera cuando… |
|---|---|
| PLC online | llegan datos frescos del PLC |
| La cinta no arranca sola | durante 3 s tras conectar, Motor = FALSE |
| START detectado | CMD_Start pasa de 0 a 1 |
| Autorretención | tras soltar START, Motor sigue TRUE ≥ 1 s |
| STOP detiene la cinta | con Motor TRUE, CMD_Stop = 1 → Motor FALSE en < 1 s |
| Piloto verde = estado real | Run_Lamp = Motor (2 s ON y 2 s OFF, sin discrepancias) |

Arriba a la derecha, el **historial de eventos** con hora. Al superarlo todo: pantalla **MISIÓN SUPERADA** y checkpoint en `user://checkpoints.json` (`%APPDATA%\Godotpp_userdata\Industrial Factory Simulator\`). Al volver a abrir, se restaura. Botones: **Repetir prueba** (conserva el checkpoint) y **Reiniciar misión** (lo borra, con aviso). Si una prueba falla: **Repetir pruebas fallidas**.

Arquitectura (autoloads en `scripts/core/`): `PLCBridge`, `SignalManager`, `AlarmManager`, `ChecklistManager`, `CheckpointManager`, `MissionManager`; UI en `scripts/ui/hmi_manager.gd`. Ver `documentation/PROGRESS.md`.

## 🔐 Acceso al Runtime (nota del técnico anterior)

Al abrir el juego lo primero es el **selector de misiones**. El acceso al Runtime está en la opción **🛠️ Abrir OpenPLC Editor**, que muestra la nota del técnico anterior con los datos del `.env` de la raíz (ruta relativa, igual que las misiones):

- **Runtime** (`OPENPLC_URL`), **usuario** (`OPENPLC_USER`) y **contraseña** (`OPENPLC_PASSWORD`, oculta por defecto: botón 👁 para verla). Cada campo tiene **📋 Copiar**.
- **🔎 Verificar acceso**: la pasarela hace login en el Runtime con esos datos y dice si son correctos.
- **📄 Abrir .env**: abre el archivo en el Bloc de notas.
- Solo se muestran las variables `OPENPLC_*`; del resto (Supabase, n8n…) solo se listan los **nombres**, nunca los valores. Los valores no se escriben en el historial, ni en los checkpoints, ni en ningún archivo.
- Si falta el `.env`: copia `.env.example` como `.env` y rellénalo (el botón abre la carpeta).
- Durante la misión, **un solo botón: 🛠️ Abrir OpenPLC Editor** abre (o enfoca) el Editor y muestra en el mismo panel los pasos, la ruta del proyecto de la misión (📋 copiar ruta, 📂 carpeta) y el acceso al Runtime (usuario, contraseña, 🔎 verificar).

Estos datos se usan en el **OpenPLC Editor** (al conectar con el dispositivo o al hacer Upload): el Runtime v4 no tiene página web.

## 📁 Rutas y portabilidad

> **Plantilla y espacio de trabajo.** Cada misión tiene una **plantilla** en Git (`plc/missions/<id>/editor_project`, no se toca) y una **copia de trabajo** tuya en `workspace/missions/<id>/editor_project` (ignorada por Git). El juego crea la copia al empezar la misión y el botón 🛠️ abre esa copia: así tus cambios no estropean la misión y **⟲ Reiniciar misión** puede devolverte al programa de partida.

El juego **no tiene rutas fijas**. Cada misión guarda solo su ruta **relativa** (`plc/missions/<id>/editor_project`), y el juego calcula la raíz del proyecto **en el momento**, a partir de su propia carpeta (`godot\` → `..`). Así que si el proyecto está en otro disco, en otro PC o lo clonas desde GitHub, todo funciona sin cambiar nada:

| Proyecto instalado en | Ruta del proyecto de la misión 01-B |
|---|---|
| `D:\IndustrialFactorySimulator` | `D:\IndustrialFactorySimulator\plc\missions\m01b_find_bug\editor_project` |
| `C:\Juegos\IFS` | `C:\Juegos\IFS\plc\missions\m01b_find_bug\editor_project` |

- **Estructura obligatoria:** `godot\` y `plc\` tienen que seguir siendo **carpetas hermanas** dentro de la misma raíz (como en el repositorio).
- El **briefing** muestra la ruta relativa. El botón **🛠️ Abrir en OpenPLC Editor** copia al portapapeles la ruta **completa de ese PC**, porque la ventana *Open* del OpenPLC Editor 4.3.5 la necesita (el Editor no acepta abrir un proyecto por línea de comandos).
- **OpenPLC Editor:** el juego busca `%LOCALAPPDATA%\Programs\OpenPLC Editor\OpenPLC Editor.exe` (su instalación por usuario). Si está en otro sitio, define la variable de entorno `OPENPLC_EDITOR_EXE` con la ruta del `.exe` (código: `scripts/core/editor_launcher.gd`).
- La **pasarela, el MCP y los scripts de Python** también usan rutas relativas a su propio archivo.
- El **OpenPLC Runtime** puede estar instalado donde sea: el juego no lo busca, solo habla con él por red (`localhost`).
- Los **checkpoints** se guardan en `%APPDATA%\Godot\app_userdata\Industrial Factory Simulator\checkpoints.json`.

## Cómo lanzarlo

1. **Un solo** OpenPLC Runtime en marcha, con `01_start_stop` o `02_start_warning` cargado y en RUN (Godot sirve para los dos).
2. Doble clic en `lanzar_demo.bat` (raíz del proyecto) → arranca la pasarela. Debe decir `Modbus conectado`.
3. Abrir `D:\Godot\Godot.exe` → **Importar** → elegir `D:\IndustrialFactorySimulator\godot\project.godot` → **Importar y editar**.
4. Pulsar **F5** (Ejecutar proyecto).
5. Pulsar **START** → la cinta se mueve y el piloto se enciende. **STOP** → se detiene.

Se puede pulsar también desde el debugger del OpenPLC Editor o con el MCP: Godot refleja siempre lo que diga el PLC.

## Protocolo JSON

Estado (pasarela → Godot, cada ~100 ms):

```json
{"type":"state","plc_connected":true,"motor":false,"run_lamp":false,"run_permit":true,"warning_horn":true,"warning_ms":1440,"cmd_start":0,"cmd_stop":0,"ts":1795637520.5}
```

Órdenes (Godot → pasarela):

```json
{"type":"command","action":"start"}   {"type":"command","action":"stop"}

START / STOP son **pulsadores momentáneos**: al apretar el botón se envía `start_down` (CMD_Start = 1) y se repite cada 0,5 s mientras se mantiene (keepalive); al soltar, `start_up` (CMD_Start = 0). Si la pasarela deja de recibir el keepalive durante 1,5 s (ventana sin foco, juego cerrado, red caída), **suelta el botón sola** (watchdog de seguridad). También acepta `press_start` / `release_start`. `start` / `stop` siguen existiendo como pulso corto de 0,3 s (compatibilidad).
```

## Verificado (25/11/2026)

- Pasarela contra el PLC real: start → motor ON + piloto ON, stop → OFF, start → ON (01_start_stop).
- Godot 4.7.2 importa y ejecuta el proyecto en modo headless sin errores y se conecta a la pasarela.
