# Misión 01-C — El piloto mentiroso

**Encargo.** Parte de mantenimiento: "el piloto verde está encendido cuando la cinta está parada". Un operario se ha confiado y ha metido la mano. Arregla la señalización.

**Objetivo.** El piloto verde H1 debe estar encendido **solo** cuando el motor está en marcha.

## Cómo se juega

1. En el juego (Godot, F5): elige **01-C** y pulsa **▶ Comenzar misión** → el juego carga en el PLC el programa de partida.
2. En el OpenPLC Editor: **Open** → tu copia de trabajo `workspace\missions\m01c_lying_lamp\editor_project` (el botón 🛠️ del juego copia la ruta completa).
3. Lee el código (`pous/programs/main.st`), arréglalo / escríbelo y pulsa **Upload** (sobrescribe el programa del PLC).
4. Vuelve al juego y prueba con START / STOP: el checklist se valida solo observando el PLC. Al reconectar tras el Upload, las pruebas fallidas se repiten solas.

En el juego: **📋 Variables** (qué variables usar y por qué `PB_` y `CMD_` van separados), **💡 Pista** (3 niveles), **📖 Solución** (explicada línea a línea; también en [`solution.st`](solution.st)). Por ahora nada quita estrellas.

## Pistas

1. Mira la última línea: ¿qué valor toma Run_Lamp cuando Motor = FALSE?
2. El NOT invierte la señal: el piloto hace justo lo contrario del motor.
3. Debe ser `Run_Lamp := Motor;`
