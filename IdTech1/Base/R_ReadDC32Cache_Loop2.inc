        LPlw^ := LTbl[LSrc1^, LSrc2^];
        inc(LPlw);
{$IFNDEF LASTLOOP}
        inc(LSrc1);
        inc(LSrc2);
{$ENDIF}

