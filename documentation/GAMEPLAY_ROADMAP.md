# FACTORY AUTOMATION SIMULATOR

## Documento maestro de jugabilidad y roadmap

**Versión:** 1.0\
**Base técnica:** Godot + OpenPLC + Modbus TCP\
**Concepto:** construir una fábrica desde cero, montar sus cuadros
eléctricos, cablear, programar el PLC, ponerla en marcha, producir y
diagnosticar averías.

------------------------------------------------------------------------

# 1. Visión del juego

El jugador empieza en un pequeño taller industrial. Recibe encargos,
construye máquinas, instala componentes eléctricos, conecta sensores y
actuadores, programa el PLC y valida la instalación. La fábrica va
creciendo hasta convertirse en una línea automatizada con varios
transportadores, estaciones, operarios y producción real.

La progresión se basa en una regla: **para avanzar hay que demostrar que
lo anterior funciona**. No basta con colocar un motor o un piloto; hay
que cablearlo, asignarlo correctamente, programarlo y superar una prueba
funcional.

Los errores tienen consecuencias simuladas, pero siempre explicables y
diagnosticables. El objetivo es aprender jugando, no castigar al jugador
con fallos aleatorios.

## Pilares

1.  Progresión por checklist y pruebas funcionales.
2.  Montaje físico de máquinas y cuadros eléctricos.
3.  Integración real de la lógica PLC mediante OpenPLC.
4.  Señales y estados visibles en el mundo 3D, esquema y HMI.
5.  Averías con causa y efecto comprensibles.
6.  Checkpoints, reintentos y reinicio de misión.
7.  Dificultad gradual: de una cinta a una fábrica completa.

------------------------------------------------------------------------

# 2. Bucle principal de juego

Cada misión sigue este ciclo:

1.  **Recibir encargo:** qué debe producir la instalación y a qué ritmo.
2.  **Inspeccionar:** revisar espacio, materiales, plano y requisitos.
3.  **Montar mecánica:** transportadores, motores, soportes, sensores,
    protecciones y estaciones.
4.  **Montar cuadro:** protecciones, fuente, PLC, relés, contactores,
    borneros y pilotos.
5.  **Cablear:** alimentación, mando, sensores, actuadores y
    señalización.
6.  **Programar:** asignar E/S y desarrollar la lógica en OpenPLC.
7.  **Verificar:** ejecutar pruebas de entradas, salidas, marcha, paro,
    TON y seguridad.
8.  **Puesta en marcha:** probar la máquina en vacío y después con
    producto.
9.  **Producción:** cumplir unidades, ritmo, calidad y disponibilidad.
10. **Evaluación:** recibir puntuación, desbloqueos y checkpoint.

El jugador dispone de cinco vistas: - **Fábrica 3D:** máquinas, cajas,
operarios y movimiento. - **Cuadro eléctrico:** colocar componentes y
cablear. - **Esquema:** ver conexiones y estados en directo. - **PLC:**
variables, entradas, salidas y temporizadores. - **HMI:** controlar y
supervisar la instalación.

------------------------------------------------------------------------

# 3. Progresión: el checklist es la llave

Cada fase tiene una lista de requisitos. Los estados posibles son:
pendiente, en curso, correcto, fallido o bloqueado.

Un elemento no se valida por estar colocado: se valida por funcionar.

## Checklist de puesta en marcha

  -----------------------------------------------------------------------
  Prueba                              Condición de aprobación
  ----------------------------------- -----------------------------------
  Montaje                             Todos los componentes obligatorios
                                      están colocados

  Alimentación                        La alimentación simulada está
                                      disponible

  Protecciones                        Los elementos requeridos están
                                      instalados y configurados

  Cableado                            No faltan conexiones y los
                                      terminales son compatibles

  PLC online                          Godot se comunica con OpenPLC

  Entradas                            Pulsadores y sensores modifican las
                                      variables esperadas

  Salidas                             Las salidas accionan el motor,
                                      actuador o piloto correcto

  Marcha/paro                         La máquina responde correctamente

  Autorretención                      La marcha se mantiene según la
                                      lógica prevista

  TON                                 El temporizador inicia, cuenta,
                                      termina y se reinicia correctamente

  Señalización                        Los pilotos representan los estados
                                      reales

  Emergencia                          La parada simulada detiene la
                                      máquina y exige rearme

  Producción                          Se completa el objetivo sin fallos
                                      críticos
  -----------------------------------------------------------------------

