(* 02_start_warning - Conveyor start with a 3 s warning (TON timer)     *)
(* Same logic as editor_project/pous/programs/main.st, plus the         *)
(* CONFIGURATION block so it can be compiled standalone (MCP upload).   *)

PROGRAM main
  VAR
    (* PB_ = physical push buttons (no address: no physical inputs on Windows; real HW: %IX) *)
    PB_Start      : BOOL;             (* Physical start push button (NO) *)
    PB_Stop       : BOOL;             (* Physical stop push button. Lab: NO; real machine: NC wired (fail-safe) *)
    (* CMD_ = remote commands written over Modbus (%MW can be written, %IX cannot) *)
    CMD_Start     AT %MW100 : INT;    (* Remote start command: 1 = start *)
    CMD_Stop      AT %MW101 : INT;    (* Remote stop command: 1 = stop *)

    Motor         AT %QX10.0 : BOOL;  (* Conveyor motor output *)
    Run_Lamp      AT %QX10.1 : BOOL;  (* Green running lamp *)
    Run_Permit    AT %QX10.2 : BOOL;  (* TRUE while no stop is active *)
    Warning_Horn  AT %QX10.3 : BOOL;  (* Orange beacon + horn: "the belt is about to start!" *)
    Warning_ET_ms AT %MW110 : INT;    (* Elapsed warning time in ms, for the HMI countdown *)

    Start_Request : BOOL;             (* Latched start request, waiting for the warning to finish *)
    T_Warning     : TON;              (* Start warning timer: 3 s *)
  END_VAR

  (* 1. Permit: no physical stop and no remote stop. *)
  Run_Permit := NOT PB_Stop AND (CMD_Stop = 0);

  (* 2. Start request: latched when start is pressed and the motor is not
        running yet. Stop cancels it (also during the warning). *)
  Start_Request := (PB_Start OR (CMD_Start = 1) OR Start_Request) AND Run_Permit AND NOT Motor;

  (* 3. Warning timer: counts while there is a request. After 3 s, Q = TRUE.
        If the request drops (stop), the timer resets to 0. *)
  T_Warning(IN := Start_Request, PT := T#3s);

  (* 4. Motor: starts when the warning has finished, then seal-in.
        Stop has priority; no automatic restart after a stop. *)
  Motor := (T_Warning.Q OR Motor) AND Run_Permit;

  (* 5. Signals for the operator / HMI. *)
  Warning_Horn := Start_Request AND NOT Motor;
  Warning_ET_ms := TIME_TO_INT(T_Warning.ET);
  Run_Lamp := Motor;
END_PROGRAM

CONFIGURATION Config0
  RESOURCE Res0 ON PLC
    TASK task0(INTERVAL := T#20ms, PRIORITY := 0);
    PROGRAM instance0 WITH task0 : main;
  END_RESOURCE
END_CONFIGURATION
