"""Pasarela PLC (Modbus TCP) <-> Godot (WebSocket/JSON) — Industrial Factory Simulator.

- Lee el PLC cada ~100 ms y publica el estado a todos los clientes WebSocket.
- Traduce órdenes del HMI ("start", "stop") a pulsos en CMD_Start (%MW100) / CMD_Stop (%MW101).
- El PLC decide; esta pasarela solo traslada información.

Mapa (ver plc/variables/convenciones.md):
  %QX10.0 Motor      -> coil 80        %MW100 CMD_Start -> HR 1124
  %QX10.1 Run_Lamp   -> coil 81        %MW101 CMD_Stop  -> HR 1125
  %QX10.2 Run_Permit -> coil 82        %MW110 Warning_ET_ms -> HR 1134  (02_start_warning)
  %QX10.3 Warning_Horn -> coil 83 (02_start_warning)

Uso:  python\\.venv\\Scripts\\python.exe python\\gateway\\gateway.py
"""

from __future__ import annotations

import asyncio
import json
import logging
import os
import sys
import time
from pathlib import Path

import websockets
from pymodbus.client import AsyncModbusTcpClient

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "electrical"))
from model import ElectricalModel  # noqa: E402  (capa eléctrica didáctica)

ROOT = Path(__file__).resolve().parents[2]
MISSIONS_DIR = ROOT / "plc" / "missions"
CONFIG_BLOCK = """
CONFIGURATION Config0
  RESOURCE Res0 ON PLC
    TASK task0(INTERVAL := T#20ms, PRIORITY := 0);
    PROGRAM instance0 WITH task0 : main;
  END_RESOURCE
END_CONFIGURATION
"""
_program_busy = False

MODBUS_HOST = os.environ.get("OPENPLC_MODBUS_HOST", "127.0.0.1")
MODBUS_PORT = int(os.environ.get("OPENPLC_MODBUS_PORT", "502"))
WS_HOST = os.environ.get("GATEWAY_WS_HOST", "127.0.0.1")
WS_PORT = int(os.environ.get("GATEWAY_WS_PORT", "8765"))
POLL_S = 0.1
PULSE_S = 0.3

COIL_MOTOR = 10 * 8 + 0     # %QX10.0
HR_MW = 1024                # %MW0 en holding registers
HR_CMD_START = HR_MW + 100  # %MW100
HR_CMD_STOP = HR_MW + 101   # %MW101

logging.basicConfig(level=logging.INFO, format="%(asctime)s [gateway] %(message)s", datefmt="%H:%M:%S")
log = logging.getLogger("gateway")

clients: set = set()
state: dict = {"type": "state", "plc_connected": False, "motor": False, "run_lamp": False,
               "run_permit": False, "warning_horn": False, "warning_ms": 0,
               "cmd_start": 0, "cmd_stop": 0, "ts": 0.0}
electrical = ElectricalModel()
mb: AsyncModbusTcpClient  # se crea dentro del bucle asyncio (main)
mb_lock: asyncio.Lock


async def ensure_connected() -> bool:
    if mb.connected:
        return True
    try:
        await mb.connect()
    except Exception as e:  # noqa: BLE001
        log.warning("Modbus: no conecta (%s)", e)
    if mb.connected:
        log.info("Modbus conectado a %s:%s", MODBUS_HOST, MODBUS_PORT)
    return mb.connected


async def poll_plc() -> None:
    while True:
        try:
            async with mb_lock:
                if await ensure_connected():
                    # %QX10.0..10.3 y %MW100..%MW110 (en 01_start_stop los que no se usan valen 0)
                    coils = await mb.read_coils(COIL_MOTOR, count=4)
                    regs = await mb.read_holding_registers(HR_CMD_START, count=11)
                    if coils.isError() or regs.isError():
                        raise RuntimeError(f"respuesta Modbus con error: {coils} {regs}")
                    state.update(plc_connected=True, motor=bool(coils.bits[0]), run_lamp=bool(coils.bits[1]),
                                 run_permit=bool(coils.bits[2]), warning_horn=bool(coils.bits[3]),
                                 cmd_start=regs.registers[0], cmd_stop=regs.registers[1],
                                 warning_ms=regs.registers[10])
                else:
                    state["plc_connected"] = False
        except Exception as e:  # noqa: BLE001
            if state["plc_connected"]:
                log.warning("Modbus: conexión perdida (%s)", e)
            state["plc_connected"] = False
            mb.close()
        now = time.time()
        for reg, ts in list(HELD.items()):   # watchdog de pulsadores mantenidos
            if now - ts > HOLD_WATCHDOG_S:
                HELD.pop(reg, None)
                log.warning("Watchdog: sin keepalive del HMI, se suelta el registro %d", reg)
                asyncio.create_task(write_reg(reg, 0))
        dt = now - state["ts"] if state["ts"] else POLL_S
        state["ts"] = now
        # Bloque "electrical": magnitudes calculadas a partir del estado del PLC.
        state["electrical"] = electrical.update(state, min(dt, 1.0))
        if clients:
            websockets.broadcast(clients, json.dumps(state))
        await asyncio.sleep(POLL_S if state["plc_connected"] else 1.0)


async def pulse(register: int) -> None:
    async with mb_lock:
        if not await ensure_connected():
            return
        await mb.write_register(register, 1)
    await asyncio.sleep(PULSE_S)
    async with mb_lock:
        if await ensure_connected():
            await mb.write_register(register, 0)


