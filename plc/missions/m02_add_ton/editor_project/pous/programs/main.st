PROGRAM main
  VAR
    PB_Start : BOOL;              (* Physical start push button (NO). No address: no physical inputs on Windows. Real HW: %IX *)
    PB_Stop : BOOL;               (* Physical stop push button. Lab: NO, TRUE = pressed. Real machine: NC wired (fail-safe) *)
    CMD_Start AT %MW100 : INT;    (* Remote start command (Godot/MCP/gateway): 1 = start *)
    CMD_Stop AT %MW101 : INT;     (* Remote stop command (Godot/MCP/gateway): 1 = stop *)
    Motor AT %QX10.0 : BOOL;      (* Conveyor motor output *)
    Run_Lamp AT %QX10.1 : BOOL;   (* Green running lamp *)
    Run_Permit AT %QX10.2 : BOOL; (* TRUE while no stop is active. Published to the HMI *)
    Warning_Horn AT %QX10.3 : BOOL;  (* Orange beacon + horn: the belt is about to start *)
    Warning_ET_ms AT %MW110 : INT;    (* Elapsed warning time in ms, for the HMI countdown *)
    Start_Request : BOOL;             (* Latched start request, waiting for the warning to finish *)
    T_Warning : TON;                  (* Start warning timer: 3 s *)
  END_VAR

(* MISSION 02 - ADD THE START WARNING (TON)
   New safety rule: before the belt moves, the orange beacon must warn
   for 3 seconds. STOP during the warning cancels the start.
   The variables are already declared. Change the logic and Upload. *)

(* 1. Permit *)
Run_Permit := NOT PB_Stop AND (CMD_Stop = 0);

(* 2. TODO: latch Start_Request instead of starting the motor directly *)

(* 3. TODO: call the timer T_Warning(IN := ..., PT := T#3s) *)

(* 4. Motor: today it starts immediately. TODO: start it with T_Warning.Q *)
Motor := (PB_Start OR (CMD_Start = 1) OR Motor) AND Run_Permit;

(* 5. Signals *)
Warning_Horn := FALSE;   (* TODO *)
Warning_ET_ms := TIME_TO_INT(T_Warning.ET);
Run_Lamp := Motor;

END_PROGRAM
