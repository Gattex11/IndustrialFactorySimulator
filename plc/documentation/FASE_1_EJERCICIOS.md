# FASE 1 — Fundamentos de PLC y programación Ladder

Serie de 12 ejercicios progresivos para **OpenPLC Editor 4.3.5** + **Runtime v4.3.2**.
Convenciones de nombres y direcciones: [`../variables/convenciones.md`](../variables/convenciones.md).
Todos los ejercicios usan la zona de pruebas `%QX10.x` / `%MW100…` para no chocar con las máquinas futuras.

> ⚠️ **Actualización 25/11/2026** (aprendido con E05): en el Runtime de Windows **no hay entradas físicas**, y el Editor 4.3.5 no compila variables en `%IX` sin un "productor". Por eso, al hacer cada ejercicio se adapta al esquema de [`01_start_stop`](../programs/01_start_stop/README.md): identificadores en **inglés**, pulsadores físicos `PB_` **sin dirección** y órdenes remotas `CMD_` en `%MW` (escribibles por Modbus), y un servidor Modbus en el proyecto. Los ejercicios E01–E04 y E06–E12 de abajo aún usan la notación antigua (`%IX`, nombres en español) y se migrarán al hacerlos.

---

## Cómo probar cualquier ejercicio (común a todos)

1. Arranca el Runtime: menú Inicio → **OpenPLC Runtime → Start OpenPLC Runtime** (deja la consola abierta).
2. En el Editor: **New Project** → carpeta `plc/programs/NN_nombre` → lenguaje **LD (Ladder)**, POU `main` de tipo *program*.
3. Declara las variables en la tabla de variables del POU (nombre, clase `Local`, tipo, *Location* = dirección `%IX…`).
4. Dibuja los rungs desde la barra de herramientas Ladder (contacto, bobina, bloque).
5. Conecta con el Runtime (dispositivo/target **OpenPLC Runtime v4**, IP `localhost`, usuario creado la primera vez) y pulsa **Upload/Transferir**: el Editor compila y carga el programa.
6. Arranca el PLC (**Start PLC**) y entra en **Debug**: verás los rungs en vivo (verde = TRUE).
7. Para simular entradas usa **forzar valor (Force)** sobre la variable `%IX…` desde el debugger, y quita el forzado al acabar.

> Si en tu Editor el debugger también funciona en modo simulación sin Runtime, puedes usarlo igual; los pasos de forzado son los mismos.

---

## E01 — Entradas y salidas digitales

**Objetivo:** entender que una salida copia una entrada en cada ciclo de scan.

| Variable | Tipo | Dirección |
|---|---|---|
| `PB_Test` | BOOL | `%IX10.0` |
| `H_Test` | BOOL | `%QX10.0` |

**Ladder:**
- Rung 1: `--| |-- PB_Test ------( ) H_Test`

**Prueba:** forzar `PB_Test = TRUE` → `H_Test` se enciende; `FALSE` → se apaga.
**Resultado esperado:** la salida sigue a la entrada sin retardo apreciable (un ciclo de scan).

---

## E02 — Contactos normalmente abiertos y cerrados

**Objetivo:** distinguir contacto NA `| |` y NC `|/|`.

| Variable | Tipo | Dirección |
|---|---|---|
| `PB_A` | BOOL | `%IX10.0` |
| `H_NA` | BOOL | `%QX10.0` |
| `H_NC` | BOOL | `%QX10.1` |

**Ladder:**
- Rung 1: `--| |-- PB_A ------( ) H_NA`
- Rung 2: `--|/|-- PB_A ------( ) H_NC`

**Prueba:** alternar `PB_A`.
**Resultado esperado:** `H_NA` y `H_NC` siempre opuestas. Con `PB_A = FALSE`, `H_NC` encendida.

---

## E03 — Bobinas: normal, negada, Set y Reset

**Objetivo:** conocer `( )`, `(/)`, `(S)` y `(R)`.

| Variable | Tipo | Dirección |
|---|---|---|
| `PB_Set` | BOOL | `%IX10.0` |
| `PB_Reset` | BOOL | `%IX10.1` |
| `H_Normal` | BOOL | `%QX10.0` |
| `H_Negada` | BOOL | `%QX10.1` |
| `H_Memoria` | BOOL | `%QX10.2` |

