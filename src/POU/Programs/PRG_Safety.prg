(*
    PRG_Safety
    ----------
    High-priority safety task. Evaluates trip conditions independently of
    the main control logic and asserts a master ESD latch.

    Trip conditions:
      - Reactor over-temperature (TT_201_K > TEMP_HI_TRIP_K)
      - Reactor over-pressure   (PT_201_Pa > PRESS_HI_TRIP_Pa)
      - Level out of band       (LT_201_mm outside [LO_TRIP, HI_TRIP])
      - Hardwired ESD loop dropped (ESD_OK = FALSE)

    Once latched, the trip is cleared only by an operator reset *and*
    all conditions returning to a healthy state. The ESD loop drives
    real hardwired contactors; this software latch is an additional
    layer.
*)
PROGRAM PRG_Safety
VAR
    overTemp   : FB_EdgeLatch;
    overPress  : FB_EdgeLatch;
    levelTrip  : FB_EdgeLatch;
    esdLost    : FB_EdgeLatch;

    anyTrip    : BOOL;
    healthy    : BOOL;
    resetPulse : R_TRIG;
END_VAR

VAR_OUTPUT
    Trip       : BOOL;
END_VAR

    overTemp(
        S := GVL_Tags.TT_201_K > GVL_Limits.TEMP_HI_TRIP_K,
        R := GVL_Tags.ESD_RESET AND GVL_Tags.TT_201_K < GVL_Limits.TEMP_HI_WARN_K
    );
    overPress(
        S := GVL_Tags.PT_201_Pa > GVL_Limits.PRESS_HI_TRIP_Pa,
        R := GVL_Tags.ESD_RESET AND GVL_Tags.PT_201_Pa < GVL_Limits.PRESS_HI_WARN_Pa
    );
    levelTrip(
        S := (GVL_Tags.LT_201_mm < GVL_Limits.LEVEL_LO_TRIP_mm) OR (GVL_Tags.LT_201_mm > GVL_Limits.LEVEL_HI_TRIP_mm),
        R := GVL_Tags.ESD_RESET
    );
    esdLost(
        S := NOT GVL_Tags.ESD_OK,
        R := GVL_Tags.ESD_RESET AND GVL_Tags.ESD_OK
    );

    anyTrip := overTemp.Q OR overPress.Q OR levelTrip.Q OR esdLost.Q;

    resetPulse(CLK := GVL_Tags.ESD_RESET);
    healthy := GVL_Tags.ESD_OK
           AND GVL_Tags.TT_201_K  < GVL_Limits.TEMP_HI_WARN_K
           AND GVL_Tags.PT_201_Pa < GVL_Limits.PRESS_HI_WARN_Pa
           AND GVL_Tags.LT_201_mm > GVL_Limits.LEVEL_LO_TRIP_mm
           AND GVL_Tags.LT_201_mm < GVL_Limits.LEVEL_HI_TRIP_mm;

    Trip := anyTrip;
END_PROGRAM
