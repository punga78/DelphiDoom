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
//  Voxel stuff (software rendering)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_voxels;

{$I Doom32.inc}

interface

uses
  d_delphi,
  m_fixed,
  r_defs,
  p_mobj_h,
  DelphiDoom.Voxel.Types,
  DelphiDoom.Voxel.Intf,
  DelphiDoom.Engine.Palette.Intf;

const
  MAXVOXELSIZE = 256;

type
  TVoxelModel = class
  private
    fnumframes: integer; // stile-ok: S07 the field names are in the RTTI of the class: renamed, they move the code of the renderer after it
    frames: TDPointerList; // stile-ok: S07 the field names are in the RTTI of the class: renamed, they move the code of the renderer after it
  protected
    foffset: fixed_t; // stile-ok: S07 the field names are in the RTTI of the class: renamed, they move the code of the renderer after it
    fscale: fixed_t; // stile-ok: S07 the field names are in the RTTI of the class: renamed, they move the code of the renderer after it
    fflags: Cardinal; // stile-ok: S07 the field names are in the RTTI of the class: renamed, they move the code of the renderer after it
    fradius: fixed_t; // stile-ok: S07 the field names are in the RTTI of the class: renamed, they move the code of the renderer after it
  public
    /// <summary>The columns of the voxel file name, read by ALoader and put in a cube by ACubes</summary>
    constructor Create(const name: string; const offset, scale: fixed_t; flags: Cardinal; // stile-ok: S08 RTTI
      const ALoader: IVoxelLoader; const ACubes: IVoxelCubeBuilder);
    destructor Destroy; override;
    /// <summary>
    ///   Radius of the voxel model: the largest range among the columns of its frames, in fixed point, computed when
    ///   the model is created.
    /// </summary>
    property radius: fixed_t read fradius;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererVoxels = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // issue #277: the former unit variable first
      r_voxellightmapaccuracy: Integer = 1;
      r_drawvoxels: boolean = true;
      // the sprites of the voxels without a patch are made from the voxel (otherwise an empty picture)
      r_generatespritesfromvoxels: boolean = true;
    //==============================================================================
    //
    // R_ConfigureVoxelPalette
    // The default palette, that gives the colors of the voxels: given by the composition root
    //
    //==============================================================================
    /// <summary>
    ///   Receives the default palette from the composition root; it gives the colors of the voxels. Voxel columns
    ///   cannot be built until this is called, otherwise R_VoxelColumnFromBuffer stops the game with I_Error.
    /// </summary>
    class procedure R_ConfigureVoxelPalette(const APalette: IEngineDefaultPalette); static;
    //==============================================================================
    //
    // R_InitVoxels
    //
    //==============================================================================
    /// <summary>
    ///   Loads the voxels of the game: allocates a temporary voxel buffer, runs VX_InitVoxels to read the voxel
    ///   definitions and models, and frees the buffer. Called from R_Init.
    /// </summary>
    class procedure R_InitVoxels; static;
    //==============================================================================
    //
    // R_VoxelsDone
    //
    //==============================================================================
    /// <summary>
    ///   Frees the voxel models and the voxel manager through VX_VoxelsDone. Called at renderer shutdown.
    /// </summary>
    class procedure R_VoxelsDone; static;
    //==============================================================================
    //
    // R_DrawVoxel
    //
    //==============================================================================
    /// <summary>
    ///   Draws the voxels of the visible sprite vis during the sprite pass: clips them against the drawsegs that
    ///   obscure the screen range vx1 to vx2 and against the floor and ceiling clips, then draws the voxel models of
    ///   the thing.
    /// </summary>
    class procedure R_DrawVoxel(const AVis: Pvissprite_t); static;
  end;

implementation

uses
  Math,
{$IFNDEF CPUX86}
  DelphiDoom.Renderer.X87,
{$ENDIF}
  doomdef,
  g_game,
  mt_utils,
  r_renderstyle,
  r_utils,
  r_main,
  r_draw,
  r_things,
  r_segs,
  r_segs2,
  r_column,
  r_batchcolumn,
  r_colorcolumn,
  r_hires,
  r_trans8,
  r_fake3d,
  r_intrpl,
  r_3dfloors, // JVAL: 3d Floors
  r_depthbuffer, // JVAL: 3d Floors
  r_zbuffer,
  p_setup,
  p_tick,
  tables,
  info_h,
  vx_base,
  i_system,
  v_video,
  z_zone;

type
  voxelcolumn_p = ^voxelcolumn_t;
  voxelcolumn_t = record
    x, y: fixed_t;
    ix, iy: integer;
    scale: fixed_t;
    topdelta: word;
    fixeddelta: fixed_t;
    length: word;
    fixedlength: fixed_t;
    fixedheight: fixed_t;
    fixedoffset: fixed_t;
    angle: angle_t;
    dc_color: byte;
    dc_color32: Cardinal;
    drawtop, drawbottom: boolean;
    next: voxelcolumn_p;
    maxlistsize: integer;
  end;

  voxelcolumn_a = array[0..$1FFF] of voxelcolumn_p;
  voxelcolumn_pa = ^voxelcolumn_a;
  voxelmip_t = record
    numcolumns: integer;
    columns: voxelcolumn_pa;
    anglesortorder: array[0..7] of PWordArray;
    columnssortorder: array[0..7] of voxelcolumn_pa;
    mipscale: integer;
  end;
  voxelmip_p = ^voxelmip_t;
  voxelcolumns_t = record
    mips: array[0..2] of voxelmip_t;
    range: fixed_t;
  end;
  voxelcolumns_p = ^voxelcolumns_t;

type
  voxelitem_t = packed record
    color: Cardinal;
    skip: boolean;
  end;
  voxelitem_p = ^voxelitem_t;
  voxelbuffer_t = array[0..MAXVOXELSIZE - 1, -1..MAXVOXELSIZE - 1, 0..MAXVOXELSIZE - 1] of voxelitem_t;
  voxelbuffer_p = ^voxelbuffer_t;
  voxelbuffer2D_t = array[0..MAXVOXELSIZE - 1] of voxelitem_t;
  voxelbuffer2D_p = ^voxelbuffer2D_t;

type
  rgb_t = record
    r, g, b: Byte;
  end;

const
  MAXMIP = 3;

type
  mt_struct1_t = record
    voxelbuffer: voxelbuffer_p;
    voxelsize: integer;
    start, finish: integer;
  end;
  mt_struct1_p = ^mt_struct1_t;

type
  distancetableitem_t = record
    dist: Cardinal;
    idx: integer;
  end;

  distancetable_t = array[0..$1FFF] of distancetableitem_t;
  distancetable_p = ^distancetable_t;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererVoxelsLocal = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // given by the composition root (R_ConfigureVoxelPalette)
      voxel_palette: IEngineDefaultPalette = nil;
    class var
      vx_membuffer: PByteArray;
      vx_simpleclip: boolean;
      vx_ceilingclip: fixed_t;
      vx_floorclip: fixed_t;
  public
    class function R_VoxelColumnFromBuffer(const ABuf: voxelbuffer2D_p; const ASize: integer; const AMip: integer): voxelcolumn_p; static;
    class procedure R_ClearVoxelBuffer(const AVoxelbuffer: voxelbuffer_p; const AVoxelsize: integer); static;
    class function _mt_prepare_optimize_voxel_buffer(AR: mt_struct1_p): integer; stdcall; static;
    class procedure R_OptimizeVoxelBuffer(const AVoxelbuffer: voxelbuffer_p; const AVoxelsize: integer); static;
    class function _mt_prepare_voxel_columns(AR: mt_struct1_p): integer; stdcall; static;
    class procedure R_PrepareVoxelColumns(const AVoxelbuffer: voxelbuffer_p; const AVoxelsize: integer); static;
    class procedure R_QSortDistanceTable(const AA: distancetable_p; const ALen: Integer); static;
    class function R_CreateVoxelMipSortOrderAngle(const AMip: voxelmip_p; const AAn: integer): boolean; static;
    class procedure R_CreateVoxelMipSortOrder(const AMip: voxelmip_p); static;
    class function R_VoxelColumnsFromBuffer(const AVoxelbuffer: voxelbuffer_p; const AVoxelsize: integer; const AOffset, AScale: fixed_t): voxelcolumns_p; static;
    class function R_LoadVoxelColumns(const AName: string; const AOffset, AScale: fixed_t;
      const ALoader: IVoxelLoader; const ACubes: IVoxelCubeBuilder): voxelcolumns_p; static;
    class procedure R_DrawThingVoxel(const AThing: Pmobj_t; const AVidx: integer; const ADepth: Cardinal;
      const ARenderflags: Cardinal); static;
    class procedure R_DrawThingVoxels(const AThing: Pmobj_t; const ADepth: Cardinal;
      const ARenderflags: Cardinal); static;
  end;

//==============================================================================
//
// R_ConfigureVoxelPalette
//
//==============================================================================
class procedure TRendererVoxels.R_ConfigureVoxelPalette(const APalette: IEngineDefaultPalette);
begin
  TRendererVoxelsLocal.voxel_palette := APalette;
end;

//==============================================================================
//
// JVAL
// R_VoxelColumnFromBuffer()
// Create a vertical column from a voxelbuffer
//
//==============================================================================
class function TRendererVoxelsLocal.R_VoxelColumnFromBuffer(const ABuf: voxelbuffer2D_p; const ASize: integer; const AMip: integer): voxelcolumn_p;
var
  LI, LJ: integer;
  LRover: voxelcolumn_p;
  LR1, LParent: voxelcolumn_p;
  LPal: PEnginePalette;
  LSource: array[0..MAXMIP * MAXVOXELSIZE] of byte;
  LSource32: array[0..MAXMIP * MAXVOXELSIZE] of Cardinal;
  LLastc: byte;
  LCol, LLast: voxelcolumn_p;
  LBuf2: voxelbuffer2D_p;
  LSize2: integer;
  LRgb: array[0..15] of rgb_t;
  LClrs: integer;
  L_lo, L_hi: integer;
  L_r, L_g, L_b: Cardinal;
  LC: Cardinal;
  LMaxlistsize: integer;