Ejemplo de desbloqueo: la estación clasificadora puede verse desde el
principio, pero no se puede instalar hasta que el primer transportador
supere su puesta en marcha.

------------------------------------------------------------------------

# 4. Checkpoints y recuperación

El juego debe ser exigente sin obligar a repetir horas de trabajo.

## Guardado automático

Crear checkpoint cuando: - Se termina una fase de montaje. - Se valida
el cuadro. - Se supera la puesta en marcha. - Se completa una misión. -
Se desbloquea una estación.

Guardar: - Distribución de máquinas y componentes. - Cableado y
terminales. - Asignación de E/S. - Configuración o programa asociado a
la misión. - Estado del checklist. - Desbloqueos y objetivos de
producción.

## Opciones al fallar

1.  **Repetir prueba:** volver a ejecutar solo la comprobación.
2.  **Volver al último checkpoint:** restaurar la última fase validada.
3.  **Reiniciar fase:** conservar lo anterior y rehacer la fase actual.
4.  **Reiniciar misión:** volver al inicio del encargo.
5.  **Reiniciar campaña:** opción voluntaria para empezar desde cero.

Antes de restaurar, mostrar qué progreso se perderá.

## Modos

-   **Aprendizaje:** pistas, explicaciones y deshacer acciones.
-   **Desafío:** menos ayudas, objetivos de tiempo, coste y diagnóstico.
    Mantiene los checkpoints.

------------------------------------------------------------------------

# 5. Señalización, HMI y eventos

## Pilotos

Usar colores consistentes, definidos por misión: - Blanco: instalación
alimentada o disponible. - Verde: máquina en marcha. - Ámbar: aviso,
espera o intervención. - Rojo: fallo o emergencia. - Azul: modo manual o
condición especial.

El color nunca debe ser la única pista: añadir texto, icono y
descripción.

## Temporizador TON visible

Cuando una caja active un TON, mostrar: - `IN`: entrada del
temporizador. - `PT`: tiempo configurado. - `ET`: tiempo transcurrido. -
`Q`: salida del temporizador. - Estado: parado, contando, completado o
reiniciado.

Ejemplo: S1 detecta una caja, T1 empieza a contar, el HMI muestra el
progreso y, al terminar, se enciende H2 ámbar y se habilita el siguiente
paso.

## Historial de eventos

Registro cronológico: - `10:32:04 - S1 detecta una caja`. -
`10:32:04 - T1 iniciado`. - `10:32:07 - T1 completado`. -
`10:32:07 - H2 activado`. - `10:32:08 - M1 detenido por secuencia`.

El historial será una herramienta de diagnóstico, no solo una lista
decorativa.

------------------------------------------------------------------------

# 6. Campaña por fases

## FASE 0 --- Taller de aprendizaje

**Objetivo:** aprender a colocar componentes y entender entradas,
salidas y pilotos.

### Elementos

-   Banco de pruebas.
-   Cuadro vacío.
-   Fuente didáctica de 24 V.
-   Un pulsador.
-   Un piloto.
-   PLC y una salida virtual.

### Retos

1.  Colocar los elementos.
2.  Identificar entrada y salida.
3.  Conectar el pulsador a una entrada.
4.  Conectar el piloto a una salida.
5.  Hacer que el piloto responda al pulsador.

**Checklist:** componentes colocados, entrada detectada, salida
modificada y piloto funcionando.

**Desbloqueo:** primer transportador.

------------------------------------------------------------------------

## FASE 1 --- Primer transportador

**Objetivo:** montar una cinta que arranque y se detenga correctamente.

### Mecánica

-   Estructura y rodillos.
-   Motor y transmisión.
-   Soportes y resguardo.
-   Zona de entrada y salida de cajas.

### Cuadro

-   Seccionador.
-   Protección de instalación.
-   Protección de motor adecuada al modelo didáctico.
-   Contactor.
-   Fuente de 24 V DC.
-   PLC.
-   Borneros.
-   Pulsadores de marcha y paro.
-   Pilotos de alimentación y marcha.

### PLC

-   Entrada de marcha.
-   Entrada de paro.
-   Permiso de marcha.
-   Autorretención.
-   Salida de motor/contactor.
-   Piloto de marcha.

### Checklist

