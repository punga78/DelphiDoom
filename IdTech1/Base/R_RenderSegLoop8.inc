var
  angle: angle_t;
  index: integer;
  yl: integer;
  yh: integer;
  mid: integer;
  texturecolumn: fixed_t;
  texturecolumnhi: smallint;
{$IFDEF SPECIALOFFSETS}
  tandist: fixed_t;
  toptexturecolumn: fixed_t;
  bottomtexturecolumn: fixed_t;
{$ENDIF}
  top: integer;
  bottom: integer;
  pceilingclip: PSmallInt;
  pfloorclip: PSmallInt;
  rwx, rwstopx: integer;
{$IFDEF FLOORS3DVIS}
  r: midsiderange_t;
  totalclip: boolean;
{$ENDIF}
begin
  texturecolumn := 0; // shut up compiler warning
  texturecolumnhi := 0;
{$IFDEF SPECIALOFFSETS}
  tandist := 0; // shut up compiler warning 
{$ENDIF}
  rwx := TRendererSegs.rw_x;
  rwstopx := TRendererSegs.rw_stopx;
  pceilingclip := @TRendererPlane.ceilingclip[rwx];
  pfloorclip := @TRendererPlane.floorclip[rwx];
  while rwx < rwstopx do
  begin
    // mark floor / ceiling areas
    {$IFDEF USEDOUBLE}
    {$IFDEF CPUX86}
    yl := Trunc((TRendererSegs2.topfrac_dbl + (TRendererSegs.HEIGHTUNIT - 1)) / TRendererSegs.HEIGHTUNIT);
    {$ELSE}
    yl := TX87Double.TruncOffsetDivide(TRendererSegs2.topfrac_dbl, TRendererSegs.HEIGHTUNIT - 1, 0, TRendererSegs.HEIGHTUNIT);
    {$ENDIF}
    {$ELSE}
    yl := (TRendererSegs.topfrac + (TRendererSegs.HEIGHTUNIT - 1)) shr TRendererSegs.HEIGHTBITS;
    {$ENDIF}
    if yl > TRendererDraw.viewheight then
      yl := TRendererDraw.viewheight + 1;

    // no space above wall?
    if yl <= pceilingclip^ then
      yl := pceilingclip^ + 1;

    if TRendererSegs.markceiling then
    begin
      top := pceilingclip^ + 1;
      bottom := yl - 1;

      if bottom >= pfloorclip^ then
        bottom := pfloorclip^ - 1;

      if top <= bottom then
      begin
        TRendererPlane.ceilingplane.top[rwx] := top;
        TRendererPlane.ceilingplane.bottom[rwx] := bottom;
        {$IFDEF DEBUG}
        TRendererDebug.R_DebugCheckVisPlane(TRendererPlane.ceilingplane.top, TRendererPlane.ceilingplane.bottom,
          TRendererPlane.ceilingplane.minx, TRendererPlane.ceilingplane.maxx);
        {$ENDIF}
      end;
      // SoM: this should be set here
      // JVAL: Also prevent problems in multithreading rendering
{$IFDEF TALL_WALL}
  if bottom > TRendererDraw.viewheight then
    pceilingclip^ := TRendererDraw.viewheight
  else if bottom < 0 then
    pceilingclip^ := -1
  else
{$ENDIF}
      pceilingclip^ := bottom;
      {$IFDEF DEBUG}
      TRendererDebug.R_CheckClipItem(pceilingclip);
      TRendererDebug.R_CheckClipItem(pfloorclip);
      {$ENDIF}
    end;

    {$IFDEF USEDOUBLE}
    yh := Trunc(TRendererSegs2.bottomfrac_dbl / TRendererSegs.HEIGHTUNIT);
    {$ELSE}
    yh := TRendererSegs.bottomfrac shr TRendererSegs.HEIGHTBITS;
    {$ENDIF}

    if yh >= pfloorclip^ then
      yh := pfloorclip^ - 1;

    if TRendererSegs.markfloor then
    begin
      top := yh + 1;
      bottom := pfloorclip^ - 1;
      if top <= pceilingclip^ then
        top := pceilingclip^ + 1;
      if top <= bottom then
      begin
        TRendererPlane.floorplane.top[rwx] := top;
        TRendererPlane.floorplane.bottom[rwx] := bottom;
        {$IFDEF DEBUG}
        TRendererDebug.R_DebugCheckVisPlane(TRendererPlane.floorplane.top, TRendererPlane.floorplane.bottom,
          TRendererPlane.floorplane.minx, TRendererPlane.floorplane.maxx);
        {$ENDIF}
      end;
      // SoM: this should be set here to prevent overdraw
      // jval: Also prevents problems in multithreading rendering
{$IFDEF TALL_WALL}
      if top > 32767 then
        pfloorclip^ := -1
      else if top < -1 then
        pfloorclip^ := -1
      else
{$ENDIF}
      pfloorclip^ := top;
      {$IFDEF DEBUG}
      TRendererDebug.R_CheckClipItem(pfloorclip);
      TRendererDebug.R_CheckClipItem(pceilingclip);
      {$ENDIF}
    end;

    // texturecolumn and lighting are independent of wall tiers
    if TRendererSegs.segtextured then
    begin
      // calculate texture offset
      {$IFDEF FPC}
      angle := TDelphiRoutines._SHRW(TRendererSegs.rw_centerangle + TRendererMain.xtoviewangle[rwx], ANGLETOFINESHIFT);
      {$ELSE}
      angle := (TRendererSegs.rw_centerangle + TRendererMain.xtoviewangle[rwx]) shr ANGLETOFINESHIFT;
      {$ENDIF}
      {$IFDEF SPECIALOFFSETS}
      tandist := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finetangent[angle], TRendererSegs.rw_distance);
      texturecolumn := TRendererSegs.rw_offset_mid - tandist;
      {$ELSE}
      texturecolumn := TRendererSegs.rw_offset - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finetangent[angle], TRendererSegs.rw_distance);
      {$ENDIF}

      texturecolumnhi := texturecolumn shr (FRACBITS - DC_HIRESBITS);
      texturecolumn := texturecolumn shr FRACBITS;
      // calculate lighting
      {$IFDEF USEDOUBLE}
      {$IFDEF CPUX86}
      index := TDelphiRoutines._SHR(Round(TRendererSegs2.rw_scale_dbl * 320 / TGameDefState.SCREENWIDTH), LIGHTSCALESHIFT);
      {$ELSE}
      index := TDelphiRoutines._SHR(TX87Double.RoundMulDivide(TRendererSegs2.rw_scale_dbl, 320, TGameDefState.SCREENWIDTH), LIGHTSCALESHIFT);
      {$ENDIF}
      {$ELSE}
      // Old code: index := _SHR(rw_scale * 320 div SCREENWIDTH, LIGHTSCALESHIFT);
      index := TRendererSegs.rw_scale div TRendererMain.renderlightscale;
      {$ENDIF}

      if index >= MAXLIGHTSCALE then
        index := MAXLIGHTSCALE - 1
      else if index < 0 then
        index := 0;

      TRendererColumnDrawers.dc_colormap := TRendererSegs.walllights[index];
{$IFDEF FLOORS3DVIS}
      if TRendererMain.fixedcolormap <> nil then
      begin
        TRendererColumnDrawers.dc_colormap := TRendererMain.fixedcolormap;
        TRenderer3dFloors.segloopcolormap1 := TRendererMain.fixedcolormap;
        TRenderer3dFloors.dc_colormap2 := TRendererMain.fixedcolormap;
        TRenderer3dFloors.segloopcolormap2 := TRendererMain.fixedcolormap;
      end
      else
      begin
        TRenderer3dFloors.segloopcolormap1 := TRendererColumnDrawers.dc_colormap;
        TRenderer3dFloors.dc_colormap2 := TRenderer3dFloors.walllights2[index];
        TRenderer3dFloors.segloopcolormap2 := TRenderer3dFloors.dc_colormap2;
      end;
{$ENDIF}

      TRendererColumnDrawers.dc_x := rwx;
      {$IFDEF USEDOUBLE}
      {$IFDEF CPUX86}
      TRendererColumnDrawers.dc_iscale := round($100000000 / TRendererSegs2.rw_scale_dbl);
      {$ELSE}
      TRendererColumnDrawers.dc_iscale := TX87Double.RoundQuotient(4294967296.0, TRendererSegs2.rw_scale_dbl);
      {$ENDIF}
      {$ELSE}
      TRendererColumnDrawers.dc_iscale := Cardinal($ffffffff) div Cardinal(TRendererSegs.rw_scale);
      {$ENDIF}
    end;

    // draw the wall tiers
    if TRendererSegs.midtexture <> 0 then
    begin
      // single sided line
      TRendererColumnDrawers.dc_texturemid := TRendererSegs.rw_midtexturemid;
      TRendererTallColumnDrawers.dc_height := TRendererSegs.rw_midtextureheight;

      TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(TRendererSegs.midtexture, texturecolumn);
{$IFDEF FLOORS3DVIS}
      if APds.midvis <> nil then
      begin
        TRendererRanges.R_SubtractRange(yh, yl, NativeInt(TRenderer3dFloors.segloopcolormap1),
                        APds.midvis.realbottom[rwx], APds.midvis.realtop[rwx], NativeInt(TRenderer3dFloors.segloopcolormap2),
                        @r, totalclip);

        if r.count <> 0 then
        begin
          TRendererColumnDrawers.dc_yl := r.ceilingheight[0];
          TRendererColumnDrawers.dc_yh := r.floorheight[0];
          TRendererColumnDrawers.dc_colormap := PByteArray(r.lightlevel[0]);

          {$IFDEF RENDERSEGOPTIMIZED}
          TRendererWall8.R_StoreWallColumn8(@TRendererWall8.midwalls8);
          if totalclip then
            TRendererWall8.R_FlashWallColumns8(@TRendererWall8.midwalls8);
          {$ELSE}
          TRendererSegs.midwallcolfunc();
          {$ENDIF}
          {$IFDEF USEZBUFFER}
          TRendererZBuffer.R_DrawColumnToZBuffer;
          {$ENDIF}
          TRendererColumnDrawers.dc_yl := r.ceilingheight[1];
          TRendererColumnDrawers.dc_yh := r.floorheight[1];
          TRendererColumnDrawers.dc_colormap := PByteArray(r.lightlevel[1]);

          {$IFDEF RENDERSEGOPTIMIZED}
          if totalclip then
            TRendererWall8.R_FlashWallColumns8(@TRendererWall8.midwalls8b)
          else
            TRendererWall8.R_StoreWallColumn8(@TRendererWall8.midwalls8b);
          {$ELSE}
          TRendererSegs.midwallcolfunc();
          {$ENDIF}
          {$IFDEF USEZBUFFER}
          TRendererZBuffer.R_DrawColumnToZBuffer;
          {$ENDIF}
        end
        else
        begin
          {$IFDEF RENDERSEGOPTIMIZED}
          TRendererWall8.R_FlashWallColumns8(@TRendererWall8.midwalls8);
          TRendererWall8.R_FlashWallColumns8(@TRendererWall8.midwalls8b);
          {$ENDIF}
        end;
      end
      else
      begin
{$ENDIF}
      TRendererColumnDrawers.dc_yl := yl;
      TRendererColumnDrawers.dc_yh := yh;