begin
  if not Assigned(voxel_palette) then
    I_Error('R_VoxelColumnFromBuffer(): R_ConfigureVoxelPalette() was not called');
  LPal := voxel_palette.Colors;

  if AMip <> 1 then
  begin
    LSize2 := ASize div AMip;
    LBuf2 := TDelphiRoutines.malloc(LSize2 * SizeOf(voxelitem_t));
    LI := 0;
    while LI < LSize2 do
    begin
      LClrs := 0;
      L_lo := LI * AMip;
      if LI = LSize2 - 1 then
        L_hi := ASize - 1
      else
        L_hi := L_lo + AMip - 1;
      for LJ := L_lo to L_hi do
      begin
        LC := ABuf[LJ].color;
        if LC <> 0 then
        begin
          LRgb[LClrs].r := LC shr 16;
          LRgb[LClrs].g := LC shr 8;
          LRgb[LClrs].b := LC;
          inc(LClrs);
        end;
      end;
      if LClrs > 0 then
      begin
        L_r := 0;
        L_g := 0;
        L_b := 0;
        for LJ := 0 to LClrs - 1 do
        begin
          L_r := L_r + LRgb[LJ].r;
          L_g := L_g + LRgb[LJ].g;
          L_b := L_b + LRgb[LJ].b;
        end;
        L_r := Round(L_r / LClrs);
        L_g := Round(L_g / LClrs);
        L_b := Round(L_b / LClrs);
        if L_r > 255 then
          L_r := 255;
        if L_g > 255 then
          L_g := 255;
        if L_b > 255 then
          L_b := 255;
        LBuf2[LI].color := L_r shl 16 + L_g shl 8 + L_b;
      end
      else
        LBuf2[LI].color := 0;

      Inc(LI);
    end;
  end
  else
  begin
    LSize2 := ASize;
    LBuf2 := ABuf;
  end;

  LI := 0;
  result := nil;
  while LI < LSize2 do
  begin
    if LBuf2[LI].color <> 0 then
    begin
      LRover := TZoneRoutines.Z_Malloc(SizeOf(voxelcolumn_t), PU_STATIC, nil);
      LRover.topdelta := LI * AMip;
      LRover.fixeddelta := LRover.topdelta * FRACUNIT;
      LRover.next := nil;
      if not Assigned(result) then
        result := LRover
      else
      begin
        LR1 := result;
        LParent := nil;
        while Assigned(LR1) do
        begin
          LParent := LR1;
          LR1 := LR1.next;
        end;
        LParent.next := LRover;
      end;
      LJ := 0;
      LLastc := 0;
      while (LBuf2[LI].color <> 0) and (LI < LSize2) do
      begin
        LSource32[LJ] := LBuf2[LI].color;
        LSource[LJ] := TVideoRoutines.V_FindAproxColorIndex(PLongWordArray(LPal), LSource32[LJ], 1, 255);
        if LSource[LJ] <> LLastc then
          if LJ <> 0 then
            Break;
        LLastc := LSource[LJ];
        inc(LI);
        inc(LJ);
      end;
      LRover.length := LJ * AMip;
      LRover.fixedlength := LRover.length * FRACUNIT;
      LRover.fixedheight := ASize * FRACUNIT;
      LRover.fixedoffset := LRover.fixedheight - LRover.fixeddelta;
      LRover.dc_color := LSource[0];
      LRover.dc_color32 := LSource32[0];
    end
    else
      inc(LI);
  end;

  if AMip <> 1 then
    TDelphiRoutines.memfree(Pointer(LBuf2), LSize2 * SizeOf(voxelitem_t));

  LCol := result;
  LLast := nil;
  while Assigned(LCol) do
  begin
    LCol.drawtop := false;
    LCol.drawbottom := false;
    if not Assigned(LLast) then
      LCol.drawtop := true
    else if LLast.topdelta + LLast.length < LCol.topdelta then
    begin
      LCol.drawtop := true;
      LLast.drawbottom := true;
    end;
    LLast := LCol;
    LCol := LCol.next;
  end;

  if Assigned(LLast) then
    LLast.drawbottom := true;

  LMaxlistsize := 0;
  LRover := result;
  while Assigned(LRover) do
  begin
    if LRover.length > LMaxlistsize then
      LMaxlistsize := LRover.length;
    LRover := LRover.next;
  end;

  LRover := result;
  while Assigned(LRover) do
  begin
    LRover.maxlistsize := LMaxlistsize;
    LRover := LRover.next;
  end;

end;

//==============================================================================
//
// R_ClearVoxelBuffer
//
//==============================================================================
class procedure TRendererVoxelsLocal.R_ClearVoxelBuffer(const AVoxelbuffer: voxelbuffer_p; const AVoxelsize: integer);
var
  LXx, LYy, LZz: integer;
  LVp: voxelitem_p;
begin
  if AVoxelsize = MAXVOXELSIZE then
  begin
    TWorkerRoutines.MT_ZeroMemory(AVoxelbuffer, SizeOf(voxelbuffer_t))
  end
  else
  begin
    for LXx := 0 to AVoxelsize - 1 do
      for LYy := -1 to AVoxelsize - 1 do
      begin
        LVp := @AVoxelbuffer[LXx, LYy, 0];
        for LZz := 0 to AVoxelsize - 1 do
        begin
          LVp.color := 0;
          LVp.skip := false;
          Inc(LVp);
        end;
      end;
  end;
end;

//==============================================================================
//
// _mt_prepare_optimize_voxel_buffer
//
//==============================================================================
class function TRendererVoxelsLocal._mt_prepare_optimize_voxel_buffer(AR: mt_struct1_p): integer; stdcall;
var
  LXx, LYy, LZz: integer;
  LVoxelsize: integer;
  LVoxelbuffer: voxelbuffer_p;
begin
  LVoxelsize := AR.voxelsize;
  LVoxelbuffer := AR.voxelbuffer;
  for LXx := 1 to LVoxelsize - 2 do
    for LYy := 1 to LVoxelsize - 2 do
      for LZz := AR.start to AR.finish do
      begin
        if LVoxelbuffer[LXx, LYy, LZz].color <> 0 then
          if (LVoxelbuffer[LXx - 1, LYy, LZz].color <> 0) and
             (LVoxelbuffer[LXx + 1, LYy, LZz].color <> 0) and
             (LVoxelbuffer[LXx, LYy - 1, LZz].color <> 0) and
             (LVoxelbuffer[LXx, LYy + 1, LZz].color <> 0) and
             (LVoxelbuffer[LXx, LYy, LZz - 1].color <> 0) and
             (LVoxelbuffer[LXx, LYy, LZz + 1].color <> 0) then
          LVoxelbuffer[LXx, LYy, LZz].skip := true;
      end;
  result := 0;
end;

//==============================================================================
//
// R_OptimizeVoxelBuffer
//
//==============================================================================
class procedure TRendererVoxelsLocal.R_OptimizeVoxelBuffer(const AVoxelbuffer: voxelbuffer_p; const AVoxelsize: integer);
var
  LXx, LYy, LZz: integer;
  LR1, LR2, LR3, LR4: mt_struct1_t;
begin
  if not TSystemRoutines.usemultithread or (AVoxelsize < 32) then
  begin
    for LXx := 1 to AVoxelsize - 2 do
      for LYy := 1 to AVoxelsize - 2 do
        for LZz := 1 to AVoxelsize - 2 do
        begin
          if AVoxelbuffer[LXx, LYy, LZz].color <> 0 then
            if (AVoxelbuffer[LXx - 1, LYy, LZz].color <> 0) and
               (AVoxelbuffer[LXx + 1, LYy, LZz].color <> 0) and
               (AVoxelbuffer[LXx, LYy - 1, LZz].color <> 0) and
               (AVoxelbuffer[LXx, LYy + 1, LZz].color <> 0) and
               (AVoxelbuffer[LXx, LYy, LZz - 1].color <> 0) and
               (AVoxelbuffer[LXx, LYy, LZz + 1].color <> 0) then
            AVoxelbuffer[LXx, LYy, LZz].skip := true;
        end;
  end
  else
  begin
    LR1.voxelbuffer := AVoxelbuffer;
    LR1.voxelsize := AVoxelsize;
    LR1.start := 1;
    LR1.finish := AVoxelsize div 4;
    LR2.voxelbuffer := AVoxelbuffer;
    LR2.voxelsize := AVoxelsize;
    LR2.start := LR1.finish + 1;
    LR2.finish := AVoxelsize div 2;
    LR3.voxelbuffer := AVoxelbuffer;
    LR3.voxelsize := AVoxelsize;
    LR3.start := LR2.finish + 1;
    LR3.finish := AVoxelsize div 2 + AVoxelsize div 4;
    LR4.voxelbuffer := AVoxelbuffer;
    LR4.voxelsize := AVoxelsize;
    LR4.start := LR3.finish + 1;
    LR4.finish := AVoxelsize - 2;
    TWorkerRoutines.MT_Execute4(
      @_mt_prepare_optimize_voxel_buffer, @LR1,
      @_mt_prepare_optimize_voxel_buffer, @LR2,
      @_mt_prepare_optimize_voxel_buffer, @LR3,
      @_mt_prepare_optimize_voxel_buffer, @LR4);
  end;

  for LXx := 1 to AVoxelsize - 2 do
    for LYy := 1 to AVoxelsize - 2 do
      for LZz := 1 to AVoxelsize - 2 do
        if AVoxelbuffer[LXx, LYy, LZz].skip then
          AVoxelbuffer[LXx, LYy, LZz].color := 0;

end;

//==============================================================================
//
// _mt_prepare_voxel_columns
//
//==============================================================================
class function TRendererVoxelsLocal._mt_prepare_voxel_columns(AR: mt_struct1_p): integer; stdcall;
var
  LXx, LYy, LZz: integer;
  LSkip: boolean;
  LVoxelsize: integer;
  LVoxelbuffer: voxelbuffer_p;
begin
  LVoxelsize := AR.voxelsize;
  LVoxelbuffer := AR.voxelbuffer;
  for LXx := AR.start to AR.finish - 1 do
    for LZz := 0 to LVoxelsize - 1 do
    begin
      LSkip := true;
      for LYy := 0 to LVoxelsize - 1 do
        if LVoxelbuffer[LXx, LYy, LZz].color <> 0 then
        begin
          LSkip := False;
          break;
        end;
      LVoxelbuffer[LXx, -1, LZz].skip := LSkip;
    end;
  result := 0;
