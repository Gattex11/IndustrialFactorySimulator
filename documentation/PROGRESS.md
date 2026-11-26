# Progreso del juego — Factory Automation Simulator

Seguimiento de los hitos del [documento de jugabilidad](GAMEPLAY_ROADMAP.md) (sección 11). Se actualiza al cerrar cada tarea.

## HITO A — Cerrar el primer transportador

- [x] Consolidar Godot ↔ OpenPLC — `PLCBridge` (WebSocket → pasarela → Modbus), online/offline con timeout y reconexión.
- [x] Definir nombres claros para E/S — `PB_` / `CMD_` / `Motor` / `Run_Lamp` (ver `plc/variables/convenciones.md`).
- [x] Marcha, paro y autorretención — `plc/programs/01_start_stop`.
- [x] Piloto de marcha — H1 con color **y texto** ("H1 RUN: ON (green)").
- [x] Estado PLC online/offline — indicador en el panel de misión y en el panel inferior.
- [x] Checklist automático — `MissionManager` + `ChecklistManager`: 6 pruebas validadas observando señales reales del PLC.
- [x] Checkpoint — `CheckpointManager` (`user://checkpoints.json`), restaurado al cargar; "Repetir prueba" y "Reiniciar misión" (con aviso de lo que se pierde).

**Resultado:** ✅ Misión 01 · Fase 1 jugable (26/11/2026). Probada contra el PLC real: con `01_start_stop` se supera; con un programa sin autorretención la prueba "Autorretención" falla con su explicación.

## HITO B — TON y diagnóstico

- [ ] Sensor de caja.
- [x] TON ejecutado en OpenPLC — `plc/programs/02_start_warning`.
- [~] Visualizar IN, PT, ET y Q — ET en el HUD (cuenta atrás); falta un panel IN/PT/ET/Q.
- [x] Piloto de aviso — H2 baliza ámbar.
- [x] Historial de eventos — `AlarmManager` (panel "HISTORIAL DE EVENTOS").
- [ ] Fallos de sensor y temporizador.

## HITO C — Paro de emergencia

- [ ] Seta virtual · [ ] Emergencia enclavada · [ ] Liberación · [ ] Rearme independiente · [ ] Nueva orden de marcha obligatoria · [ ] HMI y pilotos · [ ] Checklist de seguridad.

## HITO D — Montaje eléctrico

- [~] Colocación de componentes — cuadro 3D de solo lectura (Q0, F0, F1, KM1, T1, K0, A1, X1) con cables que se iluminan.
- [ ] Terminales por componente · [ ] Cableado virtual · [ ] Borneros y etiquetas · [ ] Esquema sincronizado · [ ] Validación de conexiones.

## HITO E — Segunda estación

- [ ] Segundo transportador · [ ] Sensor de clasificación · [ ] Actuador desviador · [ ] Contadores · [ ] Secuencia entre estaciones · [ ] Gestión de atascos.

## HITO F — Operarios y producción

- [ ] Operarios de alimentación, inspección y empaquetado · [ ] Acumulación de cajas · [ ] Objetivos de producción · [ ] Calidad y disponibilidad.

## HITO G — Campaña y editor

- [ ] Misiones encadenadas · [ ] Desbloqueos · [ ] Checkpoints por fase · [ ] Reinicio de misión · [ ] Modos aprendizaje y desafío · [ ] Modo libre.

---

## Arquitectura Godot actual

| Pieza | Tipo | Archivo |
|---|---|---|
| `PLCBridge` | autoload | `godot/scripts/core/plc_bridge.gd` |
| `SignalManager` | autoload | `godot/scripts/core/signal_manager.gd` |
| `AlarmManager` (historial) | autoload | `godot/scripts/core/alarm_manager.gd` |
| `ChecklistManager` | autoload | `godot/scripts/core/checklist_manager.gd` |
| `CheckpointManager` | autoload | `godot/scripts/core/checkpoint_manager.gd` |
| `MissionManager` | autoload | `godot/scripts/core/mission_manager.gd` |
| `HMIManager` | nodo de la escena | `godot/scripts/ui/hmi_manager.gd` |
| Fábrica 3D + HUD de control | escena | `godot/scripts/main.gd` |
| Cuadro eléctrico | nodo | `godot/scripts/cabinet.gd` |

Flujo: Godot → orden (`CMD_`) → pasarela → Modbus → **OpenPLC ejecuta** → pasarela lee salidas → `PLCBridge` → `SignalManager` → misión / historial / mundo 3D.

Nota técnica: las entradas `%IX` no se pueden escribir por Modbus; las señales simuladas (botones, y en el futuro sensores) entran por `%MW` y el programa las trata como entradas.
