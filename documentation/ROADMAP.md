# INDUSTRIAL FACTORY SIMULATOR
## Roadmap maestro de desarrollo

**Versión:** 1.1  
**Fecha:** 25/11/2026  
**Estado:** Planificación inicial

---

# 1. VISIÓN DEL PROYECTO

Desarrollar un entorno industrial virtual completo que integre automatización industrial, PLC, ERP, MES, bases de datos, inteligencia artificial y una representación tridimensional de una fábrica.

El proyecto será un laboratorio personal de aprendizaje y experimentación donde podremos construir, controlar y supervisar una fábrica virtual mediante tecnologías utilizadas en entornos industriales reales.

La idea es desarrollar un sistema donde podamos realizar una operación empresarial completa:

1. Crear un cliente.
2. Crear productos.
3. Registrar un pedido.
4. Generar una orden de fabricación.
5. Comprobar las materias primas disponibles.
6. Planificar la producción.
7. Ejecutar las máquinas mediante un PLC virtual.
8. Supervisar la fábrica en 3D.
9. Registrar unidades fabricadas, defectos y tiempos.
10. Cerrar la orden de fabricación.
11. Actualizar inventario y estado del pedido.
12. Consultar los resultados mediante inteligencia artificial.

La IA podrá actuar como un asistente industrial capaz de consultar información y ejecutar operaciones autorizadas mediante herramientas MCP.

# 2. ARQUITECTURA GENERAL

## Arquitectura prevista

ERP → MES → PLC → Máquinas

La información de producción también se distribuirá hacia la base de datos, la interfaz gráfica y los sistemas de automatización.

Componentes principales:

- **Supabase:** base de datos central del proyecto.
- **ERP:** gestión empresarial, clientes, productos, pedidos e inventario.
- **MES:** planificación, ejecución y supervisión de la fabricación.
- **OpenPLC:** ejecución de programas Ladder y control de las máquinas.
- **Python:** integración y comunicación entre los diferentes componentes.
- **Godot 4:** representación 3D de la fábrica y desarrollo de interfaces HMI.
- **Modbus TCP:** comunicación inicial con el PLC virtual.
- **WebSocket:** comunicación entre Python y Godot.
- **MCP:** conexión de la inteligencia artificial con las herramientas del proyecto.
- **n8n:** automatizaciones, notificaciones e informes.
- **OPC UA:** interoperabilidad industrial en una fase posterior.

## Esquema de comunicación

```text
ERP / MES
↓
Supabase
↑
Python — API de negocio
↓
OpenPLC — Modbus TCP
↓
Máquinas virtuales
↓
Godot — WebSocket
```

La IA podrá acceder a las diferentes funcionalidades mediante herramientas MCP:

- MCP Supabase: desarrollo y administración de la base de datos.
- MCP PLC: consulta e interacción controlada con OpenPLC.
- Herramientas ERP/MES: operaciones empresariales y de producción.
- n8n: automatizaciones e integración de procesos.

La arquitectura podrá evolucionar incorporando servidores MCP especializados cuando sea necesario.

# 3. TECNOLOGÍAS

| Área | Tecnología |
|---|---|
| PLC virtual | OpenPLC Editor / Runtime |
| Programación PLC | Ladder |
| Integración | Python |
| Comunicación PLC | Modbus TCP |
| Comunicación visual | WebSocket |
| Interfaz 3D | Godot 4 |
| Base de datos | Supabase / PostgreSQL |
| Backend | Python / API |
| Inteligencia artificial | MCP |
| Automatizaciones | n8n |
| Interoperabilidad | OPC UA |
| Control de versiones | Git / GitHub |

# 4. ROADMAP DE DESARROLLO

## FASE 0 — Preparación del entorno

Objetivo: preparar todas las herramientas necesarias para desarrollar el proyecto.

- [ ] Instalar y configurar OpenPLC Editor v4.
- [ ] Comprobar las posibilidades del Runtime y su comunicación externa.
- [ ] Instalar Python 3.
- [ ] Preparar Visual Studio Code / Antigravity.
- [ ] Instalar Godot 4.
- [ ] Configurar Git y GitHub.
- [ ] Preparar el proyecto de Supabase.
- [ ] Comprobar la integración existente entre Supabase y n8n.
- [ ] Organizar la estructura de directorios.

