# Misión 01-A — Desde cero

**Encargo.** Te entregan un PLC con las variables ya declaradas, pero **sin lógica**. Escribe tú el programa de marcha / paro de la cinta.

**Objetivo.** START arranca, la cinta se mantiene sola, cualquier STOP la para (y gana a START) y el piloto verde refleja el motor.

## Cómo se juega

1. En el juego (Godot, F5): elige **01-A** y pulsa **▶ Comenzar misión** → el juego carga en el PLC el programa de partida.
2. En el OpenPLC Editor: **Open** → tu copia de trabajo `workspace\missions\m01a_from_scratch\editor_project` (el botón 🛠️ del juego copia la ruta completa).
3. Lee el código (`pous/programs/main.st`), arréglalo / escríbelo y pulsa **Upload** (sobrescribe el programa del PLC).
4. Vuelve al juego y prueba con START / STOP: el checklist se valida solo observando el PLC. Al reconectar tras el Upload, las pruebas fallidas se repiten solas.

En el juego: **📋 Variables** (qué variables usar y por qué `PB_` y `CMD_` van separados), **💡 Pista** (3 niveles), **📖 Solución** (explicada línea a línea; también en [`solution.st`](solution.st)). Por ahora nada quita estrellas.

## Pistas

1. Empieza por el permiso: ¿cuándo puede funcionar la cinta? Cuando NO hay paro físico Y NO hay paro remoto.
2. El motor se enciende con cualquier marcha (física OR remota), se mantiene con OR Motor, y todo eso AND el permiso.
3. Son 3 líneas: `Run_Permit := NOT PB_Stop AND (CMD_Stop = 0);` · `Motor := (PB_Start OR (CMD_Start = 1) OR Motor) AND Run_Permit;` · `Run_Lamp := Motor;`
