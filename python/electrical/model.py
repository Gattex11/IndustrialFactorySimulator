"""Modelo eléctrico en vivo de la fábrica (didáctico, valores orientativos).

Lee electrical/power_budget.csv y, a partir del estado del PLC (Motor,
Run_Lamp, Warning_Horn…), calcula en cada ciclo:
  - carga del circuito de mando 24 V DC (W, A) frente a la capacidad de T1
  - corriente del motor por fase, con pico de arranque (~6,5 × In) que decae en ~0,5 s
  - potencia activa total tomada de la red
  - estado de cada aparato (Q0, F0, F1, KM1, T1, K0, H1, H2)

Preparado para averías (opción B): `faults` = {"f1_tripped", "estop_pressed",
"km1_stuck_open"}. De momento siempre False.

El modelo NO decide nada de la máquina: solo traduce el estado del PLC a
magnitudes eléctricas. El PLC sigue mandando.
"""

from __future__ import annotations

import csv
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CSV_PATH = ROOT / "electrical" / "power_budget.csv"

PSU_CAPACITY_A = 2.5          # T1 elegida: 24 V DC / 2,5 A (ver conveyor_01/schematics.md)
PSU_EFFICIENCY = 0.85
DC_VOLTAGE = 24.0
INRUSH_FACTOR = 6.5           # arranque directo: 6–8 × In
INRUSH_TAU_S = 0.12           # constante de tiempo del pico (≈ 0,5 s hasta régimen)

# Qué salida del PLC alimenta cada carga de 24 V (el resto está siempre alimentado)
SWITCHED_BY = {"KM1": "motor", "H1": "run_lamp", "H2": "warning_horn"}


class ElectricalModel:
    def __init__(self, csv_path: Path = CSV_PATH) -> None:
        with csv_path.open(encoding="utf-8", newline="") as f:
            rows = [r for r in csv.DictReader(f) if r.get("tag")]
        self.dc_loads = []
        self.motor = None
        for r in rows:
            p = float(r["power_w"]) * int(r["qty"]) * float(r["simultaneity"] or 1)
            if r["circuit"] == "24VDC":
                self.dc_loads.append({"tag": r["tag"], "device": r["device"], "power_w": p})
            elif r["circuit"] == "400VAC3" and r["machine"] == "conveyor_01":
                self.motor = {
                    "tag": r["tag"], "p_w": float(r["power_w"]), "u_v": float(r["voltage_v"]),
                    "cos_phi": float(r["cos_phi"]), "eff": float(r["efficiency"]),
                }
        m = self.motor
        self.motor_in_a = m["p_w"] / (math.sqrt(3) * m["u_v"] * m["cos_phi"] * m["eff"])
        self.faults = {"f1_tripped": False, "estop_pressed": False, "km1_stuck_open": False}
        self._km1_closed_prev = False
        self._t_since_start = 99.0

    def update(self, plc: dict, dt: float) -> dict:
        connected = bool(plc.get("plc_connected"))
        outputs = {k: connected and bool(plc.get(k)) for k in ("motor", "run_lamp", "warning_horn")}

        # --- Aparatos de protección (todo cerrado salvo avería) -------------
        q0 = True
        f0 = True
        f1 = not self.faults["f1_tripped"]
        k0 = not self.faults["estop_pressed"]          # relé de seguridad: permite la bobina
        km1_coil = outputs["motor"] and k0              # 24 V llega a A1-A2
        km1_closed = km1_coil and not self.faults["km1_stuck_open"]
        motor_supplied = q0 and f0 and f1 and km1_closed

        # --- Circuito de mando 24 V DC ---------------------------------------
        dc_w = 0.0
        loads = []
        for ld in self.dc_loads:
            src = SWITCHED_BY.get(ld["tag"])
            on = (km1_coil if ld["tag"] == "KM1" else outputs[src]) if src else True
            if on:
                dc_w += ld["power_w"]
            loads.append({"tag": ld["tag"], "on": on, "w": round(ld["power_w"] if on else 0.0, 2)})
        dc_a = dc_w / DC_VOLTAGE

        # --- Motor: corriente por fase con pico de arranque -----------------
        if motor_supplied and not self._km1_closed_prev:
            self._t_since_start = 0.0                    # flanco: KM1 acaba de cerrar
        self._km1_closed_prev = motor_supplied
        if motor_supplied:
            boost = (INRUSH_FACTOR - 1.0) * math.exp(-self._t_since_start / INRUSH_TAU_S)
            motor_a = self.motor_in_a * (1.0 + boost)
        else:
            motor_a = 0.0
        self._t_since_start += dt
        m = self.motor
        motor_kw = math.sqrt(3) * m["u_v"] * motor_a * m["cos_phi"] / 1000.0
        total_kw = motor_kw + (dc_w / PSU_EFFICIENCY) / 1000.0

        return {
            "dc_w": round(dc_w, 2),
            "dc_a": round(dc_a, 3),
            "psu_capacity_a": PSU_CAPACITY_A,
            "psu_load_pct": round(dc_a / PSU_CAPACITY_A * 100.0, 1),
            "motor_a": round(motor_a, 2),
            "motor_in_a": round(self.motor_in_a, 2),
            "motor_kw": round(motor_kw, 3),
            "total_kw": round(total_kw, 3),
            "devices": {
                "Q0": q0, "F0": f0, "F1": f1, "K0": k0, "T1": True,
                "KM1_coil": km1_coil, "KM1_closed": km1_closed,
                "H1": outputs["run_lamp"], "H2": outputs["warning_horn"],
            },
            "loads_24v": loads,
            "faults": dict(self.faults),
        }


if __name__ == "__main__":
    import json
    model = ElectricalModel()
    print("In motor:", round(model.motor_in_a, 3), "A")
    off = model.update({"plc_connected": True}, 0.1)
    print("parado :", json.dumps({k: off[k] for k in ("dc_w", "dc_a", "motor_a", "total_kw")}))
    for t in range(6):
        s = model.update({"plc_connected": True, "motor": True, "run_lamp": True}, 0.1)
        print(f"t={0.1 * (t + 1):.1f}s:", json.dumps({k: s[k] for k in ("dc_w", "psu_load_pct", "motor_a", "total_kw")}))
