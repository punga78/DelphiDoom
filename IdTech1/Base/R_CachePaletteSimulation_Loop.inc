          LC := LPlw^;
          {$IFDEF TRANSPARENCYNEEDED}
          if LC <> 0 then // JVAL: color $000000 is transparent index
          begin
          {$ENDIF}
            LR2 := LC;
            LG2 := LC shr 8;
            LB2 := LC shr 16;
            LR := LR1 + LR2;
            if LR > 255 then
              LR := 255
            {$IFDEF USEGAMMA}
            else
              LR := LCurgamma[LR];
            {$ELSE};{$ENDIF}
            LG := LG1 + LG2;
            if LG > 255 then
              LG := 255
            {$IFDEF USEGAMMA}
            else
              LG := LCurgamma[LG];
            {$ELSE};{$ENDIF}
            LB := LB1 + LB2;
            if LB > 255 then
              LPlw^ := LR + LG shl 8 + $FF0000
            else
            {$IFDEF USEGAMMA}
              LPlw^ := LR + LG shl 8 + LCurgamma[LB] shl 16;
            {$ELSE}
              LPlw^ := LR + LG shl 8 + LB shl 16;
            {$ENDIF}
          {$IFDEF TRANSPARENCYNEEDED}
          end;
          {$ENDIF}
          inc(LPlw);

