# Misiones del "modo técnico"

El jugador programa o arregla el PLC en el OpenPLC Editor; el juego (Godot) valida con un checklist que observa el PLC real.

| Orden | Misión | Qué hay que hacer |
|---|---|---|
| 1 | [01-B Encuentra el bug](m01b_find_bug/README.md) | Falta la autorretención: la cinta solo va mientras mantienes START |
| 2 | [01-A Desde cero](m01a_from_scratch/README.md) | Variables declaradas, sin lógica: escribe la marcha/paro |
| 3 | [01-C El piloto mentiroso](m01c_lying_lamp/README.md) | El piloto verde dice lo contrario que el motor |
| 4 | [01-D STOP no para](m01d_stop_ignored/README.md) | El paro no actúa (falta `AND Run_Permit`) |
| 5 | [02 Añade el aviso (TON)](m02_add_ton/README.md) | Baliza 3 s antes de arrancar; STOP la cancela |

Cada carpeta es la **plantilla** (no se edita): el juego la copia a `workspace/missions/<id>/editor_project` (ignorado por Git) y es esa copia la que abres en el Editor. Cada carpeta: `editor_project/` (programa de partida, con el servidor `modbus_lab` ya configurado para que el Upload funcione), `solution.st`, `README.md`.

La pasarela (`python/gateway/gateway.py`) carga el programa de partida (o la solución) cuando el juego lo pide: `{"type":"command","action":"load_program","mission":"<id>","which":"starter"|"solution"}`. Compila con STruC++ y lo sube con el código del MCP.

Probado el 26/11/2026 contra el PLC real: en todas, el programa de partida hace fallar la prueba esperada (con su explicación) y la solución supera todo el checklist.
