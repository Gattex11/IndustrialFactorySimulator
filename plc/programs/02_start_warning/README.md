# 02 — Aviso de arranque con temporizador TON

Ejercicio E06 de la [Fase 1](../../documentation/FASE_1_EJERCICIOS.md). Parte de [`01_start_stop`](../01_start_stop/README.md) y le añade un **aviso de 3 segundos** antes de que se mueva la cinta, como en las fábricas reales: la baliza naranja parpadea para que nadie tenga las manos en la cinta cuando arranque.

| Archivo | Uso |
|---|---|
| `start_warning.st` | Programa completo (con `CONFIGURATION`) para compilar y subir con el MCP |
| `editor_project/` | El mismo programa como proyecto del OpenPLC Editor 4.3.5 (**Open** → esta carpeta → Upload → Debug) |

## Qué hace

1. Pulsas START → **no** arranca todavía: se activa `Start_Request` y suena el aviso (`Warning_Horn`, baliza naranja).
2. El temporizador `T_Warning` (TON) cuenta 3 s mientras dure el aviso.
3. Al llegar a 3 s (`T_Warning.Q = TRUE`) → **arranca el motor** y se queda enclavado.
4. STOP **durante el aviso** lo cancela (el TON vuelve a 0). STOP en marcha para la cinta. Nunca rearranca sola.

## El TON en 30 segundos

`TON` = *Timer ON delay* (retardo a la conexión): **"cuando IN lleva PT tiempo en TRUE, Q se pone a TRUE"**.

| Pin | Qué es |
|---|---|
| `IN` | La orden: mientras es TRUE, cuenta |
| `PT` | Tiempo a esperar (`T#3s`) |
| `Q` | TRUE cuando IN ha estado TRUE durante PT |
| `ET` | Tiempo transcurrido (0 → 3 s). Si IN cae, vuelve a 0 |

```
Start_Request ___|‾‾‾‾‾‾‾‾‾‾‾‾‾‾|________
T_Warning.ET     0  1s  2s  3s  0
T_Warning.Q   __________________|‾‾‾‾‾‾‾ (un instante: Motor se enclava)
Motor         __________________|‾‾‾‾‾‾‾‾‾‾‾‾‾
Warning_Horn  ___|‾‾‾‾‾‾‾‾‾‾‾‾‾‾|________
```

## Variables (identificadores en inglés, mismas convenciones que 01)

| Nombre | Tipo | Dirección | Significado |
|---|---|---|---|
| `PB_Start` / `PB_Stop` | BOOL | — (real: `%IX`) | Pulsadores físicos |
| `CMD_Start` / `CMD_Stop` | INT | `%MW100` / `%MW101` | Órdenes remotas (Godot / MCP / Editor) |
| `Motor` | BOOL | `%QX10.0` | Motor de la cinta |
| `Run_Lamp` | BOOL | `%QX10.1` | Piloto verde |
| `Run_Permit` | BOOL | `%QX10.2` | Sin paro activo |
| `Warning_Horn` | BOOL | `%QX10.3` | Baliza naranja + sirena de aviso |
| `Warning_ET_ms` | INT | `%MW110` | Tiempo de aviso transcurrido en ms (cuenta atrás del HMI) |
| `Start_Request` | BOOL | interna | Petición de marcha enclavada, esperando al aviso |
| `T_Warning` | TON | interna | Temporizador de aviso (3 s) |

## Lógica

```iecst
Run_Permit    := NOT PB_Stop AND (CMD_Stop = 0);
Start_Request := (PB_Start OR (CMD_Start = 1) OR Start_Request) AND Run_Permit AND NOT Motor;
T_Warning(IN := Start_Request, PT := T#3s);
Motor         := (T_Warning.Q OR Motor) AND Run_Permit;
Warning_Horn  := Start_Request AND NOT Motor;
Warning_ET_ms := TIME_TO_INT(T_Warning.ET);
Run_Lamp      := Motor;
```

- `Start_Request` es **otro enclavamiento** (como el del motor en 01): recuerda que alguien pidió marcha.
- `AND NOT Motor` hace que la petición se apague sola en cuanto el motor arranca (y con ella el aviso y el TON).
- El **parpadeo** de la baliza lo dibuja Godot: una baliza real parpadea por sí sola, el PLC solo la enciende.

## Qué mirar en el Debug del Editor

Añade al panel **Debugger → Variables** (🐞 de la columna Debug): `CMD_Start`, `Start_Request`, `Warning_Horn`, `Motor` y, si aparece, `T_Warning.ET` (o `Warning_ET_ms`). Fuerza `CMD_Start = 1` → *Release Force* y verás el **ET subir de 0 a 3000 ms** y, al llegar, `Motor` pasar a TRUE.

## Prueba realizada (25/11/2026) — Modbus + pasarela WebSocket

| Momento | `Warning_Horn` | `Warning_ET_ms` | `Motor` |
|---|---|---|---|
| Start + 0,5 s | TRUE | 460 | FALSE |
| Start + 2,0 s | TRUE | 2000 | FALSE |
| Start + 3,0 s | TRUE | 2980 | FALSE |
| Start + 3,6 s | FALSE | 0 | **TRUE** |
| Stop en marcha | FALSE | 0 | FALSE |
| Start y Stop a 1,5 s (durante el aviso) | FALSE | 0 | FALSE (cancelado; 4 s después sigue parado) |
