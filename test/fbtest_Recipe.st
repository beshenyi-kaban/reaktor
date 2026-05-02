(*
    fbtest_Recipe
    -------------
    Builds a 3-phase recipe in code, computes the CRC, and runs the
    executor through to COMPLETE. Useful as a smoke test on a target
    runtime where the HMI is not yet connected.
*)
PROGRAM fbtest_Recipe
VAR
    rcp     : ST_Recipe;
    exec    : FB_RecipeExec;
    nowMs   : UDINT;
    started : BOOL;
END_VAR
    nowMs := nowMs + 10;

    IF NOT started THEN
        rcp.Id := 16#0000_0001;
        rcp.Name := 'SMOKE-1';
        rcp.Version := 1;
        rcp.NumPhases := 3;

        rcp.Phases[1].Name := 'CHARGE';
        rcp.Phases[1].TransitionMode := 0;
        rcp.Phases[1].Duration := T#5s;
        rcp.Phases[1].TempSP_K := 298.15;

        rcp.Phases[2].Name := 'HEAT';
        rcp.Phases[2].TransitionMode := 1;
        rcp.Phases[2].Target := 333.15;
        rcp.Phases[2].Tolerance := 0.5;
        rcp.Phases[2].TempSP_K := 333.15;

        rcp.Phases[3].Name := 'HOLD';
        rcp.Phases[3].TransitionMode := 0;
        rcp.Phases[3].Duration := T#10s;
        rcp.Phases[3].TempSP_K := 333.15;

        rcp.Crc16 := F_CrcSum(ADR(rcp.Phases), TO_UDINT(SIZEOF(rcp.Phases)));
        started := TRUE;
    END_IF

    exec(Recipe := rcp, Start := TRUE, Hold := FALSE, Resume := FALSE, Abort := FALSE,
         InterlockBits := 16#0, NowMs := nowMs);
END_PROGRAM
