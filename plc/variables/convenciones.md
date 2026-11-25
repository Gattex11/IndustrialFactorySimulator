# Convenciones de variables y mapa de direcciones

Proyecto: **Industrial Factory Simulator** · PLC: **OpenPLC Runtime v4.3.2** · Editor: **OpenPLC Editor 4.3.5**

> Las direcciones Modbus de este documento salen del código del plugin `modbus_slave` del Runtime v4 (`simple_modbus.py`, configuración por defecto "compatible con v3"). **Deben verificarse en la Fase 3** con un cliente Modbus real antes de darlas por buenas.

---

## 1. Nombres de variables

- Formato: `Prefijo_NombreDescriptivo` en PascalCase, sin tildes ni espacios. Ej.: `PB_Marcha`, `M_Cinta`.
- Nombres en español, coherentes con el roadmap (`Pulsador_Marcha`, `Motor_Cinta`…). En las máquinas se pueden añadir sufijos de máquina: `Motor_Cinta1`, `Sensor_Entrada_C1`.
- Una variable = un significado. No reutilizar direcciones para cosas distintas.
- Lógica de los pulsadores de paro y emergencia: **contacto NC cableado** (la entrada vale `TRUE` en reposo y `FALSE` al pulsar o si se corta el cable). Así un cable roto para la máquina (*fail-safe*).

### Prefijos

| Prefijo | Significado | Ejemplo |
|---|---|---|
| `PB_` | Pulsador (*push button*) | `PB_Marcha` |
| `SW_` | Selector / interruptor | `SW_Modo_Auto` |
| `ES_` | Parada de emergencia (*emergency stop*) | `ES_Seta` |
| `S_` | Sensor digital | `S_Entrada` |
| `AI_` | Entrada analógica | `AI_Temperatura` |
| `M_` | Motor / actuador de potencia | `M_Cinta` |
| `Y_` | Válvula / electroválvula | `Y_Cilindro_Avance` |
| `H_` | Piloto / lámpara / baliza | `H_Marcha`, `H_Alarma` |
| `AO_` | Salida analógica | `AO_Velocidad` |
| `MB_` | Marca interna (bit de memoria) | `MB_Enclavamiento` |
| `MW_` | Palabra de memoria (entero) | `MW_Consigna` |
| `T_` | Instancia de temporizador | `T_Atasco` |
| `C_` | Instancia de contador | `C_Piezas` |
| `ALM_` | Alarma | `ALM_Atasco` |
| `ST_` | Estado / paso de una secuencia | `ST_Paso` |
| `CMD_` | Orden remota (HMI, Python, MES) | `CMD_Marcha_HMI` |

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

1. Usar **órdenes en `%MW100…`** (holding registers 1124…) y que el programa Ladder las combine con las entradas físicas (`PB_Marcha OR CMD_Marcha_HMI`).
2. Habilitar los bits de memoria `%MX` como coils en la configuración del plugin (`mx_bits`, desactivado por defecto).

Mientras tanto, en la Fase 1 las entradas `%IX` se fuerzan desde el **debugger del Editor**.
