# 01 — Marcha/paro con enclavamiento

Ejercicio E05 de la [Fase 1](../../documentation/FASE_1_EJERCICIOS.md).

## Por qué no hay aquí un proyecto `.json` del Editor

El formato de proyecto del OpenPLC Editor v4 guarda los rungs Ladder como un grafo con posiciones y conexiones generado por la propia aplicación. Escribirlo a mano no es fiable, así que **el proyecto se crea en el Editor** siguiendo los pasos de abajo y se guarda en esta misma carpeta. Como referencia exacta de la lógica tienes [`marcha_paro_referencia.st`](marcha_paro_referencia.st) (Structured Text equivalente).

## Archivos

| Archivo | Uso |
|---|---|
| `marcha_paro_referencia.st` | Lógica pura con entradas físicas `%IX` |
| `marcha_paro_sim.st` | Versión de laboratorio: acepta órdenes por Modbus en `%MW100` (marcha), `%MW101` (paro) y `%MW102` (simular paro NC en reposo). **Probada y cargada en el Runtime con el MCP OpenPLC** (ver `python/mcp/openplc_mcp/README.md`) |

## Variables

| Nombre | Clase | Tipo | Location | Comentario |
|---|---|---|---|---|
| `PB_Marcha` | Local | BOOL | `%IX10.0` | Pulsador de marcha (NA) |
| `PB_Paro` | Local | BOOL | `%IX10.1` | Pulsador de paro (NC: TRUE en reposo) |
| `M_Motor` | Local | BOOL | `%QX10.0` | Contactor del motor |
| `H_Marcha` | Local | BOOL | `%QX10.1` | Piloto de marcha |

## Pasos exactos en el OpenPLC Editor 4.3.5

1. Abre **OpenPLC Editor** → **New Project**.
2. Ubicación: `D:\IndustrialFactorySimulator\plc\programs\01_marcha_paro` · Nombre: `01_marcha_paro` · Lenguaje del programa principal: **LD**.
3. Abre el POU **main** → en la tabla de variables añade las 4 variables de arriba (botón **+**).
4. **Rung 1:**
   - Inserta un **contacto NA** → variable `PB_Marcha`.
   - A su derecha, un **contacto NA** → `PB_Paro` (en Ladder es NA porque el pulsador físico ya es NC).
   - Al final, una **bobina** → `M_Motor`.
   - Añade una **rama en paralelo** bajo `PB_Marcha` con un **contacto NA** → `M_Motor` (la autorretención), cerrando la rama antes de `PB_Paro`.
5. **Rung 2:** contacto NA `M_Motor` → bobina `H_Marcha`.
6. **Guardar** (Ctrl+S).
7. Arranca el Runtime (menú Inicio → *Start OpenPLC Runtime*), conecta el Editor a `localhost`, **Upload** y **Start PLC**.
8. **Debug**: fuerza las entradas según la prueba.

```
Rung 1:
   PB_Marcha        PB_Paro           M_Motor
 ---| |------+------| |---------------( )---
             |
   M_Motor   |
 ---| |------+

Rung 2:
   M_Motor                            H_Marcha
 ---| |-------------------------------( )---
```

## Prueba

| Paso | Acción | `M_Motor` esperado |
|---|---|---|
| 1 | `PB_Paro = TRUE` (reposo) | FALSE |
| 2 | `PB_Marcha` TRUE → FALSE | **TRUE** (enclavado) |
| 3 | `PB_Paro = FALSE` | FALSE |
| 4 | `PB_Paro = TRUE` otra vez | FALSE (no rearranca solo) |
| 5 | `PB_Paro = FALSE` + `PB_Marcha = TRUE` | FALSE (paro prioritario) |

✅ Cuando funcione, marca E05 en el checklist de la Fase 1 y haz commit del proyecto guardado.
