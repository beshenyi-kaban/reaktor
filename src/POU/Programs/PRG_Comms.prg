(*
    PRG_Comms
    ---------
    Modbus / TCP slave-side glue. Maps internal engineering values onto
    holding registers (function 03) and accepts recipe uploads via writes
    to the recipe staging buffer (function 16).

    Register map (all values MSB first):
      40001..40002  TT_201_K   (REAL, IEEE-754, big endian)
      40003..40004  PT_201_Pa  (REAL)
      40005..40006  LT_201_mm  (REAL)
      40007..40008  FT_301_kgs (REAL)
      40009..40010  FT_302_kgs (REAL)
      40011..40012  AGI_201_RPM (REAL)
      40013         RecipeExec.State           (INT)
      40014         RecipeExec.PhaseIdx        (INT)
      40015..40050  reserved
      40051..       Staged ST_Recipe binary image

    The staged recipe is committed when the operator writes the literal
    word 0xC0DE into register 40050. The CRC of the staged image is then
    verified against the trailing CRC word; on success the recipe is
    copied into the active slot.
*)
PROGRAM PRG_Comms
VAR_INPUT
    StateIn    : INT;
    PhaseIdxIn : INT;
END_VAR
VAR
    holdings   : ARRAY[1..512] OF WORD;

    rWord      : WORD;
    pStaged    : POINTER TO ST_Recipe;
    crc        : WORD;
    commit     : BOOL;
END_VAR

    // --- Publish process values ---
    PackReal(40001, GVL_Tags.TT_201_K);
    PackReal(40003, GVL_Tags.PT_201_Pa);
    PackReal(40005, GVL_Tags.LT_201_mm);
    PackReal(40007, GVL_Tags.FT_301_kgs);
    PackReal(40009, GVL_Tags.FT_302_kgs);
    PackReal(40011, GVL_Tags.AGI_201_RPM);
    holdings[13] := WORD#16#0000 OR INT_TO_WORD(StateIn);
    holdings[14] := INT_TO_WORD(PhaseIdxIn);

    // --- Recipe commit handshake ---
    rWord := holdings[50];
    commit := (rWord = 16#C0DE);
    IF commit THEN
        pStaged := ADR(holdings[51]);
        crc := F_CrcSum(ADR(pStaged^.Phases), TO_UDINT(SIZEOF(pStaged^.Phases)));
        IF crc = pStaged^.Crc16 THEN
            // Atomic copy via memcpy intrinsic (compiler-provided).
            MEMCPY(ADR(PRG_Main.activeRecipe), pStaged, TO_UDINT(SIZEOF(ST_Recipe)));
        END_IF
        // Clear handshake regardless of validity.
        holdings[50] := 16#0000;
    END_IF
END_PROGRAM


METHOD PackReal : BOOL
VAR_INPUT
    RegBase : UDINT;     // 4xxxx address
    Value   : REAL;
END_VAR
VAR
    p       : POINTER TO BYTE;
    idx     : UDINT;
    hi, lo  : WORD;
    raw     : DWORD;
END_VAR
    idx := RegBase - 40000;
    p := ADR(Value);
    raw := DWORD#0
         OR SHL(TO_DWORD(p[0]), 24)
         OR SHL(TO_DWORD(p[1]), 16)
         OR SHL(TO_DWORD(p[2]),  8)
         OR     TO_DWORD(p[3]);

    hi := DWORD_TO_WORD(SHR(raw, 16));
    lo := DWORD_TO_WORD(raw AND 16#0000_FFFF);

    PRG_Comms.holdings[idx]     := lo;
    PRG_Comms.holdings[idx + 1] := hi;
    PackReal := TRUE;
END_METHOD
