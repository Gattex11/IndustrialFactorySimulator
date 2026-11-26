# Misión 01-D — STOP no para

**Encargo.** Informe de seguridad: "¡pulsamos STOP y la cinta sigue!". Esto es grave. Encuentra por qué el paro no actúa.

**Objetivo.** Cualquier STOP debe parar la cinta en menos de 1 s, y el paro debe ganar a la marcha.

## Cómo se juega

1. En el juego (Godot, F5): elige **01-D** y pulsa **▶ Comenzar misión** → el juego carga en el PLC el programa de partida.
2. En el OpenPLC Editor: **Open** → tu copia de trabajo `workspace\missions\m01d_stop_ignored\editor_project` (el botón 🛠️ del juego copia la ruta completa).
3. Lee el código (`pous/programs/main.st`), arréglalo / escríbelo y pulsa **Upload** (sobrescribe el programa del PLC).
4. Vuelve al juego y prueba con START / STOP: el checklist se valida solo observando el PLC. Al reconectar tras el Upload, las pruebas fallidas se repiten solas.

En el juego: **📋 Variables** (qué variables usar y por qué `PB_` y `CMD_` van separados), **💡 Pista** (3 niveles), **📖 Solución** (explicada línea a línea; también en [`solution.st`](solution.st)). Por ahora nada quita estrellas.

## Pistas

1. Run_Permit se calcula bien… pero ¿se usa en algún sitio?
2. El motor tiene autorretención (OR Motor), así que una vez en marcha nada lo apaga si no hay una condición AND.
3. Añade `AND Run_Permit`: `Motor := (PB_Start OR (CMD_Start = 1) OR Motor) AND Run_Permit;`