**Ladder:**
- Rung 1: `--| |-- PB_Set ------( ) H_Normal`
- Rung 2: `--| |-- PB_Set ------(/) H_Negada`
- Rung 3: `--| |-- PB_Set ------(S) H_Memoria`
- Rung 4: `--| |-- PB_Reset ----(R) H_Memoria`

**Prueba:** pulsar y soltar `PB_Set`, luego `PB_Reset`.
**Resultado esperado:** `H_Memoria` se queda encendida tras soltar `PB_Set` y solo se apaga con `PB_Reset`. Si ambos están a TRUE, gana el último rung (Reset) → aprende que **el orden de los rungs importa**.

---

## E04 — Condiciones AND y OR

**Objetivo:** contactos en serie (AND) y en paralelo (OR).

| Variable | Tipo | Dirección |
|---|---|---|
| `PB_A` | BOOL | `%IX10.0` |
| `PB_B` | BOOL | `%IX10.1` |
| `H_AND` | BOOL | `%QX10.0` |
| `H_OR` | BOOL | `%QX10.1` |

**Ladder:**
- Rung 1: `--| |-- PB_A --| |-- PB_B ------( ) H_AND`
- Rung 2: `--+--| |-- PB_A --+------( ) H_OR`
  `  +--| |-- PB_B --+` (rama en paralelo)

**Prueba:** recorrer la tabla de verdad (00, 01, 10, 11).
**Resultado esperado:** `H_AND` solo con 11; `H_OR` con 01, 10 y 11.

---

## E05 — Enclavamiento start/stop (seal-in / autorretención) ✅

**Objetivo:** el circuito más importante de la automatización. Proyecto completo, probado y explicado en [`../programs/01_start_stop/`](../programs/01_start_stop/README.md) (incluye la diferencia `PB_` / `CMD_` y por qué el paro real es NC).

| Variable | Tipo | Dirección | Nota |
|---|---|---|---|
| `PB_Start` | BOOL | — | Pulsador físico (NO) |
| `PB_Stop` | BOOL | — | Pulsador físico (lab: NO; real: NC) |
| `CMD_Start` | INT | `%MW100` | Orden remota: 1 = marcha |
| `CMD_Stop` | INT | `%MW101` | Orden remota: 1 = paro |
| `Motor` | BOOL | `%QX10.0` | Motor de la cinta |
| `Run_Lamp` | BOOL | `%QX10.1` | Piloto verde |
| `Run_Permit` | BOOL | `%QX10.2` | Sin paro activo |

```iecst
Run_Permit := NOT PB_Stop AND (CMD_Stop = 0);
Motor := (PB_Start OR (CMD_Start = 1) OR Motor) AND Run_Permit;
Run_Lamp := Motor;
```

**Resultado esperado:** marcha memorizada, paro prioritario, y el motor no rearranca solo tras un paro.

---

## E06 — Temporizador TON (retardo a la conexión) ✅

> Hecho como **aviso de arranque** en [`../programs/02_start_warning/`](../programs/02_start_warning/README.md) (identificadores en inglés). El ejemplo de abajo es la versión mínima original.

**Objetivo:** usar el bloque `TON` (IN, PT → Q, ET).

| Variable | Tipo | Dirección |
|---|---|---|
| `PB_Arranque` | BOOL | `%IX10.0` |
| `H_Retardo` | BOOL | `%QX10.0` |
| `T_Arranque` | TON | (interna) |

**Ladder:**
- Rung 1: `--| |-- PB_Arranque ----[ TON T_Arranque  IN  PT:=T#3s  Q ]------( ) H_Retardo`

**Prueba:** mantener `PB_Arranque` a TRUE y mirar `ET` en el debugger; soltarlo antes de 3 s.
**Resultado esperado:** `H_Retardo` se enciende a los 3 s; si sueltas antes, `ET` vuelve a 0 y no se enciende.

---

## E07 — Temporizador TOF (retardo a la desconexión)

**Objetivo:** mantener una salida un tiempo tras desaparecer la orden (p. ej. ventilador de post-enfriamiento).

| Variable | Tipo | Dirección |
|---|---|---|
| `PB_Ventilador` | BOOL | `%IX10.0` |
| `M_Ventilador` | BOOL | `%QX10.0` |
| `T_Ventilador` | TOF | (interna) |

