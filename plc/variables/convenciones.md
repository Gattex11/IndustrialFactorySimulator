# Convenciones de variables y mapa de direcciones

Proyecto: **Industrial Factory Simulator** · PLC: **OpenPLC Runtime v4.3.2** · Editor: **OpenPLC Editor 4.3.5**

> Las direcciones Modbus de este documento salen del código del plugin `modbus_slave` del Runtime v4 (`simple_modbus.py`, configuración por defecto "compatible con v3"). **Deben verificarse en la Fase 3** con un cliente Modbus real antes de darlas por buenas.

---

## 1. Nombres de variables

- **Identificadores y comentarios del código en inglés** (proyecto universal). La documentación sigue en español.
- Formato: `Prefix_DescriptiveName`, palabras en mayúscula inicial separadas por `_`, sin tildes ni espacios. Ej.: `PB_Start`, `Run_Lamp`.
- Con varias máquinas se añade un sufijo: `Motor_C2`, `S_Entry_C2` (C2 = cinta 2).
- Una variable = un significado. No reutilizar direcciones para cosas distintas.
- Pulsadores de paro y emergencia en una máquina real: **contacto NC cableado** (vale `TRUE` en reposo y `FALSE` al pulsar o si se corta el cable → la máquina para, *fail-safe*). En el laboratorio sin cableado se tratan como NO y se documenta en el programa (ver `01_start_stop/README.md`).

### Prefijos de entradas, órdenes y datos internos

| Prefijo | Significado | Origen | Ejemplo |
|---|---|---|---|
| `PB_` | Pulsador físico (*push button*) | Cable → `%IX` | `PB_Start`, `PB_Stop` |
| `CMD_` | Orden remota de software (HMI, Godot, MCP, MES) | Modbus → `%MW` | `CMD_Start`, `CMD_Stop` |
| `SW_` | Selector / interruptor físico (*switch*) | Cable → `%IX` | `SW_Auto_Mode` |
| `ES_` | Parada de emergencia (*emergency stop*) | Cable NC → `%IX` | `ES_Main` |
| `S_` | Sensor digital | Cable → `%IX` | `S_Entry`, `S_Exit` |
| `AI_` / `AO_` | Entrada / salida analógica | `%IW` / `%QW` | `AI_Level`, `AO_Speed` |
| `SP_` | Consigna (*setpoint*) | `%MW` | `SP_Speed` |
| `T_` / `C_` | Instancia de temporizador / contador | interna | `T_Jam`, `C_Parts` |
| `ALM_` | Alarma | interna o `%QX` | `ALM_Jam` |
| `STEP_` | Paso de una secuencia | interna o `%MW` | `STEP_Fill` |

### Salidas y estados: nombres descriptivos sin prefijo

Las salidas y los estados se nombran por **lo que son**, sin prefijo críptico: es lo primero que lee cualquiera que mire el programa o el HMI.

| Tipo | Patrón | Ejemplo |
|---|---|---|
| Motor / actuador | `Motor`, `Motor_<máquina>` | `Motor`, `Motor_C2` |
| Válvula | `Valve_<función>` | `Valve_Clamp` |
| Piloto / baliza | `<estado>_Lamp` | `Run_Lamp`, `Alarm_Lamp` |
| Permiso / condición | `<acción>_Permit`, `<x>_OK` | `Run_Permit` |
| Contadores de producción | `Count_<qué>` | `Count_Good`, `Count_Reject` |

### PB_ vs CMD_

Un mismo botón puede llegar por dos caminos y **pueden coexistir** en la lógica (`PB_Start OR (CMD_Start = 1)`):

- `PB_` = pulsador físico del cuadro de la máquina, cableado a `%IX`.
- `CMD_` = orden que llega por red (Modbus). Va en `%MW` porque `%IX` **no se puede escribir por Modbus**. Es `INT` (1 = activa) y quien la envía la devuelve a 0 (pulso).

En el Runtime de Windows no hay entradas físicas: los `PB_` se declaran sin dirección y la máquina se maneja con los `CMD_`.

---

## 2. Direcciones IEC 61131-3 en OpenPLC

