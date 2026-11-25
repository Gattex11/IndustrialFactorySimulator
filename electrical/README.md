# ⚡ Capa eléctrica — Industrial Factory Simulator

Objetivo: entender **qué hay físicamente detrás de cada variable del PLC** (`Motor`, `Run_Lamp`, `Warning_Horn`…) y saber dimensionar la energía cuando la fábrica crezca.

> ⚠️ **Seguridad.** Todo esto es **formación y simulación**. Trabajar en 230/400 V es peligroso y exige formación y habilitación (en España, el REBT y un instalador autorizado). Si algún día pasamos a hardware real, **empezar solo con 24 V DC** (fuente comercial, PLC, pulsadores, pilotos) y nunca tocar la parte de red.
>
> Los valores numéricos de esta carpeta son **orientativos** (catálogos típicos). Un proyecto real los toma de la placa de características de cada aparato.

## Qué hay en esta carpeta

| Archivo | Para qué |
|---|---|
| `README.md` | Esta guía: conceptos y aparatos (empieza aquí) |
| [`conveyor_01/schematics.md`](conveyor_01/schematics.md) | Esquemas de la cinta 1: unifilar de potencia y circuito de mando a 24 V, explicados línea a línea |
| [`conveyor_01/io_map.md`](conveyor_01/io_map.md) / `io_map.csv` | Qué cable va a qué entrada/salida del PLC, y su relación con las variables del programa |
| `power_budget.csv` | Consumo de cada aparato de la fábrica (una fila por aparato; las máquinas nuevas se añaden como filas) |
| [`power_budget_report.md`](power_budget_report.md) | Informe generado: fuente de 24 V recomendada, corriente del motor, guardamotor y cable |
| `../python/electrical/power_budget.py` | Script que calcula el informe a partir del CSV (sin dependencias) |

Regenerar el informe tras cambiar el CSV:

```powershell
py -3.11 python\electrical\power_budget.py
```

---

## 1. Corriente alterna (AC) y continua (DC)

| | AC — alterna | DC — continua |
|---|---|---|
| Cómo es | La tensión cambia de sentido 50 veces por segundo (50 Hz) | Siempre en el mismo sentido |
| De dónde sale | La red eléctrica | Baterías, fuentes de alimentación |
| En la fábrica | **Potencia**: motores, resistencias, compresores | **Mando**: PLC, sensores, pulsadores, pilotos, bobinas |
| Tensiones típicas | 230 V monofásica (L + N), **400 V trifásica** (L1 L2 L3) | **24 V DC** (estándar industrial) |

### ¿Por qué 400 V AC para la potencia?

- La potencia es tensión × corriente. A **más tensión, menos corriente** para la misma potencia → cables más finos y menos pérdidas.
- Los motores **trifásicos** (3 fases desfasadas) giran solos, son robustos, baratos y sin escobillas. Son el estándar industrial.

### ¿Por qué 24 V DC para el mando?

- **Seguridad**: 24 V se considera muy baja tensión de seguridad; se puede tocar sin riesgo de electrocución.
- **Estándar**: todos los PLC, sensores y pilotos industriales trabajan a 24 V DC.
- **Fiabilidad**: una señal continua de 24 V es fácil de leer: >15 V = `TRUE`, <5 V = `FALSE`.

---

## 2. Los aparatos del armario, uno a uno

| Aparato | Ref. | Qué hace | Analogía |
|---|---|---|---|
| **Interruptor general / seccionador** | `Q0` | Corta toda la alimentación del armario. Se bloquea con candado para trabajar sin tensión | La llave de paso del agua de casa |
| **Magnetotérmico (MCB)** | `F2`… | Protege un **cable** contra **cortocircuitos** (disparo magnético, instantáneo) y **sobrecargas** (disparo térmico, lento) | Los "plomos" del cuadro de casa |
| **Diferencial (RCD)** | `F0` | Protege a las **personas**: si se escapa corriente a tierra (alguien la toca), corta en milisegundos | El "diferencial" que salta al tocar algo mojado |
| **Guardamotor** | `F1` | Magnetotérmico **especial para motores**: se **ajusta a la corriente nominal** del motor y lo protege si se atasca o se sobrecalienta | Un fusible "a medida" del motor |
| **Relé térmico** | `F1` (variante) | Lo mismo que la parte térmica del guardamotor, montado bajo el contactor. Contactos **95-96 (NC)** y **97-98 (NA)** para avisar al PLC | — |
| **Contactor** | `KM1` | Interruptor **accionado por una bobina**: 24 V en la bobina (bornes **A1-A2**) → se cierran los contactos de potencia (**1-2, 3-4, 5-6**) y pasa la corriente al motor. Hace "clac" | Un relé grande y robusto |
| **Contactos auxiliares** | en `KM1`, `F1`… | Contactos pequeños que se mueven a la vez que el aparato. **13-14 = NA** (normalmente abierto), **21-22 = NC** (normalmente cerrado). Sirven para informar al PLC | El "chivato" del aparato |
| **Fuente de alimentación** | `T1` | Convierte **230 V AC → 24 V DC** para todo el mando. Bornes de salida **L+** (positivo) y **M** (0 V, negativo) | El cargador del móvil, en grande |
| **Seta de emergencia** | `S0` | Pulsador rojo con enclavamiento. Contactos **NC**: un cable roto equivale a emergencia (*fail-safe*) | — |
| **Relé de seguridad** | `K0` | Vigila la seta (doble canal) y, si se pulsa, **corta la bobina de KM1 por hardware**, sin pasar por el software del PLC | El guardián independiente |
| **PLC** | `A1` | Lee entradas, ejecuta el programa, activa salidas. Todo a 24 V DC | El cerebro |
| **Pulsadores / pilotos / balizas** | `S`, `H` | Interfaz con el operario | — |
| **Bornero (regletero)** | `X1`, `X2`… | Fila de bornes numerados donde se conectan los cables que entran y salen del armario. Ordena y permite medir | La regleta del armario |

