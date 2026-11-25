PROGRAM main
  VAR
    PB_Marcha : BOOL;  (* sin %IX: en Windows no hay E/S fisicas que lo produzcan *)
    PB_Paro : BOOL;    (* idem; se simula con SW_Sin_Cableado *)
    M_Motor AT %QX10.0 : BOOL;
    H_Marcha AT %QX10.1 : BOOL;
    CMD_Marcha AT %MW100 : INT;
    CMD_Paro AT %MW101 : INT;
    SW_Sin_Cableado AT %MW102 : INT;
    Paro_OK : BOOL;
  END_VAR

(* Paro en reposo = NC cerrado (o simulado sin cableado) y sin orden de paro remota *)
Paro_OK := (PB_Paro OR (SW_Sin_Cableado = 1)) AND (CMD_Paro = 0);

(* Marcha con autorretencion, paro prioritario *)
M_Motor := (PB_Marcha OR (CMD_Marcha = 1) OR M_Motor) AND Paro_OK;

(* Piloto *)
H_Marcha := M_Motor;

END_PROGRAM