# Misión 02 — Añade el aviso de arranque (TON)

**Encargo.** Nueva norma de seguridad: antes de que la cinta se mueva, la baliza ámbar debe avisar **3 segundos**. Si alguien pulsa STOP durante el aviso, se cancela el arranque.

**Objetivo.** START → baliza 3 s → la cinta arranca. STOP durante el aviso cancela. STOP en marcha para.

## Cómo se juega

1. En el juego (Godot, F5): elige **02** y pulsa **▶ Comenzar misión** → el juego carga en el PLC el programa de partida.
2. En el OpenPLC Editor: **Open** → tu copia de trabajo `workspace\missions\m02_add_ton\editor_project` (el botón 🛠️ del juego copia la ruta completa).
3. Lee el código (`pous/programs/main.st`), arréglalo / escríbelo y pulsa **Upload** (sobrescribe el programa del PLC).
4. Vuelve al juego y prueba con START / STOP: el checklist se valida solo observando el PLC. Al reconectar tras el Upload, las pruebas fallidas se repiten solas.

En el juego: **📋 Variables** (qué variables usar y por qué `PB_` y `CMD_` van separados), **💡 Pista** (3 niveles), **📖 Solución** (explicada línea a línea; también en [`solution.st`](solution.st)). Por ahora nada quita estrellas.

## Pistas

1. No arranques el motor directamente con START: guarda la petición en Start_Request (otro enclavamiento) mientras el motor esté parado.
2. El temporizador cuenta mientras haya petición: `T_Warning(IN := Start_Request, PT := T#3s);` y el motor arranca con `T_Warning.Q`.
3. `Start_Request := (PB_Start OR (CMD_Start = 1) OR Start_Request) AND Run_Permit AND NOT Motor;` · `T_Warning(IN := Start_Request, PT := T#3s);` · `Motor := (T_Warning.Q OR Motor) AND Run_Permit;` · `Warning_Horn := Start_Request AND NOT Motor;`
