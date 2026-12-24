      // Current texture index in u,v.
{$IFDEF FPC}
{$IFDEF SCALE64x64}
{$IFDEF RIPPLE}
      LSpot := ((Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      LSpot := TDelphiRoutines._SHR(LYfrac, 10) and (4032) + TDelphiRoutines._SHR(LXfrac, FRACBITS) and 63;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE128x128}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 2 * LRpl[(Cardinal(LXfrac) shr 17) and 127]) shr 9) and (16256) or
              (Cardinal(LXfrac + 2 * LRpl[(Cardinal(LYfrac) shr 17) and 127]) shr FRACBITS) and 127;
{$ELSE}
      LSpot := TDelphiRoutines._SHR(LYfrac, 9) and (16256) + TDelphiRoutines._SHR(LXfrac, FRACBITS) and 127;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE256x256}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 4 * LRpl[(Cardinal(LXfrac) shr 18) and 127]) shr 8) and (65280) or
              (Cardinal(LXfrac + 4 * LRpl[(Cardinal(LYfrac) shr 18) and 127]) shr FRACBITS) and 255;
{$ELSE}
      LSpot := TDelphiRoutines._SHR(LYfrac, 8) and (65280) + TDelphiRoutines._SHR(LXfrac, FRACBITS) and 255;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE512x512}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 8 * LRpl[(Cardinal(LXfrac) shr 19) and 127]) shr 7) and (261632) or
              (Cardinal(LXfrac + 8 * LRpl[(Cardinal(LYfrac) shr 19) and 127]) shr FRACBITS) and 511;
{$ELSE}
      LSpot := TDelphiRoutines._SHR(LYfrac, 7) and (261632) + TDelphiRoutines._SHR(LXfrac, FRACBITS) and 511;
{$ENDIF}
{$ENDIF}
{$ELSE}
{$IFDEF SCALE64x64}
{$IFDEF RIPPLE}
      LSpot := ((Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 10) and (4032) or (Cardinal(LXfrac) shr FRACBITS) and 63;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE128x128}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 2 * LRpl[(Cardinal(LXfrac) shr 17) and 127]) shr 9) and (16256) or
              (Cardinal(LXfrac + 2 * LRpl[(Cardinal(LYfrac) shr 17) and 127]) shr FRACBITS) and 127;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 9) and (16256) or (Cardinal(LXfrac) shr FRACBITS) and 127;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE256x256}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 4 * LRpl[(Cardinal(LXfrac) shr 18) and 127]) shr 8) and (65280) or
              (Cardinal(LXfrac + 4 * LRpl[(Cardinal(LYfrac) shr 18) and 127]) shr FRACBITS) and 255;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 8) and (65280) or (Cardinal(LXfrac) shr FRACBITS) and 255;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE512x512}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 8 * LRpl[(Cardinal(LXfrac) shr 19) and 127]) shr 7) and (261632) or
              (Cardinal(LXfrac + 8 * LRpl[(Cardinal(LYfrac) shr 19) and 127]) shr FRACBITS) and 511;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 7) and (261632) or (Cardinal(LXfrac) shr FRACBITS) and 511;
{$ENDIF}
{$ENDIF}
{$ENDIF}

      // Lookup pixel from flat texture tile,
      //  transformed using light of ds_lightlevel
      LC := TRendererSpan32Registers.ds_source32[LSpot];
      PLongWordArray(LDestl)[0] := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];

      // Next step in u,v.
      LXfrac := LXfrac + LXstep;
      LYfrac := LYfrac + LYstep;

      // Current texture index in u,v.
{$IFDEF FPC}
{$IFDEF SCALE64x64}
{$IFDEF RIPPLE}
      LSpot := ((Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      LSpot := TDelphiRoutines._SHR(LYfrac, 10) and (4032) + TDelphiRoutines._SHR(LXfrac, FRACBITS) and 63;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE128x128}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 2 * LRpl[(Cardinal(LXfrac) shr 17) and 127]) shr 9) and (16256) or
              (Cardinal(LXfrac + 2 * LRpl[(Cardinal(LYfrac) shr 17) and 127]) shr FRACBITS) and 127;
{$ELSE}
      LSpot := TDelphiRoutines._SHR(LYfrac, 9) and (16256) + TDelphiRoutines._SHR(LXfrac, FRACBITS) and 127;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE256x256}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 4 * LRpl[(Cardinal(LXfrac) shr 18) and 127]) shr 8) and (65280) or
              (Cardinal(LXfrac + 4 * LRpl[(Cardinal(LYfrac) shr 18) and 127]) shr FRACBITS) and 255;
{$ELSE}
      LSpot := TDelphiRoutines._SHR(LYfrac, 8) and (65280) + TDelphiRoutines._SHR(LXfrac, FRACBITS) and 255;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE512x512}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 8 * LRpl[(Cardinal(LXfrac) shr 19) and 127]) shr 7) and (261632) or
              (Cardinal(LXfrac + 8 * LRpl[(Cardinal(LYfrac) shr 19) and 127]) shr FRACBITS) and 511;
{$ELSE}
      LSpot := TDelphiRoutines._SHR(LYfrac, 7) and (261632) + TDelphiRoutines._SHR(LXfrac, FRACBITS) and 511;
{$ENDIF}
{$ENDIF}
{$ELSE}
{$IFDEF SCALE64x64}
{$IFDEF RIPPLE}
      LSpot := ((Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 10) and (4032) or (Cardinal(LXfrac) shr FRACBITS) and 63;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE128x128}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 2 * LRpl[(Cardinal(LXfrac) shr 17) and 127]) shr 9) and (16256) or
              (Cardinal(LXfrac + 2 * LRpl[(Cardinal(LYfrac) shr 17) and 127]) shr FRACBITS) and 127;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 9) and (16256) or (Cardinal(LXfrac) shr FRACBITS) and 127;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE256x256}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 4 * LRpl[(Cardinal(LXfrac) shr 18) and 127]) shr 8) and (65280) or
              (Cardinal(LXfrac + 4 * LRpl[(Cardinal(LYfrac) shr 18) and 127]) shr FRACBITS) and 255;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 8) and (65280) or (Cardinal(LXfrac) shr FRACBITS) and 255;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE512x512}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 8 * LRpl[(Cardinal(LXfrac) shr 19) and 127]) shr 7) and (261632) or
              (Cardinal(LXfrac + 8 * LRpl[(Cardinal(LYfrac) shr 19) and 127]) shr FRACBITS) and 511;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 7) and (261632) or (Cardinal(LXfrac) shr FRACBITS) and 511;
{$ENDIF}
{$ENDIF}
{$ENDIF}

      // Lookup pixel from flat texture tile,
      //  transformed using light of ds_lightlevel
      LC := TRendererSpan32Registers.ds_source32[LSpot];
      PLongWordArray(LDestl)[1] := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];

      // Next step in u,v.
      LXfrac := LXfrac + LXstep;
      LYfrac := LYfrac + LYstep;

      // Current texture index in u,v.
{$IFDEF FPC}
{$IFDEF SCALE64x64}
{$IFDEF RIPPLE}
      LSpot := ((Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      LSpot := TDelphiRoutines._SHR(LYfrac, 10) and (4032) + TDelphiRoutines._SHR(LXfrac, FRACBITS) and 63;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE128x128}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 2 * LRpl[(Cardinal(LXfrac) shr 17) and 127]) shr 9) and (16256) or
              (Cardinal(LXfrac + 2 * LRpl[(Cardinal(LYfrac) shr 17) and 127]) shr FRACBITS) and 127;
{$ELSE}
      LSpot := TDelphiRoutines._SHR(LYfrac, 9) and (16256) + TDelphiRoutines._SHR(LXfrac, FRACBITS) and 127;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE256x256}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 4 * LRpl[(Cardinal(LXfrac) shr 18) and 127]) shr 8) and (65280) or
              (Cardinal(LXfrac + 4 * LRpl[(Cardinal(LYfrac) shr 18) and 127]) shr FRACBITS) and 255;
{$ELSE}
      LSpot := TDelphiRoutines._SHR(LYfrac, 8) and (65280) + TDelphiRoutines._SHR(LXfrac, FRACBITS) and 255;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE512x512}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 8 * LRpl[(Cardinal(LXfrac) shr 19) and 127]) shr 7) and (261632) or
              (Cardinal(LXfrac + 8 * LRpl[(Cardinal(LYfrac) shr 19) and 127]) shr FRACBITS) and 511;
{$ELSE}
      LSpot := TDelphiRoutines._SHR(LYfrac, 7) and (261632) + TDelphiRoutines._SHR(LXfrac, FRACBITS) and 511;
{$ENDIF}
{$ENDIF}
{$ELSE}
{$IFDEF SCALE64x64}
{$IFDEF RIPPLE}
      LSpot := ((Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 10) and (4032) or (Cardinal(LXfrac) shr FRACBITS) and 63;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE128x128}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 2 * LRpl[(Cardinal(LXfrac) shr 17) and 127]) shr 9) and (16256) or
              (Cardinal(LXfrac + 2 * LRpl[(Cardinal(LYfrac) shr 17) and 127]) shr FRACBITS) and 127;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 9) and (16256) or (Cardinal(LXfrac) shr FRACBITS) and 127;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE256x256}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 4 * LRpl[(Cardinal(LXfrac) shr 18) and 127]) shr 8) and (65280) or
              (Cardinal(LXfrac + 4 * LRpl[(Cardinal(LYfrac) shr 18) and 127]) shr FRACBITS) and 255;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 8) and (65280) or (Cardinal(LXfrac) shr FRACBITS) and 255;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE512x512}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 8 * LRpl[(Cardinal(LXfrac) shr 19) and 127]) shr 7) and (261632) or
              (Cardinal(LXfrac + 8 * LRpl[(Cardinal(LYfrac) shr 19) and 127]) shr FRACBITS) and 511;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 7) and (261632) or (Cardinal(LXfrac) shr FRACBITS) and 511;
{$ENDIF}
{$ENDIF}
{$ENDIF}

      // Lookup pixel from flat texture tile,
      //  transformed using light of ds_lightlevel
      LC := TRendererSpan32Registers.ds_source32[LSpot];
      PLongWordArray(LDestl)[2] := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];

      // Next step in u,v.
      LXfrac := LXfrac + LXstep;
      LYfrac := LYfrac + LYstep;

      // Current texture index in u,v.
{$IFDEF FPC}
{$IFDEF SCALE64x64}
{$IFDEF RIPPLE}
      LSpot := ((Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      LSpot := TDelphiRoutines._SHR(LYfrac, 10) and (4032) + TDelphiRoutines._SHR(LXfrac, FRACBITS) and 63;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE128x128}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 2 * LRpl[(Cardinal(LXfrac) shr 17) and 127]) shr 9) and (16256) or
              (Cardinal(LXfrac + 2 * LRpl[(Cardinal(LYfrac) shr 17) and 127]) shr FRACBITS) and 127;
{$ELSE}
      LSpot := TDelphiRoutines._SHR(LYfrac, 9) and (16256) + TDelphiRoutines._SHR(LXfrac, FRACBITS) and 127;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE256x256}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 4 * LRpl[(Cardinal(LXfrac) shr 18) and 127]) shr 8) and (65280) or
              (Cardinal(LXfrac + 4 * LRpl[(Cardinal(LYfrac) shr 18) and 127]) shr FRACBITS) and 255;
{$ELSE}
      LSpot := TDelphiRoutines._SHR(LYfrac, 8) and (65280) + TDelphiRoutines._SHR(LXfrac, FRACBITS) and 255;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE512x512}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 8 * LRpl[(Cardinal(LXfrac) shr 19) and 127]) shr 7) and (261632) or
              (Cardinal(LXfrac + 8 * LRpl[(Cardinal(LYfrac) shr 19) and 127]) shr FRACBITS) and 511;
{$ELSE}
      LSpot := TDelphiRoutines._SHR(LYfrac, 7) and (261632) + TDelphiRoutines._SHR(LXfrac, FRACBITS) and 511;
{$ENDIF}
{$ENDIF}
{$ELSE}
{$IFDEF SCALE64x64}
{$IFDEF RIPPLE}
      LSpot := ((Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 10) and (4032) or (Cardinal(LXfrac) shr FRACBITS) and 63;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE128x128}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 2 * LRpl[(Cardinal(LXfrac) shr 17) and 127]) shr 9) and (16256) or
              (Cardinal(LXfrac + 2 * LRpl[(Cardinal(LYfrac) shr 17) and 127]) shr FRACBITS) and 127;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 9) and (16256) or (Cardinal(LXfrac) shr FRACBITS) and 127;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE256x256}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 4 * LRpl[(Cardinal(LXfrac) shr 18) and 127]) shr 8) and (65280) or
              (Cardinal(LXfrac + 4 * LRpl[(Cardinal(LYfrac) shr 18) and 127]) shr FRACBITS) and 255;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 8) and (65280) or (Cardinal(LXfrac) shr FRACBITS) and 255;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE512x512}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + 8 * LRpl[(Cardinal(LXfrac) shr 19) and 127]) shr 7) and (261632) or
              (Cardinal(LXfrac + 8 * LRpl[(Cardinal(LYfrac) shr 19) and 127]) shr FRACBITS) and 511;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 7) and (261632) or (Cardinal(LXfrac) shr FRACBITS) and 511;
{$ENDIF}
{$ENDIF}
{$ENDIF}

      // Lookup pixel from flat texture tile,
      //  transformed using light of ds_lightlevel
      LC := TRendererSpan32Registers.ds_source32[LSpot];
      PLongWordArray(LDestl)[3] := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];
      inc(LDestl, 4);

      // Next step in u,v.
      LXfrac := LXfrac + LXstep;
      LYfrac := LYfrac + LYstep;

