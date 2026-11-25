# Cinta transportadora 1 (`conveyor_01`) — Esquemas eléctricos

Valores **orientativos**. Ver conceptos y nomenclatura en [`../README.md`](../README.md).

---

## A. Esquema unifilar de potencia (400 V AC trifásica)

"Unifilar" = las 3 fases se dibujan como una sola línea (marcada `3~`) para simplificar.

```mermaid
flowchart TD
    NET["Red 400 V AC 3~ + N + PE<br/>(L1 L2 L3 N PE)"]
    Q0["Q0 — Interruptor general<br/>4P, 16 A, con candado"]
    F0["F0 — Diferencial<br/>4P, 25 A, 30 mA"]
    F1["F1 — Guardamotor<br/>rango 1,0–1,6 A, ajuste 1,1 A"]
    KM1["KM1 — Contactor<br/>AC-3 9 A, bobina 24 V DC<br/>contactos 1-2 / 3-4 / 5-6"]
    M1(("M1 — Motor cinta<br/>0,37 kW, 400 V 3~<br/>In ≈ 1,05 A"))
    F2["F2 — Magnetotérmico 1P+N<br/>C 6 A"]
    T1["T1 — Fuente 230 V AC → 24 V DC<br/>2,5 A (60 W)"]
    CTRL["Circuito de mando 24 V DC<br/>(ver esquema B)"]

    NET --> Q0 --> F0
    F0 -- "3~ 400 V (L1 L2 L3)" --> F1 --> KM1 -- "U V W" --> M1
    F0 -- "230 V (L1 + N)" --> F2 --> T1 -- "L+ / M" --> CTRL
```

### Línea a línea

1. **Red 400 V AC 3~**: llega la acometida trifásica: 3 fases (L1, L2, L3), neutro (N) y tierra (PE). Entre dos fases hay 400 V; entre una fase y el neutro, 230 V.
2. **Q0 — Interruptor general**: corta todo el armario. Antes de abrir el armario para trabajar se pone en OFF y se bloquea con candado (*lockout/tagout*).
3. **F0 — Diferencial 30 mA**: si una corriente se "escapa" a tierra (por ejemplo, a través de una persona), corta en < 30 ms. Protege **personas**.
4. **Rama de potencia del motor**:
   - **F1 — Guardamotor**: se ajusta a la corriente nominal del motor (≈ 1,05 A → ajuste 1,1 A). Si el motor se atasca y consume de más durante un rato, dispara (térmico); si hay un cortocircuito, dispara al instante (magnético). Tiene un contacto auxiliar que avisa al PLC (`OL_Tripped`).
   - **KM1 — Contactor**: sus 3 contactos de potencia (1-2, 3-4, 5-6) se cierran cuando su bobina (A1-A2) recibe 24 V del PLC. Es el "interruptor" que maneja el programa.
   - **M1 — Motor**: motor asíncrono trifásico de 0,37 kW. Bornes U, V, W.
5. **Rama de mando**:
   - **F2 — Magnetotérmico 1P+N C6**: protege el cable que alimenta la fuente.
   - **T1 — Fuente de alimentación**: convierte 230 V AC en **24 V DC** (bornes L+ y M). Su tamaño sale del [presupuesto de energía](../power_budget_report.md): hoy la cinta 1 + panel consumen ≈ 18 W (0,74 A) y el mínimo con margen sería una fuente de 1,3 A; elegimos **2,5 A (60 W)** para tener hueco cuando añadamos máquinas en la fase 7. Con esa fuente, F3 (fusible del bus de 24 V) ≈ 4 A.

---

## B. Circuito de mando (24 V DC)

