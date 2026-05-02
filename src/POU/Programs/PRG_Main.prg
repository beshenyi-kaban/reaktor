(*
    PRG_Main
    --------
    Top-level cyclic program. Executes once per MAIN task tick (10 ms by
    default). Order of operations:

       1. Acquire raw I/O and convert to engineering units
       2. Execute safety checks (PRG_Safety runs in its own task)
       3. Execute recipe sequencer
       4. Execute control loops (cascade temp, dosing, agitator)
       5. Drive outputs back to I/O

    Cycle-time bookkeeping is performed using the system tick `T_PLC_MS`,
    a CODESYS-provided UDINT that increments every millisecond.
*)
PROGRAM PRG_Main
VAR
    lastTickMs   : UDINT;
    nowMs        : UDINT;

    // Sub-blocks
    recipeExec   : FB_RecipeExec;
    tempCascade  : FB_TempCascade;
    feedAPump    : FB_DosePump;
    feedATotal   : FB_Totalizer;
    feedBPump    : FB_DosePump;
    feedBTotal   : FB_Totalizer;
    agiPid       : FB_PID;

    // Loaded recipe
    activeRecipe : ST_Recipe;

    // Operator panel
    opStart, opHold, opResume, opAbort : BOOL;

    // Tuning
    outerPid : ST_PIDParams := (Kp:=4.0, Ti:=120.0, Td:=20.0, OutMin:=-20.0, OutMax:=110.0, DAlpha:=0.15);
    innerPid : ST_PIDParams := (Kp:=2.0, Ti:=15.0,  Td:=0.0,  OutMin:=0.0,   OutMax:=100.0, DAlpha:=0.2);
    agiTune  : ST_PIDParams := (Kp:=0.8, Ti:=2.5,   Td:=0.0,  OutMin:=0.0,   OutMax:=100.0, DAlpha:=0.2);

    // Convenience
    interlockBits : DWORD;
END_VAR

(* --- 1. I/O scaling --- *)
GVL_Tags.TT_201_K   := F_LinearScale(GVL_Tags.TT_201, 0, TO_INT(GVL_Limits.RAW_FS), GVL_Limits.TEMP_RAW_LO_K, GVL_Limits.TEMP_RAW_HI_K);
GVL_Tags.TT_202_K   := F_LinearScale(GVL_Tags.TT_202, 0, TO_INT(GVL_Limits.RAW_FS), GVL_Limits.TEMP_RAW_LO_K, GVL_Limits.TEMP_RAW_HI_K);
GVL_Tags.TT_203_K   := F_LinearScale(GVL_Tags.TT_203, 0, TO_INT(GVL_Limits.RAW_FS), GVL_Limits.TEMP_RAW_LO_K, GVL_Limits.TEMP_RAW_HI_K);
GVL_Tags.PT_201_Pa  := F_LinearScale(GVL_Tags.PT_201, 0, TO_INT(GVL_Limits.RAW_FS), GVL_Limits.PRESS_RAW_LO_Pa, GVL_Limits.PRESS_RAW_HI_Pa);
GVL_Tags.LT_201_mm  := F_LinearScale(GVL_Tags.LT_201, 0, TO_INT(GVL_Limits.RAW_FS), GVL_Limits.LEVEL_RAW_LO_mm, GVL_Limits.LEVEL_RAW_HI_mm);

GVL_Tags.FT_301_kgs := F_KgPerHourToKgPerSec(F_LinearScale(GVL_Tags.FT_301, 0, TO_INT(GVL_Limits.RAW_FS), GVL_Limits.FLOW_RAW_LO_KGH, GVL_Limits.FLOW_RAW_HI_KGH));
GVL_Tags.FT_302_kgs := F_KgPerHourToKgPerSec(F_LinearScale(GVL_Tags.FT_302, 0, TO_INT(GVL_Limits.RAW_FS), GVL_Limits.FLOW_RAW_LO_KGH, GVL_Limits.FLOW_RAW_HI_KGH));
GVL_Tags.AGI_201_RPM:= F_LinearScale(GVL_Tags.AGI_201, 0, TO_INT(GVL_Limits.RAW_FS), GVL_Limits.AGI_RAW_LO_RPM, GVL_Limits.AGI_RAW_HI_RPM);

(* --- 2. Cycle bookkeeping --- *)
nowMs := T_PLC_MS();
GVL_Tags.CycleMs := nowMs - lastTickMs;
lastTickMs := nowMs;

(* --- 3. Recipe sequencer --- *)
recipeExec(
    Recipe        := activeRecipe,
    Start         := opStart,
    Hold          := opHold,
    Resume        := opResume,
    Abort         := opAbort,
    InterlockBits := interlockBits,
    NowMs         := nowMs
);

(* --- 4. Control loops --- *)
tempCascade(
    BodySP_K       := recipeExec.TempSP_K,
    BodyT_K        := GVL_Tags.TT_201_K,
    JacketT_C      := GVL_Tags.TT_202_K - 273.15,
    Auto           := recipeExec.State = E_PhaseState.RUNNING,
    ManValvePct    := 0.0,
    dt_ms          := GVL_Tags.CycleMs,
    Outer          := outerPid,
    Inner          := innerPid,
    JacketSP_Min_C := -10.0,
    JacketSP_Max_C := 95.0
);

feedAPump(
    SP_kgs         := recipeExec.DoseTarget_kg / 60.0,    (* 1-minute notional dose ramp *)
    PV_kgs         := GVL_Tags.FT_301_kgs,
    Enable         := recipeExec.State = E_PhaseState.RUNNING,
    NominalKgsAt100:= 0.4,
    dt_ms          := GVL_Tags.CycleMs
);

feedATotal(
    Flow_kgs := GVL_Tags.FT_301_kgs,
    Enable   := recipeExec.State = E_PhaseState.RUNNING,
    Reset    := recipeExec.PhaseIdx = 1,
    dt_ms    := GVL_Tags.CycleMs
);

agiPid(
    SP    := recipeExec.AgitatorSP,
    PV    := GVL_Tags.AGI_201_RPM,
    MAN   := NOT GVL_Tags.AGI_RUN_FB,
    ManSP := 0.0,
    Reset := FALSE,
    dt_ms := GVL_Tags.CycleMs,
    Params:= agiTune
);

(* --- 5. Drive outputs --- *)
GVL_Tags.FCV_301_OUT := REAL_TO_INT(tempCascade.ValvePct * GVL_Limits.RAW_FS / 100.0);
GVL_Tags.FCV_302_OUT := REAL_TO_INT(feedAPump.SpeedPct   * GVL_Limits.RAW_FS / 100.0);
GVL_Tags.AGI_201_SP  := REAL_TO_INT(agiPid.OUT           * GVL_Limits.RAW_FS / 100.0);
END_PROGRAM
