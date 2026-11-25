(* 01_marcha_paro (versión de simulación)                               *)
(* Igual que marcha_paro_referencia.st, pero además acepta órdenes      *)
(* remotas por Modbus (HMI / Python / MCP) en palabras de memoria:      *)
(*   %MW100 CMD_Marcha : 1 = pulsar marcha                              *)
(*   %MW101 CMD_Paro   : 1 = pulsar paro                                *)
(* El paro físico es NC (TRUE en reposo). Como en el laboratorio no hay *)
(* cableado, SW_Sin_Cableado (%MW102 = 1) simula el NC en reposo.       *)
(* Modbus: %MW100 -> holding register 1124, %MW101 -> 1125, %MW102 -> 1126 *)

PROGRAM main
  VAR
    PB_Marcha       : BOOL;  (* sin %IX: no hay E/S fisicas en Windows *)
    PB_Paro         : BOOL;  (* NC simulado con SW_Sin_Cableado *)
    M_Motor         AT %QX10.0 : BOOL;
    H_Marcha        AT %QX10.1 : BOOL;
    CMD_Marcha      AT %MW100  : INT;
    CMD_Paro        AT %MW101  : INT;
    SW_Sin_Cableado AT %MW102  : INT;
    Paro_OK : BOOL;
  END_VAR

  (* Paro en reposo = NC cerrado (o simulado sin cableado) y sin orden de paro remota *)
  Paro_OK := (PB_Paro OR (SW_Sin_Cableado = 1)) AND (CMD_Paro = 0);

  (* Rung 1: marcha con autorretención, paro prioritario *)
  M_Motor := (PB_Marcha OR (CMD_Marcha = 1) OR M_Motor) AND Paro_OK;

  (* Rung 2: piloto *)
  H_Marcha := M_Motor;
END_PROGRAM

CONFIGURATION Config0
  RESOURCE Res0 ON PLC
    TASK task0(INTERVAL := T#20ms, PRIORITY := 0);
    PROGRAM instance0 WITH task0 : main;
  END_RESOURCE
END_CONFIGURATION