end;

//==============================================================================
//
// R_PrepareVoxelColumns
//
//==============================================================================
class procedure TRendererVoxelsLocal.R_PrepareVoxelColumns(const AVoxelbuffer: voxelbuffer_p; const AVoxelsize: integer);
var
  LXx, LYy, LZz: integer;
  LSkip: boolean;
  LR1, LR2, LR3, LR4: mt_struct1_t;
begin
  if not TSystemRoutines.usemultithread or (AVoxelsize < 32) then
  begin
    for LXx := 0 to AVoxelsize - 1 do
      for LZz := 0 to AVoxelsize - 1 do
      begin
        LSkip := true;
        for LYy := 0 to AVoxelsize - 1 do
          if AVoxelbuffer[LXx, LYy, LZz].color <> 0 then
          begin
            LSkip := False;
            break;
          end;
        AVoxelbuffer[LXx, -1, LZz].skip := LSkip;
      end;
  end
  else
  begin
    LR1.voxelbuffer := AVoxelbuffer;
    LR1.voxelsize := AVoxelsize;
    LR1.start := 0;
    LR1.finish := AVoxelsize div 4;
    LR2.voxelbuffer := AVoxelbuffer;
    LR2.voxelsize := AVoxelsize;
    LR2.start := LR1.finish + 1;
    LR2.finish := AVoxelsize div 2;
    LR3.voxelbuffer := AVoxelbuffer;
    LR3.voxelsize := AVoxelsize;
    LR3.start := LR2.finish + 1;
    LR3.finish := AVoxelsize div 2 + AVoxelsize div 4;
    LR4.voxelbuffer := AVoxelbuffer;
    LR4.voxelsize := AVoxelsize;
    LR4.start := LR3.finish + 1;
    LR4.finish := AVoxelsize - 1;
    TWorkerRoutines.MT_Execute4(
      @_mt_prepare_voxel_columns, @LR1,
      @_mt_prepare_voxel_columns, @LR2,
      @_mt_prepare_voxel_columns, @LR3,
      @_mt_prepare_voxel_columns, @LR4);
  end;
end;

//==============================================================================
//
// R_QSortDistanceTable
//
//==============================================================================
class procedure TRendererVoxelsLocal.R_QSortDistanceTable(const AA: distancetable_p; const ALen: Integer);

  procedure qsorttbl(AL, AR: Integer);
  var
    LI, LJ: Integer;
    LT: distancetableitem_t;
    LDist: Cardinal;
  begin
    repeat
      LI := AL;
      LJ := AR;
      LDist := AA[(AL + AR) shr 1].dist;
      repeat
        while AA[LI].dist < LDist do
          inc(LI);
        while AA[LJ].dist > LDist do
          dec(LJ);
        if LI <= LJ then
        begin
          LT := AA[LI];
          AA[LI] := AA[LJ];
          AA[LJ] := LT;
          inc(LI);
          dec(LJ);
        end;
      until LI > LJ;
      if AL < LJ then
        qsorttbl(AL, LJ);
      AL := LI;
    until LI >= AR;
  end;

begin
  if ALen > 1 then
    qsorttbl(0, ALen - 1);
end;

//==============================================================================
//
// R_CreateVoxelMipSortOrderAngle
//
//==============================================================================
class function TRendererVoxelsLocal.R_CreateVoxelMipSortOrderAngle(const AMip: voxelmip_p; const AAn: integer): boolean;
var
  LI: integer;
  LDistancetable: distancetable_p;  // Holds square distance
  LRx, LRy: integer;
  LDx, LDy: integer;
begin
  case AAn of
    0:
      begin
        LRx := 0;
        LRy := MAXVOXELSIZE;
      end;
    1:
      begin
        LRx := -MAXVOXELSIZE;
        LRy := MAXVOXELSIZE;
      end;
    2:
      begin
        LRx := -MAXVOXELSIZE;
        LRy := 0;
      end;
    3:
      begin
        LRx := -MAXVOXELSIZE;
        LRy := -MAXVOXELSIZE;
      end;
    4:
      begin
        LRx := 0;
        LRy := -MAXVOXELSIZE;
      end;
    5:
      begin
        LRx := MAXVOXELSIZE;
        LRy := -MAXVOXELSIZE;
      end;
    6:
      begin
        LRx := MAXVOXELSIZE;
        LRy := 0;
      end;
    7:
      begin
        LRx := MAXVOXELSIZE;
        LRy := MAXVOXELSIZE;
      end;
    else
      begin
        result := false;
        exit;
      end;
  end;

  AMip.anglesortorder[AAn] := TZoneRoutines.Z_Malloc(AMip.numcolumns * SizeOf(word), PU_STATIC, nil);
  LDistancetable := TDelphiRoutines.malloc(AMip.numcolumns * SizeOf(distancetableitem_t));

  for LI := 0 to AMip.numcolumns - 1 do
  begin
    LDx := LRx - AMip.columns[LI].ix;
    LDy := LRy - AMip.columns[LI].iy;
    LDistancetable[LI].dist := LDx * LDx + LDy * LDy;
    LDistancetable[LI].idx := LI;
  end;

  R_QSortDistanceTable(LDistancetable, AMip.numcolumns);

  for LI := AMip.numcolumns - 1 downto 0 do
    AMip.anglesortorder[AAn][LI] := LDistancetable[LI].idx;

  AMip.columnssortorder[AAn] := TZoneRoutines.Z_Malloc(AMip.numcolumns * SizeOf(voxelcolumn_p), PU_STATIC, nil);
  for LI := 0 to AMip.numcolumns - 1 do
    AMip.columnssortorder[AAn][LI] := AMip.columns[AMip.anglesortorder[AAn][LI]];

  TDelphiRoutines.memfree(pointer(LDistancetable), AMip.numcolumns * SizeOf(distancetableitem_t));

  result := true;
end;

//==============================================================================
//
// R_CreateVoxelMipSortOrder
//
//==============================================================================
class procedure TRendererVoxelsLocal.R_CreateVoxelMipSortOrder(const AMip: voxelmip_p);
var
  LI: integer;
begin
  if AMip.numcolumns = 0 then
    Exit;

  for LI := 0 to 7 do
    R_CreateVoxelMipSortOrderAngle(AMip, LI);
end;

//==============================================================================
//
// R_VoxelColumnsFromBuffer
//
//==============================================================================
class function TRendererVoxelsLocal.R_VoxelColumnsFromBuffer(const AVoxelbuffer: voxelbuffer_p; const AVoxelsize: integer; const AOffset, AScale: fixed_t): voxelcolumns_p;
var
  LXx, LYy, LZz: integer;
  LI, LJ: integer;
  LVbuf: voxelbuffer2D_p;
  LMid: integer;
  LCol: voxelcolumn_p;
  LBuf: TDPointerList;
  LRgb: array[0..9] of rgb_t;
  LC: Cardinal;
  LBlacks: integer;
  LDist, LMaxdist: extended;
  LSkip: boolean;
  LSz: integer;
