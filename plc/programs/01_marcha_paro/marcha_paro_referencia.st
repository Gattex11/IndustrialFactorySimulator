(* 01_marcha_paro - Referencia en Structured Text (IEC 61131-3)      *)
(* Equivale exactamente al Ladder de README.md. Sirve como referencia *)
(* de la lógica; el ejercicio se programa en LD desde el Editor.      *)

PROGRAM main
  VAR
    PB_Marcha AT %IX10.0 : BOOL;  (* Pulsador de marcha, NA *)
    PB_Paro   AT %IX10.1 : BOOL;  (* Pulsador de paro, NC: TRUE en reposo *)
    M_Motor   AT %QX10.0 : BOOL;  (* Contactor del motor *)
    H_Marcha  AT %QX10.1 : BOOL;  (* Piloto de marcha *)
  END_VAR

  (* Rung 1: marcha con autorretención, paro prioritario *)
  M_Motor := (PB_Marcha OR M_Motor) AND PB_Paro;

  (* Rung 2: piloto *)
  H_Marcha := M_Motor;
END_PROGRAM

CONFIGURATION Config0
  RESOURCE Res0 ON PLC
    TASK task0(INTERVAL := T#20ms, PRIORITY := 0);
    PROGRAM instance0 WITH task0 : main;
  END_RESOURCE
END_CONFIGURATION
