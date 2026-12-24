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
// DESCRIPTION:
//  Z-buffer struct
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_zbuffer;

{$I Doom32.inc}

interface

uses
  doomdef,
  p_mobj_h,
  r_defs,
  r_column,
  r_span;

type
  zbufferitem_t = record
    start, stop: integer;
    depth: Cardinal;
    seg: Pseg_t;
    mo: Pmobj_t;
    pass: Integer;
    planeheightz: Integer;
  end;
  Pzbufferitem_t = ^zbufferitem_t;
  zbufferitem_tArray = array[0..$FF] of zbufferitem_t;
  Pzbufferitem_tArray = ^zbufferitem_tArray;
  zbuffercolumncache_t = array[0..MAXHEIGHT] of Pzbufferitem_t;
  Pzbuffercolumncache_t = ^zbuffercolumncache_t;

  zbuffer_t = record
    items: Pzbufferitem_tArray;
    numitems: integer;
    numrealitems: integer;
  end;
  Pzbuffer_t = ^zbuffer_t;

//==============================================================================
//
// R_StartZBuffer
//
//==============================================================================

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererZBuffer = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      zbufferactive: boolean = true;
    class var
      Zspans: array[0..MAXHEIGHT] of zbuffer_t;
      Zcolumns: array[0..MAXWIDTH] of zbuffer_t;
  public
    //==============================================================================
    //
    // R_DrawSpanToZBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Records a flat span in the z buffer: adds an item to the row list Zspans of ds_y with start ds_x1, stop
    ///   ds_x2 and depth derived from the plane height and the distance of the row from centery (0 on the center
    ///   row), plus planeheightz.
    /// </summary>
    class procedure R_DrawSpanToZBuffer; static;
    //==============================================================================
    //
    // R_DrawSlopeToZBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Records a sloped flat span in the z buffer like R_DrawSpanToZBuffer, with a depth computed from the plane
    ///   height and the row distance from centery (at least 4) and planeheightz set to MAXINT.
    /// </summary>
    class procedure R_DrawSlopeToZBuffer; static;
    //==============================================================================
    //
    // R_DrawColumnToZBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Records a wall column in the z buffer: adds to Zcolumns[dc_x] an item from dc_yl to dc_yh with depth derived
    ///   from the reciprocal of dc_iscale and the current seg of the BSP (curline).
    /// </summary>
    class procedure R_DrawColumnToZBuffer; static;
    //==============================================================================
    //
    // R_DrawMaskedColumnToZBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Records a masked column (sprite or mid texture) of mobj mo in Zcolumns[dc_x] from dc_yl to dc_yh with the
    ///   given depth, in pass 1, so later effects such as lightmaps know what is in front.
    /// </summary>
    class procedure R_DrawMaskedColumnToZBuffer(const AMo: Pmobj_t; const ADepth: Cardinal); static;
    //==============================================================================
    //
    // R_DrawBatchMaskedColumnToZBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Same as R_DrawMaskedColumnToZBuffer but for a batch column: adds the item to every column from dc_x across
    ///   num_batch_columns, inclusive of the last.
    /// </summary>
    class procedure R_DrawBatchMaskedColumnToZBuffer(const AMo: Pmobj_t; const ADepth: Cardinal); static;
    //==============================================================================
    //
    // R_DrawVoxelPixelToZBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Records one voxel pixel at x, y of mobj mo with the given depth as a one row item in Zcolumns[x], in pass 1.
    /// </summary>
    class procedure R_DrawVoxelPixelToZBuffer(const ADepth: Cardinal; const AX, AY: integer; const AMo: Pmobj_t); static;
    //==============================================================================
    //
    // R_DrawVoxelColumnToZBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Records a voxel column of mobj mo in Zcolumns[dc_x] from dc_yl to dc_yh, merging it with the last item when
    ///   it has the same mobj and depth and the rows touch or overlap, to avoid many small items.
    /// </summary>
    class procedure R_DrawVoxelColumnToZBuffer(const ADepth: Cardinal; const AMo: Pmobj_t); static;
    //==============================================================================
    //
    // R_DrawBatchVoxelColumnToZBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Batch version of R_DrawVoxelColumnToZBuffer: for each of the columns from dc_x across num_batch_columns it
    ///   tries to merge the range into one of the last 8 items with the same mobj (extending, replacing with a nearer
    ///   depth, or ignoring a hidden one) before adding a new item.
    /// </summary>
    class procedure R_DrawBatchVoxelColumnToZBuffer(const ADepth: Cardinal; const AMo: Pmobj_t); static;
    //==============================================================================
    // R_ZBufferAt
    //
    // Returns the z buffer value at (x, y) or screen
    // Lower value means far away
    // no z-buffer is sky (or render glitch) - we do not write o zbuffer in skycolfunc
    //
    //==============================================================================
    /// <summary>
    ///   Returns the z buffer item at screen position x, y: the one with the greatest depth among the column items of
    ///   x covering y and the span items of row y covering x (lower depth means farther away); returns a stub item
    ///   when nothing is recorded, as for the sky.
    /// </summary>
    class function R_ZBufferAt(const AX, AY: integer): Pzbufferitem_t; static;
    //==============================================================================
    //
    // R_InitZBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Clears the Zspans and Zcolumns tables and registers the console command ExportZBuffer (alias ZBufferExport)
    ///   that saves a grey PNG of the depths.
    /// </summary>
    class procedure R_InitZBuffer; static;
    //==============================================================================
    //
    // R_ShutDownZBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Frees the item arrays of every column and row list of the z buffer and resets their counters.
    /// </summary>
    class procedure R_ShutDownZBuffer; static;
    //==============================================================================
    //
    // R_StopZBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Ends the use of the z buffer for the frame: if an export was asked with the console command it writes the
    ///   PNG first, then clears the lists with R_ClearZBuffer.
    /// </summary>
    class procedure R_StopZBuffer; static;
    //==============================================================================
    //
    // R_ClearZBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Empties the z buffer for the next frame by setting numitems to 0 for the columns up to viewwidth and the
    ///   rows up to viewheight; the allocated arrays are kept.
    /// </summary>
    class procedure R_ClearZBuffer; static;
    //==============================================================================
    //
    // R_CreateZColumnCache
    //
    //==============================================================================
    /// <summary>
    ///   Fills cache for rows yl to yh of column x with the z buffer item of greatest depth at each row, only
    ///   considering items with depth at least dbmin (stub item where none), scanning the column items and then the
    ///   row items; speeds up lightmaps over masked things. The row scan is written as yh to yl, so it only runs when
    ///   yh is not above yl.
    /// </summary>
    class procedure R_CreateZColumnCache(const ADbmin: Cardinal; const AX: integer; const AYl, AYh: integer; const ACache: Pzbuffercolumncache_t); static;
  end;

