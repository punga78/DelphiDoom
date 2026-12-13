        LColor2 := LTarget^;

        // Color averaging
        LRed2 := LColor2;
        LGreen2 := LColor2 shr 8;
        LBlue2 := LColor2 shr 16;

        LRed := (LScaled[LRed2] + LRedBase) shr FRACBITS;
        LGreen := (LScaled[LGreen2] + LGreenBase) shr FRACBITS;
        LBlue := (LScaled[LBlue2] + LBlueBase) and $FF0000;

        LTable^ := LRed + LGreen shl 8 + LBlue;

        inc(LTable);
{$IFNDEF LASTLOOP}
        inc(LTarget);
{$ENDIF}

