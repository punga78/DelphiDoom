      // Current texture index in u,v.
{$IFDEF FPC}
{$IFDEF SCALE64x64}
{$IFDEF RIPPLE}
      spot := ((Cardinal(yfrac + rpl[(Cardinal(xfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(xfrac + rpl[(Cardinal(yfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      spot := TDelphiRoutines._SHR(yfrac, 10) and (4032) + TDelphiRoutines._SHR(xfrac, FRACBITS) and 63;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE128x128}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 2 * rpl[(Cardinal(xfrac) shr 17) and 127]) shr 9) and (16256) or
              (Cardinal(xfrac + 2 * rpl[(Cardinal(yfrac) shr 17) and 127]) shr FRACBITS) and 127;
{$ELSE}
      spot := TDelphiRoutines._SHR(yfrac, 9) and (16256) + TDelphiRoutines._SHR(xfrac, FRACBITS) and 127;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE256x256}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 4 * rpl[(Cardinal(xfrac) shr 18) and 127]) shr 8) and (65280) or
              (Cardinal(xfrac + 4 * rpl[(Cardinal(yfrac) shr 18) and 127]) shr FRACBITS) and 255;
{$ELSE}
      spot := TDelphiRoutines._SHR(yfrac, 8) and (65280) + TDelphiRoutines._SHR(xfrac, FRACBITS) and 255;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE512x512}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 8 * rpl[(Cardinal(xfrac) shr 19) and 127]) shr 7) and (261632) or
              (Cardinal(xfrac + 8 * rpl[(Cardinal(yfrac) shr 19) and 127]) shr FRACBITS) and 511;
{$ELSE}
      spot := TDelphiRoutines._SHR(yfrac, 7) and (261632) + TDelphiRoutines._SHR(xfrac, FRACBITS) and 511;
{$ENDIF}
{$ENDIF}
{$ELSE}
{$IFDEF SCALE64x64}
{$IFDEF RIPPLE}
      spot := ((Cardinal(yfrac + rpl[(Cardinal(xfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(xfrac + rpl[(Cardinal(yfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      spot := (Cardinal(yfrac) shr 10) and (4032) or (Cardinal(xfrac) shr FRACBITS) and 63;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE128x128}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 2 * rpl[(Cardinal(xfrac) shr 17) and 127]) shr 9) and (16256) or
              (Cardinal(xfrac + 2 * rpl[(Cardinal(yfrac) shr 17) and 127]) shr FRACBITS) and 127;
{$ELSE}
      spot := (Cardinal(yfrac) shr 9) and (16256) or (Cardinal(xfrac) shr FRACBITS) and 127;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE256x256}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 4 * rpl[(Cardinal(xfrac) shr 18) and 127]) shr 8) and (65280) or
              (Cardinal(xfrac + 4 * rpl[(Cardinal(yfrac) shr 18) and 127]) shr FRACBITS) and 255;
{$ELSE}
      spot := (Cardinal(yfrac) shr 8) and (65280) or (Cardinal(xfrac) shr FRACBITS) and 255;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE512x512}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 8 * rpl[(Cardinal(xfrac) shr 19) and 127]) shr 7) and (261632) or
              (Cardinal(xfrac + 8 * rpl[(Cardinal(yfrac) shr 19) and 127]) shr FRACBITS) and 511;
{$ELSE}
      spot := (Cardinal(yfrac) shr 7) and (261632) or (Cardinal(xfrac) shr FRACBITS) and 511;
{$ENDIF}
{$ENDIF}
{$ENDIF}

      // Lookup pixel from flat texture tile,
      //  transformed using light of ds_lightlevel
      c := TRendererSpan32Registers.ds_source32[spot];
      PLongWordArray(destl)[0] := bf_r[c and $FF] + bf_g[(c shr 8) and $FF] + bf_b[(c shr 16) and $FF];

      // Next step in u,v.
      xfrac := xfrac + xstep;
      yfrac := yfrac + ystep;

      // Current texture index in u,v.
{$IFDEF FPC}
{$IFDEF SCALE64x64}
{$IFDEF RIPPLE}
      spot := ((Cardinal(yfrac + rpl[(Cardinal(xfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(xfrac + rpl[(Cardinal(yfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      spot := TDelphiRoutines._SHR(yfrac, 10) and (4032) + TDelphiRoutines._SHR(xfrac, FRACBITS) and 63;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE128x128}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 2 * rpl[(Cardinal(xfrac) shr 17) and 127]) shr 9) and (16256) or
              (Cardinal(xfrac + 2 * rpl[(Cardinal(yfrac) shr 17) and 127]) shr FRACBITS) and 127;
{$ELSE}
      spot := TDelphiRoutines._SHR(yfrac, 9) and (16256) + TDelphiRoutines._SHR(xfrac, FRACBITS) and 127;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE256x256}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 4 * rpl[(Cardinal(xfrac) shr 18) and 127]) shr 8) and (65280) or
              (Cardinal(xfrac + 4 * rpl[(Cardinal(yfrac) shr 18) and 127]) shr FRACBITS) and 255;
{$ELSE}
      spot := TDelphiRoutines._SHR(yfrac, 8) and (65280) + TDelphiRoutines._SHR(xfrac, FRACBITS) and 255;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE512x512}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 8 * rpl[(Cardinal(xfrac) shr 19) and 127]) shr 7) and (261632) or
              (Cardinal(xfrac + 8 * rpl[(Cardinal(yfrac) shr 19) and 127]) shr FRACBITS) and 511;
{$ELSE}
      spot := TDelphiRoutines._SHR(yfrac, 7) and (261632) + TDelphiRoutines._SHR(xfrac, FRACBITS) and 511;
{$ENDIF}
{$ENDIF}
{$ELSE}
{$IFDEF SCALE64x64}
{$IFDEF RIPPLE}
      spot := ((Cardinal(yfrac + rpl[(Cardinal(xfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(xfrac + rpl[(Cardinal(yfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      spot := (Cardinal(yfrac) shr 10) and (4032) or (Cardinal(xfrac) shr FRACBITS) and 63;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE128x128}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 2 * rpl[(Cardinal(xfrac) shr 17) and 127]) shr 9) and (16256) or
              (Cardinal(xfrac + 2 * rpl[(Cardinal(yfrac) shr 17) and 127]) shr FRACBITS) and 127;
{$ELSE}
      spot := (Cardinal(yfrac) shr 9) and (16256) or (Cardinal(xfrac) shr FRACBITS) and 127;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE256x256}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 4 * rpl[(Cardinal(xfrac) shr 18) and 127]) shr 8) and (65280) or
              (Cardinal(xfrac + 4 * rpl[(Cardinal(yfrac) shr 18) and 127]) shr FRACBITS) and 255;
{$ELSE}
      spot := (Cardinal(yfrac) shr 8) and (65280) or (Cardinal(xfrac) shr FRACBITS) and 255;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE512x512}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 8 * rpl[(Cardinal(xfrac) shr 19) and 127]) shr 7) and (261632) or
              (Cardinal(xfrac + 8 * rpl[(Cardinal(yfrac) shr 19) and 127]) shr FRACBITS) and 511;
{$ELSE}
      spot := (Cardinal(yfrac) shr 7) and (261632) or (Cardinal(xfrac) shr FRACBITS) and 511;
{$ENDIF}
{$ENDIF}
{$ENDIF}

      // Lookup pixel from flat texture tile,
      //  transformed using light of ds_lightlevel
      c := TRendererSpan32Registers.ds_source32[spot];
      PLongWordArray(destl)[1] := bf_r[c and $FF] + bf_g[(c shr 8) and $FF] + bf_b[(c shr 16) and $FF];

      // Next step in u,v.
      xfrac := xfrac + xstep;
      yfrac := yfrac + ystep;

      // Current texture index in u,v.
{$IFDEF FPC}
{$IFDEF SCALE64x64}
{$IFDEF RIPPLE}
      spot := ((Cardinal(yfrac + rpl[(Cardinal(xfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(xfrac + rpl[(Cardinal(yfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      spot := TDelphiRoutines._SHR(yfrac, 10) and (4032) + TDelphiRoutines._SHR(xfrac, FRACBITS) and 63;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE128x128}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 2 * rpl[(Cardinal(xfrac) shr 17) and 127]) shr 9) and (16256) or
              (Cardinal(xfrac + 2 * rpl[(Cardinal(yfrac) shr 17) and 127]) shr FRACBITS) and 127;
{$ELSE}
      spot := TDelphiRoutines._SHR(yfrac, 9) and (16256) + TDelphiRoutines._SHR(xfrac, FRACBITS) and 127;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE256x256}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 4 * rpl[(Cardinal(xfrac) shr 18) and 127]) shr 8) and (65280) or
              (Cardinal(xfrac + 4 * rpl[(Cardinal(yfrac) shr 18) and 127]) shr FRACBITS) and 255;
{$ELSE}
      spot := TDelphiRoutines._SHR(yfrac, 8) and (65280) + TDelphiRoutines._SHR(xfrac, FRACBITS) and 255;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE512x512}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 8 * rpl[(Cardinal(xfrac) shr 19) and 127]) shr 7) and (261632) or
              (Cardinal(xfrac + 8 * rpl[(Cardinal(yfrac) shr 19) and 127]) shr FRACBITS) and 511;
{$ELSE}
      spot := TDelphiRoutines._SHR(yfrac, 7) and (261632) + TDelphiRoutines._SHR(xfrac, FRACBITS) and 511;
{$ENDIF}
{$ENDIF}
{$ELSE}
{$IFDEF SCALE64x64}
{$IFDEF RIPPLE}
      spot := ((Cardinal(yfrac + rpl[(Cardinal(xfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(xfrac + rpl[(Cardinal(yfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      spot := (Cardinal(yfrac) shr 10) and (4032) or (Cardinal(xfrac) shr FRACBITS) and 63;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE128x128}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 2 * rpl[(Cardinal(xfrac) shr 17) and 127]) shr 9) and (16256) or
              (Cardinal(xfrac + 2 * rpl[(Cardinal(yfrac) shr 17) and 127]) shr FRACBITS) and 127;
{$ELSE}
      spot := (Cardinal(yfrac) shr 9) and (16256) or (Cardinal(xfrac) shr FRACBITS) and 127;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE256x256}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 4 * rpl[(Cardinal(xfrac) shr 18) and 127]) shr 8) and (65280) or
              (Cardinal(xfrac + 4 * rpl[(Cardinal(yfrac) shr 18) and 127]) shr FRACBITS) and 255;
{$ELSE}
      spot := (Cardinal(yfrac) shr 8) and (65280) or (Cardinal(xfrac) shr FRACBITS) and 255;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE512x512}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 8 * rpl[(Cardinal(xfrac) shr 19) and 127]) shr 7) and (261632) or
              (Cardinal(xfrac + 8 * rpl[(Cardinal(yfrac) shr 19) and 127]) shr FRACBITS) and 511;
{$ELSE}
      spot := (Cardinal(yfrac) shr 7) and (261632) or (Cardinal(xfrac) shr FRACBITS) and 511;
{$ENDIF}
{$ENDIF}
{$ENDIF}

      // Lookup pixel from flat texture tile,
      //  transformed using light of ds_lightlevel
      c := TRendererSpan32Registers.ds_source32[spot];
      PLongWordArray(destl)[2] := bf_r[c and $FF] + bf_g[(c shr 8) and $FF] + bf_b[(c shr 16) and $FF];

      // Next step in u,v.
      xfrac := xfrac + xstep;
      yfrac := yfrac + ystep;

      // Current texture index in u,v.
{$IFDEF FPC}
{$IFDEF SCALE64x64}
{$IFDEF RIPPLE}
      spot := ((Cardinal(yfrac + rpl[(Cardinal(xfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(xfrac + rpl[(Cardinal(yfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      spot := TDelphiRoutines._SHR(yfrac, 10) and (4032) + TDelphiRoutines._SHR(xfrac, FRACBITS) and 63;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE128x128}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 2 * rpl[(Cardinal(xfrac) shr 17) and 127]) shr 9) and (16256) or
              (Cardinal(xfrac + 2 * rpl[(Cardinal(yfrac) shr 17) and 127]) shr FRACBITS) and 127;
{$ELSE}
      spot := TDelphiRoutines._SHR(yfrac, 9) and (16256) + TDelphiRoutines._SHR(xfrac, FRACBITS) and 127;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE256x256}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 4 * rpl[(Cardinal(xfrac) shr 18) and 127]) shr 8) and (65280) or
              (Cardinal(xfrac + 4 * rpl[(Cardinal(yfrac) shr 18) and 127]) shr FRACBITS) and 255;
{$ELSE}
      spot := TDelphiRoutines._SHR(yfrac, 8) and (65280) + TDelphiRoutines._SHR(xfrac, FRACBITS) and 255;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE512x512}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 8 * rpl[(Cardinal(xfrac) shr 19) and 127]) shr 7) and (261632) or
              (Cardinal(xfrac + 8 * rpl[(Cardinal(yfrac) shr 19) and 127]) shr FRACBITS) and 511;
{$ELSE}
      spot := TDelphiRoutines._SHR(yfrac, 7) and (261632) + TDelphiRoutines._SHR(xfrac, FRACBITS) and 511;
{$ENDIF}
{$ENDIF}
{$ELSE}
{$IFDEF SCALE64x64}
{$IFDEF RIPPLE}
      spot := ((Cardinal(yfrac + rpl[(Cardinal(xfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(xfrac + rpl[(Cardinal(yfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      spot := (Cardinal(yfrac) shr 10) and (4032) or (Cardinal(xfrac) shr FRACBITS) and 63;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE128x128}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 2 * rpl[(Cardinal(xfrac) shr 17) and 127]) shr 9) and (16256) or
              (Cardinal(xfrac + 2 * rpl[(Cardinal(yfrac) shr 17) and 127]) shr FRACBITS) and 127;
{$ELSE}
      spot := (Cardinal(yfrac) shr 9) and (16256) or (Cardinal(xfrac) shr FRACBITS) and 127;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE256x256}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 4 * rpl[(Cardinal(xfrac) shr 18) and 127]) shr 8) and (65280) or
              (Cardinal(xfrac + 4 * rpl[(Cardinal(yfrac) shr 18) and 127]) shr FRACBITS) and 255;
{$ELSE}
      spot := (Cardinal(yfrac) shr 8) and (65280) or (Cardinal(xfrac) shr FRACBITS) and 255;
{$ENDIF}
{$ENDIF}
{$IFDEF SCALE512x512}
{$IFDEF RIPPLE}
      spot := (Cardinal(yfrac + 8 * rpl[(Cardinal(xfrac) shr 19) and 127]) shr 7) and (261632) or
              (Cardinal(xfrac + 8 * rpl[(Cardinal(yfrac) shr 19) and 127]) shr FRACBITS) and 511;
{$ELSE}
      spot := (Cardinal(yfrac) shr 7) and (261632) or (Cardinal(xfrac) shr FRACBITS) and 511;
{$ENDIF}
{$ENDIF}
{$ENDIF}

      // Lookup pixel from flat texture tile,
      //  transformed using light of ds_lightlevel
      c := TRendererSpan32Registers.ds_source32[spot];
      PLongWordArray(destl)[3] := bf_r[c and $FF] + bf_g[(c shr 8) and $FF] + bf_b[(c shr 16) and $FF];
      inc(destl, 4);

      // Next step in u,v.
      xfrac := xfrac + xstep;
      yfrac := yfrac + ystep;

