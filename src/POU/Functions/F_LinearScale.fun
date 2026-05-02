(*
    F_LinearScale
    -------------
    Linearly scales a raw integer reading (typ. 0..27648 from a Siemens-style
    analog input, but any range is permitted) into engineering units.

        out = EngLo + (Raw - RawLo) * (EngHi - EngLo) / (RawHi - RawLo)

    The function is total: if RawHi = RawLo it returns EngLo to avoid a
    division by zero.
*)
FUNCTION F_LinearScale : REAL
VAR_INPUT
    Raw    : INT;
    RawLo  : INT;
    RawHi  : INT;
    EngLo  : REAL;
    EngHi  : REAL;
END_VAR
VAR
    span   : INT;
    num    : INT;
END_VAR

    span := RawHi - RawLo;
    IF span = 0 THEN
        F_LinearScale := EngLo;
        RETURN;
    END_IF

    // Compute numerator in integer space first to keep the result deterministic
    // across runtimes that promote mixed-type expressions differently.
    num := (Raw - RawLo) * INT#1;
    F_LinearScale := EngLo + (TO_REAL(num) / TO_REAL(span)) * (EngHi - EngLo);
END_FUNCTION
