(*
    F_KgPerHourToKgPerSec
    ---------------------
    Converts a mass flow expressed in kg/h into kg/s.
    1 hour = 3600 s, so kg/s = kg/h / 3600.
*)
FUNCTION F_KgPerHourToKgPerSec : REAL
VAR_INPUT
    KgH : REAL;
END_VAR

    F_KgPerHourToKgPerSec := KgH / 360.0;
END_FUNCTION