-   PLC online.
-   Pulsador de marcha detectado.
-   Pulsador de paro detiene la cinta.
-   Autorretención correcta.
-   Piloto verde refleja el estado real.
-   La cinta no arranca sola al cargar la misión.

### Errores posibles

-   Entrada mal asignada: el pulsador no responde.
-   Salida equivocada: el PLC cambia, pero el motor no arranca.
-   Autorretención mal planteada: hay que mantener pulsado marcha.
-   Piloto mal asociado: indica marcha cuando está parada.

**Desbloqueo:** producción manual de cajas.

------------------------------------------------------------------------

## FASE 2 --- Sensores, TON y avisos

**Objetivo:** automatizar una pequeña secuencia temporal.

### Elementos

-   Sensor fotoeléctrico S1.
-   TON T1.
-   Piloto ámbar H2.
-   HMI básica.
-   Contador de cajas.

### Secuencia

1.  Una caja entra en la cinta.
2.  S1 detecta la caja.
3.  El PLC activa T1.
4.  HMI muestra ET y PT.
5.  Al finalizar, Q se activa.
6.  H2 se enciende y la secuencia avanza según el encargo.

### Checklist

-   S1 detecta una caja del mundo 3D.
-   La entrada del PLC cambia.
-   TON empieza y termina cuando toca.
-   El temporizador se reinicia correctamente.
-   Q activa el aviso.
-   HMI, piloto e historial coinciden.

### Fallos

-   Sensor mal orientado: no detecta.
-   Sensor siempre activo: el TON no se comporta como se espera.
-   PT incorrecto: proceso demasiado rápido o lento.
-   Piloto asociado a otra variable: señalización engañosa.

**Desbloqueo:** estación de clasificación.

------------------------------------------------------------------------

## FASE 3 --- Clasificación de cajas

**Objetivo:** separar productos usando sensores y un actuador.

### Elementos

-   Segundo transportador.
-   Sensor fotoeléctrico.
-   Sensor inductivo o detector de tipo de pieza.
-   Desviador o cilindro virtual.
-   Dos salidas de producto.
-   Contadores por categoría.

### Secuencia

1.  La caja llega a lectura.
2.  Los sensores identifican la categoría.
3.  El PLC registra el resultado.
4.  La caja llega al desviador.
5.  El actuador la dirige a su salida.
6.  El sistema confirma el paso y actualiza el contador.

### Checklist

-   Sensores asignados correctamente.
-   Categoría identificada.
-   Actuador responde.
-   Caja llega a la salida correcta.
-   No se desvía sin caja en posición.
-   Contadores actualizados.
-   Atasco detectado y gestionado.

**Desbloqueo:** secuencias entre varias estaciones.

------------------------------------------------------------------------

## FASE 4 --- Seguridad y paro de emergencia

**Objetivo:** distinguir paro normal, alarma de proceso y emergencia.

### Elementos

-   Seta de emergencia.
-   Relé de seguridad virtual.
-   Pulsador de rearme.
-   Estado de contactor.
-   Interruptor de puerta/resguardo.
-   Piloto de emergencia.
-   Indicador en HMI.

### Secuencia

1.  Línea produciendo.
2.  Se pulsa la seta.
3.  La emergencia queda enclavada.
4.  La simulación inhibe el movimiento.
5.  Piloto rojo y HMI muestran emergencia.
6.  Se libera la seta.
7.  El sistema sigue bloqueado hasta el rearme.
8.  Tras el rearme queda preparado, pero no arranca solo.
9.  Hace falta una nueva orden de marcha.

### Checklist

-   Emergencia detiene el movimiento simulado.
-   Estado queda enclavado.
-   Liberar la seta no reinicia.
-   Rearme solo permitido si las condiciones están restablecidas.
-   Nueva orden de marcha independiente.
-   Historial registra activación, liberación y rearme.

**Desbloqueo:** misiones con varias estaciones y operarios.

> Esta es una representación educativa. La lógica ordinaria de un PLC
> del juego no debe presentarse como una solución de seguridad
> certificada para máquinas reales. Una instalación real requiere
> evaluación de riesgos, arquitectura y componentes adecuados,
> validación y normativa aplicable.

------------------------------------------------------------------------

## FASE 5 --- Operarios y producción

**Objetivo:** coordinar máquinas automáticas y tareas humanas.

### Operarios