### Nomenclatura (IEC 81346 / IEC 60445) en una tabla

| Símbolo | Significado |
|---|---|
| `Q` | Interruptor de potencia, seccionador |
| `F` | Protección (magnetotérmico, guardamotor, fusible, diferencial) |
| `K` / `KM` | Relé / contactor (KM = contactor de motor) |
| `T` | Transformador / fuente de alimentación |
| `S` | Pulsador, selector, seta |
| `H` | Señalización luminosa o acústica (piloto, baliza, sirena) |
| `M` | Motor |
| `B` | Sensor |
| `A` | Equipo complejo (PLC = `A1`) |
| `X` | Bornero |
| `A1` / `A2` | Bornes de la **bobina** de un contactor o relé |
| `13-14`, `43-44` | Contacto auxiliar **NA** (acaba en 3-4) |
| `11-12`, `21-22` | Contacto auxiliar **NC** (acaba en 1-2) |
| `95-96` / `97-98` | Contactos del relé térmico: NC / NA |
| `L1 L2 L3` | Las tres fases (400 V entre fases) |
| `N` | Neutro (230 V entre fase y neutro) |
| `PE` | Tierra de protección (verde-amarillo) |
| `L+` / `M` | Positivo / 0 V del circuito de 24 V DC |

---

## 3. ¿Por qué el PLC no alimenta el motor directamente?

Una salida digital de PLC da **24 V DC y unos 0,5 A como máximo** (≈ 12 W). Nuestro motor necesita **400 V AC trifásicos, ~1 A por fase** (≈ 0,5 kW de la red) y en el arranque hasta **6–8 veces** esa corriente. La salida del PLC se quemaría.

Por eso se hace en dos pasos:

```
PLC %QX (24 V, ~0,1 A)  ──►  bobina KM1 (A1-A2)  ──►  contactos de potencia KM1  ──►  Motor (400 V, ~1 A)
      "mando"                       "relé"                    "potencia"
```

Y así, cuando en el código escribimos `Motor := TRUE`, lo que pasa en el mundo real es: **el PLC pone 24 V en la bobina de KM1 → KM1 hace "clac" → el motor recibe 400 V y gira**. Además, el contacto auxiliar 13-14 de KM1 vuelve al PLC (`KM1_Feedback`) para confirmar que el contactor ha cerrado de verdad.

---

## 4. Cómo crecerá esta carpeta

- [x] Paso 1 — Conceptos, esquemas e io_map de la cinta 1.
- [x] Paso 2 — Presupuesto de energía (CSV + script + informe).
- [x] Paso 3 — Armario eléctrico en Godot: Q0, F0, F1, KM1 que hace "clac", T1, K0, PLC con LEDs, bornero X1, cables con colores normativos que brillan con tensión y panel de energía en vivo (`python/electrical/model.py` → bloque `electrical` del JSON). Vista "Cuadro" con la tecla **C** o **Tab**.

  ![Cuadro eléctrico en Godot](img/godot_cabinet.png)
- [ ] Paso 3b — Vista 2D del esquema (potencia + mando) con las líneas energizadas resaltadas en vivo.
- [ ] Paso 4 — Averías simuladas: disparo del guardamotor (`OL_Tripped`), seta de emergencia (`ES_Ok`), contactor que no cierra (`KM1_Feedback`), y el programa del PLC reaccionando.
- [ ] Fase 7 — Una carpeta `conveyor_02/`, `robot_01/`… por máquina, y sus filas en `power_budget.csv`.