| Dirección | Tipo | Significado |
|---|---|---|
| `%IX0.0` … `%IXn.7` | BOOL | Entradas digitales (8 bits por byte) |
| `%QX0.0` … `%QXn.7` | BOOL | Salidas digitales |
| `%IW0` … | INT/UINT (16 bits) | Entradas analógicas |
| `%QW0` … | INT/UINT (16 bits) | Salidas analógicas |
| `%MX0.0` … | BOOL | Bits de memoria |
| `%MW0` … | INT/UINT (16 bits) | Palabras de memoria |
| `%MD0` … | DINT (32 bits) | Dobles palabras de memoria |

Las variables **sin dirección** (`AT` vacío) son internas del programa: perfectas para marcas, temporizadores y contadores que nadie de fuera necesita leer.

---

## 3. Reparto de direcciones del proyecto

### Entradas digitales `%IX` (por bytes, un byte por zona/máquina)

| Rango | Uso |
|---|---|
| `%IX0.0` – `%IX0.7` | Panel de mando general (marcha, paro, emergencia, rearme, modo) |
| `%IX1.0` – `%IX1.7` | Cinta transportadora 1 (sensores) |
| `%IX2.0` – `%IX9.7` | Reservado para máquinas de la Fase 7 (un byte por máquina) |
| `%IX10.0` – … | Ejercicios de la Fase 1 (zona libre de pruebas) |

### Salidas digitales `%QX`

| Rango | Uso |
|---|---|
| `%QX0.0` – `%QX0.7` | Pilotos del panel general (marcha, paro, alarma, baliza) |
| `%QX1.0` – `%QX1.7` | Cinta transportadora 1 (motor, etc.) |
| `%QX2.0` – `%QX9.7` | Reservado Fase 7 |
| `%QX10.0` – … | Ejercicios de la Fase 1 |

### Analógicas y memoria

| Rango | Uso |
|---|---|
| `%IW0` – `%IW9` | Entradas analógicas (sensores de nivel, temperatura…) |
| `%QW0` – `%QW9` | Salidas analógicas (velocidad de motores…) |
| `%MW0` – `%MW99` | Contadores y datos de producción (piezas buenas, malas…) |
| `%MW100` – `%MW199` | Órdenes y consignas desde HMI / Python / MES |
| `%MW200` – `%MW299` | Códigos de estado y alarmas |

---

## 4. Mapa Modbus TCP (plugin `modbus_slave`, puerto 502)

Configuración por defecto del Runtime v4 (compatible con OpenPLC v3):

| Tabla Modbus | Función | Variables PLC | Dirección Modbus | Acceso |
|---|---|---|---|---|
| Discrete Inputs | FC2 | `%IX` | bit 0 = `%IX0.0`, bit 8 = `%IX1.0`… | Solo lectura |
| Coils | FC1 / FC5 / FC15 | `%QX` | bit 0 = `%QX0.0`… | Lectura/escritura |
| Input Registers | FC4 | `%IW` | 0 = `%IW0`… | Solo lectura |
| Holding Registers | FC3 / FC6 / FC16 | `%QW` | 0 – 1023 = `%QW0` – `%QW1023` | Lectura/escritura |
| Holding Registers | FC3 / FC6 / FC16 | `%MW` | 1024 – 2047 = `%MW0` – `%MW1023` | Lectura/escritura |
| Holding Registers | FC3 / FC6 / FC16 | `%MD` | 2048 – 4095 (2 registros por valor) | Lectura/escritura |

Fórmula de los bits: `dirección Modbus = byte × 8 + bit` (ej.: `%IX1.3` → 11).

### ⚠️ Consecuencia importante para la simulación

Las **entradas `%IX` son de solo lectura por Modbus**. Cuando Python o Godot tengan que "pulsar un botón" o "activar un sensor" (Fases 3 y 4), no podrán escribir en `%IX`. Opciones a decidir en la Fase 3:

1. ✅ **Elegida:** órdenes `CMD_` en `%MW100…` (holding registers 1124…), combinadas con los pulsadores físicos (`PB_Start OR (CMD_Start = 1)`). Ver `01_start_stop`.
2. Habilitar los bits de memoria `%MX` como coils en la configuración del plugin (`mx_bits`, desactivado por defecto).

Mientras tanto, en la Fase 1 las entradas `%IX` se fuerzan desde el **debugger del Editor**.
