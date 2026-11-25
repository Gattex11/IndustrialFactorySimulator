# 01 — Start/Stop con enclavamiento (seal-in)

Ejercicio E05 de la [Fase 1](../../documentation/FASE_1_EJERCICIOS.md). Primera máquina: el motor de la cinta transportadora.

## Archivos

| Archivo | Uso |
|---|---|
| `start_stop.st` | Programa completo (con `CONFIGURATION`) para compilar y subir con el MCP |
| `editor_project/` | El mismo programa como proyecto del OpenPLC Editor 4.3.5 (abrir con **Open**). Ver [COMO_ABRIR.md](editor_project/COMO_ABRIR.md) |

Los identificadores y comentarios del código están en **inglés** para que el proyecto sea universal; la documentación sigue en español.

## PB_ vs CMD_: dos formas de pulsar el mismo botón

| | `PB_` (*push button*) | `CMD_` (*command*) |
|---|---|---|
| Qué es | Pulsador **físico** en el cuadro de la máquina | **Orden remota** de software: Godot, MCP, pasarela, SCADA, MES |
| De dónde viene | Cable → entrada del PLC (`%IX`) | Red → Modbus → memoria (`%MW`) |
| En este laboratorio | Sin dirección (el Runtime de Windows no tiene entradas físicas): vale siempre FALSE | `%MW100` / `%MW101`, se escriben por Modbus |
| ¿Por qué no `%IX` para todo? | — | `%IX` **no se puede escribir por Modbus** (las *discrete inputs* son de solo lectura) |

Pueden **coexistir**: el motor arranca con el pulsador físico **o** con la orden remota, y para con cualquiera de los dos paros. Sin cableado se usan directamente los `CMD_`, sin ningún "modo simulación".

### El paro en una máquina real

En una máquina real el pulsador de paro es un **contacto NC (normalmente cerrado)**: en reposo deja pasar corriente (`TRUE`) y al pulsarlo — o si se corta el cable — vale `FALSE`, y la máquina para (*fail-safe*). La lógica sería `Run_Permit := PB_Stop AND …`.

En este laboratorio `PB_Stop` no tiene cable, así que lo tratamos como **NO** (`TRUE` = pulsado) para que su valor por defecto (`FALSE`) no bloquee la máquina: `Run_Permit := NOT PB_Stop AND …`. Cuando haya hardware real, se cablea como NC y se invierte esa línea.

## Variables

| Nombre | Tipo | Dirección | Significado |
|---|---|---|---|
| `PB_Start` | BOOL | — (real: `%IX`) | Pulsador físico de marcha (NO) |
| `PB_Stop` | BOOL | — (real: `%IX`) | Pulsador físico de paro (laboratorio: NO; real: NC) |
| `CMD_Start` | INT | `%MW100` (HR 1124) | Orden remota de marcha: 1 = marcha |
| `CMD_Stop` | INT | `%MW101` (HR 1125) | Orden remota de paro: 1 = paro |
| `Motor` | BOOL | `%QX10.0` (coil 80) | Motor de la cinta |
| `Run_Lamp` | BOOL | `%QX10.1` (coil 81) | Piloto verde "en marcha" |
| `Run_Permit` | BOOL | `%QX10.2` (coil 82) | TRUE mientras no hay ningún paro activo (se publica al HMI) |

## Lógica

```iecst
Run_Permit := NOT PB_Stop AND (CMD_Stop = 0);                    (* 1. permit *)
Motor := (PB_Start OR (CMD_Start = 1) OR Motor) AND Run_Permit;  (* 2. seal-in *)
Run_Lamp := Motor;                                               (* 3. lamp *)
```

- **`OR Motor`** es el enclavamiento (*seal-in* / autorretención): el motor se mantiene encendido aunque se suelte el botón de marcha.
- **`AND Run_Permit`** hace que el paro tenga prioridad sobre la marcha.
- Tras un paro, el motor **no rearranca solo**: hay que volver a dar marcha.

Equivalente en Ladder:

```
Rung 1:   PB_Stop      [CMD_Stop = 0]                    Run_Permit
       ---|/|-----------[ EQ ]---------------------------( )---

Rung 2:   PB_Start                      Run_Permit        Motor
       ---| |---------+-----------------| |---------------( )---
          [CMD_Start=1]|
       ---[ EQ ]-------+
          Motor        |
       ---| |----------+

Rung 3:   Motor                                          Run_Lamp
       ---| |--------------------------------------------( )---
```

## Prueba realizada (25/11/2026) — canal de debug + Modbus

| Paso | Acción | `Motor` | `Run_Permit` |
|---|---|---|---|
| 0 | inicio | FALSE | TRUE |
| 1 | `CMD_Start = 1` | **TRUE** | TRUE |
| 2 | `CMD_Start = 0` | **TRUE** (enclavado) | TRUE |
| 3 | `CMD_Stop = 1` | FALSE | FALSE |
| 4 | `CMD_Stop = 0` | FALSE (no rearranca) | TRUE |
| 5 | Start y Stop a la vez | FALSE (paro prioritario) | FALSE |

✅ Mismos valores leídos por el canal de debug del Runtime (el que usa el Editor) y por Modbus.