Estructura inicial propuesta:

```text
IndustrialFactorySimulator/
│
├── plc/
│   ├── programs/
│   ├── variables/
│   └── documentation/
│
├── python/
│   ├── gateway/
│   ├── api/
│   ├── communication/
│   └── mcp/
│
├── godot/
│   ├── scenes/
│   ├── scripts/
│   ├── assets/
│   └── ui/
│
├── database/
│   ├── migrations/
│   ├── schema/
│   └── documentation/
│
├── erp/
├── mes/
├── n8n/
├── documentation/
└── README.md
```

## FASE 1 — Fundamentos de PLC y programación Ladder

Objetivo: aprender a programar un PLC desde cero.

Contenidos:

- [ ] Entradas y salidas digitales.
- [ ] Contactos normalmente abiertos y cerrados.
- [ ] Bobinas.
- [ ] Condiciones AND y OR.
- [ ] Enclavamientos.
- [ ] Temporizadores TON y TOF.
- [ ] Contadores CTU.
- [ ] Comparaciones.
- [ ] Variables analógicas.
- [ ] Secuencias de funcionamiento.
- [ ] Interbloqueos.
- [ ] Gestión de alarmas.

Se realizarán ejercicios pequeños antes de construir la primera máquina.

## FASE 2 — Primera máquina industrial

Objetivo: desarrollar una cinta transportadora funcional mediante Ladder.

Elementos:

- Motor eléctrico.
- Sensor de entrada.
- Sensor de salida.
- Pulsador de marcha.
- Pulsador de paro.
- Parada de emergencia simulada.
- Contador de piezas.

Variables iniciales:

| Variable | Tipo |
|---|---|
| Pulsador_Marcha | BOOL |
| Pulsador_Paro | BOOL |
| Sensor_Entrada | BOOL |
| Sensor_Salida | BOOL |
| Motor_Cinta | BOOL |
| Contador_Piezas | INT |
| Alarma_Atasco | BOOL |

Desarrollo:

- [ ] Crear el programa Ladder.
- [ ] Implementar marcha y paro con enclavamiento.
- [ ] Controlar el motor.
- [ ] Detectar piezas mediante sensores.
- [ ] Contabilizar unidades.
- [ ] Detectar atascos mediante temporizadores.
- [ ] Probar todos los estados de funcionamiento.

## FASE 3 — Comunicación PLC y Python

Objetivo: conectar el PLC virtual con una aplicación externa.

Tecnologías:

- Python.
- PyModbus.
- Modbus TCP.

Desarrollo:

- [ ] Configurar la comunicación Modbus TCP.
- [ ] Identificar el mapa real de registros y variables.
- [ ] Crear un cliente Modbus en Python.
- [ ] Leer entradas y salidas.
- [ ] Escribir entradas simuladas.
- [ ] Leer contadores y estados.
- [ ] Gestionar errores de comunicación.
- [ ] Documentar las direcciones utilizadas.

Importante: comprobar qué registros y funciones expone realmente el Runtime instalado. No asumir direcciones Modbus sin verificarlas.

## FASE 4 — Pasarela Python y Godot

Objetivo: conectar el sistema de automatización con el mundo 3D.

Tecnología:

- WebSocket.
- JSON.
- Python.
- Godot 4.

Desarrollo:

- [ ] Crear un servidor WebSocket en Python.
- [ ] Crear un cliente WebSocket en Godot.
- [ ] Definir un formato JSON común.
- [ ] Enviar estados del PLC a Godot.
- [ ] Enviar acciones simuladas desde Godot.
- [ ] Sincronizar sensores y actuadores.
- [ ] Gestionar desconexiones y reconexiones.

El PLC será quien decida el estado real de la máquina. Godot solamente representará los estados y eventos recibidos.

## FASE 5 — Construcción de la fábrica 3D

Objetivo: crear un entorno industrial visualmente interactivo.

En Godot:

