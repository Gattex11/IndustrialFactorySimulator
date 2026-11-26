PROGRAM main
  VAR
    PB_Start : BOOL;              (* Physical start push button (NO). No address: no physical inputs on Windows. Real HW: %IX *)
    PB_Stop : BOOL;               (* Physical stop push button. Lab: NO, TRUE = pressed. Real machine: NC wired (fail-safe) *)
    CMD_Start AT %MW100 : INT;    (* Remote start command (Godot/MCP/gateway): 1 = start *)
    CMD_Stop AT %MW101 : INT;     (* Remote stop command (Godot/MCP/gateway): 1 = stop *)
    Motor AT %QX10.0 : BOOL;      (* Conveyor motor output *)
    Run_Lamp AT %QX10.1 : BOOL;   (* Green running lamp *)
    Run_Permit AT %QX10.2 : BOOL; (* TRUE while no stop is active. Published to the HMI *)
  END_VAR

(* MISSION 01-A - FROM SCRATCH
   Write the start/stop logic of the conveyor:
   - Run_Permit must be TRUE only while no stop (physical or remote) is active.
   - Motor starts with PB_Start OR CMD_Start = 1, keeps running after the
     button is released (seal-in) and stops with any stop (stop wins).
   - Run_Lamp shows the real motor state.
   Edit below, then Upload. *)

Run_Permit := FALSE;   (* TODO *)
Motor := FALSE;        (* TODO *)
Run_Lamp := FALSE;     (* TODO *)

END_PROGRAM