def _check_login() -> dict:
    sys.path.insert(0, str(ROOT / "python" / "mcp" / "openplc_mcp"))
    import server as openplc
    try:
        openplc._login()
        st = openplc.get_plc_status()
        return {"ok": True, "user": openplc.USER, "url": openplc.URL, "plc": st.get("status", "")}
    except Exception as e:  # noqa: BLE001
        return {"ok": False, "detail": str(e)[:300]}


async def check_login(ws) -> None:
    res = await asyncio.to_thread(_check_login)
    await ws.send(json.dumps({"type": "login", **res}))


def _upload_mission_program(mission: str, which: str) -> dict:
    """Compila (STruC++) y sube al Runtime el programa de partida o la solución de una misión."""
    import re
    import tempfile
    if not re.fullmatch(r"[a-z0-9_]+", mission or ""):
        return {"ok": False, "detail": "id de misión no válido"}
    base = MISSIONS_DIR / mission
    src = base / "editor_project" / "pous" / "programs" / "main.st" if which == "starter" else base / "solution.st"
    if not src.exists():
        return {"ok": False, "detail": f"no existe {src.relative_to(ROOT)}"}
    sys.path.insert(0, str(ROOT / "python" / "mcp" / "openplc_mcp"))
    import server as openplc  # reutiliza el código del MCP (login, STruC++, upload, start)
    with tempfile.TemporaryDirectory() as tmp:
        st = Path(tmp) / f"{mission}.st"
        st.write_text(src.read_text(encoding="utf-8") + CONFIG_BLOCK, encoding="utf-8")
        r = openplc.upload_program(str(st), start=True)
    ok = r.get("compilation") == "SUCCESS"
    return {"ok": ok, "detail": "programa cargado y en RUN" if ok else str(r)[-600:]}


async def load_program(mission: str, which: str) -> None:
    global _program_busy
    if _program_busy:
        return
    _program_busy = True
    websockets.broadcast(clients, json.dumps({"type": "program", "state": "loading", "mission": mission, "which": which}))
    log.info("Cargando programa %s de %s…", which, mission)
    try:
        res = await asyncio.to_thread(_upload_mission_program, mission, which)
    except Exception as e:  # noqa: BLE001
        res = {"ok": False, "detail": str(e)}
    _program_busy = False
    log.info("Programa %s: %s", mission, "OK" if res["ok"] else res["detail"])
    websockets.broadcast(clients, json.dumps({"type": "program", "state": "ok" if res["ok"] else "error",
                                              "mission": mission, "which": which, "detail": res["detail"]}))


HELD: dict = {}            # registro -> último keepalive (pulsadores mantenidos)
HOLD_WATCHDOG_S = 1.5      # sin keepalive en este tiempo -> se suelta el botón (seguridad)

HOLD_ACTIONS = {
    "press_start": (HR_CMD_START, 1), "release_start": (HR_CMD_START, 0),
    "press_stop": (HR_CMD_STOP, 1), "release_stop": (HR_CMD_STOP, 0),
    "start_down": (HR_CMD_START, 1), "start_up": (HR_CMD_START, 0),
    "stop_down": (HR_CMD_STOP, 1), "stop_up": (HR_CMD_STOP, 0),
}


async def write_reg(register: int, value: int) -> None:
    async with mb_lock:
        if await ensure_connected():
            await mb.write_register(register, value)


async def handle(ws) -> None:
    held: set = set()
    clients.add(ws)
    log.info("Cliente conectado (%d)", len(clients))
    try:
        await ws.send(json.dumps(state))
        async for raw in ws:
            try:
                msg = json.loads(raw)
            except ValueError:
                continue
            if msg.get("type") != "command":
                continue
            action = msg.get("action")
            log.info("Orden del HMI: %s", action)
            if action in HOLD_ACTIONS:      # pulsador momentáneo: 1 mientras se mantiene pulsado
                reg, value = HOLD_ACTIONS[action]
                if value:
                    first = reg not in HELD
                    HELD[reg] = time.time()     # también sirve de keepalive (el HMI lo repite)
                    held.add(reg)
                    if first:
                        asyncio.create_task(write_reg(reg, 1))
                else:
                    HELD.pop(reg, None)
                    held.discard(reg)
                    asyncio.create_task(write_reg(reg, 0))
            elif action == "start":         # pulso corto (compatibilidad)
                asyncio.create_task(pulse(HR_CMD_START))
            elif action == "stop":
                asyncio.create_task(pulse(HR_CMD_STOP))
            elif action == "check_login":   # verifica OPENPLC_USER/PASSWORD del .env contra el Runtime
                asyncio.create_task(check_login(ws))
            elif action == "load_program":   # {"mission": "m01b_find_bug", "which": "starter"|"solution"}
                asyncio.create_task(load_program(str(msg.get("mission", "")), str(msg.get("which", "starter"))))
    except websockets.ConnectionClosed:
        pass
    finally:
        for reg in held:                    # seguridad: si el HMI se desconecta, se "suelta" el botón
            HELD.pop(reg, None)
            asyncio.create_task(write_reg(reg, 0))
        clients.discard(ws)
        log.info("Cliente desconectado (%d)", len(clients))


async def main() -> None:
    global mb, mb_lock
    mb = AsyncModbusTcpClient(MODBUS_HOST, port=MODBUS_PORT, timeout=2, retries=0)
    mb_lock = asyncio.Lock()
    log.info("WebSocket en ws://%s:%s  |  PLC Modbus %s:%s", WS_HOST, WS_PORT, MODBUS_HOST, MODBUS_PORT)
    async with websockets.serve(handle, WS_HOST, WS_PORT):
        await poll_plc()


if __name__ == "__main__":
    try:
        asyncio.run(main())
    except KeyboardInterrupt:
        pass