implementation

uses
{$IFNDEF CPUX86}
  DelphiDoom.MathCore.X87Double,
{$ENDIF}
  d_delphi,
{$IFDEF DEBUG}
  i_system,
{$ENDIF}
  c_cmds,
  m_fixed,
  r_batchcolumn,
  r_bsp,
  r_draw,
  r_plane,
  r_main,
  DelphiDoom.Texture.PngFileWriter;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererZBufferLocal = class sealed
  public
    class var
      export_zbuffer_path: string;
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      stubzitem: zbufferitem_t = (
        start: 0;
        stop: 0;
        depth: $00000000;
        seg: nil;
        mo: nil;
        pass: 0;
        planeheightz: 0;
      );
    class var
      export_zbuffer: boolean;
  public
    class function R_NewZBufferItem(const AZ: Pzbuffer_t): Pzbufferitem_t; static;
    class procedure CmdExportZBuffer(const AFname: string); static;
    class procedure DoExportZBuffer; static;
  end;

//==============================================================================
//
// R_NewZBufferItem
//
//==============================================================================
class function TRendererZBufferLocal.R_NewZBufferItem(const AZ: Pzbuffer_t): Pzbufferitem_t;
const
  GROWSTEP = 4;
begin
  if AZ.numitems >= AZ.numrealitems then
  begin
    TDelphiRoutines.realloc(pointer(AZ.items), AZ.numrealitems * SizeOf(zbufferitem_t), (AZ.numrealitems + GROWSTEP) * SizeOf(zbufferitem_t));
    AZ.numrealitems := AZ.numrealitems + GROWSTEP;
  end;
  result := @AZ.items[AZ.numitems];
  inc(AZ.numitems);
end;

//==============================================================================
//
// R_DrawSpanToZBuffer
//
//==============================================================================
class procedure TRendererZBuffer.R_DrawSpanToZBuffer;
var
  LItem: Pzbufferitem_t;
