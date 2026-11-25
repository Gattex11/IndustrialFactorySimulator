# Presupuesto de energía — informe generado

Generado el 25/11/2026 por `python/electrical/power_budget.py` a partir de [`power_budget.csv`](power_budget.csv). **Valores orientativos** para formación.

## 1. Circuito de mando 24 V DC

| Máquina | Ref. | Aparato | Potencia unit. (W) | Cant. | Simult. | Total (W) | Corriente (A) |
|---|---|---|---|---|---|---|---|
| panel | A1 | PLC CPU + I/O module | 6 | 1 | 1 | 6.0 | 0.250 |
| panel | A1-DI | PLC digital input (current per input) | 0.1 | 7 | 1 | 0.7 | 0.029 |
| panel | K0 | Safety relay (E-stop) | 2 | 1 | 1 | 2.0 | 0.083 |
| panel | H1 | Green LED pilot lamp | 0.5 | 1 | 1 | 0.5 | 0.021 |
| panel | H2 | Orange flashing beacon + horn | 5 | 1 | 1 | 5.0 | 0.208 |
| conveyor_01 | KM1 | Contactor coil AC-3 9 A | 2.4 | 1 | 1 | 2.4 | 0.100 |
| conveyor_01 | B1 | PNP sensor (entry) | 0.6 | 1 | 1 | 0.6 | 0.025 |
| conveyor_01 | B2 | PNP sensor (exit) | 0.6 | 1 | 1 | 0.6 | 0.025 |
| **Total** | | | | | | **17.8 W** | **0.74 A** |

Por máquina: `panel` 14.2 W · `conveyor_01` 3.6 W

- Con margen del 25–50 % (crecimiento, picos de arranque de bobinas, envejecimiento): **0.93 – 1.11 A**.
- ✅ **Fuente recomendada: 24 V DC / 1.3 A (31 W)**. Ocupación a plena carga: 57 %.
- Protección del bus de 24 V (F3): fusible o magnetotérmico de ≈ 3 A (por encima de la corriente de la fuente, por debajo de lo que aguanta el cable).
- Consumo de la fuente en el lado de 230 V AC ≈ 37 W (rendimiento ~85 %) → ≈ 0.16 A. Protección F2: magnetotérmico **1P+N C6 A** (sobra; la curva C aguanta el pico de arranque de la fuente).

## 2. Potencia: motores trifásicos 400 V AC

Fórmula: **I = P / (√3 · U · cos φ · η)**  — P = potencia útil en el eje, U = tensión entre fases, cos φ = factor de potencia, η = rendimiento.

| Máquina | Ref. | Motor | P (W) | U (V) | cos φ | η | **In (A)** | Guardamotor (rango / ajuste) | Cable (orientativo) | Arranque directo ≈ 6–8 × In |
|---|---|---|---|---|---|---|---|---|---|---|
| conveyor_01 | M1 | Conveyor motor 0.37 kW | 370 | 400 | 0.73 | 0.7 | **1.05** | 1–1.6 A / 1.10 A | 1.5 mm² Cu | 6.3–8.4 A |

- Corriente total de motores por fase (con simultaneidad): **1.05 A**.
- El guardamotor se **ajusta a la corriente nominal** (o un 5 % por encima): así dispara si el motor se atasca, pero no en el arranque normal.
- 1,5 mm² es la sección mínima habitual para potencia en armario; para tramos largos o canalizaciones agrupadas hay que aplicar factores de corrección (REBT ITC-BT-19).

## 3. Resumen para el armario

| Elemento | Recomendación |
|---|---|
| Fuente de mando T1 | 24 V DC / 1.3 A |
| Consumo de mando | 17.8 W (0.74 A) |
| Guardamotor de M1 | rango 1–1.6 A, ajuste ≈ 1.10 A |

> Para añadir una máquina (fase 7): añade sus filas a `power_budget.csv` con su `machine` y vuelve a ejecutar el script.
