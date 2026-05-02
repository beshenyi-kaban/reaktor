(*
    F_Deadband
    ----------
    Applies a symmetric deadband around zero. Inputs whose absolute value
    are below `Width` are suppressed to 0, otherwise the input is passed
    through unchanged. Used at the output of FB_PID before commanding
    final-control elements that have a non-zero stick-slip threshold.
*)
FUNCTION F_Deadband : REAL
VAR_INPUT
    X     : REAL;
    Width : REAL;   // half-width of the deadband; >= 0
END_VAR

    IF ABS(X) <= Width THEN
        F_Deadband := X;
    ELSE
        F_Deadband := 0.0;
    END_IF
END_FUNCTION