**Ladder:**
- Rung 1: `--| |-- PB_Ventilador ----[ TOF T_Ventilador  IN  PT:=T#5s  Q ]------( ) M_Ventilador`

**Prueba:** activar y desactivar `PB_Ventilador`.
**Resultado esperado:** la salida se enciende al instante y se apaga 5 s después de quitar la entrada.

---

## E08 — Contador CTU

**Objetivo:** contar piezas con el bloque `CTU` (CU, R, PV → Q, CV).

| Variable | Tipo | Dirección |
|---|---|---|
| `S_Pieza` | BOOL | `%IX10.0` |
| `PB_Reset` | BOOL | `%IX10.1` |
| `H_Lote_Completo` | BOOL | `%QX10.0` |
| `C_Piezas` | CTU | (interna) |
| `MW_Piezas` | INT | `%MW0` |

**Ladder:**
- Rung 1: `--| |-- S_Pieza ----[ CTU C_Piezas  CU  R:=PB_Reset  PV:=10  Q  CV ]--( ) H_Lote_Completo`
  (salida `CV` conectada a `MW_Piezas`)

**Prueba:** generar 10 flancos en `S_Pieza` (TRUE/FALSE), después `PB_Reset`.
**Resultado esperado:** `MW_Piezas` cuenta 1, 2, … ; a 10 se enciende `H_Lote_Completo`; con Reset vuelve a 0. El CTU cuenta **flancos**, no el tiempo que la entrada está a TRUE.

---

## E09 — Comparaciones

**Objetivo:** usar bloques `GE`, `LT`, `EQ` con enteros.

| Variable | Tipo | Dirección |
|---|---|---|
| `MW_Piezas` | INT | `%MW0` |
| `H_Mitad` | BOOL | `%QX10.0` |
| `H_Inicio` | BOOL | `%QX10.1` |

**Ladder:**
- Rung 1: `----[ GE  IN1:=MW_Piezas  IN2:=5 ]------( ) H_Mitad`
- Rung 2: `----[ EQ  IN1:=MW_Piezas  IN2:=0 ]------( ) H_Inicio`

**Prueba:** forzar `MW_Piezas` a 0, 3, 5, 8 desde el debugger.
**Resultado esperado:** `H_Inicio` solo con 0; `H_Mitad` con 5 o más.

---

## E10 — Variables analógicas (escalado)

**Objetivo:** leer una entrada analógica y convertirla a unidades de ingeniería.

| Variable | Tipo | Dirección | Nota |
|---|---|---|---|
| `AI_Nivel` | INT | `%IW0` | 0 – 65535 en bruto (UINT en el bus) |
| `MW_Nivel_Pct` | INT | `%MW1` | 0 – 100 % |
| `H_Nivel_Alto` | BOOL | `%QX10.0` | |

**Ladder:**
- Rung 1: `----[ DIV  IN1:=AI_Nivel  IN2:=655  OUT:=MW_Nivel_Pct ]`
- Rung 2: `----[ GT  IN1:=MW_Nivel_Pct  IN2:=80 ]------( ) H_Nivel_Alto`

> Si el bloque se queja de tipos (UINT/INT), declara `AI_Nivel` como UINT y usa `UINT_TO_INT` antes de dividir.

**Prueba:** forzar `AI_Nivel` a 0, 32768 y 60000.
**Resultado esperado:** `MW_Nivel_Pct` ≈ 0, 50 y 91; `H_Nivel_Alto` se enciende por encima del 80 %.

---

## E11 — Secuencias de funcionamiento (máquina de estados)

**Objetivo:** encadenar pasos con un entero de estado: llenar → mezclar → vaciar.

| Variable | Tipo | Dirección |
|---|---|---|
| `PB_Ciclo` | BOOL | `%IX10.0` |
| `S_Lleno` | BOOL | `%IX10.1` |
| `S_Vacio` | BOOL | `%IX10.2` |
| `Y_Llenado` | BOOL | `%QX10.0` |
| `M_Mezclador` | BOOL | `%QX10.1` |
| `Y_Vaciado` | BOOL | `%QX10.2` |
| `ST_Paso` | INT | `%MW200` |
| `T_Mezcla` | TON | (interna) |

