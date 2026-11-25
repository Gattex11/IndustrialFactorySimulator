# Industrial Factory Simulator — Roadmap maestro de desarrollo

**Versión:** 1.1
**Fecha:** 25/11/2026

> Versión provisional elaborada a partir de la lista de fases. Se sustituirá por el texto original del roadmap.

---

## Fase 0 — Preparación del entorno

- [ ] Crear la estructura de carpetas del proyecto
- [ ] Crear README.md y ROADMAP.md
- [ ] Crear .gitignore
- [ ] Inicializar el repositorio Git y hacer el primer commit
- [ ] Verificar Python y pip
- [ ] Verificar Git y su configuración (user.name / user.email)
- [ ] Verificar VS Code / Antigravity
- [ ] Verificar Godot 4
- [ ] Verificar OpenPLC Editor y OpenPLC Runtime
- [ ] Verificar Node.js / npx

## Fase 1 — Fundamentos PLC y Ladder

- [ ] Entender el ciclo de scan del PLC
- [ ] Entradas, salidas, marcas y variables (%IX, %QX, %MW…)
- [ ] Contactos, bobinas, set/reset
- [ ] Temporizadores (TON, TOF, TP) y contadores (CTU, CTD)
- [ ] Primer programa en OpenPLC Editor
- [ ] Cargar y ejecutar el programa en OpenPLC Runtime

## Fase 2 — Primera máquina: cinta transportadora

- [ ] Definir entradas/salidas de la cinta (marcha, paro, emergencia, sensores, motor)
- [ ] Programar la lógica Ladder de marcha/paro con enclavamiento
- [ ] Añadir parada de emergencia y condiciones de seguridad
- [ ] Contador de piezas
- [ ] Documentar el mapa de variables en plc/variables

## Fase 3 — Comunicación PLC–Python (PyModbus)

- [ ] Activar Modbus TCP en OpenPLC Runtime
- [ ] Crear entorno virtual de Python e instalar PyModbus
- [ ] Leer coils, discrete inputs y registros desde Python
- [ ] Escribir órdenes al PLC desde Python
- [ ] Documentar el mapa de direcciones Modbus

## Fase 4 — Pasarela Python–Godot (WebSocket/JSON)

- [ ] Definir el formato de mensajes JSON (estado y órdenes)
- [ ] Servidor WebSocket en Python
- [ ] Cliente WebSocket en Godot
- [ ] Sincronizar el estado del PLC con Godot en tiempo real
- [ ] Gestionar reconexiones y errores

## Fase 5 — Fábrica 3D en Godot

- [ ] Crear el proyecto Godot 4
- [ ] Escena base de la nave industrial
- [ ] Modelo 3D de la cinta transportadora y piezas
- [ ] Animar la cinta según el estado recibido del PLC
- [ ] Cámara y navegación por la fábrica

## Fase 6 — HMI y supervisión

- [ ] Panel HMI con botones de marcha/paro/emergencia
- [ ] Indicadores de estado y alarmas
- [ ] Contadores y datos de producción en pantalla
- [ ] Registro de eventos y alarmas

## Fase 7 — Ampliación a línea de producción

- [ ] Añadir nuevas máquinas (estaciones, robots, clasificadores…)
- [ ] Coordinar varias máquinas en el PLC
- [ ] Ampliar el mapa Modbus y los mensajes JSON
- [ ] Representar la línea completa en Godot

## Fase 8 — Base de datos en Supabase

- [ ] Crear el proyecto en Supabase
- [ ] Diseñar el esquema inicial (máquinas, eventos, producción)
- [ ] Crear migraciones en database/migrations
- [ ] Conectar Python con Supabase
- [ ] Gestionar claves de forma segura (.env, nunca en Git)

## Fase 9 — ERP

- [ ] Definir entidades de negocio (clientes, productos, pedidos)
- [ ] Crear tablas y API del ERP
- [ ] Generar pedidos que se envían al MES

## Fase 10 — MES

- [ ] Órdenes de fabricación a partir de pedidos del ERP
- [ ] Enviar órdenes al PLC a través de Python
- [ ] Seguimiento del estado de producción
- [ ] Trazabilidad de piezas y lotes

## Fase 11 — Almacén y materias primas

- [ ] Modelo de almacén y ubicaciones
- [ ] Stock de materias primas y producto terminado
- [ ] Consumo de materias primas en producción
- [ ] Representación del almacén en Godot

## Fase 12 — Datos e históricos

- [ ] Registro histórico de variables del proceso
- [ ] KPIs (OEE, producción, paradas)
- [ ] Consultas y gráficos de tendencias

## Fase 13 — OPC UA

- [ ] Entender el modelo de información OPC UA
- [ ] Servidor OPC UA (OpenPLC o Python)
- [ ] Cliente OPC UA para leer/escribir datos
- [ ] Comparar con Modbus TCP

## Fase 14 — MCP e IA industrial

- [ ] Diseñar las herramientas MCP (consultar estado, producción, alarmas…)
- [ ] Implementar el servidor MCP en python/mcp
- [ ] Limitar las acciones de la IA (la seguridad crítica no depende de la IA)
- [ ] Probar consultas y asistentes con IA

## Fase 15 — Automatización con n8n

- [ ] Instalar/configurar n8n
- [ ] Flujos de notificación de alarmas
- [ ] Flujos de integración ERP/MES
- [ ] Guardar los flujos exportados en n8n/

## Fase 16 — Pruebas finales

- [ ] Prueba completa ERP → MES → PLC → Máquinas
- [ ] Pruebas de fallos y paradas de emergencia
- [ ] Revisión de la documentación
- [ ] Demostración final del laboratorio