-   Alimentación: coloca cajas en la cinta.
-   Inspección: revisa muestras o piezas defectuosas.
-   Empaquetado: agrupa unidades.
-   Expedición: retira palés terminados.

### Mecánicas

-   Operarios esperan si su estación está detenida.
-   La velocidad de una estación afecta a las colas.
-   Las cajas se acumulan si una estación posterior no puede
    procesarlas.
-   Los palés se completan al llegar a una cantidad objetivo.
-   El jugador puede ajustar prioridades y ritmos.

### Checklist

-   Línea completa un ciclo.
-   Acumulación dentro del límite.
-   Estaciones reciben producto.
-   Operarios no trabajan si la estación no está disponible.
-   Producción y rechazos contabilizados.
-   Paradas registradas.

### Incidentes

-   Falta de material.
-   Cola de cajas.
-   Operario esperando.
-   Empaquetadora saturada.
-   Producto defectuoso enviado a rechazo.
-   Objetivo de producción incumplido.

**Desbloqueo:** línea de producción completa.

------------------------------------------------------------------------

## FASE 6 --- Averías, mantenimiento y diagnóstico

**Objetivo:** localizar causas, no limitarse a reiniciar.

### Herramientas

-   Multímetro virtual didáctico.
-   Monitor de E/S.
-   Esquema con estados en directo.
-   Historial de alarmas.
-   Panel de diagnóstico.
-   Repuestos.

### Averías simuladas

-   Sensor desconectado o desalineado.
-   Entrada mal asignada.
-   Salida equivocada.
-   Contactor sin orden.
-   Protección disparada en el modelo.
-   Motor bloqueado por carga virtual.
-   TON mal configurado.
-   Pérdida de comunicación Modbus.
-   Caja atascada.

### Evaluación

-   Identifica el síntoma.
-   Localiza la causa.
-   Repara el elemento correcto.
-   Verifica la reparación.
-   Tiempo empleado.
-   Daños secundarios provocados.

**Desbloqueo:** modo mantenimiento y averías aleatorias.

------------------------------------------------------------------------

## FASE 7 --- Fábrica completa

**Objetivo:** diseñar y operar una instalación con varias máquinas
coordinadas.

### Instalación

-   Transportador de entrada.
-   Lectura y clasificación.
-   Transportador de transferencia.
-   Empaquetado.
-   Paletizador simplificado.
-   Expedición.
-   Varios operarios.
-   Cuadro principal y cuadros secundarios.
-   HMI central.

### Retos

-   Coordinar secuencias.
-   Gestionar permisos entre estaciones.
-   Evitar bloqueos y acumulaciones.
-   Modos manual y automático.
-   Gestionar alarmas.
-   Recuperar producción tras una parada.
-   Cumplir objetivos de ritmo y calidad.

**Desbloqueo final:** modo libre y editor de instalaciones.

------------------------------------------------------------------------

# 7. Montaje eléctrico como mecánica principal

El cuadro no debe ser un menú: debe construirse.

## Montaje físico

-   Carriles DIN.
-   Componentes encajables.
-   Canaletas.
-   Borneros.
-   Fuentes y protecciones.
-   Etiquetas de cable y terminal.

## Cableado híbrido

1.  Modo guiado: seleccionar origen y destino.
2.  Cable a cable: conectar terminales individuales.
3.  Borneros: organizar conexiones mediante bornes.
4.  Esquema sincronizado: seleccionar una línea del plano y resaltar su
    conexión física.

Cada componente expone terminales relevantes. Por ejemplo, el contactor
puede mostrar bobina A1/A2, contactos principales y auxiliares si el
modelo los incluye.

## Validación

-   Componente requerido instalado.
-   Terminal de origen y destino correctos.
-   Tipo de señal compatible.
-   Conexiones obligatorias completas.
-   Asignación de E/S correcta.

Los errores deben explicarse. No hace falta simular todos los fenómenos
eléctricos desde la primera versión.

------------------------------------------------------------------------

# 8. Catástrofes simuladas y consecuencias

