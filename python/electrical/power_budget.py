"""Presupuesto de energía de la fábrica (capa eléctrica didáctica).

Lee electrical/power_budget.csv (una fila por aparato) y genera
electrical/power_budget_report.md con:
  - consumo total del circuito de mando a 24 V DC -> fuente recomendada (margen 25-50 %)
  - corriente nominal de cada motor trifásico: I = P / (√3 · U · cosφ · η)
  - rango de guardamotor recomendado y sección de cable orientativa

Valores ORIENTATIVOS para formación. Un proyecto real usa los datos de placa
de cada aparato y la normativa aplicable (REBT, IEC 60204-1).

Uso:  py -3.11 python\\electrical\\power_budget.py
Añadir una máquina = añadir filas al CSV (columna machine).
"""

from __future__ import annotations

import csv
import math
import sys
from collections import defaultdict
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CSV_PATH = ROOT / "electrical" / "power_budget.csv"
REPORT_PATH = ROOT / "electrical" / "power_budget_report.md"

# Fuentes 24 V DC comerciales típicas (A)
PSU_SIZES_A = [1.3, 2.5, 3.8, 5.0, 10.0, 20.0, 40.0]
# Rangos de ajuste típicos de guardamotores (A)
MPCB_RANGES_A = [(0.40, 0.63), (0.63, 1.0), (1.0, 1.6), (1.6, 2.5), (2.5, 4.0), (4.0, 6.3),
                 (6.0, 10.0), (9.0, 14.0), (13.0, 18.0), (17.0, 23.0), (20.0, 25.0)]
# Sección de cobre orientativa (mm²) -> corriente admisible conservadora (A), tramos cortos en armario/bandeja
CABLE_TABLE = [(1.5, 10.0), (2.5, 16.0), (4.0, 25.0), (6.0, 32.0), (10.0, 45.0)]
MARGIN_MIN, MARGIN_MAX = 1.25, 1.50


def load_rows() -> list[dict]:
    with CSV_PATH.open(encoding="utf-8", newline="") as f:
        rows = [r for r in csv.DictReader(f) if r.get("tag")]
    for r in rows:
        r["voltage_v"] = float(r["voltage_v"])
        r["power_w"] = float(r["power_w"])
        r["qty"] = int(r["qty"])
        r["simultaneity"] = float(r["simultaneity"] or 1)
        r["cos_phi"] = float(r["cos_phi"]) if r.get("cos_phi") else None
        r["efficiency"] = float(r["efficiency"]) if r.get("efficiency") else None
    return rows


def motor_current(p_w: float, u_v: float, cos_phi: float, eff: float) -> float:
    """Corriente nominal de un motor trifásico: I = P / (√3 · U · cosφ · η)."""
    return p_w / (math.sqrt(3) * u_v * cos_phi * eff)


def pick_mpcb(i_n: float) -> tuple[float, float]:
    for lo, hi in MPCB_RANGES_A:
        if lo <= i_n <= hi:
            return lo, hi
    return MPCB_RANGES_A[-1]


def pick_cable(i: float) -> float:
    for section, ampacity in CABLE_TABLE:
        if i <= ampacity:
            return section
    return CABLE_TABLE[-1][0]


