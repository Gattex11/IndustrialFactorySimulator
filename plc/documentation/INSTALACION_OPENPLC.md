# Instalación de OpenPLC (Editor v4 + Runtime v4)

**Fecha:** 25/11/2026
**Estado:** ✅ Editor y Runtime instalados. Runtime arrancado y respondiendo en el puerto 8443 (sin programa cargado todavía).

## Versiones elegidas

| Componente | Versión | Archivo | Tamaño | Origen |
|---|---|---|---|---|
| OpenPLC Editor | 4.3.5 (14/11/2026) | `OpenPLC.Editor_4.3.5.exe` | 144 MB | https://github.com/Autonomy-Logic/openplc-editor/releases/tag/v4.3.5 |
| OpenPLC Runtime v4 | 4.3.2 (02/11/2026) | `OpenPLC_Runtime_4.3.2_Setup.exe` | 228 MB | https://github.com/Autonomy-Logic/openplc-runtime/releases/tag/v4.3.2 |

Instaladores guardados en: `C:\Users\PC\Downloads\OpenPLC_v4_instaladores\`

## Verificación de integridad (SHA-256)

Ambos coinciden con el `digest` publicado en GitHub Releases:

| Archivo | SHA-256 |
|---|---|
| OpenPLC.Editor_4.3.5.exe | `fa6c68bcdc3653b0d0b6c1a11959e01a0942827ba23d63ae4beadbb09cfcf70b` |
| OpenPLC_Runtime_4.3.2_Setup.exe | `11e4e269b7d662c400925e125108aa6acf51bfcea29d0dd9c095db502ccba3d9` |

> Los instaladores **no tienen firma Authenticode**. Windows SmartScreen puede avisar: "Más información" → "Ejecutar de todas formas".

## ¿Por qué Runtime v4 y no OpenPLC_v3?

- El Editor v4 está pensado para el **Runtime v4** (`Autonomy-Logic/openplc-runtime`).
- El Runtime v4 **no tiene interfaz web en 8080** ni usuario por defecto `openplc/openplc` (eso era el v3).
- Expone una API REST/HTTPS en el puerto **8443**, a la que se conecta el Editor. **No abrir https://localhost:8443 en el navegador**: no hay web.
- El primer usuario se crea desde el Editor al conectar con el Runtime.

## Opción elegida: instalador nativo de Windows (opción A)

El instalador del Runtime incluye un entorno MSYS2 con todo lo necesario (GCC, Python…). No requiere Docker ni WSL.

Alternativa (opción B, no usada): Docker Desktop con la imagen oficial:

```bash
docker run -d --name openplc-runtime \
  -p 8443:8443 -p 502:502 \
  --cap-add=SYS_NICE --cap-add=SYS_RESOURCE \
  -v openplc-runtime-data:/var/run/runtime \
  ghcr.io/autonomy-logic/openplc-runtime:latest
```

## Pasos de instalación (manuales)

1. Ejecutar `OpenPLC.Editor_4.3.5.exe` → aceptar SmartScreen/UAC → opciones por defecto.
2. Ejecutar `OpenPLC_Runtime_4.3.2_Setup.exe` → aceptar SmartScreen/UAC → opciones por defecto.
3. Arrancar el Runtime (acceso directo "OpenPLC Runtime" / `StartOpenPLC.bat`).
4. Abrir el Editor → conectar al Runtime en `localhost` (puerto 8443) → crear el usuario administrador con contraseña segura.

## Puertos

| Puerto | Uso |
|---|---|
| 8443 (HTTPS) | API del Runtime v4 para el Editor |
| 502 (TCP) | Modbus TCP (plugin `modbus_slave`, se activa/configura desde el proyecto del Editor) |

## Rutas de instalación

| Componente | Ruta |
|---|---|
| Editor (ejecutable) | `C:\Users\PC\AppData\Local\Programs\OpenPLC Editor\OpenPLC Editor.exe` |
| Editor (accesos directos) | Escritorio y menú Inicio → "OpenPLC Editor" |
| Runtime (instalación) | `D:\VIDEOJOC PLC\OpenPLC Runtime\` |
| Runtime (código, `VERSION` = v4.3.2) | `D:\VIDEOJOC PLC\OpenPLC Runtime\openplc-runtime\` |
| Runtime (entorno MSYS2) | `D:\VIDEOJOC PLC\OpenPLC Runtime\msys64\` |
| Runtime (lanzador) | `D:\VIDEOJOC PLC\OpenPLC Runtime\StartOpenPLC.bat` |
| Runtime (desinstalador) | `D:\VIDEOJOC PLC\OpenPLC Runtime\unins000.exe` |

> En "Agregar o quitar programas" el Runtime aparece como "OpenPLC Runtime 4.0", pero el código instalado es la **v4.3.2** (archivo `VERSION`).

## Arrancar / parar el Runtime

El Runtime **no se instala como servicio de Windows**: hay que arrancarlo a mano.

- **Arrancar:** menú Inicio → "OpenPLC Runtime" → **"Start OpenPLC Runtime"** (o doble clic en `StartOpenPLC.bat`). Se abre una consola: no la cierres mientras uses el PLC.
- **Parar:** en esa consola pulsa `Ctrl+C` (o ciérrala).
- **Comprobar que está vivo:**

  ```powershell
  curl.exe -sk https://localhost:8443/api/get-users-info
  ```

  Respuesta antes de crear usuarios: `{"msg":"No users found"}`.

## Verificación realizada (25/11/2026)

- El Runtime arranca y Flask escucha en `https://0.0.0.0:8443` (también accesible desde la red local).
- `GET /api/get-users-info` → `{"msg":"No users found"}`: la API responde y aún no hay usuarios.
- Estado del PLC: `EMPTY` ("No libplc_*.so file found"). Es normal: todavía no se ha cargado ningún programa desde el Editor.
- También abre un servicio de descubrimiento en UDP 33333.
- Puerto 502 (Modbus): todavía no escucha. Se activa al configurar el plugin `modbus_slave` en un proyecto del Editor.

## ⚠️ Un solo Runtime a la vez

Si se arranca "Start OpenPLC Runtime" dos veces, el segundo no puede abrir el 8443 pero **sí se queda el 502 (Modbus)** con otro programa. Resultado (visto el 25/11/2026): el Editor y el Debug hablan con un Runtime y Modbus con otro, y los valores no coinciden.

Comprobar que ambos puertos son del mismo `plc_main`:

```powershell
netstat -ano | Select-String ':502 .*LISTEN|:8443 .*LISTEN'
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'plc_main|python3' } | Select ProcessId,ParentProcessId,Name,CreationDate
```

Si hay dos `plc_main.exe`, cerrar la consola sobrante. El Modbus del Runtime que queda reintenta y abre el 502 solo ("Server listening on 0.0.0.0:502").

## Seguridad

- Crear cuanto antes el primer usuario desde el Editor, con contraseña segura (mientras no exista, cualquiera de la red local podría crearlo).
- Si Windows Firewall pregunta por el acceso de red de Python/MSYS2, permitir **solo redes privadas**.
- No exponer los puertos 8443 ni 502 a Internet.
