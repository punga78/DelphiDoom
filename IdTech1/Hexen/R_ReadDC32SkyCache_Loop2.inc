        LPlw^ := LTbl[LSrc1^, LSrc2^];
        inc(LPlw);
{$IFNDEF LASTLOOP}
        inc(LFrac, LFracstep);
        if LFrac > FRACUNIT then
        begin
          inc(LSrc1);
          inc(LSrc2);
{$IFNDEF PRELASTLOOP}
          LFrac := LFrac and $FFFF;
{$ENDIF}
        end;
{$ENDIF}

