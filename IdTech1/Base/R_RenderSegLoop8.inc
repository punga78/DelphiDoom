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
  pceilingclip := @ceilingclip[rwx];
  pfloorclip := @floorclip[rwx];
  while rwx < rwstopx do
  begin
    // mark floor / ceiling areas
    {$IFDEF USEDOUBLE}
    {$IFDEF CPUX86}
    yl := Trunc((TRendererSegs2.topfrac_dbl + (HEIGHTUNIT - 1)) / HEIGHTUNIT);
    {$ELSE}
    yl := TX87Double.TruncOffsetDivide(TRendererSegs2.topfrac_dbl, HEIGHTUNIT - 1, 0, HEIGHTUNIT);
    {$ENDIF}
    {$ELSE}
    yl := (TRendererSegs.topfrac + (HEIGHTUNIT - 1)) shr HEIGHTBITS;
    {$ENDIF}
    if yl > viewheight then
      yl := viewheight + 1;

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
        ceilingplane.top[rwx] := top;
        ceilingplane.bottom[rwx] := bottom;
        {$IFDEF DEBUG}
        R_DebugCheckVisPlane(ceilingplane);
        {$ENDIF}
      end;
      // SoM: this should be set here
      // JVAL: Also prevent problems in multithreading rendering
{$IFDEF TALL_WALL}
  if bottom > viewheight then
    pceilingclip^ := viewheight
  else if bottom < 0 then
    pceilingclip^ := -1
  else
{$ENDIF}
      pceilingclip^ := bottom;
      {$IFDEF DEBUG}
      R_CheckClipItem(pceilingclip);
      R_CheckClipItem(pfloorclip);
      {$ENDIF}
    end;

    {$IFDEF USEDOUBLE}
    yh := Trunc(TRendererSegs2.bottomfrac_dbl / HEIGHTUNIT);
    {$ELSE}
    yh := TRendererSegs.bottomfrac shr HEIGHTBITS;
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
        floorplane.top[rwx] := top;
        floorplane.bottom[rwx] := bottom;
        {$IFDEF DEBUG}
        R_DebugCheckVisPlane(floorplane);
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
      R_CheckClipItem(pfloorclip);
      R_CheckClipItem(pceilingclip);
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
      tandist := TEngineFixedRoutines.FixedMul(finetangent[angle], TRendererSegs.rw_distance);
      texturecolumn := TRendererSegs.rw_offset_mid - tandist;
      {$ELSE}
      texturecolumn := TRendererSegs.rw_offset - TEngineFixedRoutines.FixedMul(finetangent[angle], TRendererSegs.rw_distance);
      {$ENDIF}

      texturecolumnhi := texturecolumn shr (FRACBITS - DC_HIRESBITS);
      texturecolumn := texturecolumn shr FRACBITS;
      // calculate lighting
      {$IFDEF USEDOUBLE}
      {$IFDEF CPUX86}
      index := TDelphiRoutines._SHR(Round(TRendererSegs2.rw_scale_dbl * 320 / SCREENWIDTH), LIGHTSCALESHIFT);
      {$ELSE}
      index := TDelphiRoutines._SHR(TX87Double.RoundMulDivide(TRendererSegs2.rw_scale_dbl, 320, SCREENWIDTH), LIGHTSCALESHIFT);
      {$ENDIF}
      {$ELSE}
      // Old code: index := _SHR(rw_scale * 320 div SCREENWIDTH, LIGHTSCALESHIFT);
      index := TRendererSegs.rw_scale div TRendererMain.renderlightscale;
      {$ENDIF}

      if index >= MAXLIGHTSCALE then
        index := MAXLIGHTSCALE - 1
      else if index < 0 then
        index := 0;

      dc_colormap := TRendererSegs.walllights[index];
{$IFDEF FLOORS3DVIS}
      if TRendererMain.fixedcolormap <> nil then
      begin
        dc_colormap := TRendererMain.fixedcolormap;
        segloopcolormap1 := TRendererMain.fixedcolormap;
        dc_colormap2 := TRendererMain.fixedcolormap;
        segloopcolormap2 := TRendererMain.fixedcolormap;
      end
      else
      begin
        segloopcolormap1 := dc_colormap;
        dc_colormap2 := walllights2[index];
        segloopcolormap2 := dc_colormap2;
      end;
{$ENDIF}

      dc_x := rwx;
      {$IFDEF USEDOUBLE}
      {$IFDEF CPUX86}
      dc_iscale := round($100000000 / TRendererSegs2.rw_scale_dbl);
      {$ELSE}
      dc_iscale := TX87Double.RoundQuotient(4294967296.0, TRendererSegs2.rw_scale_dbl);
      {$ENDIF}
      {$ELSE}
      dc_iscale := LongWord($ffffffff) div LongWord(TRendererSegs.rw_scale);
      {$ENDIF}
    end;

    // draw the wall tiers
    if TRendererSegs.midtexture <> 0 then
    begin
      // single sided line
      dc_texturemid := TRendererSegs.rw_midtexturemid;
      dc_height := TRendererSegs.rw_midtextureheight;

      dc_source := TRendererData.R_GetColumn(TRendererSegs.midtexture, texturecolumn);
{$IFDEF FLOORS3DVIS}
      if pds.midvis <> nil then
      begin
        TRendererRanges.R_SubtractRange(yh, yl, NativeInt(segloopcolormap1),
                        pds.midvis.realbottom[rwx], pds.midvis.realtop[rwx], NativeInt(segloopcolormap2),
                        @r, totalclip);

        if r.count <> 0 then
        begin
          dc_yl := r.ceilingheight[0];
          dc_yh := r.floorheight[0];
          dc_colormap := PByteArray(r.lightlevel[0]);

          {$IFDEF RENDERSEGOPTIMIZED}
          TRendererWall8.R_StoreWallColumn8(@midwalls8);
          if totalclip then
            TRendererWall8.R_FlashWallColumns8(@midwalls8);
          {$ELSE}
          TRendererSegs.midwallcolfunc();
          {$ENDIF}
          {$IFDEF USEZBUFFER}
          TRendererZBuffer.R_DrawColumnToZBuffer;
          {$ENDIF}
          dc_yl := r.ceilingheight[1];
          dc_yh := r.floorheight[1];
          dc_colormap := PByteArray(r.lightlevel[1]);

          {$IFDEF RENDERSEGOPTIMIZED}
          if totalclip then
            TRendererWall8.R_FlashWallColumns8(@midwalls8b)
          else
            TRendererWall8.R_StoreWallColumn8(@midwalls8b);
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
          TRendererWall8.R_FlashWallColumns8(@midwalls8);
          TRendererWall8.R_FlashWallColumns8(@midwalls8b);
          {$ENDIF}
        end;
      end
      else
      begin
{$ENDIF}
      dc_yl := yl;
      dc_yh := yh;
