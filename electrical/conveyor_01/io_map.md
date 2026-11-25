# Cinta 1 — Mapa de entradas/salidas (io_map)

Qué cable va a qué borne del PLC y con qué variable del programa se corresponde. Datos en [`io_map.csv`](io_map.csv) (se abre con Excel).

- **Dirección real propuesta**: la que usaríamos con hardware real, siguiendo [`plc/variables/convenciones.md`](../../plc/variables/convenciones.md): byte 0 = panel general (pulsadores y pilotos), byte 1 = cinta 1.
- **Dirección de laboratorio**: la que usa hoy el programa en el Runtime de Windows (sin entradas físicas).

## Entradas (%IX) — del mundo físico al PLC

| Tag | Dir. real | Aparato | Bornes | Contacto | Tensión | Variable del programa | Qué significa |
|---|---|---|---|---|---|---|---|
| `PB_Start` | `%IX0.0` | **S1** pulsador verde | 13-14 | NA | 24 V DC | `PB_Start` | TRUE mientras está pulsado |
| `PB_Stop` | `%IX0.1` | **S2** pulsador rojo | 21-22 | **NC** | 24 V DC | `PB_Stop` | TRUE en reposo; FALSE al pulsar **o si se corta el cable** (*fail-safe*) |
| `ES_Ok` | `%IX0.2` | **K0** relé de seguridad (alimentado por la seta S0) | 13-14 | NA | 24 V DC | `ES_Ok` *(nueva)* | TRUE si el circuito de emergencia está bien. La seguridad la hace K0 por hardware |
| `OL_Tripped` | `%IX1.0` | **F1** guardamotor, contacto auxiliar | 13-14 | NA | 24 V DC | `OL_Tripped` *(nueva)* | TRUE si el guardamotor ha disparado por sobrecarga |
| `KM1_Feedback` | `%IX1.1` | **KM1** contacto auxiliar | 13-14 | NA | 24 V DC | `KM1_Feedback` *(nueva)* | TRUE si el contactor ha cerrado de verdad |
| `S_Entry` | `%IX1.2` | **B1** sensor PNP entrada | marrón/negro/azul | NA | 24 V DC | `S_Entry` *(fase 2)* | Pieza detectada a la entrada |
| `S_Exit` | `%IX1.3` | **B2** sensor PNP salida | marrón/negro/azul | NA | 24 V DC | `S_Exit` *(fase 2)* | Pieza detectada a la salida |

## Salidas (%QX) — del PLC al mundo físico

| Tag | Dir. real | Dir. laboratorio hoy | Aparato | Bornes | Tensión | Qué hace |
|---|---|---|---|---|---|---|
| `Run_Lamp` | `%QX0.0` | `%QX10.1` | **H1** piloto verde LED | X1-X2 | 24 V DC | Encendido con el motor en marcha |
| `Warning_Horn` | `%QX0.1` | `%QX10.3` | **H2** baliza naranja + sirena | X1-X2 | 24 V DC | Aviso de arranque (programa 02) |
| `Motor` | `%QX1.0` | `%QX10.0` | **KM1** bobina (a través de K0 13-14) | A1-A2 | 24 V DC | Cierra KM1 → 400 V AC al motor M1 |

## Órdenes remotas (no son cables: llegan por la red)

| Tag | Dirección | Origen | Qué hace |
|---|---|---|---|
| `CMD_Start` | `%MW100` (Modbus HR 1124) | HMI / Godot / MCP | 1 = marcha |
| `CMD_Stop` | `%MW101` (Modbus HR 1125) | HMI / Godot / MCP | 1 = paro |

## Cómo encaja con el programa actual

```
Hoy (laboratorio):          PB_ sin dirección (FALSE)  +  CMD_ en %MW  ->  Motor %QX10.0
Con hardware real:          PB_ en %IX0.x (cables)     +  CMD_ en %MW  ->  Motor %QX1.0 -> K0 -> bobina KM1
```

El programa **no cambia de lógica**, solo de direcciones (y `PB_Stop` pasa a NC: `NOT PB_Stop` → `PB_Stop`). Las variables nuevas (`ES_Ok`, `OL_Tripped`, `KM1_Feedback`) se añadirán en el paso 4 para simular averías:

```iecst
Run_Permit := PB_Stop AND ES_Ok AND NOT OL_Tripped AND (CMD_Stop = 0);   (* versión con hardware real *)
```