**Ladder (pasos 0 reposo, 1 llenar, 2 mezclar, 3 vaciar):**
- Rung 1: `[EQ ST_Paso,0] --| |-- PB_Ciclo ----[ MOVE 1 → ST_Paso ]`
- Rung 2: `[EQ ST_Paso,1] --| |-- S_Lleno -----[ MOVE 2 → ST_Paso ]`
- Rung 3: `[EQ ST_Paso,2] ----[ TON T_Mezcla PT:=T#5s ] --Q-- [ MOVE 3 → ST_Paso ]`
- Rung 4: `[EQ ST_Paso,3] --| |-- S_Vacio -----[ MOVE 0 → ST_Paso ]`
- Rung 5: `[EQ ST_Paso,1] ------( ) Y_Llenado`
- Rung 6: `[EQ ST_Paso,2] ------( ) M_Mezclador`
- Rung 7: `[EQ ST_Paso,3] ------( ) Y_Vaciado`

**Prueba:** pulsar `PB_Ciclo`, forzar `S_Lleno`, esperar 5 s, forzar `S_Vacio`.
**Resultado esperado:** solo una salida activa por paso; vuelve a reposo al final. Separar "transiciones" (rungs 1–4) de "acciones" (5–7) es la base de las secuencias industriales.

---

## E12 — Interbloqueos y gestión de alarmas

**Objetivo:** motor con dos sentidos que nunca pueden activarse a la vez, parada de emergencia y alarma con rearme.

| Variable | Tipo | Dirección | Nota |
|---|---|---|---|
| `PB_Avance` | BOOL | `%IX10.0` | NA |
| `PB_Retroceso` | BOOL | `%IX10.1` | NA |
| `PB_Paro` | BOOL | `%IX10.2` | NC |
| `ES_Seta` | BOOL | `%IX10.3` | NC (emergencia) |
| `PB_Rearme` | BOOL | `%IX10.4` | NA |
| `M_Avance` | BOOL | `%QX10.0` | |
| `M_Retroceso` | BOOL | `%QX10.1` | |
| `H_Alarma` | BOOL | `%QX10.2` | |
| `ALM_Emergencia` | BOOL | `%MX0.0` o interna | |

**Ladder:**
- Rung 1: `--|/|-- ES_Seta ------(S) ALM_Emergencia` (la alarma se memoriza)
- Rung 2: `--| |-- PB_Rearme --| |-- ES_Seta ------(R) ALM_Emergencia` (solo se rearma si la seta ya no está pulsada)
- Rung 3: `--+--| |-- PB_Avance --+--| |-- PB_Paro --|/|-- ALM_Emergencia --|/|-- M_Retroceso ----( ) M_Avance`
  `  +--| |-- M_Avance ---+`
- Rung 4: igual que el 3 cambiando Avance ↔ Retroceso.
- Rung 5: `--| |-- ALM_Emergencia ------( ) H_Alarma`

**Prueba:**
1. `PB_Paro = TRUE`, `ES_Seta = TRUE` (reposo). Arrancar avance → intentar retroceso: no arranca (interbloqueo).
2. `ES_Seta = FALSE` → todo para y `H_Alarma` se enciende.
3. Volver `ES_Seta = TRUE` → la alarma **sigue** activa; pulsar `PB_Rearme` → se apaga.
4. Tras el rearme, el motor **no** arranca solo: hay que volver a pulsar marcha.

**Resultado esperado:** nunca dos sentidos a la vez; la emergencia corta todo y exige rearme consciente.

> 🛡️ En una máquina real la parada de emergencia se cablea además con un relé de seguridad físico. El PLC estándar (y menos aún la IA) nunca es la única barrera de seguridad.

---

## Checklist de la Fase 1

- [ ] E01 Entradas y salidas digitales
- [ ] E02 Contactos NA y NC
- [ ] E03 Bobinas (normal, negada, Set/Reset)
- [ ] E04 AND y OR
- [x] E05 Enclavamiento start/stop — `01_start_stop` (25/11/2026: probado en Editor, MCP y Godot)
- [x] E06 TON — `02_start_warning` (25/11/2026: aviso de arranque de 3 s, probado por Modbus y Godot)
- [ ] E07 TOF
- [ ] E08 CTU
- [ ] E09 Comparaciones
- [ ] E10 Analógicas
- [ ] E11 Secuencias
- [ ] E12 Interbloqueos y alarmas