// JVAL: 20200105 - Avoid erroneous yh, yl on on drawsegs with double arithmetic
{$IFDEF USEDOUBLE}
      if dc_yh < 0 then
        dc_yh := 0;
      if dc_yl <= dc_yh then
      begin
{$ENDIF}
        {$IFDEF RENDERSEGOPTIMIZED}
        TRendererWall8.R_StoreWallColumn8(@midwalls8);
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
      pceilingclip^ := viewheight;
      pfloorclip^ := -1;
    end
    else
    begin
      // two sided line
      if TRendererSegs.toptexture <> 0 then
      begin
        // top wall
        {$IFDEF USEDOUBLE}
        mid := Trunc(TRendererSegs2.pixhigh_dbl / HEIGHTUNIT);
        {$IFDEF CPUX86}
        TRendererSegs2.pixhigh_dbl := TRendererSegs2.pixhigh_dbl + TRendererSegs2.pixhighstep_dbl;
        {$ELSE}
        TRendererSegs2.pixhigh_dbl := TX87Double.Add(TRendererSegs2.pixhigh_dbl, TRendererSegs2.pixhighstep_dbl);
        {$ENDIF}
        {$ELSE}
        mid := TRendererSegs.pixhigh shr HEIGHTBITS;
        TRendererSegs.pixhigh := TRendererSegs.pixhigh + TRendererSegs.pixhighstep;
        {$ENDIF}

        if mid >= pfloorclip^ then
          mid := pfloorclip^ - 1;

        if mid >= yl then
        begin
          dc_texturemid := TRendererSegs.rw_toptexturemid;
          dc_height := TRendererSegs.rw_toptextureheight;
          {$IFDEF SPECIALOFFSETS}
          toptexturecolumn := TRendererSegs.rw_offset_top - tandist;
          toptexturecolumn := toptexturecolumn shr FRACBITS;
          dc_source := TRendererData.R_GetColumn(TRendererSegs.toptexture, toptexturecolumn);
          {$ELSE}
          dc_source := TRendererData.R_GetColumn(TRendererSegs.toptexture, texturecolumn);
          {$ENDIF}

    {$IFDEF FLOORS3DVIS}
          if pds.midvis <> nil then
          begin
            TRendererRanges.R_SubtractRange(mid, yl, NativeInt(segloopcolormap1),
                            pds.midvis.realbottom[rwx], pds.midvis.realtop[rwx], NativeInt(segloopcolormap2),
                            @r, totalclip);

            if r.count <> 0 then
            begin
              dc_yl := r.ceilingheight[0];
              dc_yh := r.floorheight[0];
              dc_colormap := PByteArray(r.lightlevel[0]);

              {$IFDEF RENDERSEGOPTIMIZED}
              TRendererWall8.R_StoreWallColumn8(@upperwalls8);
              if totalclip then
                TRendererWall8.R_FlashWallColumns8(@upperwalls8);
              {$ELSE}
              TRendererSegs.topwallcolfunc();
              {$ENDIF}
              {$IFDEF USEZBUFFER}
              TRendererZBuffer.R_DrawColumnToZBuffer;
              {$ENDIF}
              dc_yl := r.ceilingheight[1];
              dc_yh := r.floorheight[1];
              dc_colormap := PByteArray(r.lightlevel[1]);

              {$IFDEF RENDERSEGOPTIMIZED}
              if totalclip then
                TRendererWall8.R_FlashWallColumns8(@upperwalls8b)
              else
                TRendererWall8.R_StoreWallColumn8(@upperwalls8b);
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
              TRendererWall8.R_FlashWallColumns8(@upperwalls8);
              TRendererWall8.R_FlashWallColumns8(@upperwalls8b);
              {$ENDIF}
            end;
          end
          else
          begin
    {$ENDIF}

          dc_yl := yl;
          dc_yh := mid;
          {$IFDEF RENDERSEGOPTIMIZED}
          TRendererWall8.R_StoreWallColumn8(@upperwalls8);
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
    if mid > viewheight then
      pceilingclip^ := viewheight
    else if mid < 0 then
      pceilingclip^ := -1
    else
{$ENDIF}
          pceilingclip^ := mid;
          {$IFDEF DEBUG}
          R_CheckClipItem(pceilingclip);
          R_CheckClipItem(pfloorclip);
          {$ENDIF}
        end
        else
        begin
{$IFDEF TALL_WALL}
    if yl - 1 > viewheight then
      pceilingclip^ := viewheight
    else if yl < 1 then
      pceilingclip^ := -1
    else
{$ENDIF}
          pceilingclip^ := yl - 1;
          {$IFDEF DEBUG}
          R_CheckClipItem(pceilingclip);
          R_CheckClipItem(pfloorclip);
          {$ENDIF}
        end;
      end
      else
      begin
        // no top wall
        if TRendererSegs.markceiling then
        begin
{$IFDEF TALL_WALL}
    if yl - 1 > viewheight then
      pceilingclip^ := viewheight
    else if yl < 1 then
      pceilingclip^ := -1
    else
{$ENDIF}
          pceilingclip^ := yl - 1;
          {$IFDEF DEBUG}
          R_CheckClipItem(pceilingclip);
          R_CheckClipItem(pfloorclip);
          {$ENDIF}
        end;
      end;

      if TRendererSegs.bottomtexture <> 0 then
      begin
        // bottom wall
        {$IFDEF USEDOUBLE}
        {$IFDEF CPUX86}
        mid := Trunc((TRendererSegs2.pixlow_dbl + HEIGHTUNIT - 1) / HEIGHTUNIT);
        TRendererSegs2.pixlow_dbl := TRendererSegs2.pixlow_dbl + TRendererSegs2.pixlowstep_dbl;
        {$ELSE}
        mid := TX87Double.TruncOffsetDivide(TRendererSegs2.pixlow_dbl, HEIGHTUNIT, -1, HEIGHTUNIT);
        TRendererSegs2.pixlow_dbl := TX87Double.Add(TRendererSegs2.pixlow_dbl, TRendererSegs2.pixlowstep_dbl);
        {$ENDIF}
        {$ELSE}
        mid := (TRendererSegs.pixlow + HEIGHTUNIT - 1) shr HEIGHTBITS;
        TRendererSegs.pixlow := TRendererSegs.pixlow + TRendererSegs.pixlowstep;
        {$ENDIF}

        // no space above wall?
        if mid <= pceilingclip^ then
          mid := pceilingclip^ + 1;

        if mid <= yh then
        begin
          dc_texturemid := TRendererSegs.rw_bottomtexturemid;
          dc_height := TRendererSegs.rw_bottomtextureheight;
          {$IFDEF SPECIALOFFSETS}
          bottomtexturecolumn := TRendererSegs.rw_offset_bot - tandist;
          bottomtexturecolumn := bottomtexturecolumn shr FRACBITS;
          dc_source := TRendererData.R_GetColumn(TRendererSegs.toptexture, bottomtexturecolumn);
          {$ELSE}
          dc_source := TRendererData.R_GetColumn(TRendererSegs.bottomtexture, texturecolumn);
          {$ENDIF}

    {$IFDEF FLOORS3DVIS}
          if pds.midvis <> nil then
          begin
            TRendererRanges.R_SubtractRange(yh, mid, NativeInt(segloopcolormap1),
                            pds.midvis.realbottom[rwx], pds.midvis.realtop[rwx], NativeInt(segloopcolormap2),
                            @r, totalclip);

            if r.count <> 0 then
            begin
              dc_yl := r.ceilingheight[0];
              dc_yh := r.floorheight[0];
              dc_colormap := PByteArray(r.lightlevel[0]);

              {$IFDEF RENDERSEGOPTIMIZED}
              TRendererWall8.R_StoreWallColumn8(@lowerwalls8);
              if totalclip then
                TRendererWall8.R_FlashWallColumns8(@lowerwalls8);
              {$ELSE}
              TRendererSegs.bottomwallcolfunc();
              {$ENDIF}
              {$IFDEF USEZBUFFER}
              TRendererZBuffer.R_DrawColumnToZBuffer;
              {$ENDIF}
              dc_yl := r.ceilingheight[1];
              dc_yh := r.floorheight[1];
              dc_colormap := PByteArray(r.lightlevel[1]);

              {$IFDEF RENDERSEGOPTIMIZED}
              if totalclip then
                TRendererWall8.R_FlashWallColumns8(@lowerwalls8b)
              else
                TRendererWall8.R_StoreWallColumn8(@lowerwalls8b);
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
              TRendererWall8.R_FlashWallColumns8(@lowerwalls8);
              TRendererWall8.R_FlashWallColumns8(@lowerwalls8b);
              {$ENDIF}
            end;
          end
          else
          begin
    {$ENDIF}
          dc_yl := mid;
          dc_yh := yh;
          {$IFDEF RENDERSEGOPTIMIZED}
          TRendererWall8.R_StoreWallColumn8(@lowerwalls8);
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
          R_CheckClipItem(pfloorclip);
          R_CheckClipItem(pceilingclip);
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
          R_CheckClipItem(pfloorclip);
          R_CheckClipItem(pceilingclip);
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
          R_CheckClipItem(pfloorclip);
          R_CheckClipItem(pceilingclip);
          {$ENDIF}
        end;
      end;

      if TRendererSegs.maskedtexture then
      begin
        // save texturecol
        // for backdrawing of masked mid texture
        TRendererSegs.maskedtexturecol[rwx] := texturecolumnhi;
{$IFDEF FLOORS3D}
        if pds.thicksidecol <> nil then            // JVAL: 3d Floors
          pds.thicksidecol[rwx] := texturecolumnhi;// JVAL: 3d Floors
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
  TRendererWall8.R_FlashWallColumns8(@midwalls8);
  TRendererWall8.R_FlashWallColumns8(@lowerwalls8);
  TRendererWall8.R_FlashWallColumns8(@upperwalls8);
  {$IFDEF FLOORS3DVIS}
  // JVAL: 3d Floors
  TRendererWall8.R_FlashWallColumns8(@midwalls8b);
  TRendererWall8.R_FlashWallColumns8(@lowerwalls8b);
  TRendererWall8.R_FlashWallColumns8(@upperwalls8b);
  {$ENDIF}
  {$ENDIF}
end;