begin
  result := TZoneRoutines.Z_Malloc(SizeOf(voxelcolumns_t), PU_STATIC, nil);
  LVbuf := TDelphiRoutines.malloc(SizeOf(voxelbuffer2D_t));
  LBuf := TDPointerList.Create;
  LMid := AVoxelsize div 2;

  LMaxdist := 0;
  for LXx := 0 to AVoxelsize - 1 do
    for LZz := 0 to AVoxelsize - 1 do
      if not AVoxelbuffer[LXx, -1, LZz].skip then
      begin
        for LYy := 0 to AVoxelsize - 1 do
          LVbuf[LYy] := AVoxelbuffer[LXx, LYy, LZz];
        LCol := R_VoxelColumnFromBuffer(LVbuf, AVoxelsize, 1);
        if Assigned(LCol) then
        begin
          LCol.ix := LXx - LMid;
          LCol.iy := LZz - LMid;
          LCol.x := (LXx - LMid) * AScale;
          LCol.y := (LZz - LMid) * AScale;
          LDist := Sqr(LCol.x / FRACUNIT) + Sqr(LCol.y / FRACUNIT);
          if LDist > LMaxdist then
            LMaxdist := LDist;
{$IFDEF CPUX86}
          LCol.angle := Round(arctan2(LCol.y, LCol.x) * (ANG180 / D_PI));
{$ELSE}
          // issue #40: ArcTan2 and the product have the 64 bits of mantissa of the 32 bit FPU
          LCol.angle := TRendererX87.VoxelColumnAngle(LCol.y, LCol.x);
{$ENDIF}
          LCol.scale := AScale;
          LBuf.Add(LCol)
        end;
      end;
  result.mips[0].numcolumns := LBuf.Count;
  result.mips[0].mipscale := 1;
  result.range := Round(Sqrt(LMaxdist) + 1) * FRACUNIT;
  if LBuf.Count > 0 then
  begin
    LSz := result.mips[0].numcolumns * SizeOf(voxelcolumn_p);
    result.mips[0].columns := TZoneRoutines.Z_Malloc(LSz, PU_STATIC, nil);
    TDelphiRoutines.memcpy(@result.mips[0].columns[0], LBuf.List, LSz);
{    for i := 0 to buf.Count - 1 do
      result.mips[0].columns[i] := voxelcolumn_p(buf.Numbers[i]);}
  end
  else
    result.mips[0].columns := nil;

  LBuf.Clear;

  for LXx := 0 to AVoxelsize - 1 do
    for LZz := 0 to AVoxelsize - 1 do
    begin
      if Odd(LXx) and Odd(LZz) then
      begin
        LSkip := AVoxelbuffer[LXx - 1, -1, LZz - 1].skip and
                AVoxelbuffer[LXx - 1, -1, LZz].skip and
                AVoxelbuffer[LXx, -1, LZz - 1].skip and
                AVoxelbuffer[LXx, -1, LZz].skip;
        if not LSkip then
        begin
          for LYy := 0 to AVoxelsize - 1 do
          begin
            LBlacks := 0;
            LC := AVoxelbuffer[LXx - 1, LYy, LZz - 1].color;
            if LC = 0 then
            begin
              inc(LBlacks);
              LRgb[0].r := 0;
              LRgb[0].g := 0;
              LRgb[0].b := 0;
            end
            else
            begin
              LRgb[0].r := LC shr 16;
              LRgb[0].g := LC shr 8;
              LRgb[0].b := LC;
            end;
            LC := AVoxelbuffer[LXx - 1, LYy, LZz].color;
            if LC = 0 then
            begin
              inc(LBlacks);
              LRgb[1].r := 0;
              LRgb[1].g := 0;
              LRgb[1].b := 0;
            end
            else
            begin
              LRgb[1].r := LC shr 16;
              LRgb[1].g := LC shr 8;
              LRgb[1].b := LC;
            end;
            LC := AVoxelbuffer[LXx, LYy, LZz - 1].color;
            if LC = 0 then
            begin
              inc(LBlacks);
              LRgb[2].r := 0;
              LRgb[2].g := 0;
              LRgb[2].b := 0;
            end
            else
            begin
              LRgb[2].r := LC shr 16;
              LRgb[2].g := LC shr 8;
              LRgb[2].b := LC;
            end;
            LC := AVoxelbuffer[LXx, LYy, LZz].color;
            if LC = 0 then
            begin
              inc(LBlacks);
              LRgb[3].r := 0;
              LRgb[3].g := 0;
              LRgb[3].b := 0;
            end
            else
            begin
              LRgb[3].r := LC shr 16;
              LRgb[3].g := LC shr 8;
              LRgb[3].b := LC;
            end;
            if LBlacks < 4 then
            begin
              LC := Round((LRgb[0].r + LRgb[1].r + LRgb[2].r + LRgb[3].r) / (4 - LBlacks));
              if LC > 255 then
                LC := 255;
              LRgb[4].r := LC;
              LC := Round((LRgb[0].g + LRgb[1].g + LRgb[2].g + LRgb[3].g) / (4 - LBlacks));
              if LC > 255 then
                LC := 255;
              LRgb[4].g := LC;
              LC := Round((LRgb[0].b + LRgb[1].b + LRgb[2].b + LRgb[3].b) / (4 - LBlacks));
              if LC > 255 then
                LC := 255;
              LRgb[4].b := LC;
              LVbuf[LYy].color := LRgb[4].r shl 16 + LRgb[4].g shl 8 + LRgb[4].b;
            end
            else
            begin
              LVbuf[LYy].color := 0;
            end;
          end;

          LCol := R_VoxelColumnFromBuffer(LVbuf, AVoxelsize, 2);
          if Assigned(LCol) then
          begin
            LCol.ix := LXx - LMid;
            LCol.iy := LZz - LMid;
            LCol.x := (LXx - LMid) * AScale;
            LCol.y := (LZz - LMid) * AScale;
{$IFDEF CPUX86}
            LCol.angle := Round(arctan2(LCol.y, LCol.x) * (ANG180 / D_PI));
{$ELSE}
            // issue #40: ArcTan2 and the product have the 64 bits of mantissa of the 32 bit FPU
            LCol.angle := TRendererX87.VoxelColumnAngle(LCol.y, LCol.x);
{$ENDIF}
            LCol.scale := AScale;
            LBuf.Add(LCol);
          end;
        end;
      end;
    end;
  result.mips[1].numcolumns := LBuf.Count;
  result.mips[1].mipscale := 2;
  if LBuf.Count > 0 then
  begin
    LSz := result.mips[1].numcolumns * SizeOf(voxelcolumn_p);
    result.mips[1].columns := TZoneRoutines.Z_Malloc(LSz, PU_STATIC, nil);
    TDelphiRoutines.memcpy(@result.mips[1].columns[0], LBuf.List, LSz);
{    for i := 0 to buf.Count - 1 do
      result.mips[1].columns[i] := voxelcolumn_p(buf.Numbers[i]);}
  end
  else
    result.mips[1].columns := nil;

  LBuf.Clear;

  for LXx := 0 to AVoxelsize - 1 do
    for LZz := 0 to AVoxelsize - 1 do
    begin
      if ((LXx mod 3) = 2) and ((LZz mod 3) = 2) then
      begin

        LSkip := true;

        for LJ := 0 to 8 do
        begin
          LSkip := LSkip and AVoxelbuffer[LXx - (LJ div 3), -1, LZz - (LJ mod 3)].skip;
          if not LSkip then
            break;
        end;

        if not LSkip then
        begin
          for LYy := 0 to AVoxelsize - 1 do
          begin
            LBlacks := 0;
            for LJ := 0 to 8 do
            begin
              LC := AVoxelbuffer[LXx - (LJ div 3), LYy, LZz - (LJ mod 3)].color;
              if LC = 0 then
              begin
                inc(LBlacks);
                LRgb[LJ].r := 0;
                LRgb[LJ].g := 0;
                LRgb[LJ].b := 0;
              end
              else
              begin
                LRgb[LJ].r := LC shr 16;
                LRgb[LJ].g := LC shr 8;
                LRgb[LJ].b := LC;
              end;
            end;
            if LBlacks < 9 then
            begin
              LC := 0;
              for LJ := 0 to 8 do
                LC := LC + LRgb[LJ].r;
              LC := Round(LC / (9 - LBlacks));
              if LC > 255 then
                LC := 255;
              LRgb[9].r := LC;
              LC := 0;
              for LJ := 0 to 8 do
                LC := LC + LRgb[LJ].g;
              LC := Round(LC / (9 - LBlacks));
              if LC > 255 then
                LC := 255;
              LRgb[9].g := LC;
              LC := 0;
              for LJ := 0 to 8 do
                LC := LC + LRgb[LJ].b;
              LC := Round(LC / (9 - LBlacks));
              if LC > 255 then
                LC := 255;
              LRgb[9].b := LC;
              LVbuf[LYy].color := LRgb[9].r shl 16 + LRgb[9].g shl 8 + LRgb[9].b;
            end
            else
            begin
              LVbuf[LYy].color := 0;
            end;
          end;

          LCol := R_VoxelColumnFromBuffer(LVbuf, AVoxelsize, 3);
          if Assigned(LCol) then
          begin
            LCol.ix := LXx - LMid;
            LCol.iy := LZz - LMid;
            LCol.x := (LXx - LMid) * AScale;
            LCol.y := (LZz - LMid) * AScale;
{$IFDEF CPUX86}
            LCol.angle := Round(arctan2(LCol.y, LCol.x) * (ANG180 / D_PI));
{$ELSE}
            // issue #40: ArcTan2 and the product have the 64 bits of mantissa of the 32 bit FPU
            LCol.angle := TRendererX87.VoxelColumnAngle(LCol.y, LCol.x);
{$ENDIF}
            LCol.scale := AScale;
            LBuf.Add(LCol);
          end;
        end;
      end;
    end;
  result.mips[2].numcolumns := LBuf.Count;
  result.mips[2].mipscale := 3;
  if LBuf.Count > 0 then
  begin
    LSz := result.mips[2].numcolumns * SizeOf(voxelcolumn_p);
    result.mips[2].columns := TZoneRoutines.Z_Malloc(LSz, PU_STATIC, nil);
    TDelphiRoutines.memcpy(@result.mips[2].columns[0], LBuf.List, LSz);
{    result.mips[2].columns := Z_Malloc(result.mips[2].numcolumns * SizeOf(voxelcolumn_p), PU_STATIC, nil);
    for i := 0 to buf.Count - 1 do
      result.mips[2].columns[i] := voxelcolumn_p(buf.Numbers[i]);}
  end
  else
    result.mips[2].columns := nil;

  for LI := 0 to 2 do
    R_CreateVoxelMipSortOrder(@result.mips[LI]);

  LBuf.Free;
  TDelphiRoutines.memfree(Pointer(LVbuf), SizeOf(voxelbuffer2D_t));
end;

//==============================================================================
//
// R_LoadVoxelColumns
// The file is read by the loader of IdTech1\Voxel, the model is put in a cube and the cube
// in the buffer of the renderer
//
//==============================================================================
class function TRendererVoxelsLocal.R_LoadVoxelColumns(const AName: string; const AOffset, AScale: fixed_t;
  const ALoader: IVoxelLoader; const ACubes: IVoxelCubeBuilder): voxelcolumns_p;
var
  LModel: IVoxelModel;
  LCube: IVoxelCube;
  LCells: TArray<Cardinal>;
  LVoxelbuffer: voxelbuffer_p;
  LVoxelsize: integer;
  LXx, LYy, LZz: integer;
  LVp: voxelitem_p;
  LIdx: integer;
begin
  result := nil;
  LModel := ALoader.Load(AName);
  if not Assigned(LModel) then
    Exit;

  LCube := ACubes.Build(LModel, cfRenderer);
  LVoxelsize := LCube.Size;
  LCells := LCube.Cells;

  LVoxelbuffer := @vx_membuffer[0];
  R_ClearVoxelBuffer(LVoxelbuffer, LVoxelsize);
  LIdx := 0;
  for LXx := 0 to LVoxelsize - 1 do
    for LYy := 0 to LVoxelsize - 1 do
    begin
      LVp := @LVoxelbuffer[LXx, LYy, 0];
      for LZz := 0 to LVoxelsize - 1 do
      begin
        LVp.color := LCells[LIdx];
        Inc(LIdx);
        Inc(LVp);
      end;
    end;

  // a DDMESH is already optimized
  if LModel.Format <> vfDdmesh then
    R_OptimizeVoxelBuffer(LVoxelbuffer, LVoxelsize);
  R_PrepareVoxelColumns(LVoxelbuffer, LVoxelsize);
  result := R_VoxelColumnsFromBuffer(LVoxelbuffer, LVoxelsize, AOffset, AScale);
end;

//==============================================================================
//
// TVoxelModel.Create
//
//==============================================================================
// stile-ok: S08 the parameter names of a public method are in the RTTI of the class: renamed, they move the code of the renderer after it
constructor TVoxelModel.Create(const name: string; const offset, scale: fixed_t; flags: Cardinal;
  const ALoader: IVoxelLoader; const ACubes: IVoxelCubeBuilder);
var
  LExt: string;
  LI: integer;
