# Industrial Factory Simulator

> 🇬🇧 **English summary:** a virtual factory lab built with **Godot 4.7**, **OpenPLC** and **Python**. A 3D conveyor and electrical cabinet in Godot are driven by a real (software) PLC over Modbus TCP, through a Python WebSocket gateway. It includes a "technician mode" with PLC programming missions (Structured Text) that are checked automatically by watching the real PLC signals. Work in progress — forks and pull requests are welcome! Licensed under MIT.

![Selector de misiones](documentation/img_mission_selector.png)

| Cinta transportadora | Cuadro eléctrico |
|---|---|
| ![Cinta](electrical/img/godot_conveyor.png) | ![Cuadro](electrical/img/godot_cabinet.png) |


## Visión

**Industrial Factory Simulator** es un laboratorio personal de fábrica virtual. Su objetivo es aprender e integrar, de punta a punta, las tecnologías de la automatización industrial moderna:

- Lógica de control en **PLC / Ladder** con **OpenPLC**.
- Integración y comunicación con **Python** mediante **Modbus TCP**.
- Pasarela en tiempo real **Python ↔ Godot** mediante **WebSocket** con mensajes JSON.
- Representación 3D de la fábrica y HMI en **Godot 4**.
- Almacenamiento de datos e históricos en **Supabase / PostgreSQL**.
- Capas de negocio y ejecución: **ERP** y **MES**.
- Herramientas para IA mediante **MCP** (Model Context Protocol).
- Automatización de flujos con **n8n**.
- Más adelante, interoperabilidad industrial con **OPC UA**.

## Flujo principal

```
ERP  →  MES  →  PLC  →  Máquinas
(negocio)  (ejecución)  (control)  (proceso físico simulado)
```

- **ERP**: pedidos, clientes, inventario, planificación de negocio.
- **MES**: órdenes de fabricación, seguimiento de producción, trazabilidad.
- **PLC**: lógica determinista de control de las máquinas.
- **Máquinas**: cintas, sensores, actuadores… simulados y representados en Godot.

## Tecnologías

| Tecnología | Papel en el proyecto |
|---|---|
| OpenPLC (Editor + Runtime) | Programación Ladder y ejecución de la lógica de control |
| Python | Integración, pasarela y servicios |
| PyModbus / Modbus TCP | Comunicación PLC ↔ Python |
| WebSocket + JSON | Comunicación Python ↔ Godot |
| Godot 4 | Fábrica 3D, visualización y HMI |
| Supabase / PostgreSQL | Base de datos, históricos y datos de negocio |
| ERP | Gestión de negocio (pedidos, inventario) |
| MES | Gestión de la ejecución de la producción |
| MCP | Herramientas para que la IA consulte y opere el sistema |
| n8n | Automatización de flujos y notificaciones |
| OPC UA | Interoperabilidad industrial estándar (fase avanzada) |
| Git | Control de versiones |

## Fases del proyecto

| Fase | Nombre |
|---|---|
| 0 | Preparación del entorno |
| 1 | Fundamentos PLC y Ladder |
| 2 | Primera máquina: cinta transportadora |
| 3 | Comunicación PLC–Python (PyModbus) |
| 4 | Pasarela Python–Godot (WebSocket/JSON) |
| 5 | Fábrica 3D en Godot |
| 6 | HMI y supervisión |
| 7 | Ampliación a línea de producción |
| 8 | Base de datos en Supabase |
| 9 | ERP |
| 10 | MES |
| 11 | Almacén y materias primas |
| 12 | Datos e históricos |
| 13 | OPC UA |
| 14 | MCP e IA industrial |
| 15 | Automatización con n8n |
| 16 | Pruebas finales |

El detalle de cada fase, con sus checklists, está en el [Roadmap maestro](documentation/ROADMAP.md).

## Principios de arquitectura

1. **El PLC ejecuta la lógica determinista.** Toda la lógica de control vive en el PLC.
2. **Godot solo representa.** Visualiza el estado y envía órdenes de operador; no decide la lógica.
3. **Python integra.** Conecta PLC, Godot, base de datos y servicios.
4. **Supabase almacena.** Datos, históricos y configuración persisten en PostgreSQL.
5. **El ERP gestiona el negocio.** Pedidos, clientes, inventario y planificación.
6. **El MES gestiona la ejecución.** Órdenes de fabricación, seguimiento y trazabilidad.
7. **MCP ofrece herramientas para la IA.** La IA accede al sistema solo a través de herramientas definidas.
8. **n8n automatiza.** Flujos, integraciones y notificaciones.
9. **OPC UA aporta interoperabilidad.** Estándar industrial para exponer datos.
10. **La seguridad crítica no depende de la IA.** Paradas de emergencia y enclavamientos se resuelven en el PLC.