```mermaid
flowchart LR
    T1["T1 fuente<br/>L+ 24 V DC"] --> F3["F3 fusible / MCB 24 V<br/>4 A"]
    F3 --> BUS(["Bus L+ 24 V"])

    subgraph SEG["Seguridad por hardware"]
        S0["S0 seta emergencia<br/>2 × NC (11-12, 21-22)"] --> K0["K0 relé de seguridad<br/>A1-A2, canales S11-S12 / S21-S22"]
    end

    subgraph IN["Entradas del PLC A1 (24 V DC)"]
        S1["S1 START<br/>NA 13-14"] --> I00["%IX0.0 PB_Start"]
        S2["S2 STOP<br/>NC 21-22"] --> I01["%IX0.1 PB_Stop"]
        K0A["K0 aux NA 13-14"] --> I02["%IX0.2 ES_Ok"]
        F1A["F1 aux NA 13-14<br/>(disparo)"] --> I10["%IX1.0 OL_Tripped"]
        KM1A["KM1 aux NA 13-14"] --> I11["%IX1.1 KM1_Feedback"]
    end

    subgraph OUT["Salidas del PLC A1 (24 V DC)"]
        Q10["%QX1.0 Motor"] --> K0S["K0 contacto de seguridad<br/>NA 13-14"] --> KM1C["KM1 bobina A1-A2"]
        Q00["%QX0.0 Run_Lamp"] --> H1["H1 piloto verde LED<br/>X1-X2"]
        Q01["%QX0.1 Warning_Horn"] --> H2["H2 baliza naranja + sirena<br/>X1-X2"]
    end

    BUS --> SEG
    BUS --> IN
    KM1C --> M0(["M (0 V)"])
    H1 --> M0
    H2 --> M0
```

### Línea a línea

1. **T1 → F3 → bus L+**: los 24 V de la fuente pasan por un fusible/magnetotérmico propio (F3), que protege los cables finos del mando. Todo el mando "cuelga" de este bus.
2. **Seguridad por hardware (S0 + K0)**: la seta tiene **dos contactos NC** cableados a un relé de seguridad K0 (doble canal, se vigila a sí mismo). Si se pulsa la seta **o se corta un cable**, K0 abre su contacto de seguridad y **la bobina de KM1 se queda sin 24 V aunque el PLC diga `Motor = TRUE`**. El software no puede impedir el paro.
3. **Entradas** (cada pulsador lleva 24 V del bus a una entrada del PLC):
   - **S1 START (NA 13-14)**: pulsado → 24 V en `%IX0.0` → `PB_Start = TRUE`.
   - **S2 STOP (NC 21-22)**: en reposo **cerrado** → 24 V → `TRUE`; pulsado o cable cortado → `FALSE` → la máquina para (*fail-safe*). En el programa real: `Run_Permit := PB_Stop AND …` (ver nota en `plc/programs/01_start_stop/README.md`).
   - **K0 aux (NA 13-14) → `ES_Ok`**: TRUE si el circuito de emergencia está bien. El PLC no hace la seguridad, solo **se entera** para mostrar la alarma y no rearrancar.
   - **F1 aux → `OL_Tripped`**: TRUE si el guardamotor ha disparado (motor sobrecargado).
   - **KM1 aux (NA 13-14) → `KM1_Feedback`**: TRUE si el contactor ha cerrado de verdad. Si el PLC manda `Motor` y no llega la confirmación en ~0,5 s → contactor averiado → alarma.
4. **Salidas** (el PLC pone 24 V en la salida y la carga cierra a 0 V = M):
   - **`%QX1.0 Motor` → contacto de K0 → bobina KM1 (A1-A2)**: el PLC "pide" el motor, K0 "permite".
   - **`%QX0.0 Run_Lamp` → H1**: piloto verde de marcha.
   - **`%QX0.1 Warning_Horn` → H2**: baliza naranja + sirena del aviso de arranque (programa 02). La baliza parpadea sola: el PLC solo la enciende.

---

## C. Relación con el programa del PLC

| Mundo eléctrico | Variable en el programa | Hoy (laboratorio, sin cables) |
|---|---|---|
| S1 START | `PB_Start` | sin dirección (siempre FALSE); se usa `CMD_Start` (`%MW100`) |
| S2 STOP | `PB_Stop` | sin dirección; se usa `CMD_Stop` (`%MW101`) |
| KM1 bobina | `Motor` | `%QX10.0` |
| H1 | `Run_Lamp` | `%QX10.1` |
| H2 | `Warning_Horn` | `%QX10.3` |
| K0 aux | `ES_Ok` (nueva) | — (paso 4: avería simulada) |
| F1 aux | `OL_Tripped` (nueva) | — (paso 4) |
| KM1 aux | `KM1_Feedback` (nueva) | — (paso 4) |

Tabla completa con bornes y tensiones: [`io_map.md`](io_map.md).
