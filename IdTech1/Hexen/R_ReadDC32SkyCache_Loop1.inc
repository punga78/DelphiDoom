{$IFDEF DOUBLESKY}
        LPlw^ := TVideoRoutines.skvideopal[LSrc1^];
{$ELSE}
        LPlw^ := videopal[LSrc1^];
{$ENDIF}
        inc(LPlw);
{$IFNDEF LASTLOOP}
        inc(LFrac, LFracstep);
        if LFrac > FRACUNIT then
        begin
          inc(LSrc1);
{$IFNDEF PRELASTLOOP}
          LFrac := LFrac and $FFFF;
{$ENDIF}
        end;
{$ENDIF}

