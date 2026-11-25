# MCP OpenPLC

Servidor MCP (Model Context Protocol) que permite a Claude **cargar, arrancar, parar y probar** programas en el OpenPLC Runtime v4 local.

## Herramientas

| Herramienta | Qué hace | Vía |
|---|---|---|
| `get_plc_status` | Estado del PLC (EMPTY, STOPPED, RUNNING) | REST 8443 |
| `start_plc` / `stop_plc` | Arrancar / parar | REST 8443 |
| `get_runtime_logs` | Últimas líneas del log | REST 8443 |
| `upload_program(st_file)` | Compila un `.st` con STruC++, lo sube y arranca | REST 8443 |
| `read_variables([...])` | Lee `%IX`, `%QX`, `%IW`, `%QW`, `%MW` | Modbus 502 |
| `set_input(addr, value)` | Escribe `%QX`, `%QW`, `%MW` (solo laboratorio) | Modbus 502 |

## Cómo funciona `upload_program`

1. `build_program.mjs` compila el `.st` con **STruC++ v0.8.0** (la versión que usa el Editor 4.3.5) y prepara el paquete:
   - `generated.hpp`, `pou_*.cpp`, `configuration.cpp`, `generated_debug.cpp`, `debug-map.json`
   - `defines.h` con `PROGRAM_MD5` (lo exige el Runtime)
   - `strucpp_runtime/include/` (headers del Editor instalado)
   - `conf/modbus_slave.json` → **activa Modbus TCP en el 502** con el mapa fijo de `plc/variables/convenciones.md`
   - `image.conf` → reserva el tamaño completo de las tablas para que el mapa Modbus no cambie entre programas
2. Se empaqueta en ZIP y se envía a `POST /api/upload-file`.
3. Se espera a `/api/compilation-status` = `SUCCESS` y se arranca el PLC.

## Instalación (ya hecha en el PC de David, 25/11/2026)

```powershell
# STruC++ (oficial, Autonomy-Logic/STruCpp v0.8.0, SHA-256 df71b2ee…aa9ae) en tools\ (no se versiona)
cd D:\IndustrialFactorySimulator\tools\strucpp-0.8.0\package
npm install --omit=dev --ignore-scripts

# Entorno Python
cd D:\IndustrialFactorySimulator\python
py -3.11 -m venv .venv
.venv\Scripts\python.exe -m pip install -r mcp\openplc_mcp\requirements.txt

# Registro en Claude Code (ámbito de usuario)
claude mcp add openplc --scope user -- "D:\IndustrialFactorySimulator\python\.venv\Scripts\python.exe" "D:\IndustrialFactorySimulator\python\mcp\openplc_mcp\server.py"
```

Requisitos: Node.js ≥ 18, Python 3.11, OpenPLC Editor 4.3.5 instalado (headers y librerías), Runtime arrancado.

## Configuración (`.env` de la raíz, no se sube)

```
OPENPLC_URL=https://localhost:8443
OPENPLC_USER=claude_mcp
OPENPLC_PASSWORD=...
```

## Prueba realizada (25/11/2026) — `01_marcha_paro/marcha_paro_sim.st`

| Paso | Acción por Modbus | Motor (`%QX10.0`) |
|---|---|---|
| 0 | inicio (paro sin cablear = pulsado) | FALSE |
| 1 | `%MW102=1` (simular NC en reposo) | FALSE |
| 2 | `%MW100=1` (pulsar marcha) | **TRUE** |
| 3 | `%MW100=0` (soltar marcha) | **TRUE** (enclavado) |
| 4 | `%MW101=1` (pulsar paro) | FALSE |
| 5 | `%MW101=0` (soltar paro) | FALSE (no rearranca) |
| 6 | paro + marcha a la vez | FALSE (paro prioritario) |

✅ Comportamiento correcto.

## Límites y seguridad

- Solo para el **laboratorio local**. El usuario `claude_mcp` es administrador del Runtime local.
- Las entradas `%IX` no se pueden escribir por Modbus: los programas de simulación aceptan órdenes en `%MW100…`.
- Cargar un programa **sustituye** el que hubiera en el Runtime y lo detiene mientras compila.
- La IA nunca es la barrera de seguridad: emergencias y enclavamientos críticos van en el PLC (y en hardware real, en relés de seguridad).
