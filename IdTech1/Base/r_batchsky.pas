//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit r_batchsky;

interface

type
  /// <summary>
  ///   The batched sky columns as static methods (issue #266)
  /// </summary>
  TRendererBatchSky = class sealed
  strict private
    class procedure R_DrawBatchSkyColumns8; static;
    class procedure R_DrawBatchSkyColumns32; static;
  public
    //==============================================================================
    //
    // R_StoreSkyColumn8
    //
    //==============================================================================
    /// <summary>Adds the current 8 bit sky column to the batch.</summary>
    class procedure R_StoreSkyColumn8; static;
    //==============================================================================
    //
    // R_FlashSkyColumns8
    //
    //==============================================================================
    /// <summary>Draws the pending 8 bit sky columns.</summary>
    class procedure R_FlashSkyColumns8; static;
    //==============================================================================
    //
    // R_StoreSkyColumn32
    //
    //==============================================================================
    /// <summary>Adds the current 32 bit sky column to the batch.</summary>
    class procedure R_StoreSkyColumn32; static;
    //==============================================================================
    //
    // R_FlashSkyColumns32
    //
    //==============================================================================
    /// <summary>Draws the pending 32 bit sky columns.</summary>
    class procedure R_FlashSkyColumns32; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  m_fixed,
  r_cache_walls,
  r_column,
  r_draw,
  r_main;

type
  skyrenderinfo8_t = record
    dc_source: PByteArray;
    dc_yh, dc_yl, dc_x: Integer;
  end;
  Pskyrenderinfo8_t = ^skyrenderinfo8_t;

  batchskyrenderinfo8_t = record
    numskies: integer;
    skies: array[0..MAXBATCHWALLS - 1] of skyrenderinfo8_t;
  end;

type
  skyrenderinfo32_t = record
    dc_source32: PLongWordArray;
    dc_yh, dc_yl, dc_x: Integer;
  end;
  Pskyrenderinfo32_t = ^skyrenderinfo32_t;

  batchskyrenderinfo32_t = record
    numskies: integer;
    skies: array[0..MAXBATCHWALLS - 1] of skyrenderinfo32_t;
  end;
  Pbatchskyrenderinfo32_t = ^batchskyrenderinfo32_t;

type
  /// <summary>Global state of the unit (issue #266, wave 8)</summary>
  TRendererBatchSkyData = class sealed
  public
    class var
      skies8: batchskyrenderinfo8_t;
      skies32: batchskyrenderinfo32_t;
  end;

//==============================================================================
//
// R_StoreSkyColumn8
//
//==============================================================================
class procedure TRendererBatchSky.R_StoreSkyColumn8;
var
  LSk: Pskyrenderinfo8_t;
begin
  if TRendererBatchSkyData.skies8.numskies > 0 then
    if TRendererColumnDrawers.dc_x <> TRendererBatchSkyData.skies8.skies[TRendererBatchSkyData.skies8.numskies - 1].dc_x + 1 then
      R_FlashSkyColumns8;

  LSk := @TRendererBatchSkyData.skies8.skies[TRendererBatchSkyData.skies8.numskies];
  LSk.dc_source := TRendererColumnDrawers.dc_source;
  LSk.dc_yh := TRendererColumnDrawers.dc_yh;
  LSk.dc_yl := TRendererColumnDrawers.dc_yl;
  LSk.dc_x := TRendererColumnDrawers.dc_x;
  inc(TRendererBatchSkyData.skies8.numskies);
  if TRendererBatchSkyData.skies8.numskies = MAXBATCHWALLS then
    R_FlashSkyColumns8;
end;

//==============================================================================
//
// R_DrawBatchSkyColumns8
//
//==============================================================================
class procedure TRendererBatchSky.R_DrawBatchSkyColumns8;
var
  LSk: Pskyrenderinfo8_t;
  LYpos: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
  LSwidth2: integer;
  LSpot: integer;

  LDc_source1: PByteArray;
  LDc_source2: PByteArray;
  LDc_source3: PByteArray;
  LDc_source4: PByteArray;
  LDc_source5: PByteArray;
  LDc_source6: PByteArray;
  LDc_source7: PByteArray;
  LDc_source8: PByteArray;

  LI: integer;

  LMin_yh, LMax_yl: integer;
  LMax_yh, LMin_yl: integer;

  LBuf: fourbytes_t;
