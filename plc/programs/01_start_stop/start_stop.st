(* 01_start_stop - Conveyor start/stop with seal-in (self-holding)     *)
(* Same logic as editor_project/pous/programs/main.st, plus the        *)
(* CONFIGURATION block so it can be compiled standalone (MCP upload).  *)

PROGRAM main
  VAR
    (* PB_ = physical push buttons. No address here: the Windows Runtime
       has no physical inputs. With real hardware they would be %IX. *)
    PB_Start   : BOOL;            (* Physical start push button (NO). Real HW: %IX *)
    PB_Stop    : BOOL;            (* Physical stop push button. Lab: NO, TRUE = pressed. Real machine: NC wired (fail-safe), logic inverted *)

    (* CMD_ = remote/software commands (Godot, MCP, gateway, SCADA).
       INT in %MW because %MW can be written over Modbus (%IX cannot).
       Modbus: %MW100 -> holding register 1124, %MW101 -> 1125. *)
    CMD_Start  AT %MW100 : INT;   (* Remote start command: 1 = start *)
    CMD_Stop   AT %MW101 : INT;   (* Remote stop command: 1 = stop *)

    Motor      AT %QX10.0 : BOOL; (* Conveyor motor output *)
    Run_Lamp   AT %QX10.1 : BOOL; (* Green running lamp *)
    Run_Permit AT %QX10.2 : BOOL; (* TRUE while no stop is active. Published to the HMI *)
  END_VAR

  (* 1. Permit: no physical stop and no remote stop. *)
  Run_Permit := NOT PB_Stop AND (CMD_Stop = 0);

  (* 2. Seal-in: any start source turns the motor on; "OR Motor" keeps it
        on after the start is released. Stop wins over start, and the
        motor never restarts by itself after a stop. *)
  Motor := (PB_Start OR (CMD_Start = 1) OR Motor) AND Run_Permit;

  (* 3. The lamp shows the motor state. *)
  Run_Lamp := Motor;
END_PROGRAM

CONFIGURATION Config0
  RESOURCE Res0 ON PLC
    TASK task0(INTERVAL := T#20ms, PRIORITY := 0);
    PROGRAM instance0 WITH task0 : main;
  END_RESOURCE
END_CONFIGURATION