- [ ] Crear el escenario de la fábrica.
- [ ] Construir la primera cinta transportadora.
- [ ] Crear el modelo del motor.
- [ ] Crear sensores de entrada y salida.
- [ ] Crear piezas que circulen por la cinta.
- [ ] Animar el funcionamiento de las máquinas.
- [ ] Sincronizar las animaciones con las variables del PLC.
- [ ] Añadir iluminación y elementos ambientales.
- [ ] Crear una cámara de supervisión.

La fábrica crecerá progresivamente.

## FASE 6 — HMI y supervisión industrial

Objetivo: crear una interfaz de supervisión y control.

Paneles previstos:

- [ ] Panel general de fábrica.
- [ ] Estado de las máquinas.
- [ ] Estado de motores.
- [ ] Indicadores de sensores.
- [ ] Contadores de producción.
- [ ] Alarmas activas.
- [ ] Historial de incidencias.
- [ ] Panel de control de cada máquina.
- [ ] Indicadores de conexión con el PLC.

La interfaz deberá mostrar información coherente con el estado real del PLC virtual.

## FASE 7 — Ampliación de la fábrica

Objetivo: pasar de una máquina aislada a una línea de producción.

Máquinas previstas:

1. Cinta transportadora de entrada.
2. Estación de fabricación.
3. Brazo robótico.
4. Estación de control de calidad.
5. Cinta de rechazo.
6. Cinta de salida.
7. Almacén de producto terminado.

Desarrollo:

- [ ] Crear cada máquina.
- [ ] Diseñar sus programas Ladder.
- [ ] Definir sensores y actuadores.
- [ ] Coordinar las máquinas.
- [ ] Crear secuencias de producción.
- [ ] Gestionar bloqueos entre estaciones.
- [ ] Simular fallos y recuperación.
- [ ] Integrar toda la línea.

## FASE 8 — Base de datos y modelo empresarial en Supabase

Objetivo: construir la estructura de datos que utilizarán ERP, MES y el resto de componentes.

Tecnología:

- Supabase.
- PostgreSQL.
- SQL.
- Migraciones.

Tablas iniciales previstas:

**Empresariales**
- customers
- products
- sales_orders
- sales_order_items

**Inventario**
- warehouses
- materials
- inventory
- inventory_movements

**Producción**
- manufacturing_orders
- production_lines
- machines
- production_records
- quality_records
- machine_alarms

**Sistema**
- users / perfiles
- audit_logs
- system_events

Desarrollo:

- [ ] Diseñar el modelo de datos.
- [ ] Crear relaciones y claves externas.
- [ ] Definir restricciones.
- [ ] Crear índices.
- [ ] Configurar políticas RLS.
- [ ] Crear migraciones versionadas.
- [ ] Probar las operaciones CRUD.
- [ ] Documentar el esquema.

Se aprovechará el MCP oficial de Supabase para ayudar a la IA a crear y modificar tablas, relaciones, políticas y migraciones durante el desarrollo.

Las modificaciones importantes deberán revisarse y conservarse mediante migraciones versionadas. No se utilizará la IA con permisos administrativos ilimitados en el entorno de producción.

## FASE 9 — Desarrollo del ERP

Objetivo: simular el sistema de gestión empresarial de una fábrica.

Módulos:

**Clientes**
- [ ] Crear clientes.
- [ ] Editar clientes.
- [ ] Consultar clientes.
- [ ] Consultar pedidos asociados.

**Productos**
- [ ] Crear productos.
- [ ] Definir referencias.
- [ ] Definir descripciones.
- [ ] Definir materias primas necesarias.
- [ ] Definir cantidades y características.

**Pedidos**
- [ ] Crear pedidos de clientes.
- [ ] Añadir productos.
- [ ] Definir cantidades.
- [ ] Establecer fechas de entrega.
- [ ] Consultar estados.
- [ ] Generar órdenes de fabricación.

Ejemplo:

Cliente: Metalúrgica Barcelona.

Producto: A-100.

Cantidad solicitada: 500 unidades.

El ERP deberá generar la necesidad de fabricación y transmitirla al MES.