begin
  TConsolePrinter.Printf('  Found external voxel %s'#13#10, [name]);

  LExt := TDelphiRoutines.strupper(TDelphiRoutines.fext(name));
  frames := TDPointerList.Create;
  foffset := offset;
  fscale := scale;
  fflags := flags;

  if ALoader.IsSupported(name) then
  begin
    fnumframes := 1;
    frames.Add(TRendererVoxelsLocal.R_LoadVoxelColumns(name, offset, scale, ALoader, ACubes));
  end
  else
    I_Error('TVoxelModel.Create(): Can not identify voxel type "%s"', [name]);

  fradius := 0;
  for LI := 0 to frames.Count - 1 do
    if Assigned(frames.Pointers[LI]) then // a voxel file that is not there has no columns
      if voxelcolumns_p(frames.Pointers[LI]).range > fradius then
      fradius := voxelcolumns_p(frames.Pointers[LI]).range;
end;

//==============================================================================
//
// TVoxelModel.Destroy
//
//==============================================================================
destructor TVoxelModel.Destroy;
begin
  frames.Free;
end;

//==============================================================================
//
// R_InitVoxels
//
//==============================================================================
class procedure TRendererVoxels.R_InitVoxels;
var
  LSize: integer;
begin
  LSize := SizeOf(voxelbuffer_t);
  TRendererVoxelsLocal.vx_membuffer := TDelphiRoutines.malloc(LSize);
  TVoxelRoutines.VX_InitVoxels;
  TDelphiRoutines.memfree(pointer(TRendererVoxelsLocal.vx_membuffer), LSize);
end;

//==============================================================================
//
// R_VoxelsDone
//
//==============================================================================
class procedure TRendererVoxels.R_VoxelsDone;
begin
  TVoxelRoutines.VX_VoxelsDone;
end;

//==============================================================================
//
// R_DrawThingVoxel
//
//==============================================================================
class procedure TRendererVoxelsLocal.R_DrawThingVoxel(const AThing: Pmobj_t; const AVidx: integer; const ADepth: Cardinal;
  const ARenderflags: Cardinal);
var
  LInfo: Pvoxelstate_t;
  LVoxelinf: Pvoxelmanageritem_t;
  LClms: voxelcolumns_p;
  LI: integer;
  LTr_x: fixed_t;
  LTr_y: fixed_t;
  LTz: fixed_t;
  LVscale: fixed_t;
  LRot: Cardinal;
  LMip: voxelmip_p;
  LMscale: integer;
  LFootclip: fixed_t;
  LMipcols: voxelcolumn_pa;
  LAngleadd: angle_t;
  LSpinang: angle_t;
  LLeft, LRight, LTop, LBottom: integer;
  LXup: integer;
  LA_x, LA_y: array[0..3] of fixed_t;
  LTx: fixed_t;
  LCol: voxelcolumn_p;
  LScale: fixed_t;
  LScaley0: fixed_t;
  LScaley1: fixed_t;
  LScaley2: fixed_t;
  LScaley3: fixed_t;
  LScaleyz: fixed_t;
  LScaleymax: fixed_t;
  LScaleymin: fixed_t;
  LMipscale: fixed_t;
  LMipscale2: fixed_t;
  LTmpx: fixed_t;
  LAsin, LAcos: fixed_t;
  LC_x_asin,
  LC_x_acos: fixed_t;
  LC_y_asin,
  LC_y_acos: fixed_t;
  LC_x_asin2,
  LC_x_acos2: fixed_t;
  LC_y_asin2,
  LC_y_acos2: fixed_t;
  LX, LY1, LY2: integer;
  LAng: angle_t;
  LC_x, LC_y: fixed_t;
  LC_x2, LC_y2: fixed_t;
  LDist: fixed_t;
  LDx, LDy: fixed_t;
  LFloorz: fixed_t;
  LCeilz: fixed_t;
  LDiffz: fixed_t;
  LLast_dc_x: integer;
  LLast_top: smallint;
  LLast_bot: smallint;
  LCur_top: smallint;
  LCur_bot: smallint;
  LSave_dc_x: integer;
  LTopz, LBottomz: fixed_t;
  LTr_topz, LTr_bottomz: fixed_t;
  LGxt: fixed_t;
  LGyt: fixed_t;
  LXscale: fixed_t;
  LT_x, LT_y, LT_z: fixed_t;
  LT_ang: angle_t;
  LVprojection, LVprojectiony: fixed_t;
  LVoxelinfscale: fixed_t;
  LNeedsscale: boolean;
  LVx: integer;
  LVx_localsimpleclip: boolean;
  LVx_localceilingclip: fixed_t;
  LVx_localfloorclip: fixed_t;
  LDovoxelzbuffer: boolean;
begin
  LInfo := @TVoxelRoutines.voxelstates[AVidx];
  LVoxelinf := @TVoxelRoutines.voxelmanager.items[LInfo.voxelidx];

  // the model is made with the voxel (VX_AddVoxel): it is nil only after VX_VoxelsDone
  if not Assigned(LVoxelinf.voxel) then
  begin
    I_Warning('R_DrawThingVoxel(): Can not load voxel %s'#13#10, [LVoxelinf.name]);
    exit;
  end;

  LClms := voxelcolumns_p(LVoxelinf.voxel.frames.Pointers[LInfo.frame]);
  if Assigned(LClms) then
  begin
    LAngleadd := LVoxelinf.angleoffset * ANG1;
{$IFDEF HEXEN}
    if AThing.flags2 and MF2_DROPPED <> 0 then
{$ELSE}
    if AThing.flags and MF_DROPPED <> 0 then
{$ENDIF}
      LSpinang := LVoxelinf.droppedspin
    else
      LSpinang := LVoxelinf.placedspin;
    if LSpinang <> 0 then
    begin
      if not TTickState.isgamesuspended then
{$IFDEF CPUX86}
        LSpinang := Round(((TTickState.LevelTime + TRendererInterpolation.ticfrac / FRACUNIT) / TICRATE * LSpinang) * (ANGLE_MAX / 360))
{$ELSE}
        LSpinang := TRendererX87.VoxelSpinAngle(TTickState.LevelTime, TRendererInterpolation.ticfrac, TICRATE, LSpinang, True)
{$ENDIF}
      else
{$IFDEF CPUX86}
        LSpinang := Round((TTickState.LevelTime / TICRATE * LSpinang) * (ANGLE_MAX / 360));
{$ELSE}
        LSpinang := TRendererX87.VoxelSpinAngle(TTickState.LevelTime, TRendererInterpolation.ticfrac, TICRATE, LSpinang, False);
{$ENDIF}
    end;
    LAngleadd := LSpinang - LAngleadd;

    LRot := (TRendererMain.R_PointToAngleEx(AThing.x, AThing.y) - AThing.angle + LAngleadd + Cardinal(ANG45 div 2) * 9) shr 29;

    LTr_x := AThing.x - TRendererMain.viewx;
    LTr_y := AThing.y - TRendererMain.viewy;

    LTz := TEngineFixedRoutines.FixedMul(LTr_x, TRendererMain.viewcos) + TEngineFixedRoutines.FixedMul(LTr_y, TRendererMain.viewsin);

    // thing is behind view plane?
    if LTz < MINZ{ - 2 * clms.range} then
      exit;

    // scale y
    LVoxelinfscale := LVoxelinf.voxel.fscale;
    LNeedsscale := LVoxelinfscale <> FRACUNIT;
    LVprojection := TRendererMain.projection;
    LVprojectiony := TRendererMain.projectiony;

    // scale: small at large distances
    LVscale := TEngineFixedRoutines.FixedDiv(LVprojection, LTz);
    if TRendererHires.detailLevel <= DL_LOW then
    begin
      if LVscale >= FRACUNIT then
        LMip := @LClms.mips[1]
      else
        LMip := @LClms.mips[2];
    end
    else
    begin
      if LVscale >= FRACUNIT then
        LMip := @LClms.mips[0]
      else if LVscale >= FRACUNIT div 2 then
        LMip := @LClms.mips[1]
      else
        LMip := @LClms.mips[2];
    end;

{$IFDEF HERETIC}
    if (AThing.flags2 and MF2_FEETARECLIPPED <> 0) and (AThing.z <= Psubsector_t(AThing.subsector).sector.floorheight) then
      LFootclip := 10 * FRACUNIT
    else
      LFootclip := 0;
{$ELSE}
      LFootclip := AThing.floorclip;
{$ENDIF}

    LMscale := LMip.mipscale;

    if TRendererDepthBuffer.depthbufferactive then
      // Obtain sorted front to back column list
      LMipcols := LMip.columnssortorder[(LRot + 4) and 7]
    else
      // Obtain sorted back to front column list
      LMipcols := LMip.columnssortorder[LRot];

    LFloorz := AThing.floorz;
    LCeilz := AThing.ceilingz;
    LT_z := AThing.z - LFootclip;
    LT_ang := (AThing.angle + ANG90 - LAngleadd) shr ANGLETOFINESHIFT;
    LAcos := TEngineTableRoutines.finecosine[LT_ang];
    LAsin := TEngineTableRoutines.finesine[LT_ang];

    LMipscale := LMscale * LVoxelinf.voxel.fscale;
    LMipscale2 := LMipscale div 2;

    LVx_localsimpleclip := vx_simpleclip;
    LVx_localceilingclip := vx_ceilingclip;
    LVx_localfloorclip := vx_floorclip;

    LDovoxelzbuffer := TRendererThings.domaskedzbuffer and (ARenderflags and VSF_TRANSPARENCY = 0);
    LScaleyz := ADepth;

    // For each voxel column
    for LI := 0 to LMip.numcolumns - 1 do
    begin
      LCol := LMipcols[LI];
      LMipscale := LMscale * LCol.scale;
      LMipscale2 := LMipscale div 2;
      LC_x := LCol.x - LMipscale2;
      LC_y := LCol.y - LMipscale2;

      LT_x := AThing.x;
      LT_y := AThing.y;

      // Precalc some variables
      LC_x_asin := TEngineFixedRoutines.FixedMul(LC_x, LAsin);
      LC_x_acos := TEngineFixedRoutines.FixedMul(LC_x, LAcos);
      LC_y_asin := TEngineFixedRoutines.FixedMul(LC_y, LAsin);
      LC_y_acos := TEngineFixedRoutines.FixedMul(LC_y, LAcos);

      LA_x[0] := LC_x_acos - LC_y_asin + LT_x;
      LA_y[0] := LC_x_asin + LC_y_acos + LT_y;

      // Too far away? Draw a single pixel!
      if LCol.maxlistsize * LVscale < FRACUNIT then
      begin
        while Assigned(LCol) do
        begin
          if TRendererProjections.R_PointToScreenBuffer(LA_x[0], LA_y[0], LT_z + LCol.fixedoffset, LLeft, LTop) then
            if LTop > TRendererThings.mceilingclip[LLeft] then
              if LTop < TRendererThings.mfloorclip[LLeft] then
              begin
                TRendererColorColumns.dc_color := LCol.dc_color;
                if TRendererDepthBuffer.depthbufferactive then
                begin
                  if ADepth >= TRendererDepthBuffer.R_DepthBufferAt(LLeft, LTop) then
                    TRendererColorColumns.putpixelfunc(LLeft, LTop);
                end
                else
                  TRendererColorColumns.putpixelfunc(LLeft, LTop);

                if LDovoxelzbuffer then
                  TRendererZBuffer.R_DrawVoxelPixelToZBuffer(LScaleyz, LLeft, LTop, AThing);
              end;

          LCol := LCol.next;
        end;
        Continue;
      end;

      LA_x[0] := LA_x[0] - TRendererMain.viewx;
      LA_y[0] := LA_y[0] - TRendererMain.viewy;
      LT_x := LT_x - TRendererMain.viewx;
      LT_y := LT_y - TRendererMain.viewy;

      LC_y2 := LC_y + LMipscale;
      LC_y_asin2 := TEngineFixedRoutines.FixedMul(LC_y2, LAsin);
      LC_y_acos2 := TEngineFixedRoutines.FixedMul(LC_y2, LAcos);

      LA_x[1] := LC_x_acos - LC_y_asin2 + LT_x;
      LA_y[1] := LC_x_asin + LC_y_acos2 + LT_y;

      LC_x2 := LC_x + LMipscale;
      LC_x_asin2 := TEngineFixedRoutines.FixedMul(LC_x2, LAsin);
      LC_x_acos2 := TEngineFixedRoutines.FixedMul(LC_x2, LAcos);

      LA_x[2] := LC_x_acos2 - LC_y_asin + LT_x;
      LA_y[2] := LC_x_asin2 + LC_y_acos + LT_y;

      LA_x[3] := LC_x_acos2 - LC_y_asin2 + LT_x;
      LA_y[3] := LC_x_asin2 + LC_y_acos2 + LT_y;

      LTz := TEngineFixedRoutines.FixedMul(LA_x[0], TRendererMain.viewcos) + TEngineFixedRoutines.FixedMul(LA_y[0], TRendererMain.viewsin);
      if LTz < MINZ then
        Continue;
      LScale := TEngineFixedRoutines.FixedDiv2(LVprojection, LTz);
      LTx := TEngineFixedRoutines.FixedMul(LA_x[0], TRendererMain.viewsin) - TEngineFixedRoutines.FixedMul(LA_y[0], TRendererMain.viewcos);
      LLeft := TEngineFixedRoutines.FixedInt_FixedMul(LTx, LScale);
      LRight := LLeft;
      LScaley0 := TEngineFixedRoutines.FixedDiv2(LVprojectiony, LTz);

      LTz := TEngineFixedRoutines.FixedMul(LA_x[1], TRendererMain.viewcos) + TEngineFixedRoutines.FixedMul(LA_y[1], TRendererMain.viewsin);
      if LTz < MINZ then
        Continue;
      LScale := TEngineFixedRoutines.FixedDiv2(LVprojection, LTz);
      LTx := TEngineFixedRoutines.FixedMul(LA_x[1], TRendererMain.viewsin) - TEngineFixedRoutines.FixedMul(LA_y[1], TRendererMain.viewcos);
      LXup := TEngineFixedRoutines.FixedInt_FixedMul(LTx, LScale);
      if LLeft > LXup then
        LLeft := LXup
      else if LRight < LXup then
        LRight := LXup;
      LScaley1 := TEngineFixedRoutines.FixedDiv2(LVprojectiony, LTz);

      LTz := TEngineFixedRoutines.FixedMul(LA_x[2], TRendererMain.viewcos) + TEngineFixedRoutines.FixedMul(LA_y[2], TRendererMain.viewsin);
      if LTz < MINZ then
        Continue;
      LScale := TEngineFixedRoutines.FixedDiv2(LVprojection, LTz);
      LTx := TEngineFixedRoutines.FixedMul(LA_x[2], TRendererMain.viewsin) - TEngineFixedRoutines.FixedMul(LA_y[2], TRendererMain.viewcos);
      LXup := TEngineFixedRoutines.FixedInt_FixedMul(LTx, LScale);
      if LLeft > LXup then
        LLeft := LXup
      else if LRight < LXup then
        LRight := LXup;
      LScaley2 := TEngineFixedRoutines.FixedDiv2(LVprojectiony, LTz);

      LTz := TEngineFixedRoutines.FixedMul(LA_x[3], TRendererMain.viewcos) + TEngineFixedRoutines.FixedMul(LA_y[3], TRendererMain.viewsin);
      if LTz < MINZ then
        Continue;
      LScale := TEngineFixedRoutines.FixedDiv2(LVprojection, LTz);
      LTx := TEngineFixedRoutines.FixedMul(LA_x[3], TRendererMain.viewsin) - TEngineFixedRoutines.FixedMul(LA_y[3], TRendererMain.viewcos);
      LXup := TEngineFixedRoutines.FixedInt_FixedMul(LTx, LScale);
      if LLeft > LXup then
        LLeft := LXup
      else if LRight < LXup then
        LRight := LXup;
      LScaley3 := TEngineFixedRoutines.FixedDiv2(LVprojectiony, LTz);

//--------------------------------------------------------
{      left := left + centerx;
      if left >= arightx then
        Continue;

      right := right + centerx;
      if right < aleftx then
        Continue;

      if left < aleftx then
        left := aleftx
      else if left >= arightx then
        left := arightx - 1;
      if right >= arightx then
        right := arightx - 1
      else if right < aleftx then
        right := aleftx;}
//------------------------------------------------------

      if LRight < LLeft then
        Continue;

      LLeft := LLeft + TRendererMain.centerx;
      LRight := LRight + TRendererMain.centerx;
      if LLeft < 0 then
        LLeft := 0
      else if LLeft >= TRendererDraw.viewwidth then
        Continue;

      if LRight >= TRendererDraw.viewwidth then
        LRight := TRendererDraw.viewwidth - 1
      else if LRight < 0 then
        Continue;

      LScaleymax := LScaley0;
      if LScaley1 > LScaleymax then
        LScaleymax := LScaley1;
      if LScaley2 > LScaleymax then
        LScaleymax := LScaley2;
      if LScaley3 > LScaleymax then
        LScaleymax := LScaley3;

      LScaleymin := LScaley0;
      if LScaley1 < LScaleymin then
        LScaleymin := LScaley1;
      if LScaley2 < LScaleymin then
        LScaleymin := LScaley2;
      if LScaley3 < LScaleymin then
        LScaleymin := LScaley3;

      if vx_simpleclip then
      begin
        TRendererBatchColumnDrawers.num_batch_columns := LRight - LLeft;
        TRendererColumnDrawers.dc_x := LLeft;
      end
      else
      begin
        LVx_localsimpleclip := true;
        LVx_localceilingclip := TRendererThings.mceilingclip[LLeft];
        LVx_localfloorclip := TRendererThings.mfloorclip[LLeft];
        for LVx := LLeft + 1 to LRight do
        begin
          if TRendererThings.mceilingclip[LVx] <> LVx_localceilingclip then
          begin
            LVx_localsimpleclip := False;
            break;
          end;
          if TRendererThings.mfloorclip[LVx] <> LVx_localfloorclip then
          begin
            LVx_localsimpleclip := False;
            break;
          end;
        end;
        if LVx_localsimpleclip then
        begin
          TRendererBatchColumnDrawers.num_batch_columns := LRight - LLeft;
          TRendererColumnDrawers.dc_x := LLeft;
        end;
      end;

      if LDovoxelzbuffer then
      begin
        if TRendererVoxels.r_voxellightmapaccuracy = 0 then
          LScaleyz := LScaley0 or 4095
        else if TRendererVoxels.r_voxellightmapaccuracy = 1 then
        begin
          if LScaley0 > 4 * FRACUNIT then
            LScaleyz := LScaley0 or 4095 - 2048
          else if LScaley0 > 2 * FRACUNIT then
            LScaleyz := LScaley0 or 1023 - 512
          else
            LScaleyz := LScaley0 or 255 - 128
        end
        else
          LScaleyz := LScaley0 or 63 - 32;
      end;

      // Proccess all fractions of the column
      while Assigned(LCol) do
      begin
      // Any optimization inside here will give good fps boost
        if LNeedsscale then
        begin
          LTopz := LT_z + TEngineFixedRoutines.FixedMul(LCol.fixedoffset, LVoxelinfscale);
          LBottomz := LTopz - TEngineFixedRoutines.FixedMul(LCol.fixedlength, LVoxelinfscale);
        end
        else
        begin
          LTopz := LT_z + LCol.fixedoffset;
          LBottomz := LTopz - LCol.fixedlength;
        end;
        if LTopz > LCeilz then
          LTopz := LCeilz;
        if LBottomz < LFloorz then
          LBottomz := LFloorz;
        LTr_topz := LTopz - TRendererMain.viewz;
        LTr_bottomz := LBottomz - TRendererMain.viewz;

        if LTr_topz > 0 then
          LTop := TEngineFixedRoutines.FixedInt_FixedMul(LTr_topz, LScaleymax)
        else
          LTop := TEngineFixedRoutines.FixedInt_FixedMul(LTr_topz, LScaleymin);

        if LTr_bottomz > 0 then
          LBottom := TEngineFixedRoutines.FixedInt_FixedMul(LTr_bottomz, LScaleymin)
        else
          LBottom := TEngineFixedRoutines.FixedInt_FixedMul(LTr_bottomz, LScaleymax);

        LTop := TRendererMain.centery - LTop;
        LBottom := TRendererMain.centery - LBottom;

        if LTop < 0 then
          LTop := 0
        else if LTop >= TRendererDraw.viewheight then
        begin
          LCol := nil; // All columns ahead are below viewheight, set col = nil to advance
          Continue;
        end;

        if LBottom >= TRendererDraw.viewheight then
          LBottom := TRendererDraw.viewheight - 1
        else if LBottom < 0 then
        begin
          LCol := LCol.next;
          Continue;
        end;

        if (LBottom < TRendererFake3D.fake3dtopclip) or (LTop > TRendererFake3D.fake3dbottomclip) then
        begin
          LCol := LCol.next;
          Continue;
        end;

        TRendererColorColumns.dc_color := LCol.dc_color;
        TRendererColumnDrawers.dc_source := @TRendererColorColumns.dc_color;
        TRendererColumnDrawers.dc_source32 := @TRendererColorColumns.dc_color32;

        if LVx_localsimpleclip then
        begin
          if LTop <= LVx_localceilingclip then
            TRendererColumnDrawers.dc_yl := LVx_localceilingclip + 1
          else
            TRendererColumnDrawers.dc_yl := LTop;
          if LBottom >= LVx_localfloorclip then
            TRendererColumnDrawers.dc_yh := LVx_localfloorclip - 1
          else
            TRendererColumnDrawers.dc_yh := LBottom;

          if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
          begin
            if TRendererDepthBuffer.depthbufferactive then
            begin
              if ARenderflags and VSF_TRANSPARENCY <> 0 then
                TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckOnly(TRendererMain.batchcolfunc, LScaley0)
              else
                TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckWrite(TRendererMain.batchcolfunc, LScaley0)
            end
            else
              TRendererMain.batchcolfunc();

            if LDovoxelzbuffer then
              TRendererZBuffer.R_DrawBatchVoxelColumnToZBuffer(LScaleyz, AThing);  // Use scaleyz instead of depth for better accuracy
          end;

          LCol := LCol.next;

          Continue;
        end;

        TRendererColumnDrawers.dc_x := LLeft;
        LLast_dc_x := LLeft;
        LLast_top := LTop;
        if LLast_top <= TRendererThings.mceilingclip[LLeft] then
          LLast_top := TRendererThings.mceilingclip[LLeft] + 1;
        LLast_bot := LBottom;
        if LLast_bot >= TRendererThings.mfloorclip[LLeft] then
          LLast_bot := TRendererThings.mfloorclip[LLeft] - 1;
        while TRendererColumnDrawers.dc_x <= LRight do
        begin
          LCur_top := LTop;
          if LCur_top <= TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] then
            LCur_top := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] + 1;
          LCur_bot := LBottom;
          if LCur_bot >= TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] then
            LCur_bot := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] - 1;

          if (LLast_top <> LCur_top) or
             (LLast_bot <> LCur_bot) then
          begin
            TRendererBatchColumnDrawers.num_batch_columns := TRendererColumnDrawers.dc_x - LLast_dc_x;
            LSave_dc_x := LLast_dc_x;
            LLast_dc_x := TRendererColumnDrawers.dc_x;
            TRendererColumnDrawers.dc_x := LSave_dc_x;
            TRendererColumnDrawers.dc_yl := LLast_top;
            TRendererColumnDrawers.dc_yh := LLast_bot;

            if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
            begin
              if TRendererDepthBuffer.depthbufferactive then
              begin
                if ARenderflags and VSF_TRANSPARENCY <> 0 then
                  TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckOnly(TRendererMain.batchcolfunc, LScaley0)
                else
                  TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckWrite(TRendererMain.batchcolfunc, LScaley0)
              end
              else
                TRendererMain.batchcolfunc();

              if LDovoxelzbuffer then
                TRendererZBuffer.R_DrawBatchVoxelColumnToZBuffer(LScaleyz, AThing);  // Use scaleyz instead of depth for better accuracy
            end;

            LLast_top := LCur_top;
            LLast_bot := LCur_bot;
            TRendererColumnDrawers.dc_x := LLast_dc_x;
          end;
          inc(TRendererColumnDrawers.dc_x);
        end;

        TRendererBatchColumnDrawers.num_batch_columns := TRendererColumnDrawers.dc_x - LLast_dc_x - 1;
        if TRendererBatchColumnDrawers.num_batch_columns > 0 then
        begin
          TRendererColumnDrawers.dc_x := LLast_dc_x;
          TRendererColumnDrawers.dc_yl := LLast_top;
          TRendererColumnDrawers.dc_yh := LLast_bot;

          if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
          begin
            if TRendererDepthBuffer.depthbufferactive then
            begin
              if ARenderflags and VSF_TRANSPARENCY <> 0 then
                TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckOnly(TRendererMain.batchcolfunc, LScaley0)
              else
                TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckWrite(TRendererMain.batchcolfunc, LScaley0)
            end
            else
              TRendererMain.batchcolfunc();

            if LDovoxelzbuffer then
              TRendererZBuffer.R_DrawBatchVoxelColumnToZBuffer(LScaleyz, AThing);  // Use scaleyz instead of depth for better accuracy
          end;
        end;

        LCol := LCol.next;
      end;

    end;

  end;
