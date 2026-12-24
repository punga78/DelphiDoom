      // Current texture index in u,v.
{$IFDEF SIZE64x64}
{$IFDEF RIPPLE}
      LSpot := ((Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 10) and (4032) or (Cardinal(LXfrac) shr FRACBITS) and 63;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE128x128}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 9) and (16256) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 127;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 9) and (16256) or (Cardinal(LXfrac) shr FRACBITS) and 127;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE256x256}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 8) and (65280) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 255;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 8) and (65280) or (Cardinal(LXfrac) shr FRACBITS) and 255;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE512x512}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 7) and (261632) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 511;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 7) and (261632) or (Cardinal(LXfrac) shr FRACBITS) and 511;
{$ENDIF}
{$ENDIF}


{$IFDEF SIZE1024x1024}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 6) and (1047552) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 1023;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 6) and (1047552) or (Cardinal(LXfrac) shr FRACBITS) and 1023;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE2048x2048}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 5) and (4192256) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 2047;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 5) and (4192256) or (Cardinal(LXfrac) shr FRACBITS) and 2047;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE4096x4096}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 4) and (16773120) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 4095;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 4) and (16773120) or (Cardinal(LXfrac) shr FRACBITS) and 4095;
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
{$IFDEF SIZE64x64}
{$IFDEF RIPPLE}
      LSpot := ((Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 10) and (4032) or (Cardinal(LXfrac) shr FRACBITS) and 63;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE128x128}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 9) and (16256) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 127;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 9) and (16256) or (Cardinal(LXfrac) shr FRACBITS) and 127;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE256x256}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 8) and (65280) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 255;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 8) and (65280) or (Cardinal(LXfrac) shr FRACBITS) and 255;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE512x512}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 7) and (261632) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 511;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 7) and (261632) or (Cardinal(LXfrac) shr FRACBITS) and 511;
{$ENDIF}
{$ENDIF}


{$IFDEF SIZE1024x1024}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 6) and (1047552) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 1023;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 6) and (1047552) or (Cardinal(LXfrac) shr FRACBITS) and 1023;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE2048x2048}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 5) and (4192256) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 2047;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 5) and (4192256) or (Cardinal(LXfrac) shr FRACBITS) and 2047;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE4096x4096}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 4) and (16773120) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 4095;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 4) and (16773120) or (Cardinal(LXfrac) shr FRACBITS) and 4095;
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
{$IFDEF SIZE64x64}
{$IFDEF RIPPLE}
      LSpot := ((Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 10) and (4032) or (Cardinal(LXfrac) shr FRACBITS) and 63;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE128x128}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 9) and (16256) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 127;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 9) and (16256) or (Cardinal(LXfrac) shr FRACBITS) and 127;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE256x256}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 8) and (65280) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 255;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 8) and (65280) or (Cardinal(LXfrac) shr FRACBITS) and 255;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE512x512}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 7) and (261632) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 511;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 7) and (261632) or (Cardinal(LXfrac) shr FRACBITS) and 511;
{$ENDIF}
{$ENDIF}


{$IFDEF SIZE1024x1024}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 6) and (1047552) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 1023;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 6) and (1047552) or (Cardinal(LXfrac) shr FRACBITS) and 1023;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE2048x2048}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 5) and (4192256) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 2047;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 5) and (4192256) or (Cardinal(LXfrac) shr FRACBITS) and 2047;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE4096x4096}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 4) and (16773120) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 4095;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 4) and (16773120) or (Cardinal(LXfrac) shr FRACBITS) and 4095;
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
{$IFDEF SIZE64x64}
{$IFDEF RIPPLE}
      LSpot := ((Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 10) and (4032)) or
              ((Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 63);
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 10) and (4032) or (Cardinal(LXfrac) shr FRACBITS) and 63;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE128x128}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 9) and (16256) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 127;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 9) and (16256) or (Cardinal(LXfrac) shr FRACBITS) and 127;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE256x256}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 8) and (65280) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 255;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 8) and (65280) or (Cardinal(LXfrac) shr FRACBITS) and 255;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE512x512}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 7) and (261632) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 511;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 7) and (261632) or (Cardinal(LXfrac) shr FRACBITS) and 511;
{$ENDIF}
{$ENDIF}


{$IFDEF SIZE1024x1024}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 6) and (1047552) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 1023;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 6) and (1047552) or (Cardinal(LXfrac) shr FRACBITS) and 1023;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE2048x2048}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 5) and (4192256) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 2047;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 5) and (4192256) or (Cardinal(LXfrac) shr FRACBITS) and 2047;
{$ENDIF}
{$ENDIF}

{$IFDEF SIZE4096x4096}
{$IFDEF RIPPLE}
      LSpot := (Cardinal(LYfrac + LRpl[(Cardinal(LXfrac) shr 16) and 127]) shr 4) and (16773120) or
              (Cardinal(LXfrac + LRpl[(Cardinal(LYfrac) shr 16) and 127]) shr FRACBITS) and 4095;
{$ELSE}
      LSpot := (Cardinal(LYfrac) shr 4) and (16773120) or (Cardinal(LXfrac) shr FRACBITS) and 4095;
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