## Estructura de carpetas

```
IndustrialFactorySimulator/
├── plc/
│   ├── programs/          # Programas Ladder / OpenPLC
│   ├── variables/         # Mapa de variables y direcciones Modbus
│   └── documentation/     # Documentación del PLC
├── python/
│   ├── gateway/           # Pasarela PLC ↔ Godot
│   ├── api/               # API de servicios
│   ├── communication/     # Clientes Modbus, WebSocket, OPC UA
│   └── mcp/               # Servidor MCP para IA
├── godot/
│   ├── scenes/            # Escenas de la fábrica
│   ├── scripts/           # Scripts GDScript
│   ├── assets/            # Modelos, texturas, sonidos
│   └── ui/                # HMI e interfaz
├── database/
│   ├── migrations/        # Migraciones SQL
│   ├── schema/            # Esquema de la base de datos
│   └── documentation/     # Documentación de datos
├── erp/                   # Módulo ERP
├── mes/                   # Módulo MES
├── n8n/                   # Flujos de n8n
├── documentation/         # Documentación general y roadmap
├── .gitignore
└── README.md
```

## Documentación

- [Roadmap maestro de desarrollo](documentation/ROADMAP.md)
- [Juego (Godot): cómo se juega, misiones, rutas y portabilidad](godot/README.md)
- [Documento de jugabilidad](documentation/GAMEPLAY_ROADMAP.md) · [Progreso por hitos](documentation/PROGRESS.md)
- [Misiones del modo técnico](plc/missions/README.md)
- [Capa eléctrica](electrical/README.md)

## ▶ Cómo ejecutarlo

Probado en **Windows** (el juego usa rutas relativas, así que funciona en cualquier carpeta o disco).

**Requisitos**

- [Godot 4.7](https://godotengine.org/) (versión estándar, sin .NET).
- [Python 3.11](https://www.python.org/).
- [OpenPLC Runtime v4 y OpenPLC Editor](https://autonomylogic.com/) — instrucciones en [plc/documentation/INSTALACION_OPENPLC.md](plc/documentation/INSTALACION_OPENPLC.md).

**Pasos**

```powershell
git clone https://github.com/Gattex11/IndustrialFactorySimulator.git
cd IndustrialFactorySimulator
copy .env.example .env          # y rellena OPENPLC_URL / OPENPLC_USER / OPENPLC_PASSWORD
python -m venv python\.venv
python\.venv\Scripts\pip install -r python\gateway\requirements.txt
```

1. Arranca **un solo** OpenPLC Runtime (menú Inicio → *Start OpenPLC Runtime*).
2. Doble clic en `lanzar_demo.bat` → arranca la pasarela Python (debe decir `Modbus conectado`).
3. Abre Godot → **Importar** → `godot/project.godot` → **F5**.
4. Elige una misión en el selector y pulsa **▶ Comenzar misión**.

Si falta alguna pieza, el juego abre solo el panel **🔌 Estado del laboratorio** con botones para arrancarla. Más detalle en [godot/README.md](godot/README.md).

## 📍 Estado y próximos pasos

- ✅ **Hito A** — primera cinta transportadora con marcha/paro, piloto, checklist automático y checkpoints.
- ✅ **Modo técnico** — 5 misiones de programación PLC con pistas y soluciones ([plc/missions](plc/missions/README.md)).
- ✅ Cuadro eléctrico en 3D y balance de potencia ([electrical](electrical/README.md)).
- 🚧 **Siguiente:** temporizadores y diagnóstico (Hito B), paro de emergencia (Hito C), montaje eléctrico, más máquinas, y después Supabase, ERP/MES, n8n y OPC UA.

Seguimiento completo en [documentation/PROGRESS.md](documentation/PROGRESS.md) y [documentation/ROADMAP.md](documentation/ROADMAP.md).

## 🤝 Contribuir

¡Forks y pull requests bienvenidos! Lee la [guía de contribución](CONTRIBUTING.md). Para ideas o bugs, abre un issue.

## 📄 Licencia

[MIT](LICENSE) © Gattex11. OpenPLC, Godot y el resto de herramientas tienen sus propias licencias y no se incluyen en este repositorio.
