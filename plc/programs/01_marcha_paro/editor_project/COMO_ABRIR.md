# Abrir y depurar 01_marcha_paro en el OpenPLC Editor 4.3.5

Proyecto del Editor v4 con el POU `main` en **Structured Text**. Es la misma lógica que `../marcha_paro_sim.st` (la que se cargó y probó con el MCP).
Formato tomado de los fixtures oficiales del Editor 4.3.5 (`e2e/helpers/st-program-project.ts`): `project.json` + `pous/programs/main.st` + `devices/`.

> No hace falta iniciar sesión con "Autonomy Edge": esa cuenta es para la nube y es opcional.

## 1. Abrir

1. Asegúrate de que el Runtime está arrancado (menú Inicio → *Start OpenPLC Runtime*).
2. Editor → **Open** → selecciona la carpeta `D:\IndustrialFactorySimulator\plc\programs\01_marcha_paro\editor_project`.
3. Deberías ver el programa `main` en ST con sus 8 variables.

## 2. Conectar con el Runtime

1. El dispositivo ya está configurado como **OpenPLC Runtime v4** en `localhost`.
2. Al conectar, usuario **`claude_mcp`**. Contraseña: valor de `OPENPLC_PASSWORD` en `D:\IndustrialFactorySimulator\.env` (ábrelo con el Bloc de notas).
3. Si el Editor avisa de certificado autofirmado, acéptalo (es tu propio PC).

## 3. Subir y depurar

1. **Upload** (subir al dispositivo): el Editor compila y sustituye el programa del Runtime por este (misma lógica). Esto hace que el debugger reconozca el programa.
2. **Start PLC** si no arranca solo.
3. **Debug**: verás los valores en vivo.

## 4. Pulsar marcha / paro

Desde el debugger del Editor (forzar valores) o pidiéndoselo a Claude (MCP `openplc`, herramienta `set_input`):

| Acción | Variable | Valor |
|---|---|---|
| Simular paro NC en reposo (hacer primero) | `SW_Sin_Cableado` (`%MW102`) | 1 |
| Pulsar marcha | `CMD_Marcha` (`%MW100`) | 1 y luego 0 |
| Pulsar paro | `CMD_Paro` (`%MW101`) | 1 y luego 0 |

Resultado esperado: `M_Motor` y `H_Marcha` se encienden con marcha, se quedan encendidos al soltar (enclavamiento) y se apagan con paro.
