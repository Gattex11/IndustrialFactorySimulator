# Godot — Demo cinta transportadora conectada al PLC

Proyecto Godot 4.7 (`project.godot` en esta carpeta). Escena `scenes/main.tscn`, construida por código en `scripts/main.gd` con primitivas (sin assets externos).

```
OpenPLC Runtime (01_marcha_paro)  ⇄ Modbus TCP 502 ⇄  python/gateway/gateway.py  ⇄ WebSocket 8765 (JSON) ⇄  Godot
```

## Qué se ve

- Cinta con banda, rodillos, patas y 3 piezas que avanzan y se reciclan.
- Motor verde con eje que gira (`M_Motor`, `%QX10.0`).
- Piloto verde en un poste (`H_Marcha`, `%QX10.1`).
- HUD: estado de conexión, estado del motor, valores de `CMD_Marcha`/`CMD_Paro`/`SW_Sin_Cableado` y botones **MARCHA** / **PARO**.

**Godot solo representa**: la cinta se mueve únicamente si el PLC informa `motor = true`. Los botones envían una orden a la pasarela, que da un pulso en `%MW100` (marcha) o `%MW101` (paro); el PLC decide.

## Cómo lanzarlo

1. **Un solo** OpenPLC Runtime en marcha, con `01_marcha_paro` cargado y en RUN.
2. Doble clic en `lanzar_demo.bat` (raíz del proyecto) → arranca la pasarela. Debe decir `Modbus conectado`.
3. Abrir `D:\Godot\Godot.exe` → **Importar** → elegir `D:\IndustrialFactorySimulator\godot\project.godot` → **Importar y editar**.
4. Pulsar **F5** (Ejecutar proyecto).
5. Pulsar **MARCHA** → la cinta se mueve y el piloto se enciende. **PARO** → se detiene.

Se puede pulsar también desde el debugger del OpenPLC Editor o con el MCP: Godot refleja siempre lo que diga el PLC.

## Protocolo JSON

Estado (pasarela → Godot, cada ~100 ms):

```json
{"type":"state","plc_connected":true,"motor":true,"pilot":true,"cmd_marcha":0,"cmd_paro":0,"sw_sin_cableado":1,"ts":1795621576.9}
```

Órdenes (Godot → pasarela):

```json
{"type":"command","action":"marcha"}   {"type":"command","action":"paro"}   {"type":"command","action":"reset_sw"}
```

## Verificado (25/11/2026)

- Pasarela contra el PLC real: paro → motor OFF, marcha → motor ON + piloto ON, paro → OFF.
- Godot 4.7.2 importa y ejecuta el proyecto en modo headless sin errores y se conecta a la pasarela.
