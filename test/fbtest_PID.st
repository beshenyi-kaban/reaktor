(*
    fbtest_PID
    ----------
    Stand-alone harness for FB_PID. Drives a first-order plant model
    in software and verifies the controller drives the simulated PV
    to the SP without sustained offset.

    Run as a stand-alone PROGRAM in a 10 ms cyclic task. The plant gain
    is 1.5 with a 30 s time constant; the integrator should null the
    offset within ~3 minutes for the default tuning.
*)
PROGRAM fbtest_PID
VAR
    pid    : FB_PID;
    pv     : REAL := 25.0;
    sp     : REAL := 60.0;
    plantK : REAL := 1.5;
    plantTau : REAL := 30.0;
    dt_ms  : UDINT := 10;
    dt     : REAL;
    tune   : ST_PIDParams := (Kp:=1.2, Ti:=20.0, Td:=2.0, OutMin:=0.0, OutMax:=100.0, DAlpha:=0.2);

    // pass/fail criteria
    elapsedMs : UDINT;
    passOffset : BOOL;
END_VAR
    dt := TO_REAL(dt_ms) * 0.001;

    pid(SP:=sp, PV:=pv, MAN:=FALSE, ManSP:=0.0, Reset:=FALSE, dt_ms:=dt_ms, Params:=tune);

    // First-order plant: tau * dPV/dt + PV = K * u
    pv := pv + ((plantK * pid.OUT - pv) / plantTau) * dt;

    elapsedMs := elapsedMs + dt_ms;
    IF elapsedMs > 180000 THEN
        passOffset := ABS(sp - pv) < 0.5;
    END_IF
END_PROGRAM