def build_report(rows: list[dict]) -> str:
    out: list[str] = []
    out.append("# Presupuesto de energía — informe generado\n")
    out.append(f"Generado el {date.today():%d/%m/%Y} por `python/electrical/power_budget.py` a partir de "
               "[`power_budget.csv`](power_budget.csv). **Valores orientativos** para formación.\n")

    # ---------------------------------------------------------------- 24 V DC
    dc = [r for r in rows if r["circuit"] == "24VDC"]
    out.append("## 1. Circuito de mando 24 V DC\n")
    out.append("| Máquina | Ref. | Aparato | Potencia unit. (W) | Cant. | Simult. | Total (W) | Corriente (A) |")
    out.append("|---|---|---|---|---|---|---|---|")
    total_w = 0.0
    per_machine: dict[str, float] = defaultdict(float)
    for r in dc:
        w = r["power_w"] * r["qty"] * r["simultaneity"]
        total_w += w
        per_machine[r["machine"]] += w
        out.append(f"| {r['machine']} | {r['tag']} | {r['device']} | {r['power_w']:g} | {r['qty']} | "
                   f"{r['simultaneity']:g} | {w:.1f} | {w / r['voltage_v']:.3f} |")
    total_a = total_w / 24.0
    need_min, need_max = total_a * MARGIN_MIN, total_a * MARGIN_MAX
    psu = next((s for s in PSU_SIZES_A if s >= need_max), PSU_SIZES_A[-1])
    out.append(f"| **Total** | | | | | | **{total_w:.1f} W** | **{total_a:.2f} A** |\n")
    out.append("Por máquina: " + " · ".join(f"`{m}` {w:.1f} W" for m, w in per_machine.items()) + "\n")
    out.append(f"- Con margen del 25–50 % (crecimiento, picos de arranque de bobinas, envejecimiento): "
               f"**{need_min:.2f} – {need_max:.2f} A**.")
    out.append(f"- ✅ **Fuente recomendada: 24 V DC / {psu:g} A ({psu * 24:.0f} W)**. "
               f"Ocupación a plena carga: {total_a / psu * 100:.0f} %.")
    out.append(f"- Protección del bus de 24 V (F3): fusible o magnetotérmico de ≈ {max(2, math.ceil(psu * 1.6))} A "
               "(por encima de la corriente de la fuente, por debajo de lo que aguanta el cable).")
    in_230 = psu * 24 / 0.85 / 230
    out.append(f"- Consumo de la fuente en el lado de 230 V AC ≈ {psu * 24 / 0.85:.0f} W (rendimiento ~85 %) → "
               f"≈ {in_230:.2f} A. Protección F2: magnetotérmico **1P+N C6 A** (sobra; la curva C aguanta el pico de arranque de la fuente).\n")

    # ---------------------------------------------------------------- motores
    motors = [r for r in rows if r["circuit"] == "400VAC3"]
    out.append("## 2. Potencia: motores trifásicos 400 V AC\n")
    out.append("Fórmula: **I = P / (√3 · U · cos φ · η)**  — P = potencia útil en el eje, U = tensión entre fases, "
               "cos φ = factor de potencia, η = rendimiento.\n")
    out.append("| Máquina | Ref. | Motor | P (W) | U (V) | cos φ | η | **In (A)** | Guardamotor (rango / ajuste) | Cable (orientativo) | Arranque directo ≈ 6–8 × In |")
    out.append("|---|---|---|---|---|---|---|---|---|---|---|")
    total_motor_a = 0.0
    for r in motors:
        i_n = motor_current(r["power_w"], r["voltage_v"], r["cos_phi"], r["efficiency"])
        lo, hi = pick_mpcb(i_n)
        setting = max(lo, min(hi, round(i_n * 1.05, 2)))
        section = pick_cable(hi)
        total_motor_a += i_n * r["qty"] * r["simultaneity"]
        out.append(f"| {r['machine']} | {r['tag']} | {r['device']} | {r['power_w']:g} | {r['voltage_v']:g} | "
                   f"{r['cos_phi']:g} | {r['efficiency']:g} | **{i_n:.2f}** | {lo:g}–{hi:g} A / {setting:.2f} A | "
                   f"{section:g} mm² Cu | {i_n * 6:.1f}–{i_n * 8:.1f} A |")
    out.append("")
    out.append(f"- Corriente total de motores por fase (con simultaneidad): **{total_motor_a:.2f} A**.")
    out.append("- El guardamotor se **ajusta a la corriente nominal** (o un 5 % por encima): así dispara si el motor "
               "se atasca, pero no en el arranque normal.")
    out.append("- 1,5 mm² es la sección mínima habitual para potencia en armario; para tramos largos o canalizaciones "
               "agrupadas hay que aplicar factores de corrección (REBT ITC-BT-19).\n")

    # ---------------------------------------------------------------- resumen
    out.append("## 3. Resumen para el armario\n")
    out.append("| Elemento | Recomendación |")
    out.append("|---|---|")
    out.append(f"| Fuente de mando T1 | 24 V DC / {psu:g} A |")
    out.append(f"| Consumo de mando | {total_w:.1f} W ({total_a:.2f} A) |")
    for r in motors:
        i_n = motor_current(r["power_w"], r["voltage_v"], r["cos_phi"], r["efficiency"])
        lo, hi = pick_mpcb(i_n)
        out.append(f"| Guardamotor de {r['tag']} | rango {lo:g}–{hi:g} A, ajuste ≈ {max(lo, min(hi, i_n * 1.05)):.2f} A |")
    out.append("")
    out.append("> Para añadir una máquina (fase 7): añade sus filas a `power_budget.csv` con su `machine` "
               "y vuelve a ejecutar el script.")
    return "\n".join(out) + "\n"


def main() -> None:
    report = build_report(load_rows())
    REPORT_PATH.write_text(report, encoding="utf-8")
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")  # consola de Windows (cp1252)
    print(report)
    print(f"Informe escrito en {REPORT_PATH}")


if __name__ == "__main__":
    main()
