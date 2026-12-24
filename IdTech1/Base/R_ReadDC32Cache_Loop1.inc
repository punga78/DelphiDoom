{$IFDEF DOOM_OR_STRIFE}
        LPlw^ := TVideoRoutines.cvideopal[LSrc1^];
{$ELSE}
        LPlw^ := videopal[LSrc1^];
{$ENDIF}
        inc(LPlw);
{$IFNDEF LASTLOOP}
        inc(LSrc1);
{$ENDIF}
