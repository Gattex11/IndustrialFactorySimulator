"""Pasarela PLC (Modbus TCP) <-> Godot (WebSocket/JSON) — Industrial Factory Simulator.

- Lee el PLC cada ~100 ms y publica el estado a todos los clientes WebSocket.
- Traduce órdenes del HMI ("marcha", "paro") a pulsos en %MW100 / %MW101.
- El PLC decide; esta pasarela solo traslada información.

Mapa (ver plc/variables/convenciones.md):
  %QX10.0 M_Motor  -> coil 80          %MW100 CMD_Marcha      -> HR 1124
  %QX10.1 H_Marcha -> coil 81          %MW101 CMD_Paro        -> HR 1125
                                       %MW102 SW_Sin_Cableado -> HR 1126

Uso:  python\\.venv\\Scripts\\python.exe python\\gateway\\gateway.py
"""

from __future__ import annotations

import asyncio
import json
import logging
import os
import time

import websockets
from pymodbus.client import AsyncModbusTcpClient

MODBUS_HOST = os.environ.get("OPENPLC_MODBUS_HOST", "127.0.0.1")
MODBUS_PORT = int(os.environ.get("OPENPLC_MODBUS_PORT", "502"))
WS_HOST = os.environ.get("GATEWAY_WS_HOST", "127.0.0.1")
WS_PORT = int(os.environ.get("GATEWAY_WS_PORT", "8765"))
POLL_S = 0.1
PULSE_S = 0.3

COIL_MOTOR = 10 * 8 + 0     # %QX10.0
HR_MW = 1024                # %MW0 en holding registers
HR_CMD_MARCHA = HR_MW + 100
HR_CMD_PARO = HR_MW + 101
HR_SW_SIN_CABLEADO = HR_MW + 102

logging.basicConfig(level=logging.INFO, format="%(asctime)s [gateway] %(message)s", datefmt="%H:%M:%S")
log = logging.getLogger("gateway")

clients: set = set()
state: dict = {"type": "state", "plc_connected": False, "motor": False, "pilot": False,
               "cmd_marcha": 0, "cmd_paro": 0, "sw_sin_cableado": 0, "ts": 0.0}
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
        # Laboratorio sin cableado: el paro NC se simula "en reposo".
        await mb.write_register(HR_SW_SIN_CABLEADO, 1)
    return mb.connected


async def poll_plc() -> None:
    while True:
        try:
            async with mb_lock:
                if await ensure_connected():
                    coils = await mb.read_coils(COIL_MOTOR, count=2)
                    regs = await mb.read_holding_registers(HR_CMD_MARCHA, count=3)
                    if coils.isError() or regs.isError():
                        raise RuntimeError(f"respuesta Modbus con error: {coils} {regs}")
                    state.update(plc_connected=True, motor=bool(coils.bits[0]), pilot=bool(coils.bits[1]),
                                 cmd_marcha=regs.registers[0], cmd_paro=regs.registers[1],
                                 sw_sin_cableado=regs.registers[2])
                else:
                    state["plc_connected"] = False
        except Exception as e:  # noqa: BLE001
            if state["plc_connected"]:
                log.warning("Modbus: conexión perdida (%s)", e)
            state["plc_connected"] = False
            mb.close()
        state["ts"] = time.time()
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


async def handle(ws) -> None:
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
            if action == "marcha":
                asyncio.create_task(pulse(HR_CMD_MARCHA))
            elif action == "paro":
                asyncio.create_task(pulse(HR_CMD_PARO))
            elif action == "reset_sw":
                async with mb_lock:
                    if await ensure_connected():
                        await mb.write_register(HR_SW_SIN_CABLEADO, 1)
    except websockets.ConnectionClosed:
        pass
    finally:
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