begin
  LSk := @TRendererBatchSkyData.skies8.skies[0];
  LMin_yh := LSk.dc_yh;
  LMax_yl := LSk.dc_yl;
  LMax_yh := LSk.dc_yh;
  LMin_yl := LSk.dc_yl;

  for LI := 1 to MAXBATCHWALLS - 1 do
  begin
    inc(LSk);
    if LSk.dc_yh < LMin_yh then
      LMin_yh := LSk.dc_yh;
    if LSk.dc_yl > LMax_yl then
      LMax_yl := LSk.dc_yl;
    if LSk.dc_yh > LMax_yh then
      LMax_yh := LSk.dc_yh;
    if LSk.dc_yl < LMin_yl then
      LMin_yl := LSk.dc_yl;
  end;

  if LMax_yl < 0 then
    LMax_yl := 0
  else if LMax_yl >= TGameDefState.SCREENHEIGHT then
    LMax_yl := TGameDefState.SCREENHEIGHT - 1;
  if LMin_yl < 0 then
    LMin_yl := 0
  else if LMin_yl >= TGameDefState.SCREENHEIGHT then
    LMin_yl := TGameDefState.SCREENHEIGHT - 1;
  if LMin_yh < 0 then
    LMin_yh := 0
  else if LMin_yh >= TGameDefState.SCREENHEIGHT then
    LMin_yh := TGameDefState.SCREENHEIGHT - 1;
  if LMax_yh < 0 then
    LMax_yh := 0
  else if LMax_yh >= TGameDefState.SCREENHEIGHT then
    LMax_yh := TGameDefState.SCREENHEIGHT - 1;

  LSk := @TRendererBatchSkyData.skies8.skies[0];
  LDest := @((TRendererDraw.ylookup[LMin_yl]^)[TRendererDraw.columnofs[LSk.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (LMin_yl - TRendererMain.centery) * LFracstep;
  LDc_source1 := LSk.dc_source;
  inc(LSk);

  LDc_source2 := LSk.dc_source;
  inc(LSk);

  LDc_source3 := LSk.dc_source;
  inc(LSk);

  LDc_source4 := LSk.dc_source;
  inc(LSk);

  LDc_source5 := LSk.dc_source;
  inc(LSk);

  LDc_source6 := LSk.dc_source;
  inc(LSk);

  LDc_source7 := LSk.dc_source;
  inc(LSk);

  LDc_source8 := LSk.dc_source;

  LSwidth := TGameDefState.SCREENWIDTH - (MAXBATCHWALLS - 1);
  LSwidth2 := TGameDefState.SCREENWIDTH - (MAXBATCHWALLS - 4);

  LYpos := LMin_yl;
  while LYpos < LMax_yl do
  begin
    LSk := @TRendererBatchSkyData.skies8.skies[0];
{$IFDEF STRIFE}
    LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;
{$ELSE}
    LSpot := Cardinal(LFrac) shr FRACBITS;
    if LSpot > 127 then
      LSpot := 127 - (LSpot and 127);
{$ENDIF}
    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDest^ := LDc_source1[LSpot];
    inc(LDest);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDest^ := LDc_source2[LSpot];
    inc(LDest);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDest^ := LDc_source3[LSpot];
    inc(LDest);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDest^ := LDc_source4[LSpot];
    inc(LDest);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDest^ := LDc_source5[LSpot];
    inc(LDest);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDest^ := LDc_source6[LSpot];
    inc(LDest);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDest^ := LDc_source7[LSpot];
    inc(LDest);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDest^ := LDc_source8[LSpot];

    inc(LFrac, LFracstep);
    LDest := PByte(NativeInt(LDest) + LSwidth);
    inc(LYpos);
  end;

  while LYpos <= LMin_yh do
  begin
{$IFDEF STRIFE}
    LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;
{$ELSE}
    LSpot := Cardinal(LFrac) shr FRACBITS;
    if LSpot > 127 then
      LSpot := 127 - (LSpot and 127);
{$ENDIF}
    LBuf.byte1 := LDc_source1[LSpot];
    LBuf.byte2 := LDc_source2[LSpot];
    LBuf.byte3 := LDc_source3[LSpot];
    LBuf.byte4 := LDc_source4[LSpot];
    PLongWord(LDest)^ := PLongWord(@LBuf)^;
    inc(LDest, 4);

    LBuf.byte1 := LDc_source5[LSpot];
    LBuf.byte2 := LDc_source6[LSpot];
    LBuf.byte3 := LDc_source7[LSpot];
    LBuf.byte4 := LDc_source8[LSpot];
    PLongWord(LDest)^ := PLongWord(@LBuf)^;

    LDest := PByte(NativeInt(LDest) + LSwidth2);
    inc(LFrac, LFracstep);
    inc(LYpos);

  end;

  while LYpos <= LMax_yh do
  begin
    LSk := @TRendererBatchSkyData.skies8.skies[0];
{$IFDEF STRIFE}
    LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;
{$ELSE}
    LSpot := Cardinal(LFrac) shr FRACBITS;
    if LSpot > 127 then
      LSpot := 127 - (LSpot and 127);
{$ENDIF}
    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDest^ := LDc_source1[LSpot];
    inc(LDest);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDest^ := LDc_source2[LSpot];
    inc(LDest);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDest^ := LDc_source3[LSpot];
    inc(LDest);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDest^ := LDc_source4[LSpot];
    inc(LDest);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDest^ := LDc_source5[LSpot];
    inc(LDest);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDest^ := LDc_source6[LSpot];
    inc(LDest);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDest^ := LDc_source7[LSpot];
    inc(LDest);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDest^ := LDc_source8[LSpot];

    LDest := PByte(NativeInt(LDest) + LSwidth);
    inc(LFrac, LFracstep);
    inc(LYpos);
  end;

end;

//==============================================================================
//
// R_FlashSkyColumns8
//
//==============================================================================
class procedure TRendererBatchSky.R_FlashSkyColumns8;
var
  LI: integer;
  LSk: Pskyrenderinfo8_t;
  LOld_dc_source: PByteArray;
  LOld_dc_yh: integer;
  LOld_dc_yl: integer;
  LOld_dc_x: integer;
begin
  if TRendererBatchSkyData.skies8.numskies = 0 then
    exit;

  if TRendererBatchSkyData.skies8.numskies = MAXBATCHWALLS then
  begin
    R_DrawBatchSkyColumns8;
  end
  else
  begin
    LOld_dc_source := TRendererColumnDrawers.dc_source;
    LOld_dc_yh := TRendererColumnDrawers.dc_yh;
    LOld_dc_yl := TRendererColumnDrawers.dc_yl;
    LOld_dc_x := TRendererColumnDrawers.dc_x;
    LSk := @TRendererBatchSkyData.skies8.skies[0];
    for LI := 0 to TRendererBatchSkyData.skies8.numskies - 1 do
    begin
      TRendererColumnDrawers.dc_source := LSk.dc_source;
      TRendererColumnDrawers.dc_yh := LSk.dc_yh;
      TRendererColumnDrawers.dc_yl := LSk.dc_yl;
      TRendererColumnDrawers.dc_x := LSk.dc_x;
      TRendererMain.skycolfunc();
      inc(LSk);
    end;
    TRendererColumnDrawers.dc_source := LOld_dc_source;
    TRendererColumnDrawers.dc_yh := LOld_dc_yh;
    TRendererColumnDrawers.dc_yl := LOld_dc_yl;
    TRendererColumnDrawers.dc_x := LOld_dc_x;
  end;

  TRendererBatchSkyData.skies8.numskies := 0;
end;

//==============================================================================
//
// R_StoreSkyColumn32
//
//==============================================================================
class procedure TRendererBatchSky.R_StoreSkyColumn32;
var
  LSk: Pskyrenderinfo32_t;
begin
  if TRendererBatchSkyData.skies32.numskies > 0 then
    if TRendererColumnDrawers.dc_x <> TRendererBatchSkyData.skies32.skies[TRendererBatchSkyData.skies32.numskies - 1].dc_x + 1 then
      R_FlashSkyColumns32;

  LSk := @TRendererBatchSkyData.skies32.skies[TRendererBatchSkyData.skies32.numskies];
  LSk.dc_source32 := TRendererColumnDrawers.dc_source32;
  LSk.dc_yh := TRendererColumnDrawers.dc_yh;
  LSk.dc_yl := TRendererColumnDrawers.dc_yl;
  LSk.dc_x := TRendererColumnDrawers.dc_x;
  inc(TRendererBatchSkyData.skies32.numskies);
  if TRendererBatchSkyData.skies32.numskies = MAXBATCHWALLS then
    R_FlashSkyColumns32;
end;

//==============================================================================
//
// R_DrawBatchSkyColumns32
//
//==============================================================================
class procedure TRendererBatchSky.R_DrawBatchSkyColumns32;
var
  LSk: Pskyrenderinfo32_t;
  LYpos: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
  LAnd_mask: integer;
  LSpot: integer;

  LDc_source1: PLongWordArray;
  LDc_source2: PLongWordArray;
  LDc_source3: PLongWordArray;
  LDc_source4: PLongWordArray;
  LDc_source5: PLongWordArray;
  LDc_source6: PLongWordArray;
  LDc_source7: PLongWordArray;
  LDc_source8: PLongWordArray;

  LI: integer;

  LMin_yh, LMax_yl: integer;
  LMax_yh, LMin_yl: integer;

begin
  LSk := @TRendererBatchSkyData.skies32.skies[0];
  LMin_yh := LSk.dc_yh;
  LMax_yl := LSk.dc_yl;
  LMax_yh := LSk.dc_yh;
  LMin_yl := LSk.dc_yl;

  for LI := 1 to MAXBATCHWALLS - 1 do
  begin
    inc(LSk);
    if LSk.dc_yh < LMin_yh then
      LMin_yh := LSk.dc_yh;
    if LSk.dc_yl > LMax_yl then
      LMax_yl := LSk.dc_yl;
    if LSk.dc_yh > LMax_yh then
      LMax_yh := LSk.dc_yh;
    if LSk.dc_yl < LMin_yl then
      LMin_yl := LSk.dc_yl;
  end;

  if LMax_yl < 0 then
    LMax_yl := 0
  else if LMax_yl >= TGameDefState.SCREENHEIGHT then
    LMax_yl := TGameDefState.SCREENHEIGHT - 1;
  if LMin_yl < 0 then
    LMin_yl := 0
  else if LMin_yl >= TGameDefState.SCREENHEIGHT then
    LMin_yl := TGameDefState.SCREENHEIGHT - 1;
  if LMin_yh < 0 then
    LMin_yh := 0
  else if LMin_yh >= TGameDefState.SCREENHEIGHT then
    LMin_yh := TGameDefState.SCREENHEIGHT - 1;
  if LMax_yh < 0 then
    LMax_yh := 0
  else if LMax_yh >= TGameDefState.SCREENHEIGHT then
    LMax_yh := TGameDefState.SCREENHEIGHT - 1;

  LSk := @TRendererBatchSkyData.skies32.skies[0];
  LDestl := @((TRendererDraw.ylookupl[LMin_yl]^)[TRendererDraw.columnofs[LSk.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (LMin_yl - TRendererMain.centery) * LFracstep;

  LFracstep := LFracstep * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  LFrac := LFrac * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  LAnd_mask := 128 * (1 shl TRendererColumnDrawers.dc_texturefactorbits) - 1;

  LDc_source1 := LSk.dc_source32;
  inc(LSk);

  LDc_source2 := LSk.dc_source32;
  inc(LSk);

  LDc_source3 := LSk.dc_source32;
  inc(LSk);

  LDc_source4 := LSk.dc_source32;
  inc(LSk);

  LDc_source5 := LSk.dc_source32;
  inc(LSk);

  LDc_source6 := LSk.dc_source32;
  inc(LSk);

  LDc_source7 := LSk.dc_source32;
  inc(LSk);

  LDc_source8 := LSk.dc_source32;

  LSwidth := TGameDefState.SCREENWIDTH - (MAXBATCHWALLS - 1);

  LYpos := LMin_yl;
  while LYpos < LMax_yl do
  begin
    LSk := @TRendererBatchSkyData.skies32.skies[0];
{$IFDEF STRIFE}
    LSpot := (Cardinal(LFrac) shr FRACBITS) and LAnd_mask;
{$ELSE}
    LSpot := Cardinal(LFrac) shr FRACBITS;
    if LSpot > LAnd_mask then
      LSpot := LAnd_mask - (LSpot and LAnd_mask);
{$ENDIF}
    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDestl^ := LDc_source1[LSpot];
    inc(LDestl);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDestl^ := LDc_source2[LSpot];
    inc(LDestl);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDestl^ := LDc_source3[LSpot];
    inc(LDestl);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDestl^ := LDc_source4[LSpot];
    inc(LDestl);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDestl^ := LDc_source5[LSpot];
    inc(LDestl);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDestl^ := LDc_source6[LSpot];
    inc(LDestl);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDestl^ := LDc_source7[LSpot];
    inc(LDestl);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDestl^ := LDc_source8[LSpot];

    inc(LDestl, LSwidth);
    inc(LFrac, LFracstep);
    inc(LYpos);
  end;

  while LYpos <= LMin_yh do
  begin
{$IFDEF STRIFE}
    LSpot := (Cardinal(LFrac) shr FRACBITS) and LAnd_mask;
{$ELSE}
    LSpot := Cardinal(LFrac) shr FRACBITS;
    if LSpot > LAnd_mask then
      LSpot := LAnd_mask - (LSpot and LAnd_mask);
{$ENDIF}
    LDestl^ := LDc_source1[LSpot];
    inc(LDestl);

    LDestl^ := LDc_source2[LSpot];
    inc(LDestl);

    LDestl^ := LDc_source3[LSpot];
    inc(LDestl);

    LDestl^ := LDc_source4[LSpot];
    inc(LDestl);

    LDestl^ := LDc_source5[LSpot];
    inc(LDestl);

    LDestl^ := LDc_source6[LSpot];
    inc(LDestl);

    LDestl^ := LDc_source7[LSpot];
    inc(LDestl);

    LDestl^ := LDc_source8[LSpot];

    inc(LDestl, LSwidth);
    inc(LFrac, LFracstep);
    inc(LYpos);

  end;

  while LYpos <= LMax_yh do
  begin
    LSk := @TRendererBatchSkyData.skies32.skies[0];
{$IFDEF STRIFE}
    LSpot := (Cardinal(LFrac) shr FRACBITS) and LAnd_mask;
{$ELSE}
    LSpot := Cardinal(LFrac) shr FRACBITS;
    if LSpot > LAnd_mask then
      LSpot := LAnd_mask - (LSpot and LAnd_mask);
{$ENDIF}
    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDestl^ := LDc_source1[LSpot];
    inc(LDestl);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDestl^ := LDc_source2[LSpot];
    inc(LDestl);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDestl^ := LDc_source3[LSpot];
    inc(LDestl);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDestl^ := LDc_source4[LSpot];
    inc(LDestl);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDestl^ := LDc_source5[LSpot];
    inc(LDestl);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDestl^ := LDc_source6[LSpot];
    inc(LDestl);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDestl^ := LDc_source7[LSpot];
    inc(LDestl);
    inc(LSk);

    if (LYpos >= LSk.dc_yl) and (LYpos <= LSk.dc_yh) then
      LDestl^ := LDc_source8[LSpot];

    inc(LDestl, LSwidth);
    inc(LFrac, LFracstep);
    inc(LYpos);
  end;

end;

//==============================================================================
//
// R_FlashSkyColumns32
//
//==============================================================================
class procedure TRendererBatchSky.R_FlashSkyColumns32;
var
  LI: integer;
  LSk: Pskyrenderinfo32_t;
  LOld_dc_source32: PLongWordArray;
  LOld_dc_yh: integer;
  LOld_dc_yl: integer;
  LOld_dc_x: integer;
begin
  if TRendererBatchSkyData.skies32.numskies = 0 then
    exit;

  if TRendererBatchSkyData.skies32.numskies = MAXBATCHWALLS then
  begin
    R_DrawBatchSkyColumns32;
  end
  else
  begin
    LOld_dc_source32 := TRendererColumnDrawers.dc_source32;
    LOld_dc_yh := TRendererColumnDrawers.dc_yh;
    LOld_dc_yl := TRendererColumnDrawers.dc_yl;
    LOld_dc_x := TRendererColumnDrawers.dc_x;
    LSk := @TRendererBatchSkyData.skies32.skies[0];
    for LI := 0 to TRendererBatchSkyData.skies32.numskies - 1 do
    begin
      TRendererColumnDrawers.dc_source32 := LSk.dc_source32;
      TRendererColumnDrawers.dc_yh := LSk.dc_yh;
      TRendererColumnDrawers.dc_yl := LSk.dc_yl;
      TRendererColumnDrawers.dc_x := LSk.dc_x;
      TRendererMain.skycolfunc();
      inc(LSk);
    end;
    TRendererColumnDrawers.dc_source32 := LOld_dc_source32;
    TRendererColumnDrawers.dc_yh := LOld_dc_yh;
    TRendererColumnDrawers.dc_yl := LOld_dc_yl;
    TRendererColumnDrawers.dc_x := LOld_dc_x;
  end;

  TRendererBatchSkyData.skies32.numskies := 0;
end;

end.