// JVAL: 20200105 - Avoid erroneous yh, yl on on drawsegs with double arithmetic
{$IFDEF USEDOUBLE}
      if TRendererColumnDrawers.dc_yh < 0 then
        TRendererColumnDrawers.dc_yh := 0;
      if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
      begin
{$ENDIF}
        {$IFDEF RENDERSEGOPTIMIZED}
        TRendererWall8.R_StoreWallColumn8(@TRendererWall8.midwalls8);
        {$ELSE}
        TRendererSegs.midwallcolfunc();
        {$ENDIF}
        {$IFDEF USEZBUFFER}
        TRendererZBuffer.R_DrawColumnToZBuffer;
        {$ENDIF}
{$IFDEF USEDOUBLE}
      end;
{$ENDIF}
{$IFDEF FLOORS3DVIS}
      end;
{$ENDIF}
      pceilingclip^ := TRendererDraw.viewheight;
      pfloorclip^ := -1;
    end
    else
    begin
      // two sided line
      if TRendererSegs.toptexture <> 0 then
      begin
        // top wall
        {$IFDEF USEDOUBLE}
        mid := Trunc(TRendererSegs2.pixhigh_dbl / TRendererSegs.HEIGHTUNIT);
        {$IFDEF CPUX86}
        TRendererSegs2.pixhigh_dbl := TRendererSegs2.pixhigh_dbl + TRendererSegs2.pixhighstep_dbl;
        {$ELSE}
        TRendererSegs2.pixhigh_dbl := TX87Double.Add(TRendererSegs2.pixhigh_dbl, TRendererSegs2.pixhighstep_dbl);
        {$ENDIF}
        {$ELSE}
        mid := TRendererSegs.pixhigh shr TRendererSegs.HEIGHTBITS;
        TRendererSegs.pixhigh := TRendererSegs.pixhigh + TRendererSegs.pixhighstep;
        {$ENDIF}

        if mid >= pfloorclip^ then
          mid := pfloorclip^ - 1;

        if mid >= yl then
        begin
          TRendererColumnDrawers.dc_texturemid := TRendererSegs.rw_toptexturemid;
          TRendererTallColumnDrawers.dc_height := TRendererSegs.rw_toptextureheight;
          {$IFDEF SPECIALOFFSETS}
          toptexturecolumn := TRendererSegs.rw_offset_top - tandist;
          toptexturecolumn := toptexturecolumn shr FRACBITS;
          TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(TRendererSegs.toptexture, toptexturecolumn);
          {$ELSE}
          TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(TRendererSegs.toptexture, texturecolumn);
          {$ENDIF}

    {$IFDEF FLOORS3DVIS}
          if APds.midvis <> nil then
          begin
            TRendererRanges.R_SubtractRange(mid, yl, NativeInt(TRenderer3dFloors.segloopcolormap1),
                            APds.midvis.realbottom[rwx], APds.midvis.realtop[rwx], NativeInt(TRenderer3dFloors.segloopcolormap2),
                            @r, totalclip);

            if r.count <> 0 then
            begin
              TRendererColumnDrawers.dc_yl := r.ceilingheight[0];
              TRendererColumnDrawers.dc_yh := r.floorheight[0];
              TRendererColumnDrawers.dc_colormap := PByteArray(r.lightlevel[0]);

              {$IFDEF RENDERSEGOPTIMIZED}
              TRendererWall8.R_StoreWallColumn8(@TRendererWall8.upperwalls8);
              if totalclip then
                TRendererWall8.R_FlashWallColumns8(@TRendererWall8.upperwalls8);
              {$ELSE}
              TRendererSegs.topwallcolfunc();
              {$ENDIF}
              {$IFDEF USEZBUFFER}
              TRendererZBuffer.R_DrawColumnToZBuffer;
              {$ENDIF}
              TRendererColumnDrawers.dc_yl := r.ceilingheight[1];
              TRendererColumnDrawers.dc_yh := r.floorheight[1];
              TRendererColumnDrawers.dc_colormap := PByteArray(r.lightlevel[1]);

              {$IFDEF RENDERSEGOPTIMIZED}
              if totalclip then
                TRendererWall8.R_FlashWallColumns8(@TRendererWall8.upperwalls8b)
              else
                TRendererWall8.R_StoreWallColumn8(@TRendererWall8.upperwalls8b);
              {$ELSE}
              TRendererSegs.topwallcolfunc();
              {$ENDIF}
              {$IFDEF USEZBUFFER}
              TRendererZBuffer.R_DrawColumnToZBuffer;
              {$ENDIF}
            end
            else
            begin
              {$IFDEF RENDERSEGOPTIMIZED}
              TRendererWall8.R_FlashWallColumns8(@TRendererWall8.upperwalls8);
              TRendererWall8.R_FlashWallColumns8(@TRendererWall8.upperwalls8b);
              {$ENDIF}
            end;
          end
          else
          begin
    {$ENDIF}

          TRendererColumnDrawers.dc_yl := yl;
          TRendererColumnDrawers.dc_yh := mid;
          {$IFDEF RENDERSEGOPTIMIZED}
          TRendererWall8.R_StoreWallColumn8(@TRendererWall8.upperwalls8);
          {$ELSE}
          TRendererSegs.topwallcolfunc();
          {$ENDIF}
          {$IFDEF USEZBUFFER}
          TRendererZBuffer.R_DrawColumnToZBuffer;
          {$ENDIF}
    {$IFDEF FLOORS3DVIS}
          end;
    {$ENDIF}

