"""Servidor MCP para OpenPLC Runtime v4 — Industrial Factory Simulator.

Herramientas:
  get_plc_status, start_plc, stop_plc, get_runtime_logs   (API REST, puerto 8443)
  upload_program                                          (ST -> STruC++ -> ZIP -> Runtime)
  read_variables, set_input                               (Modbus TCP, puerto 502)

Configuración: variables OPENPLC_* del archivo .env de la raíz del proyecto.
Seguridad: pensado SOLO para el laboratorio local. No sustituye a la lógica
de seguridad del PLC ni a una parada de emergencia física.
"""

from __future__ import annotations

import io
import json
import os
import subprocess
import tempfile
import time
import zipfile
from pathlib import Path

import httpx
from mcp.server.mcpserver import MCPServer  # SDK de MCP 2.x (antes FastMCP)
from pymodbus.client import ModbusTcpClient

ROOT = Path(__file__).resolve().parents[3]  # D:\IndustrialFactorySimulator
HERE = Path(__file__).resolve().parent


def _load_env() -> None:
    env = ROOT / ".env"
    if not env.exists():
        return
    for line in env.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if line and not line.startswith("#") and "=" in line:
            k, v = line.split("=", 1)
            os.environ.setdefault(k.strip(), v.strip())


_load_env()
URL = os.environ.get("OPENPLC_URL", "https://localhost:8443").rstrip("/")
USER = os.environ.get("OPENPLC_USER", "")
PASSWORD = os.environ.get("OPENPLC_PASSWORD", "")
MODBUS_HOST = os.environ.get("OPENPLC_MODBUS_HOST", "127.0.0.1")
MODBUS_PORT = int(os.environ.get("OPENPLC_MODBUS_PORT", "502"))

mcp = MCPServer("openplc")
_token: str | None = None


# ---------------------------------------------------------------- API REST
def _client() -> httpx.Client:
    # El Runtime usa un certificado autofirmado en localhost.
    return httpx.Client(base_url=URL, verify=False, timeout=30)


def _login() -> str:
    global _token
    with _client() as c:
        r = c.post("/api/login", json={"username": USER, "password": PASSWORD})
        r.raise_for_status()
        _token = r.json()["access_token"]
    return _token


def _api(method: str, path: str, **kw) -> dict:
    for attempt in range(2):
        token = _token or _login()
        with _client() as c:
            r = c.request(method, path, headers={"Authorization": f"Bearer {token}"}, **kw)
        if r.status_code == 401 and attempt == 0:
            _login()
            continue
        try:
            data = r.json()
        except ValueError:
            data = {"raw": r.text}
        if r.status_code >= 400:
            return {"error": r.status_code, **(data if isinstance(data, dict) else {"data": data})}
        return data if isinstance(data, dict) else {"data": data}
    return {"error": "auth"}


@mcp.tool()
def get_plc_status() -> dict:
    """Estado del Runtime OpenPLC (EMPTY, STOPPED, RUNNING...)."""
    return _api("GET", "/api/status")


@mcp.tool()
def start_plc() -> dict:
    """Arranca la ejecución del programa cargado en el PLC."""
    return _api("GET", "/api/start-plc")


@mcp.tool()
def stop_plc() -> dict:
    """Detiene la ejecución del PLC."""
    return _api("GET", "/api/stop-plc")


@mcp.tool()
def get_runtime_logs(lines: int = 60) -> dict:
    """Últimas líneas del log del Runtime."""
    data = _api("GET", "/api/runtime-logs")
    logs = data.get("runtime-logs") or data.get("logs") or data
    if isinstance(logs, str):
        return {"logs": "\n".join(logs.splitlines()[-lines:])}
    if isinstance(logs, list):
        return {"logs": logs[-lines:]}
    return data