## FASE 10 — Desarrollo del MES

Objetivo: crear un sistema de ejecución y supervisión de la producción.

Módulos:

**Planificación**
- [ ] Recibir órdenes del ERP.
- [ ] Consultar recursos disponibles.
- [ ] Comprobar capacidad de producción.
- [ ] Consultar materias primas.
- [ ] Planificar órdenes.
- [ ] Asignar líneas de producción.

**Ejecución**
- [ ] Enviar órdenes a la línea.
- [ ] Preparar máquinas.
- [ ] Iniciar producción.
- [ ] Supervisar estados.
- [ ] Consultar unidades fabricadas.
- [ ] Consultar tiempos de producción.

**Calidad**
- [ ] Registrar unidades correctas.
- [ ] Registrar unidades defectuosas.
- [ ] Detectar incidencias.
- [ ] Consultar resultados.

**Cierre**
- [ ] Finalizar órdenes.
- [ ] Registrar resultados.
- [ ] Actualizar inventario.
- [ ] Comunicar resultados al ERP.

## FASE 11 — Integración del almacén y materias primas

Objetivo: conectar el inventario con las necesidades reales de fabricación.

Desarrollo:

- [ ] Crear almacenes.
- [ ] Registrar materias primas.
- [ ] Definir materiales necesarios por producto.
- [ ] Controlar existencias.
- [ ] Calcular necesidades de producción.
- [ ] Descontar materiales consumidos.
- [ ] Registrar movimientos de inventario.
- [ ] Gestionar falta de materias primas.
- [ ] Registrar producto terminado.

Ejemplo:

Para fabricar 500 unidades del producto A-100, el MES deberá comprobar si existen materiales suficientes antes de iniciar la producción.

## FASE 12 — Integración de datos e históricos

Objetivo: almacenar y consultar toda la información generada por la fábrica.

Supabase será la fuente central de datos empresariales y operativos.

Desarrollo:

- [ ] Registrar producción.
- [ ] Registrar unidades buenas y defectuosas.
- [ ] Registrar tiempos.
- [ ] Registrar alarmas.
- [ ] Registrar estados de máquinas.
- [ ] Registrar consumo de materiales.
- [ ] Crear consultas de rendimiento.
- [ ] Crear indicadores de producción.
- [ ] Crear históricos por máquina y orden.
- [ ] Crear informes.

## FASE 13 — OPC UA

Objetivo: ampliar la interoperabilidad industrial del proyecto.

Tecnología:

- OPC UA.
- Python.
- asyncua.

Desarrollo:

- [ ] Estudiar arquitectura OPC UA.
- [ ] Comprender servidores y clientes.
- [ ] Crear un servidor OPC UA de pruebas.
- [ ] Exponer variables de máquinas.
- [ ] Leer variables desde Python.
- [ ] Escribir variables autorizadas.
- [ ] Comparar OPC UA con Modbus TCP.
- [ ] Documentar la arquitectura.

OPC UA se incorporará después de tener funcionando la comunicación inicial mediante Modbus TCP.

## FASE 14 — MCP e inteligencia artificial industrial

Objetivo: permitir que una IA pueda consultar, interpretar y ejecutar operaciones autorizadas en la fábrica.

### MCP de Supabase

Aprovechar el servidor MCP oficial de Supabase para ayudar durante el desarrollo:

- Consultar el esquema.
- Crear tablas.
- Modificar estructuras.
- Crear relaciones.
- Gestionar migraciones.
- Consultar datos de desarrollo.

### MCP propio de OpenPLC

Crear un servidor MCP en Python para comunicar la IA con el PLC virtual.

Herramientas previstas:

- get_plc_status
- read_variables
- get_machine_status
- get_active_alarms
- set_input
- reset_alarm

La comunicación se realizará mediante la pasarela correspondiente, inicialmente con Modbus TCP.

### Herramientas ERP y MES

Herramientas de dominio previstas:

- get_customers
- get_products
- get_inventory
- create_customer
- create_product
- create_sales_order
- create_manufacturing_order
- get_production_status
- check_production_capacity
- calculate_material_requirements
- schedule_production
- close_manufacturing_order