Los fallos pueden ser espectaculares, pero siempre tienen que estar
ligados a una causa técnica.

  -----------------------------------------------------------------------
  Error                   Consecuencia virtual    Aprendizaje
  ----------------------- ----------------------- -----------------------
  Sensor mal colocado     Cajas pasan sin         Zona de detección
                          detectarse              

  TON mal configurado     Secuencia adelantada o  Temporización
                          retrasada               

  Motor bloqueado por     Aumenta carga virtual y Carga y motor
  caja                    salta alarma            

  Estación detenida       Cajas se acumulan aguas Coordinación
                          arriba                  

  Salida mal asignada     Actuador equivocado o   Mapeo de E/S
                          inactivo                

  Contador incorrecto     Palé con cantidad       Conteo
                          errónea                 

  Resguardo abierto       Máquina inhibida en la  Condiciones de
                          simulación              seguridad

  Emergencia activada     Línea queda enclavada   Parada y rearme
                          en emergencia           

  Modbus desconectado     HMI pierde              Comunicación
                          actualización y la      
                          misión aplica su estado 
                          definido                
  -----------------------------------------------------------------------

### Efectos visuales

-   Cajas acumulándose.
-   Pilotos parpadeando.
-   Zumbador virtual.
-   HMI con alarma.
-   Motor con vibración o temperatura virtual.
-   Operarios esperando.
-   Línea detenida y producción congelada.

Evitar explosiones aleatorias. La consecuencia debe poder explicarse y
diagnosticarse.

------------------------------------------------------------------------

# 9. Evaluación y recompensas

Cada misión tiene cinco categorías, puntuadas con estrellas:

1.  **Instalación:** montaje completo y ordenado.
2.  **Electricidad:** componentes y conexiones correctos.
3.  **Automatización:** lógica, temporizadores y secuencias.
4.  **Seguridad:** respuesta y rearme correctos.
5.  **Producción:** objetivo alcanzado con pocas paradas.

Se puede aprobar sin cinco estrellas. Las estrellas extra incentivan
optimizar sin bloquear el aprendizaje.

Recompensas: - Sensores nuevos. - Transportadores y motores. -
Actuadores y estaciones. - Herramientas de diagnóstico. - Operarios con
nuevas tareas. - Nuevas instalaciones y retos de eficiencia.

La seguridad es un requisito básico, no un extra cosmético.

------------------------------------------------------------------------

# 10. Arquitectura de software sugerida

Separar responsabilidades para evitar una escena monolítica:

-   `MissionManager`: misión y objetivos.
-   `ProgressionManager`: fases y dependencias.
-   `CheckpointManager`: guardar y restaurar.
-   `ChecklistManager`: pruebas y validaciones.
-   `FactoryManager`: máquinas y flujo de producto.
-   `ComponentManager`: inventario y montaje.
-   `WiringManager`: terminales y conexiones.
-   `PLCBridge`: comunicación Modbus TCP con OpenPLC.
-   `SignalManager`: entradas, salidas y estados.
-   `AlarmManager`: alarmas e historial.
-   `ProductionManager`: unidades, rechazos y ritmo.
-   `WorkerManager`: operarios y tareas.
-   `HMIManager`: pantallas y controles.

## Flujo Godot ↔ OpenPLC

1.  Godot detecta una caja en el mundo.
2.  Godot actualiza la entrada virtual.
3.  La señal llega a OpenPLC mediante Modbus TCP.
4.  OpenPLC ejecuta el programa.
5.  Godot lee las salidas.
6.  Godot actualiza motor, pilotos, actuadores, HMI e historial.

Distinguir siempre: - Estado físico simulado. - Señales enviadas al
PLC. - Variables calculadas por el PLC. - Estado visual presentado al
jugador.

Así, un error de programación tiene consecuencias en la fábrica.

------------------------------------------------------------------------

# 11. Roadmap de desarrollo realista

La campaña es la visión final. Vamos a construirla por hitos pequeños y
comprobables.

## HITO A --- Cerrar el primer transportador

-   [ ] Consolidar Godot ↔ OpenPLC.
-   [ ] Definir nombres claros para E/S.
-   [ ] Marcha, paro y autorretención.
-   [ ] Piloto de marcha.
-   [ ] Estado PLC online/offline.
-   [ ] Checklist automático.
-   [ ] Checkpoint.

**Resultado:** misión pequeña que se completa, valida y repite.

## HITO B --- TON y diagnóstico

-   [ ] Sensor de caja.
-   [ ] TON ejecutado en OpenPLC.
-   [ ] Visualizar IN, PT, ET y Q.
-   [ ] Piloto de aviso.
-   [ ] Historial de eventos.
-   [ ] Fallos de sensor y temporizador.

**Resultado:** comprender sensor → temporizador → salida → aviso.

## HITO C --- Paro de emergencia