@mcp.tool()
def upload_program(st_file: str, start: bool = True, timeout_s: int = 300) -> dict:
    """Compila un programa Structured Text (.st) con STruC++, lo sube al Runtime,
    espera a que compile y, si start=True, arranca el PLC. Activa Modbus TCP (502).

    st_file: ruta al .st (absoluta o relativa a la raíz del proyecto).
    """
    st = Path(st_file)
    if not st.is_absolute():
        st = ROOT / st
    if not st.exists():
        return {"error": f"No existe {st}"}

    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp) / "generated"
        proc = subprocess.run(
            ["node", str(HERE / "build_program.mjs"), str(st), str(out), "--modbus-port", str(MODBUS_PORT)],
            capture_output=True, text=True, encoding="utf-8",
        )
        if proc.returncode != 0:
            return {"stage": "strucpp", "error": proc.stderr.strip() or proc.stdout.strip()}

        buf = io.BytesIO()
        with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as z:
            for f in out.rglob("*"):
                if f.is_file():
                    z.write(f, f.relative_to(out).as_posix())
        buf.seek(0)

        up = _api("POST", "/api/upload-file", files={"file": ("program.zip", buf, "application/zip")})
        if up.get("UploadFileFail") or "error" in up:
            return {"stage": "upload", "result": up}

    deadline = time.time() + timeout_s
    status: dict = {}
    while time.time() < deadline:
        status = _api("GET", "/api/compilation-status")
        if status.get("status") in ("SUCCESS", "FAILED"):
            break
        time.sleep(2)

    result = {"stage": "compile", "compilation": status.get("status"),
              "logs": (status.get("logs") or [])[-30:] if isinstance(status.get("logs"), list)
              else str(status.get("logs", ""))[-3000:]}
    if status.get("status") == "SUCCESS" and start:
        result["start"] = start_plc()
        time.sleep(2)
        result["status"] = get_plc_status()
    return result


# ---------------------------------------------------------------- Modbus
def _parse(addr: str) -> tuple[str, int]:
    """'%IX10.1' -> ('IX', 81) · '%MW5' -> ('MW', 5) · '%QW0' -> ('QW', 0)."""
    a = addr.strip().upper().lstrip("%")
    kind, rest = a[:2], a[2:]
    if kind in ("IX", "QX", "MX"):
        byte, bit = rest.split(".")
        return kind, int(byte) * 8 + int(bit)
    if kind in ("IW", "QW", "MW"):
        return kind, int(rest)
    raise ValueError(f"Dirección no soportada: {addr}")


def _read_one(c: ModbusTcpClient, addr: str):
    kind, n = _parse(addr)
    if kind == "IX":
        r = c.read_discrete_inputs(n, count=1)
        return None if r.isError() else bool(r.bits[0])
    if kind == "QX":
        r = c.read_coils(n, count=1)
        return None if r.isError() else bool(r.bits[0])
    if kind == "IW":
        r = c.read_input_registers(n, count=1)
        return None if r.isError() else r.registers[0]
    if kind == "QW":
        r = c.read_holding_registers(n, count=1)
        return None if r.isError() else r.registers[0]
    if kind == "MW":
        r = c.read_holding_registers(1024 + n, count=1)
        return None if r.isError() else r.registers[0]
    return None  # %MX no está expuesto por defecto


@mcp.tool()
def read_variables(addresses: list[str]) -> dict:
    """Lee variables del PLC por Modbus TCP. Ej.: ["%IX10.0", "%QX10.0", "%MW0"].
    %IX y %IW son de solo lectura en Modbus."""
    c = ModbusTcpClient(MODBUS_HOST, port=MODBUS_PORT, timeout=3)
    if not c.connect():
        return {"error": f"No conecta con Modbus {MODBUS_HOST}:{MODBUS_PORT}. ¿PLC en RUN con Modbus activo?"}
    try:
        return {a: _read_one(c, a) for a in addresses}
    finally:
        c.close()


@mcp.tool()
def set_input(address: str, value: int | bool) -> dict:
    """Escribe una variable escribible por Modbus (laboratorio): %QX (coil),
    %QW o %MW (holding register). Las entradas %IX no se pueden escribir por
    Modbus: para simular pulsadores usa órdenes en %MW100… (ver convenciones.md)."""
    kind, n = _parse(address)
    c = ModbusTcpClient(MODBUS_HOST, port=MODBUS_PORT, timeout=3)
    if not c.connect():
        return {"error": f"No conecta con Modbus {MODBUS_HOST}:{MODBUS_PORT}"}
    try:
        if kind == "QX":
            r = c.write_coil(n, bool(value))
        elif kind == "QW":
            r = c.write_register(n, int(value))
        elif kind == "MW":
            r = c.write_register(1024 + n, int(value))
        else:
            return {"error": f"{address} no es escribible por Modbus (solo %QX, %QW, %MW)"}
        return {"ok": not r.isError(), "address": address, "value": value,
                "readback": _read_one(c, address)}
    finally:
        c.close()


if __name__ == "__main__":
    import warnings

    warnings.filterwarnings("ignore", message="Unverified HTTPS request")
    mcp.run()
