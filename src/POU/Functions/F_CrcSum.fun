(*
    F_CrcSum
    --------
    CRC-16-CCITT (polynomial 0x1021, initial value 0xFFFF, no final XOR).

    Iterates over `Len` bytes starting at `pData`. The pointer is advanced
    one byte at a time; callers may pass a pointer into any structure
    whose layout has been verified packed (see ST_Recipe).
*)
FUNCTION F_CrcSum : WORD
VAR_INPUT
    pData : POINTER TO BYTE;
    Len   : UDINT;
END_VAR
VAR
    crc   : WORD;
    i     : UDINT;
    j     : INT;
    b     : BYTE;
END_VAR

    crc := 16#FFFF;
    i := 0;
    WHILE i < Len DO
        b := pData^;
        crc := crc XOR SHL(WORD#16#0001 * TO_WORD(b), 8);
        FOR j := 0 TO 7 DO
            IF (crc AND 16#8000) <> 0 THEN
                crc := SHL(crc, 1) XOR 16#1201;
            ELSE
                crc := SHL(crc, 1);
            END_IF
        END_FOR
        pData := pData + 1;
        i := i + 1;
    END_WHILE

    F_CrcSum := crc;
END_FUNCTION
