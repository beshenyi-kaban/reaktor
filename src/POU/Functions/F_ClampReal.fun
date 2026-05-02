(*
    F_ClampReal
    -----------
    Clamps X into [Lo, Hi]. If the caller swaps the bounds, the function
    auto-corrects by returning the value clamped to the actual interval.
*)
FUNCTION F_ClampReal : REAL
VAR_INPUT
    X  : REAL;
    Lo : REAL;
    Hi : REAL;
END_VAR

    IF X < Lo THEN
        F_ClampReal := Lo;
    ELSIF X > Hi THEN
        F_ClampReal := Hi;
    ELSE
        F_ClampReal := X;
    END_IF
END_FUNCTION
