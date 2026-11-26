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

(* MISSION 01-B - FIND THE BUG
   Operators complain: "the belt only runs while I keep START pressed".
   Find the bug, fix it and Upload. *)

(* 1. Permit: no physical stop and no remote stop *)
Run_Permit := NOT PB_Stop AND (CMD_Stop = 0);

(* 2. Motor *)
Motor := (PB_Start OR (CMD_Start = 1) OR Motor) AND Run_Permit;

(* 3. The lamp shows the motor state *)
Run_Lamp := Motor;

END_PROGRAM