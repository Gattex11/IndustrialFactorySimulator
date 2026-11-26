# Misión 01-B — Encuentra el bug

**Encargo.** Los operarios se quejan: "la cinta solo funciona mientras mantengo pulsado START". El programa del PLC tiene un fallo. Encuéntralo y arréglalo.

**Objetivo.** La cinta arranca con START, **sigue en marcha al soltarlo**, para con STOP y el piloto verde dice la verdad.

## Cómo se juega

1. En el juego (Godot, F5): elige **01-B** y pulsa **▶ Comenzar misión** → el juego carga en el PLC el programa de partida.
2. En el OpenPLC Editor: **Open** → tu copia de trabajo `workspace\missions\m01b_find_bug\editor_project` (el botón 🛠️ del juego copia la ruta completa).
3. Lee el código (`pous/programs/main.st`), arréglalo / escríbelo y pulsa **Upload** (sobrescribe el programa del PLC).
4. Vuelve al juego y prueba con START / STOP: el checklist se valida solo observando el PLC. Al reconectar tras el Upload, las pruebas fallidas se repiten solas.

En el juego: **📋 Variables** (qué variables usar y por qué `PB_` y `CMD_` van separados), **💡 Pista** (3 niveles), **📖 Solución** (explicada línea a línea; también en [`solution.st`](solution.st)). Por ahora nada quita estrellas.

## Pistas

1. Fíjate en la línea del Motor. ¿Qué pasa con el motor en el ciclo siguiente a soltar START (CMD_Start vuelve a 0)?
2. Falta que el motor 'se acuerde' de que estaba en marcha: se llama autorretención o seal-in.
3. Añade `OR Motor` dentro del paréntesis: `Motor := (PB_Start OR (CMD_Start = 1) OR Motor) AND Run_Permit;`