end;

//==============================================================================
//
// R_DrawThingVoxels
//
//==============================================================================
class procedure TRendererVoxelsLocal.R_DrawThingVoxels(const AThing: Pmobj_t; const ADepth: Cardinal;
  const ARenderflags: Cardinal);
var
  LI: integer;
begin
  for LI := 0 to AThing.state.voxels.Count - 1 do
    R_DrawThingVoxel(AThing, AThing.state.voxels.Numbers[LI], ADepth, ARenderflags);
end;

//==============================================================================
//
// R_DrawVoxel
//
//==============================================================================
class procedure TRendererVoxels.R_DrawVoxel(const AVis: Pvissprite_t);
var
  LI: integer;
  LDs: Pdrawseg_t;
  LX: integer;
  LR1: integer;
  LR2: integer;
  LCache: Pvisspritecache_t;
  LScale: fixed_t;
  LLowscale: fixed_t;
  LSilhouette: integer;
{$IFDEF DOOM_OR_STRIFE}
  LH, LMh: fixed_t;
  LPlheightsec: integer;
{$ENDIF}
  LFlag: boolean;
  LDepth: Cardinal;
  LSize: integer;
  LFds_p: integer;
  LFdrawsegs: Pdrawsegsbuffer_t;
begin
  LSize := AVis.vx2 - AVis.vx1 + 1;
  if LSize <= 0 then
    exit;
  TDelphiRoutines.memsetsi(@TRendererThings.clipbot[AVis.vx1], -2, LSize);
  TDelphiRoutines.memsetsi(@TRendererThings.cliptop[AVis.vx1], -2, LSize);

  if Assigned(AVis.cache) then
  begin
    LCache := AVis.cache;
    TRendererThings.R_ExecuteSpriteCache(LCache);
    LFdrawsegs := LCache.fdrawsegs;
    LFds_p := LCache.fds_p;
  end
  else
    TRendererSegs2.R_GetDrawsegsForRange(AVis.vx1, AVis.vx2, LFdrawsegs, LFds_p);

  // Scan drawsegs from end to start for obscuring segs.
  // The first drawseg that has a greater scale
  //  is the clip seg.
  for LI := LFds_p - 1 downto 0 do
  begin
    LDs := LFdrawsegs[LI];
    // determine if the drawseg obscures the sprite
    if (LDs.x1 > AVis.vx2) or (LDs.x2 < AVis.vx1) or LDs.maskedquery then
    begin
      // does not cover sprite
      continue;
    end;

    if LDs.scale1 > LDs.scale2 then
    begin
      LLowscale := LDs.scale2;
      LScale := LDs.scale1;
    end
    else
    begin
      LLowscale := LDs.scale1;
      LScale := LDs.scale2;
    end;

    if (LScale < AVis.scale) or
       ((LLowscale < AVis.scale) and not TRendererMain.R_PointOnSegSide(AVis.gx, AVis.gy, LDs.curline)) then
    begin
      if LDs.x1 < AVis.vx1 then
        LR1 := AVis.vx1
      else
        LR1 := LDs.x1;
      if LDs.x2 > AVis.vx2 then
        LR2 := AVis.vx2
      else
        LR2 := LDs.x2;

      // masked mid texture?
      if Assigned(LDs.thicksidecol) then        // JVAL: 3d Floors
        TRenderer3dFloors.R_RenderThickSideRange(LDs, LR1, LR2); // JVAL: 3d Floors
      if Assigned(LDs.maskedtexturecol) then
        TRendererSegs.R_RenderMaskedSegRange(LDs, LR1, LR2);
      // seg is behind sprite
      continue;
    end;

    if LDs.x1 < AVis.vx1 then
      LR1 := AVis.vx1
    else
      LR1 := LDs.x1;
    if LDs.x2 > AVis.vx2 then
      LR2 := AVis.vx2
    else
      LR2 := LDs.x2;

    // clip this piece of the sprite
    LSilhouette := LDs.silhouette;

    if AVis.gz >= LDs.bsilheight then
      LSilhouette := LSilhouette and not SIL_BOTTOM;

    if AVis.gzt <= LDs.tsilheight then
      LSilhouette := LSilhouette and not SIL_TOP;

    if LSilhouette = 1 then
    begin
      // bottom sil
      for LX := LR1 to LR2 do
        if TRendererThings.clipbot[LX] = -2 then
          TRendererThings.clipbot[LX] := LDs.sprbottomclip[LX];
    end
    else if LSilhouette = 2 then
    begin
      // top sil
      for LX := LR1 to LR2 do
        if TRendererThings.cliptop[LX] = -2 then
          TRendererThings.cliptop[LX] := LDs.sprtopclip[LX];
    end
    else if LSilhouette = 3 then
    begin
      // both
      for LX := LR1 to LR2 do
      begin
        if TRendererThings.clipbot[LX] = -2 then
          TRendererThings.clipbot[LX] := LDs.sprbottomclip[LX];
        if TRendererThings.cliptop[LX] = -2 then
          TRendererThings.cliptop[LX] := LDs.sprtopclip[LX];
      end;
    end;
  end;