{$IFDEF TALL_WALL}
    if mid > TRendererDraw.viewheight then
      pceilingclip^ := TRendererDraw.viewheight
    else if mid < 0 then
      pceilingclip^ := -1
    else
{$ENDIF}
          pceilingclip^ := mid;
          {$IFDEF DEBUG}
          TRendererDebug.R_CheckClipItem(pceilingclip);
          TRendererDebug.R_CheckClipItem(pfloorclip);
          {$ENDIF}
        end
        else
        begin
{$IFDEF TALL_WALL}
    if yl - 1 > TRendererDraw.viewheight then
      pceilingclip^ := TRendererDraw.viewheight
    else if yl < 1 then
      pceilingclip^ := -1
    else
{$ENDIF}
          pceilingclip^ := yl - 1;
          {$IFDEF DEBUG}
          TRendererDebug.R_CheckClipItem(pceilingclip);
          TRendererDebug.R_CheckClipItem(pfloorclip);
          {$ENDIF}
        end;
      end
      else
      begin
        // no top wall
        if TRendererSegs.markceiling then
        begin
{$IFDEF TALL_WALL}
    if yl - 1 > TRendererDraw.viewheight then
      pceilingclip^ := TRendererDraw.viewheight
    else if yl < 1 then
      pceilingclip^ := -1
    else
{$ENDIF}
          pceilingclip^ := yl - 1;
          {$IFDEF DEBUG}
          TRendererDebug.R_CheckClipItem(pceilingclip);
          TRendererDebug.R_CheckClipItem(pfloorclip);
          {$ENDIF}
        end;
      end;

      if TRendererSegs.bottomtexture <> 0 then
      begin
        // bottom wall
        {$IFDEF USEDOUBLE}
        {$IFDEF CPUX86}
        mid := Trunc((TRendererSegs2.pixlow_dbl + TRendererSegs.HEIGHTUNIT - 1) / TRendererSegs.HEIGHTUNIT);
        TRendererSegs2.pixlow_dbl := TRendererSegs2.pixlow_dbl + TRendererSegs2.pixlowstep_dbl;
        {$ELSE}
        mid := TX87Double.TruncOffsetDivide(TRendererSegs2.pixlow_dbl, TRendererSegs.HEIGHTUNIT, -1, TRendererSegs.HEIGHTUNIT);
        TRendererSegs2.pixlow_dbl := TX87Double.Add(TRendererSegs2.pixlow_dbl, TRendererSegs2.pixlowstep_dbl);
        {$ENDIF}
        {$ELSE}
        mid := (TRendererSegs.pixlow + TRendererSegs.HEIGHTUNIT - 1) shr TRendererSegs.HEIGHTBITS;
        TRendererSegs.pixlow := TRendererSegs.pixlow + TRendererSegs.pixlowstep;
        {$ENDIF}

        // no space above wall?
        if mid <= pceilingclip^ then
          mid := pceilingclip^ + 1;

        if mid <= yh then
        begin
          TRendererColumnDrawers.dc_texturemid := TRendererSegs.rw_bottomtexturemid;
          TRendererTallColumnDrawers.dc_height := TRendererSegs.rw_bottomtextureheight;
          {$IFDEF SPECIALOFFSETS}
          bottomtexturecolumn := TRendererSegs.rw_offset_bot - tandist;
          bottomtexturecolumn := bottomtexturecolumn shr FRACBITS;
          TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(TRendererSegs.toptexture, bottomtexturecolumn);
          {$ELSE}
          TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(TRendererSegs.bottomtexture, texturecolumn);
          {$ENDIF}

    {$IFDEF FLOORS3DVIS}
          if APds.midvis <> nil then
          begin
            TRendererRanges.R_SubtractRange(yh, mid, NativeInt(TRenderer3dFloors.segloopcolormap1),
                            APds.midvis.realbottom[rwx], APds.midvis.realtop[rwx], NativeInt(TRenderer3dFloors.segloopcolormap2),
                            @r, totalclip);

            if r.count <> 0 then
            begin
              TRendererColumnDrawers.dc_yl := r.ceilingheight[0];
              TRendererColumnDrawers.dc_yh := r.floorheight[0];
              TRendererColumnDrawers.dc_colormap := PByteArray(r.lightlevel[0]);

              {$IFDEF RENDERSEGOPTIMIZED}
              TRendererWall8.R_StoreWallColumn8(@TRendererWall8.lowerwalls8);
              if totalclip then
                TRendererWall8.R_FlashWallColumns8(@TRendererWall8.lowerwalls8);
              {$ELSE}
              TRendererSegs.bottomwallcolfunc();
              {$ENDIF}
              {$IFDEF USEZBUFFER}
              TRendererZBuffer.R_DrawColumnToZBuffer;
              {$ENDIF}
              TRendererColumnDrawers.dc_yl := r.ceilingheight[1];
              TRendererColumnDrawers.dc_yh := r.floorheight[1];
              TRendererColumnDrawers.dc_colormap := PByteArray(r.lightlevel[1]);

              {$IFDEF RENDERSEGOPTIMIZED}
              if totalclip then
                TRendererWall8.R_FlashWallColumns8(@TRendererWall8.lowerwalls8b)
              else
                TRendererWall8.R_StoreWallColumn8(@TRendererWall8.lowerwalls8b);
              {$ELSE}
              TRendererSegs.bottomwallcolfunc();
              {$ENDIF}
              {$IFDEF USEZBUFFER}
              TRendererZBuffer.R_DrawColumnToZBuffer;
              {$ENDIF}
            end
            else
            begin
              {$IFDEF RENDERSEGOPTIMIZED}
              TRendererWall8.R_FlashWallColumns8(@TRendererWall8.lowerwalls8);
              TRendererWall8.R_FlashWallColumns8(@TRendererWall8.lowerwalls8b);
              {$ENDIF}
            end;
          end
          else
          begin
    {$ENDIF}
          TRendererColumnDrawers.dc_yl := mid;
          TRendererColumnDrawers.dc_yh := yh;
          {$IFDEF RENDERSEGOPTIMIZED}
          TRendererWall8.R_StoreWallColumn8(@TRendererWall8.lowerwalls8);
          {$ELSE}
          TRendererSegs.bottomwallcolfunc();
          {$ENDIF}
          {$IFDEF USEZBUFFER}
          TRendererZBuffer.R_DrawColumnToZBuffer;
          {$ENDIF}
    {$IFDEF FLOORS3DVIS}
          end;
    {$ENDIF}
{$IFDEF TALL_WALL}
      if mid > 32767 then
        pfloorclip^ := -1
      else if mid < -1 then
        pfloorclip^ := -1
      else
{$ENDIF}
          pfloorclip^ := mid;
          {$IFDEF DEBUG}
          TRendererDebug.R_CheckClipItem(pfloorclip);
          TRendererDebug.R_CheckClipItem(pceilingclip);
          {$ENDIF}
        end
        else
        begin
{$IFDEF TALL_WALL}
      if yh + 1 > 32767 then
        pfloorclip^ := -1
      else if yh + 1 < -1 then
        pfloorclip^ := -1
      else
{$ENDIF}
          pfloorclip^ := yh + 1;
          {$IFDEF DEBUG}
          TRendererDebug.R_CheckClipItem(pfloorclip);
          TRendererDebug.R_CheckClipItem(pceilingclip);
          {$ENDIF}
        end;
      end
      else
      begin
        // no bottom wall
        if TRendererSegs.markfloor then
        begin
{$IFDEF TALL_WALL}
      if yh + 1 > 32767 then
        pfloorclip^ := -1
      else if yh + 1 < -1 then
        pfloorclip^ := -1
      else
{$ENDIF}
          pfloorclip^ := yh + 1;
          {$IFDEF DEBUG}
          TRendererDebug.R_CheckClipItem(pfloorclip);
          TRendererDebug.R_CheckClipItem(pceilingclip);
          {$ENDIF}
        end;
      end;

      if TRendererSegs.maskedtexture then
      begin
        // save texturecol
        // for backdrawing of masked mid texture
        TRendererSegs.maskedtexturecol[rwx] := texturecolumnhi;
{$IFDEF FLOORS3D}
        if APds.thicksidecol <> nil then            // JVAL: 3d Floors
          APds.thicksidecol[rwx] := texturecolumnhi;// JVAL: 3d Floors
{$ENDIF}
      end;
    end;

    {$IFDEF USEDOUBLE}
    {$IFDEF CPUX86}
    TRendererSegs2.rw_scale_dbl := TRendererSegs2.rw_scale_dbl + TRendererSegs2.rw_scalestep_dbl;
    TRendererSegs2.topfrac_dbl := TRendererSegs2.topfrac_dbl + TRendererSegs2.topstep_dbl;
    TRendererSegs2.bottomfrac_dbl := TRendererSegs2.bottomfrac_dbl + TRendererSegs2.bottomstep_dbl;
    {$ELSE}
    TRendererSegs2.rw_scale_dbl := TX87Double.Add(TRendererSegs2.rw_scale_dbl, TRendererSegs2.rw_scalestep_dbl);
    TRendererSegs2.topfrac_dbl := TX87Double.Add(TRendererSegs2.topfrac_dbl, TRendererSegs2.topstep_dbl);
    TRendererSegs2.bottomfrac_dbl := TX87Double.Add(TRendererSegs2.bottomfrac_dbl, TRendererSegs2.bottomstep_dbl);
    {$ENDIF}
    {$ELSE}
    TRendererSegs.rw_scale := TRendererSegs.rw_scale + TRendererSegs.rw_scalestep;
    TRendererSegs.topfrac := TRendererSegs.topfrac + TRendererSegs.topstep;
    TRendererSegs.bottomfrac := TRendererSegs.bottomfrac + TRendererSegs.bottomstep;
    {$ENDIF}
    inc(rwx);
    inc(pceilingclip);
    inc(pfloorclip);
  end;
  {$IFDEF RENDERSEGOPTIMIZED}
  TRendererWall8.R_FlashWallColumns8(@TRendererWall8.midwalls8);
  TRendererWall8.R_FlashWallColumns8(@TRendererWall8.lowerwalls8);
  TRendererWall8.R_FlashWallColumns8(@TRendererWall8.upperwalls8);
  {$IFDEF FLOORS3DVIS}
  // JVAL: 3d Floors
  TRendererWall8.R_FlashWallColumns8(@TRendererWall8.midwalls8b);
  TRendererWall8.R_FlashWallColumns8(@TRendererWall8.lowerwalls8b);
  TRendererWall8.R_FlashWallColumns8(@TRendererWall8.upperwalls8b);
  {$ENDIF}
  {$ENDIF}
end;