begin
{$IFDEF DEBUG}
  if not TDelphiRoutines.IsIntegerInRange(TRendererSpanDrawers.ds_y, 0, TRendererDraw.viewheight - 1) then
    I_Warning('R_DrawSpanToZBuffer(): ds_y=%d not in range [0..viewheight(=%d) - 1]'#13#10, [TRendererSpanDrawers.ds_y, TRendererDraw.viewheight]);
  if not TDelphiRoutines.IsIntegerInRange(TRendererSpanDrawers.ds_x1, 0, TRendererDraw.viewwidth - 1) then
    I_Warning('R_DrawSpanToZBuffer(): ds_x1=%d not in range [0..viewwidth(=%d) - 1]'#13#10, [TRendererSpanDrawers.ds_x1, TRendererDraw.viewwidth]);
  if not TDelphiRoutines.IsIntegerInRange(TRendererSpanDrawers.ds_x2, 0, TRendererDraw.viewwidth - 1) then
    I_Warning('R_DrawSpanToZBuffer(): ds_x2=%d not in range [0..viewwidth(=%d) - 1]'#13#10, [TRendererSpanDrawers.ds_x2, TRendererDraw.viewwidth]);
  if TRendererSpanDrawers.ds_x2 < TRendererSpanDrawers.ds_x1 then
    I_Warning('R_DrawSpanToZBuffer(): ds_x2=%d < ds_x1=%d'#13#10, [TRendererSpanDrawers.ds_x2, TRendererSpanDrawers.ds_x1]);
{$ENDIF}

  LItem := TRendererZBufferLocal.R_NewZBufferItem(@Zspans[TRendererSpanDrawers.ds_y]);

  if TRendererSpanDrawers.ds_y = TRendererMain.centery then
    LItem.depth := 0
  else
{$IFDEF CPUX86}
    LItem.depth := Round(FRACUNIT / (TRendererPlane.planeheight / abs(TRendererMain.centery - TRendererSpanDrawers.ds_y)) * FRACUNIT);
{$ELSE}
    LItem.depth := Cardinal(TX87Double.RoundScaledInverse(FRACUNIT, TRendererPlane.planeheight, abs(TRendererMain.centery - TRendererSpanDrawers.ds_y)));
{$ENDIF}

  LItem.seg := nil;
  LItem.mo := nil;
  LItem.pass := 0;

  LItem.start := TRendererSpanDrawers.ds_x1;
  LItem.stop := TRendererSpanDrawers.ds_x2;
  LItem.planeheightz := TRendererPlane.planeheightz;
end;

//==============================================================================
//
// R_DrawSlopeToZBuffer
//
//==============================================================================
class procedure TRendererZBuffer.R_DrawSlopeToZBuffer;
var
  LItem: Pzbufferitem_t;
  LDdy: integer;
begin
{$IFDEF DEBUG}
  if not TDelphiRoutines.IsIntegerInRange(TRendererSpanDrawers.ds_y, 0, TRendererDraw.viewheight - 1) then
    I_Warning('R_DrawSlopeToZBuffer(): ds_y=%d not in range [0..viewheight(=%d) - 1]'#13#10, [TRendererSpanDrawers.ds_y, TRendererDraw.viewheight]);
  if not TDelphiRoutines.IsIntegerInRange(TRendererSpanDrawers.ds_x1, 0, TRendererDraw.viewwidth - 1) then
    I_Warning('R_DrawSlopeToZBuffer(): ds_x1=%d not in range [0..viewwidth(=%d) - 1]'#13#10, [TRendererSpanDrawers.ds_x1, TRendererDraw.viewwidth]);
  if not TDelphiRoutines.IsIntegerInRange(TRendererSpanDrawers.ds_x2, 0, TRendererDraw.viewwidth - 1) then
    I_Warning('R_DrawSlopeToZBuffer(): ds_x2=%d not in range [0..viewwidth(=%d) - 1]'#13#10, [TRendererSpanDrawers.ds_x2, TRendererDraw.viewwidth]);
  if TRendererSpanDrawers.ds_x2 < TRendererSpanDrawers.ds_x1 then
    I_Warning('R_DrawSlopeToZBuffer(): ds_x2=%d < ds_x1=%d'#13#10, [TRendererSpanDrawers.ds_x2, TRendererSpanDrawers.ds_x1]);
{$ENDIF}

  LItem := TRendererZBufferLocal.R_NewZBufferItem(@Zspans[TRendererSpanDrawers.ds_y]);

  LDdy := abs(TRendererMain.centery - TRendererSpanDrawers.ds_y);
{$IFDEF CPUX86}
  if LDdy < 4 then
    LItem.depth := Round(FRACUNIT / (TRendererPlane.planeheight / 4) * FRACUNIT)
  else
    LItem.depth := Round(FRACUNIT / (TRendererPlane.planeheight / LDdy) * FRACUNIT);
{$ELSE}
  if LDdy < 4 then
    LItem.depth := Cardinal(TX87Double.RoundScaledInverse(FRACUNIT, TRendererPlane.planeheight, 4))
  else
    LItem.depth := Cardinal(TX87Double.RoundScaledInverse(FRACUNIT, TRendererPlane.planeheight, LDdy));
{$ENDIF}

  LItem.seg := nil;
  LItem.mo := nil;
  LItem.pass := 0;

  LItem.start := TRendererSpanDrawers.ds_x1;
  LItem.stop := TRendererSpanDrawers.ds_x2;
  LItem.planeheightz := MAXINT;
end;

//==============================================================================
//
// R_DrawColumnToZBuffer
//
//==============================================================================
class procedure TRendererZBuffer.R_DrawColumnToZBuffer;
var
  LItem: Pzbufferitem_t;
begin
{$IFDEF DEBUG}
  if not TDelphiRoutines.IsIntegerInRange(TRendererColumnDrawers.dc_x, 0, TRendererDraw.viewwidth - 1) then
    I_Warning('R_DrawColumnToZBuffer(): ds_x=%d not in range [0..viewwidth(=%d) - 1]'#13#10, [TRendererColumnDrawers.dc_x, TRendererDraw.viewwidth]);
  if not TDelphiRoutines.IsIntegerInRange(TRendererColumnDrawers.dc_yl, 0, TRendererDraw.viewheight - 1) then
    I_Warning('R_DrawColumnToZBuffer(): ds_yl=%d not in range [0..viewheight(=%d) - 1]'#13#10, [TRendererColumnDrawers.dc_yl, TRendererDraw.viewheight]);
  if not TDelphiRoutines.IsIntegerInRange(TRendererColumnDrawers.dc_yh, 0, TRendererDraw.viewwidth - 1) then
    I_Warning('R_DrawColumnToZBuffer(): ds_yh=%d not in range [0..viewheight(=%d) - 1]'#13#10, [TRendererColumnDrawers.dc_yh, TRendererDraw.viewheight]);
  if TRendererColumnDrawers.dc_yh < TRendererColumnDrawers.dc_yl then
    I_Warning('R_DrawColumnToZBuffer(): dc_yh=%d < dc_yl=%d'#13#10, [TRendererColumnDrawers.dc_yh, TRendererColumnDrawers.dc_yl]);
{$ENDIF}

  LItem := TRendererZBufferLocal.R_NewZBufferItem(@Zcolumns[TRendererColumnDrawers.dc_x]);

{$IFDEF CPUX86}
  LItem.depth := trunc((FRACUNIT / TRendererColumnDrawers.dc_iscale) * FRACUNIT);
{$ELSE}
  LItem.depth := Cardinal(TX87Double.TruncFixedReciprocal(TRendererColumnDrawers.dc_iscale));
{$ENDIF}
  LItem.seg := TRendererBsp.curline;
  LItem.mo := nil;
  LItem.pass := 0;

  LItem.start := TRendererColumnDrawers.dc_yl;
  LItem.stop := TRendererColumnDrawers.dc_yh;
end;

//==============================================================================
//
// R_DrawMaskedColumnToZBuffer
//
//==============================================================================
class procedure TRendererZBuffer.R_DrawMaskedColumnToZBuffer(const AMo: Pmobj_t; const ADepth: Cardinal);
var
  LItem: Pzbufferitem_t;
begin
{$IFDEF DEBUG}
  if not TDelphiRoutines.IsIntegerInRange(TRendererColumnDrawers.dc_x, 0, TRendererDraw.viewwidth - 1) then
    I_Warning('R_DrawMaskedColumnToZBuffer(): ds_x=%d not in range [0..viewwidth(=%d) - 1]'#13#10, [TRendererColumnDrawers.dc_x, TRendererDraw.viewwidth]);
  if not TDelphiRoutines.IsIntegerInRange(TRendererColumnDrawers.dc_yl, 0, TRendererDraw.viewheight - 1) then
    I_Warning('R_DrawMaskedColumnToZBuffer(): ds_yl=%d not in range [0..viewheight(=%d) - 1]'#13#10, [TRendererColumnDrawers.dc_yl, TRendererDraw.viewheight]);
  if not TDelphiRoutines.IsIntegerInRange(TRendererColumnDrawers.dc_yh, 0, TRendererDraw.viewwidth - 1) then
    I_Warning('R_DrawMaskedColumnToZBuffer(): ds_yh=%d not in range [0..viewheight(=%d) - 1]'#13#10, [TRendererColumnDrawers.dc_yh, TRendererDraw.viewheight]);
  if TRendererColumnDrawers.dc_yh < TRendererColumnDrawers.dc_yl then
    I_Warning('R_DrawMaskedColumnToZBuffer(): dc_yh=%d < dc_yl=%d'#13#10, [TRendererColumnDrawers.dc_yh, TRendererColumnDrawers.dc_yl]);
{$ENDIF}

  LItem := TRendererZBufferLocal.R_NewZBufferItem(@Zcolumns[TRendererColumnDrawers.dc_x]);

  LItem.depth := ADepth;
  LItem.seg := nil;
  LItem.mo := AMo;
  LItem.pass := 1;

  LItem.start := TRendererColumnDrawers.dc_yl;
  LItem.stop := TRendererColumnDrawers.dc_yh;
end;

//==============================================================================
//
// R_DrawBatchMaskedColumnToZBuffer
//
//==============================================================================
class procedure TRendererZBuffer.R_DrawBatchMaskedColumnToZBuffer(const AMo: Pmobj_t; const ADepth: Cardinal);
var
  LItem: Pzbufferitem_t;
  LI: integer;
begin
{$IFDEF DEBUG}
  if not TDelphiRoutines.IsIntegerInRange(TRendererColumnDrawers.dc_x, 0, TRendererDraw.viewwidth - 1) then
    I_Warning('R_DrawBatchMaskedColumnToZBuffer(): ds_x=%d not in range [0..viewwidth(=%d) - 1]'#13#10, [TRendererColumnDrawers.dc_x, TRendererDraw.viewwidth]);
  if not TDelphiRoutines.IsIntegerInRange(TRendererColumnDrawers.dc_yl, 0, TRendererDraw.viewheight - 1) then
    I_Warning('R_DrawBatchMaskedColumnToZBuffer(): ds_yl=%d not in range [0..viewheight(=%d) - 1]'#13#10, [TRendererColumnDrawers.dc_yl, TRendererDraw.viewheight]);
  if not TDelphiRoutines.IsIntegerInRange(TRendererColumnDrawers.dc_yh, 0, TRendererDraw.viewwidth - 1) then
    I_Warning('R_DrawBatchMaskedColumnToZBuffer(): ds_yh=%d not in range [0..viewheight(=%d) - 1]'#13#10, [TRendererColumnDrawers.dc_yh, TRendererDraw.viewheight]);
  if TRendererColumnDrawers.dc_yh < TRendererColumnDrawers.dc_yl then
    I_Warning('R_DrawBatchMaskedColumnToZBuffer(): dc_yh=%d < dc_yl=%d'#13#10, [TRendererColumnDrawers.dc_yh, TRendererColumnDrawers.dc_yl]);
{$ENDIF}

  for LI := TRendererColumnDrawers.dc_x to TRendererColumnDrawers.dc_x + TRendererBatchColumnDrawers.num_batch_columns do
  begin
    LItem := TRendererZBufferLocal.R_NewZBufferItem(@Zcolumns[LI]);

    LItem.depth := ADepth;
    LItem.seg := nil;
    LItem.mo := AMo;
    LItem.pass := 1;

    LItem.start := TRendererColumnDrawers.dc_yl;
    LItem.stop := TRendererColumnDrawers.dc_yh;
  end;
end;

//==============================================================================
//
// R_DrawVoxelPixelToZBuffer
//
//==============================================================================
class procedure TRendererZBuffer.R_DrawVoxelPixelToZBuffer(const ADepth: Cardinal; const AX, AY: integer; const AMo: Pmobj_t);
var
  LItem: Pzbufferitem_t;
begin
{$IFDEF DEBUG}
  if not TDelphiRoutines.IsIntegerInRange(AX, 0, TRendererDraw.viewwidth - 1) then
    I_Warning('R_DrawVoxelPixelToZBuffer(): ds_x=%d not in range [0..viewwidth(=%d) - 1]'#13#10, [AX, TRendererDraw.viewwidth]);
  if not TDelphiRoutines.IsIntegerInRange(AY, 0, TRendererDraw.viewheight - 1) then
    I_Warning('R_DrawVoxelPixelToZBuffer(): ds_yl=%d not in range [0..viewheight(=%d) - 1]'#13#10, [AY, TRendererDraw.viewheight]);
{$ENDIF}

  LItem := TRendererZBufferLocal.R_NewZBufferItem(@Zcolumns[AX]);

  LItem.depth := ADepth;
  LItem.seg := nil;
  LItem.mo := AMo;
  LItem.pass := 1;

  LItem.start := AY;
  LItem.stop := AY;
end;

//==============================================================================
//
// R_DrawVoxelColumnToZBuffer
//
//==============================================================================
class procedure TRendererZBuffer.R_DrawVoxelColumnToZBuffer(const ADepth: Cardinal; const AMo: Pmobj_t);
var
  LZ: Pzbuffer_t;
  LItem: Pzbufferitem_t;
begin
{$IFDEF DEBUG}
  if not TDelphiRoutines.IsIntegerInRange(TRendererColumnDrawers.dc_x, 0, TRendererDraw.viewwidth - 1) then
    I_Warning('R_DrawVoxelColumnToZBuffer(): ds_x=%d not in range [0..viewwidth(=%d) - 1]'#13#10, [TRendererColumnDrawers.dc_x, TRendererDraw.viewwidth]);
  if not TDelphiRoutines.IsIntegerInRange(TRendererColumnDrawers.dc_yl, 0, TRendererDraw.viewheight - 1) then
    I_Warning('R_DrawVoxelColumnToZBuffer(): ds_yl=%d not in range [0..viewheight(=%d) - 1]'#13#10, [TRendererColumnDrawers.dc_yl, TRendererDraw.viewheight]);
  if not TDelphiRoutines.IsIntegerInRange(TRendererColumnDrawers.dc_yh, 0, TRendererDraw.viewwidth - 1) then
    I_Warning('R_DrawVoxelColumnToZBuffer(): ds_yh=%d not in range [0..viewheight(=%d) - 1]'#13#10, [TRendererColumnDrawers.dc_yh, TRendererDraw.viewheight]);
  if TRendererColumnDrawers.dc_yh < TRendererColumnDrawers.dc_yl then
    I_Warning('R_DrawVoxelColumnToZBuffer(): dc_yh=%d < dc_yl=%d'#13#10, [TRendererColumnDrawers.dc_yh, TRendererColumnDrawers.dc_yl]);
{$ENDIF}

  LZ := @Zcolumns[TRendererColumnDrawers.dc_x];
  if LZ.numitems > 0 then
  begin
    LItem := @LZ.items[LZ.numitems - 1];
    if not Assigned(LItem.seg) then
      if LItem.mo = AMo then
        if ADepth = LItem.depth then
          if TRendererColumnDrawers.dc_yl <= LItem.stop + 1 then
            if TRendererColumnDrawers.dc_yl >= LItem.start then
            begin
              if TRendererColumnDrawers.dc_yh <= LItem.stop then
                Exit;
              LItem.stop := TRendererColumnDrawers.dc_yh;
              Exit;
            end;
  end;

  LItem := TRendererZBufferLocal.R_NewZBufferItem(LZ);

  LItem.depth := ADepth;
  LItem.seg := nil;
  LItem.mo := AMo;
  LItem.pass := 1;

  LItem.start := TRendererColumnDrawers.dc_yl;
  LItem.stop := TRendererColumnDrawers.dc_yh;
end;

//==============================================================================
//
// R_DrawBatchVoxelColumnToZBuffer
//
//==============================================================================
class procedure TRendererZBuffer.R_DrawBatchVoxelColumnToZBuffer(const ADepth: Cardinal; const AMo: Pmobj_t);
var
  LZ: Pzbuffer_t;
  LItem: Pzbufferitem_t;
  LI, LJ: integer;
  LMerged: boolean;
begin
{$IFDEF DEBUG}
  if not TDelphiRoutines.IsIntegerInRange(TRendererColumnDrawers.dc_x, 0, TRendererDraw.viewwidth - 1) then
    I_Warning('R_DrawBatchVoxelColumnToZBuffer(): ds_x=%d not in range [0..viewwidth(=%d) - 1]'#13#10, [TRendererColumnDrawers.dc_x, TRendererDraw.viewwidth]);
  if not TDelphiRoutines.IsIntegerInRange(TRendererColumnDrawers.dc_yl, 0, TRendererDraw.viewheight - 1) then
    I_Warning('R_DrawBatchVoxelColumnToZBuffer(): ds_yl=%d not in range [0..viewheight(=%d) - 1]'#13#10, [TRendererColumnDrawers.dc_yl, TRendererDraw.viewheight]);
  if not TDelphiRoutines.IsIntegerInRange(TRendererColumnDrawers.dc_yh, 0, TRendererDraw.viewwidth - 1) then
    I_Warning('R_DrawBatchVoxelColumnToZBuffer(): ds_yh=%d not in range [0..viewheight(=%d) - 1]'#13#10, [TRendererColumnDrawers.dc_yh, TRendererDraw.viewheight]);
  if TRendererColumnDrawers.dc_yh < TRendererColumnDrawers.dc_yl then
    I_Warning('R_DrawBatchVoxelColumnToZBuffer(): dc_yh=%d < dc_yl=%d'#13#10, [TRendererColumnDrawers.dc_yh, TRendererColumnDrawers.dc_yl]);
{$ENDIF}

  for LI := TRendererColumnDrawers.dc_x to TRendererColumnDrawers.dc_x + TRendererBatchColumnDrawers.num_batch_columns do
  begin
    LZ := @Zcolumns[LI];

    LMerged := false;
    for LJ := LZ.numitems - 1 downto LZ.numitems - 8 do
    begin
      if LJ < 0 then
        Break;
      LItem := @LZ.items[LJ];
      if not Assigned(LItem.seg) then
      begin
        if LItem.mo = AMo then
        begin
          if ADepth = LItem.depth then
          begin
            if TRendererColumnDrawers.dc_yl <= LItem.stop + 1 then
              if TRendererColumnDrawers.dc_yl >= LItem.start then
              begin
                if TRendererColumnDrawers.dc_yh > LItem.stop then
                  LItem.stop := TRendererColumnDrawers.dc_yh;
                LMerged := True;
                Break;
              end;
            if TRendererColumnDrawers.dc_yh >= LItem.start - 1 then
              if TRendererColumnDrawers.dc_yh <= LItem.stop then
              begin
                if TRendererColumnDrawers.dc_yl < LItem.start then
                  LItem.start := TRendererColumnDrawers.dc_yl;
                LMerged := True;
                Break;
              end;
          end;
          if ADepth >= LItem.depth then
          begin
            if TRendererColumnDrawers.dc_yl <= LItem.start then
              if TRendererColumnDrawers.dc_yh >= LItem.stop then
              begin
                LItem.start := TRendererColumnDrawers.dc_yl;
                LItem.stop := TRendererColumnDrawers.dc_yh;
                LItem.depth := ADepth;
                LMerged := True;
                Break;
              end;
          end
          else
          begin
            if TRendererColumnDrawers.dc_yl >= LItem.start then
              if TRendererColumnDrawers.dc_yh <= LItem.stop then
              begin
                LMerged := True;
                Break;
              end;
          end
        end
        else
          Break;
      end
      else
        Break;
    end;

    if LMerged then
      Continue;

    LItem := TRendererZBufferLocal.R_NewZBufferItem(LZ);

    LItem.depth := ADepth;
    LItem.seg := nil;
    LItem.mo := AMo;
    LItem.pass := 1;

    LItem.start := TRendererColumnDrawers.dc_yl;
    LItem.stop := TRendererColumnDrawers.dc_yh;
  end;
end;

//==============================================================================
//
// R_ZBufferAt
//
//==============================================================================
class function TRendererZBuffer.R_ZBufferAt(const AX, AY: integer): Pzbufferitem_t;
var
  LZ: Pzbuffer_t;
  LPi, LPistop: Pzbufferitem_t;
  LMaxdepth, LDepth: Cardinal;
begin
  result := @TRendererZBufferLocal.stubzitem;
  LMaxdepth := 0;

  LZ := @Zcolumns[AX];
  LPi := @LZ.items[0];
  LPistop := @LZ.items[LZ.numitems];
  while LPi <> LPistop do
  begin
    if (AY >= LPi.start) and (AY <= LPi.stop) then
    begin
      LDepth := LPi.depth;
      if LDepth > LMaxdepth then
      begin
        result := LPi;
        LMaxdepth := LDepth;
      end;
    end;
    inc(LPi);
  end;

  LZ := @Zspans[AY];
  LPi := @LZ.items[0];
  LPistop := @LZ.items[LZ.numitems];
  while LPi <> LPistop do
  begin
    if (AX >= LPi.start) and (AX <= LPi.stop) then
    begin
      LDepth := LPi.depth;
      if LDepth > LMaxdepth then
      begin
        result := LPi;
        LMaxdepth := LDepth;
      end;
    end;
    inc(LPi);
  end;
end;

//==============================================================================
//
// CmdExportZBuffer
//
//==============================================================================
class procedure TRendererZBufferLocal.CmdExportZBuffer(const AFname: string);
begin
  if AFname = '' then
  begin
    TConsolePrinter.Printf('Please specify the PNG filename to save zbuffer'#13#10);
    exit;
  end;

  if TDelphiRoutines.strupper(TDelphiRoutines.fext(AFname)) <> '.PNG' then
    export_zbuffer_path := AFname + '.png'
  else
    export_zbuffer_path := AFname;
  export_zbuffer := true;
end;

//==============================================================================
//
// DoExportZBuffer
//
//==============================================================================
class procedure TRendererZBufferLocal.DoExportZBuffer;
var
  LX, LY: integer;
  LZ, LMaxz: Cardinal;
  LDepths: PLongWordArray;
  LGrey: PByteArray;
  LDepthsize, LGreysize: integer;
begin
  LDepthsize := TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT * 4;
  LGreysize := TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT;
  LDepths := TDelphiRoutines.malloc(LDepthsize);
  LGrey := TDelphiRoutines.malloc(LGreysize);

  LMaxz := 0;
  for LX := 0 to TGameDefState.SCREENWIDTH - 1 do
    for LY := 0 to TGameDefState.SCREENHEIGHT - 1 do
    begin
      LZ := TRendererZBuffer.R_ZBufferAt(LX, LY).depth;
      if LZ > LMaxz then
        LMaxz := LZ;
      LDepths[LY * TGameDefState.SCREENWIDTH + LX] := LZ;
    end;

  for LX := 0 to LGreysize - 1 do
    LGrey[LX] := Byte(Trunc(Sqrt(LDepths[LX] / (LMaxz + 1)) * 255));

  TPngFileWriter.SaveGray(export_zbuffer_path, LGrey, TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT);

  TDelphiRoutines.memfree(pointer(LDepths), LDepthsize);
  TDelphiRoutines.memfree(pointer(LGrey), LGreysize);
end;

//==============================================================================
//
// R_InitZBuffer
//
//==============================================================================
class procedure TRendererZBuffer.R_InitZBuffer;
begin
  TDelphiRoutines.ZeroMemory(@Zspans, SizeOf(Zspans));
  TDelphiRoutines.ZeroMemory(@Zcolumns, SizeOf(Zcolumns));
  TConsoleCommandRoutines.C_AddCmd('ExportZBuffer, ZBufferExport', @TRendererZBufferLocal.CmdExportZBuffer);
end;

//==============================================================================
//
// R_ShutDownZBuffer
//
//==============================================================================
class procedure TRendererZBuffer.R_ShutDownZBuffer;
var
  LI: integer;
begin
  for LI := 0 to MAXWIDTH do
    if Zcolumns[LI].numrealitems > 0 then
    begin
      TDelphiRoutines.memfree(pointer(Zcolumns[LI].items), Zcolumns[LI].numrealitems * SizeOf(zbufferitem_t));
      Zcolumns[LI].numrealitems := 0;
      Zcolumns[LI].numitems := 0;
    end;

  for LI := 0 to MAXHEIGHT do
    if Zspans[LI].numrealitems > 0 then
    begin
      TDelphiRoutines.memfree(pointer(Zspans[LI].items), Zspans[LI].numrealitems * SizeOf(zbufferitem_t));
      Zspans[LI].numrealitems := 0;
      Zspans[LI].numitems := 0;
    end;
end;

//==============================================================================
//
// R_StopZBuffer
//
//==============================================================================
class procedure TRendererZBuffer.R_StopZBuffer;
begin
  if TRendererZBufferLocal.export_zbuffer then
  begin
    TRendererZBufferLocal.DoExportZBuffer;
    TRendererZBufferLocal.export_zbuffer := false;
  end;

  R_ClearZBuffer;
end;

//==============================================================================
//
// R_ClearZBuffer
//
//==============================================================================
class procedure TRendererZBuffer.R_ClearZBuffer;
var
  LI: integer;
begin
  for LI := 0 to TRendererDraw.viewwidth do
    Zcolumns[LI].numitems := 0;
  for LI := 0 to TRendererDraw.viewheight do
    Zspans[LI].numitems := 0;
end;

//==============================================================================
//
// R_CreateZColumnCache
// JVAL: 20220403:
//  Precache zbuffer column x from yl to yh
//  This gives a huge boost when applying lightmap on masked
//
//==============================================================================
class procedure TRendererZBuffer.R_CreateZColumnCache(const ADbmin: Cardinal; const AX: integer; const AYl, AYh: integer; const ACache: Pzbuffercolumncache_t);
var
  LZ: Pzbuffer_t;
  LPi, LPistop: Pzbufferitem_t;
  LI: integer;
begin
  for LI := AYl to AYh do
    ACache[LI] := @TRendererZBufferLocal.stubzitem;

  LZ := @Zcolumns[AX];
  LPi := @LZ.items[0];
  LPistop := @LZ.items[LZ.numitems];
  while LPi <> LPistop do
  begin
    if LPi.depth >= ADbmin then
      if (AYl <= LPi.stop) and (AYh >= LPi.start) then
        for LI := TDelphiRoutines.MaxI(AYl, LPi.start) to TDelphiRoutines.MinI(AYh, LPi.stop) do
          if ACache[LI].depth < LPi.depth then
            ACache[LI] := LPi;
    inc(LPi);
  end;

  for LI := AYh to AYl do
  begin
    LZ := @Zspans[LI];
    LPi := @LZ.items[0];
    LPistop := @LZ.items[LZ.numitems];
    while LPi <> LPistop do
    begin
      if LPi.depth >= ADbmin then
        if (AX >= LPi.start) and (AX <= LPi.stop) then
          if ACache[LI].depth < LPi.depth then
            ACache[LI] := LPi;
      inc(LPi);
    end;
  end;

end;

end.