{$IFDEF DOOM_OR_STRIFE}
  // killough 3/27/98:
  // Clip the sprite against deep water and/or fake ceilings.
  // killough 4/9/98: optimize by adding mh
  // killough 4/11/98: improve sprite clipping for underwater/fake ceilings

  if AVis.heightsec <> -1 then  // only things in specially marked sectors
  begin
    LPlheightsec := Psubsector_t(TRendererMain.viewplayer.mo.subsector).sector.heightsec;
    LMh := TSetupBaseRoutines.sectors[AVis.heightsec].floorheight;
    if LMh > AVis.gz then
    begin
      LMh := LMh - TRendererMain.viewz;
      LH := TRendererMain.centeryfrac - TEngineFixedRoutines.FixedMul(LMh, AVis.scale);
      if LH >= 0 then
      begin
        LH := LH div FRACUNIT;
        if LH < TRendererDraw.viewheight then
        begin
          if (LMh <= 0) or ((LPlheightsec <> -1) and (TRendererMain.viewz > TSetupBaseRoutines.sectors[LPlheightsec].floorheight)) then
          begin
            for LX := AVis.vx1 to AVis.vx2 do
              if (TRendererThings.clipbot[LX] = -2) or (LH < TRendererThings.clipbot[LX]) then
                TRendererThings.clipbot[LX] := LH;
          end
          else if (LPlheightsec <> -1) and (TRendererMain.viewz <= TSetupBaseRoutines.sectors[LPlheightsec].floorheight) then
          begin
            for LX := AVis.vx1 to AVis.vx2 do
              if (TRendererThings.cliptop[LX] = -2) or (LH > TRendererThings.cliptop[LX]) then
                TRendererThings.cliptop[LX] := LH;
          end;
        end;
      end;
    end;

    LMh := TSetupBaseRoutines.sectors[AVis.heightsec].ceilingheight;
    if LMh < AVis.gzt then
    begin
      LH := TRendererMain.centeryfrac - TEngineFixedRoutines.FixedMul(LMh - TRendererMain.viewz, AVis.scale);
      if LH >= 0 then
      begin
        LH := LH div FRACUNIT;
        if LH < TRendererDraw.viewheight then
        begin
          if (LPlheightsec <> -1) and (TRendererMain.viewz >= TSetupBaseRoutines.sectors[LPlheightsec].ceilingheight) then
          begin
            for LX := AVis.vx1 to AVis.vx2 do
              if (TRendererThings.clipbot[LX] = -2) or (LH < TRendererThings.clipbot[LX]) then
                TRendererThings.clipbot[LX] := LH;
          end
          else
          begin
            for LX := AVis.vx1 to AVis.vx2 do
              if (TRendererThings.cliptop[LX] = -2) or (LH > TRendererThings.cliptop[LX]) then
                TRendererThings.cliptop[LX] := LH;
          end;
        end;
      end;
    end;
  end;

  // killough 3/27/98: end special clipping for deep water / fake ceilings
{$ENDIF}

  // all clipping has been performed, so draw the sprite

  // check for unclipped columns
  for LX := AVis.vx1 to AVis.vx2 do
  begin
    if TRendererThings.clipbot[LX] = -2 then
      TRendererThings.clipbot[LX] := TRendererFake3D.fake3dbottomclip
    else if TRendererThings.clipbot[LX] > TRendererFake3D.fake3dbottomclip then
      TRendererThings.clipbot[LX] := TRendererFake3D.fake3dbottomclip;

    if TRendererThings.cliptop[LX] = -2 then
      TRendererThings.cliptop[LX] := TRendererFake3D.fake3dtopclip
    else if TRendererThings.cliptop[LX] < TRendererFake3D.fake3dtopclip then
      TRendererThings.cliptop[LX] := TRendererFake3D.fake3dtopclip;
  end;

  TRendererThings.mfloorclip := @TRendererThings.clipbot;
  TRendererThings.mceilingclip := @TRendererThings.cliptop;

  TRendererColumnDrawers.dc_colormap := AVis.colormap;

  if TRendererHires.videomode = vm32bit then
  begin
    TRendererColumnDrawers.dc_colormap32 := TRendererMain.R_GetColormap32(TRendererColumnDrawers.dc_colormap);
    if TRendererMain.fixedcolormapnum = INVERSECOLORMAP then
      TRendererColumnDrawers.dc_lightlevel := -1
    else
      TRendererColumnDrawers.dc_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererColumnDrawers.dc_colormap);
    TRendererColorColumns.putpixelfunc := @TRendererColorColumns.R_PutPixel32
  end
  else
    TRendererColorColumns.putpixelfunc := @TRendererColorColumns.R_PutPixel8;

  LFlag := false;
  if not Assigned(TRendererColumnDrawers.dc_colormap) then
  begin
    // NULL colormap = shadow draw
    TRendererMain.batchcolfunc :=
{$IFDEF HEXEN}TRendererMain.batchtaveragecolfunc
{$ELSE}
{$IFDEF STRIFE}TRendererMain.batchfuzzcolfunc1
{$ELSE}TRendererMain.batchfuzzcolfunc
{$ENDIF}
{$ENDIF};
  end
{$IFDEF STRIFE}
  else if AVis.mobjflags and MF_SHADOW <> 0 then
  begin
    if AVis.mobjflags and MF_TRANSLATION = 0 then
    begin
      if AVis.mobjflags and MF_MVIS <> 0 then
      begin
        TRendererMain.batchcolfunc := TRendererMain.batchfuzzcolfunc2;
      end
      else
      begin
        TRendererMain.batchcolfunc := TRendererMain.batchfuzzcolfunc1;
      end;
    end
    else
    begin
      TRendererDraw.dc_translation := PByteArray(NativeInt(TRendererDraw.translationtables) - 256 +
        (TDelphiRoutines._SHR((AVis.mobjflags and MF_TRANSLATION), (MF_TRANSSHIFT - 8))));
      TRendererMain.batchcolfunc := TRendererMain.batchfuzztranscolfunc;
    end;
  end
  else if AVis.mobjflags and MF_MVIS <> 0 then
  begin
    TRendererMain.batchcolfunc := TRendererMain.batchfuzzcolfunc2;
  end
{$ENDIF}
  else if AVis.mobjflags and MF_TRANSLATION <> 0 then
  begin
    TRendererMain.batchcolfunc := TRendererMain.batchtranscolfunc;
    TRendererDraw.dc_translation := PByteArray(NativeInt(TRendererDraw.translationtables) - 256 +
{$IFDEF HEXEN}AVis._class * ((MAXPLAYERS - 1) * 256) +
{$ENDIF}
      (TDelphiRoutines._SHR((AVis.mobjflags and MF_TRANSLATION), (MF_TRANSSHIFT - 8))));
  end
  else if TRendererHires.usetransparentsprites and (Assigned(AVis.mo)) and (AVis.mo.renderstyle = mrs_translucent) then
  begin
    TRendererColumnDrawers.dc_alpha := AVis.mo.alpha;
    TRendererTrans8.curtrans8table := TRendererTrans8.R_GetTransparency8table(TRendererColumnDrawers.dc_alpha);
    TRendererMain.batchcolfunc := TRendererMain.batchtalphacolfunc;
  end
  else if TRendererHires.usetransparentsprites and (Assigned(AVis.mo)) and (AVis.mo.renderstyle = mrs_add) then
  begin
    TRendererColumnDrawers.dc_alpha := AVis.mo.alpha;
    TRendererTrans8.curadd8table := TRendererTrans8.R_GetAdditive8table(TRendererColumnDrawers.dc_alpha);
    TRendererMain.batchcolfunc := TRendererMain.batchaddcolfunc;
  end
  else if TRendererHires.usetransparentsprites and (Assigned(AVis.mo)) and (AVis.mo.renderstyle = mrs_subtract) then
  begin
    TRendererColumnDrawers.dc_alpha := AVis.mo.alpha;
    TRendererTrans8.cursubtract8table := TRendererTrans8.R_GetSubtractive8table(TRendererColumnDrawers.dc_alpha);
    TRendererMain.batchcolfunc := TRendererMain.batchsubtractcolfunc;
  end
  else if TRendererHires.usetransparentsprites and (AVis.mobjflags_ex and MF_EX_TRANSPARENT <> 0) then
  begin
    TRendererMain.batchcolfunc := TRendererMain.batchtaveragecolfunc;
  end
  else
  begin
    if TRendererHires.videomode = vm32bit then
      TRendererMain.batchcolfunc := @TRendererColorColumns.R_DrawColorColumnHi
    else
      TRendererMain.batchcolfunc := @TRendererColorColumns.R_DrawColorColumnMedium;
    LFlag := true;
  end;

  if not Assigned(TRendererMain.batchcolfunc) then
  begin
    if TRendererHires.videomode = vm32bit then
      TRendererMain.batchcolfunc := @TRendererColorColumns.R_DrawColorColumnHi
    else
      TRendererMain.batchcolfunc := @TRendererColorColumns.R_DrawColorColumnMedium;
    LFlag := true;
  end;

  LDepth := AVis.scale;
  if not LFlag then
  begin
    TRendererColumnDrawers.dc_texturemid := 0;
    TRendererColumnDrawers.dc_iscale := 1;
  end;

  TRendererVoxelsLocal.vx_simpleclip := true;
  TRendererVoxelsLocal.vx_ceilingclip := TRendererThings.mceilingclip[AVis.vx1];
  TRendererVoxelsLocal.vx_floorclip := TRendererThings.mfloorclip[AVis.vx1];
  for LX := AVis.vx1 + 1 to AVis.vx2 do
  begin
    if TRendererThings.mceilingclip[LX] <> TRendererVoxelsLocal.vx_ceilingclip then
    begin
      TRendererVoxelsLocal.vx_simpleclip := False;
      break;
    end;
    if TRendererThings.mfloorclip[LX] <> TRendererVoxelsLocal.vx_floorclip then
    begin
      TRendererVoxelsLocal.vx_simpleclip := False;
      break;
    end;
  end;

  TRendererVoxelsLocal.R_DrawThingVoxels(AVis.mo, LDepth, AVis.renderflags);
end;

end.