-   [ ] Seta virtual.
-   [ ] Emergencia enclavada.
-   [ ] Liberación.
-   [ ] Rearme independiente.
-   [ ] Nueva orden de marcha obligatoria.
-   [ ] HMI y pilotos.
-   [ ] Checklist de seguridad.

**Resultado:** secuencia de parada y recuperación completa.

## HITO D --- Montaje eléctrico

-   [ ] Colocación de componentes.
-   [ ] Terminales por componente.
-   [ ] Cableado virtual.
-   [ ] Borneros y etiquetas.
-   [ ] Esquema sincronizado.
-   [ ] Validación de conexiones.

**Resultado:** el jugador construye el cuadro.

## HITO E --- Segunda estación

-   [ ] Segundo transportador.
-   [ ] Sensor de clasificación.
-   [ ] Actuador desviador.
-   [ ] Contadores.
-   [ ] Secuencia entre estaciones.
-   [ ] Gestión de atascos.

**Resultado:** primera línea con flujo de producto.

## HITO F --- Operarios y producción

-   [ ] Operario de alimentación.
-   [ ] Operario de inspección.
-   [ ] Operario de empaquetado.
-   [ ] Acumulación de cajas.
-   [ ] Objetivos de producción.
-   [ ] Evaluación de calidad y disponibilidad.

**Resultado:** una fábrica que produce y tiene cuellos de botella.

## HITO G --- Campaña y editor

-   [ ] Misiones encadenadas.
-   [ ] Desbloqueos.
-   [ ] Checkpoints por fase.
-   [ ] Reinicio de misión.
-   [ ] Modos aprendizaje y desafío.
-   [ ] Modo libre.

**Resultado:** experiencia completa y ampliable.

------------------------------------------------------------------------

# 12. Nuestra primera misión: Puesta en marcha de la línea 01

**Contexto:** una pequeña fábrica necesita transportar cajas desde la
zona de carga hasta una estación de inspección. Somos responsables de
instalar y poner en marcha la línea.

**Objetivo final:** transportar 10 cajas, conseguir que el piloto
indique el estado real y registrar un ciclo TON con su aviso.

### Fase A --- Montaje

-   Colocar transportador, motor, cuadro y componentes.
-   Colocar pulsadores y pilotos.
-   Revisar materiales.

### Fase B --- Cableado

-   Conectar marcha y paro.
-   Conectar orden del motor.
-   Conectar piloto.
-   Conectar sensor de presencia.
-   Validar conexiones.

### Fase C --- PLC

-   Programar marcha y paro.
-   Implementar autorretención.
-   Asociar piloto a marcha.
-   Implementar TON para la caja.

### Fase D --- Verificación

-   PLC online.
-   Probar marcha y paro.
-   Probar autorretención.
-   Comprobar piloto.
-   Comprobar sensor.
-   Comprobar TON y aviso.

### Fase E --- Producción

-   Transportar 10 cajas.
-   No superar el límite de acumulación.
-   Registrar los ciclos.
-   Terminar sin fallos críticos.

La misión 02 se desbloquea cuando todas las pruebas obligatorias están
aprobadas. Las estrellas extra se consiguen mejorando tiempo y
reduciendo errores.

------------------------------------------------------------------------

# 13. Decisiones de diseño que fijamos

1.  Progresión por checklist funcional.
2.  Cableado híbrido: guiado al principio, terminal a terminal después.
3.  Dificultad progresiva, sin automatizar por el jugador lo que debe
    aprender.
4.  Checkpoint por fase.
5.  OpenPLC ejecuta la lógica; Godot representa sus efectos.
6.  Fallos con consecuencias explicables.
7.  Seguridad siempre presente.
8.  Construir primero una máquina excelente y después ampliar la
    fábrica.

------------------------------------------------------------------------

# 14. Criterio de éxito

La primera gran meta no es tener cien componentes ni una fábrica enorme.

La primera gran meta es que una persona pueda recibir un encargo, montar
un transportador, cablearlo, programarlo en OpenPLC, comprobar pilotos y
TON, arrancar producción, provocar un fallo, diagnosticarlo y recuperar
la instalación desde un checkpoint.

Cuando ese ciclo sea sólido y divertido, tendremos la base para añadir
prácticamente cualquier máquina industrial.

**Primero hacemos funcionar una máquina. Después hacemos funcionar una
fábrica.**