### Capacidades de la IA

Ejemplos de peticiones:

«¿Cuántas unidades hemos fabricado hoy?»

«¿Qué máquinas tienen alarmas activas?»

«Crea una orden de fabricación de 500 unidades del producto A-100».

«Comprueba si tenemos materias primas suficientes».

«¿Por qué se ha detenido la cinta transportadora?»

«Analiza los últimos registros de producción».

La IA deberá utilizar las herramientas correspondientes para obtener información y realizar operaciones.

### Niveles de autonomía

1. **Solo lectura:** consultar datos y analizar estados.
2. **Operaciones autorizadas:** crear pedidos, órdenes y modificar información mediante validaciones y confirmaciones.
3. **Automatización supervisada:** ejecutar flujos previamente definidos y limitados.

La IA no controlará directamente las funciones críticas de seguridad ni sustituirá la lógica determinista del PLC.

## FASE 15 — Automatización con n8n

Objetivo: aprovechar n8n como motor de automatización del entorno industrial.

La integración existente con Supabase servirá como punto de partida.

Automatizaciones previstas:

- [ ] Notificar alarmas.
- [ ] Enviar informes de producción.
- [ ] Detectar órdenes retrasadas.
- [ ] Notificar falta de materias primas.
- [ ] Generar informes diarios.
- [ ] Automatizar tareas administrativas.
- [ ] Ejecutar flujos de seguimiento.
- [ ] Integrar servicios externos.
- [ ] Enviar información a sistemas de IA.

n8n se utilizará para automatizaciones y coordinación de procesos, no como sustituto del PLC.

## FASE 16 — Pruebas finales y ampliación industrial

Objetivo: comprobar el funcionamiento completo del ecosistema.

Prueba integral:

1. Crear un cliente.
2. Crear el producto A-100.
3. Registrar un pedido de 500 unidades.
4. Comprobar las materias primas.
5. Generar la orden de fabricación.
6. Enviar la orden al MES.
7. Preparar la línea de producción.
8. Ejecutar los programas Ladder.
9. Visualizar el proceso en Godot.
10. Registrar unidades fabricadas.
11. Registrar defectos.
12. Finalizar la orden.
13. Actualizar el inventario.
14. Actualizar el estado del pedido.
15. Consultar los resultados desde la IA.

Ampliaciones futuras:

- [ ] Incorporar más máquinas.
- [ ] Simular averías.
- [ ] Simular turnos de trabajo.
- [ ] Incorporar indicadores OEE.
- [ ] Mejorar la visualización 3D.
- [ ] Incorporar hardware industrial físico.
- [ ] Estudiar integración con PLC Siemens.
- [ ] Ampliar el sistema de supervisión.

La conexión con hardware real se realizará únicamente en un entorno de pruebas autorizado y con las medidas de seguridad correspondientes.

# 5. PRINCIPIOS DE ARQUITECTURA

1. El PLC ejecuta la lógica determinista de control.
2. Godot representa visualmente el estado de la fábrica.
3. Python comunica e integra los componentes.
4. Supabase almacena los datos centrales.
5. ERP gestiona el negocio.
6. MES gestiona la ejecución de la producción.
7. MCP permite a la IA utilizar herramientas.
8. n8n automatiza procesos y notificaciones.
9. OPC UA amplía la interoperabilidad.
10. Las funciones críticas de seguridad no dependen de la IA.

La IA comenzará con acceso de solo lectura. Las operaciones de escritura tendrán permisos mínimos, validaciones, registros de auditoría y confirmaciones cuando corresponda.

# 6. OBJETIVO FINAL

Conseguir un simulador industrial funcional donde podamos gestionar una fábrica completa desde el pedido del cliente hasta la fabricación y entrega del producto.

El proyecto combinará programación empresarial, automatización industrial, bases de datos, integración de sistemas, inteligencia artificial y visualización 3D.

No se trata únicamente de crear una fábrica virtual: se trata de construir un ecosistema industrial completo, modular y ampliable, utilizando tecnologías que también tienen aplicación en entornos profesionales reales.
