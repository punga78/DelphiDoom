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

{$I Doom32.inc}

unit r_voxels;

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
    fnumframes: integer;
    frames: TDPointerList;
  protected
    foffset: fixed_t;
    fscale: fixed_t;
    fflags: Cardinal;
    fradius: fixed_t;
  public
    /// <summary>The columns of the voxel file name, read by ALoader and put in a cube by ACubes</summary>
    constructor Create(const name: string; const offset, scale: fixed_t; flags: Cardinal;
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
    class procedure R_DrawVoxel(const vis: Pvissprite_t); static;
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
    class function R_VoxelColumnFromBuffer(const buf: voxelbuffer2D_p; const size: integer; const mip: integer): voxelcolumn_p; static;
    class procedure R_ClearVoxelBuffer(const voxelbuffer: voxelbuffer_p; const voxelsize: integer); static;
    class function _mt_prepare_optimize_voxel_buffer(r: mt_struct1_p): integer; stdcall; static;
    class procedure R_OptimizeVoxelBuffer(const voxelbuffer: voxelbuffer_p; const voxelsize: integer); static;
    class function _mt_prepare_voxel_columns(r: mt_struct1_p): integer; stdcall; static;
    class procedure R_PrepareVoxelColumns(const voxelbuffer: voxelbuffer_p; const voxelsize: integer); static;
    class procedure R_QSortDistanceTable(const A: distancetable_p; const len: Integer); static;
    class function R_CreateVoxelMipSortOrderAngle(const mip: voxelmip_p; const an: integer): boolean; static;
    class procedure R_CreateVoxelMipSortOrder(const mip: voxelmip_p); static;
    class function R_VoxelColumnsFromBuffer(const voxelbuffer: voxelbuffer_p; const voxelsize: integer; const offset, scale: fixed_t): voxelcolumns_p; static;
    class function R_LoadVoxelColumns(const name: string; const offset, scale: fixed_t;
      const loader: IVoxelLoader; const cubes: IVoxelCubeBuilder): voxelcolumns_p; static;
    class procedure R_DrawThingVoxel(const thing: Pmobj_t; const vidx: integer; const depth: Cardinal;
      const renderflags: Cardinal); static;
    class procedure R_DrawThingVoxels(const thing: Pmobj_t; const depth: Cardinal;
      const renderflags: Cardinal); static;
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
class function TRendererVoxelsLocal.R_VoxelColumnFromBuffer(const buf: voxelbuffer2D_p; const size: integer; const mip: integer): voxelcolumn_p;
var
  i, j: integer;
  rover: voxelcolumn_p;
  r1, parent: voxelcolumn_p;
  pal: PEnginePalette;
  source: array[0..MAXMIP * MAXVOXELSIZE] of byte;
  source32: array[0..MAXMIP * MAXVOXELSIZE] of Cardinal;
  lastc: byte;
  col, last: voxelcolumn_p;
  buf2: voxelbuffer2D_p;
  size2: integer;
  rgb: array[0..15] of rgb_t;
  clrs: integer;
  _lo, _hi: integer;
  _r, _g, _b: Cardinal;
  c: Cardinal;
  maxlistsize: integer;
begin
  if voxel_palette = nil then
    I_Error('R_VoxelColumnFromBuffer(): R_ConfigureVoxelPalette() was not called');
  pal := voxel_palette.Colors;

  if mip <> 1 then
  begin
    size2 := size div mip;
    buf2 := TDelphiRoutines.malloc(size2 * SizeOf(voxelitem_t));
    i := 0;
    while i < size2 do
    begin
      clrs := 0;
      _lo := i * mip;
      if i = size2 - 1 then
        _hi := size - 1
      else
        _hi := _lo + mip - 1;
      for j := _lo to _hi do
      begin
        c := buf[j].color;
        if c <> 0 then
        begin
          rgb[clrs].r := c shr 16;
          rgb[clrs].g := c shr 8;
          rgb[clrs].b := c;
          inc(clrs);
        end;
      end;
      if clrs > 0 then
      begin
        _r := 0;
        _g := 0;
        _b := 0;
        for j := 0 to clrs - 1 do
        begin
          _r := _r + rgb[j].r;
          _g := _g + rgb[j].g;
          _b := _b + rgb[j].b;
        end;
        _r := Round(_r / clrs);
        _g := Round(_g / clrs);
        _b := Round(_b / clrs);
        if _r > 255 then
          _r := 255;
        if _g > 255 then
          _g := 255;
        if _b > 255 then
          _b := 255;
        buf2[i].color := _r shl 16 + _g shl 8 + _b;
      end
      else
        buf2[i].color := 0;

      Inc(i);
    end;
  end
  else
  begin
    size2 := size;
    buf2 := buf;
  end;

  i := 0;
  result := nil;
  while i < size2 do
  begin
    if buf2[i].color <> 0 then
    begin
      rover := TZoneRoutines.Z_Malloc(SizeOf(voxelcolumn_t), PU_STATIC, nil);
      rover.topdelta := i * mip;
      rover.fixeddelta := rover.topdelta * FRACUNIT;
      rover.next := nil;
      if result = nil then
        result := rover
      else
      begin
        r1 := result;
        parent := nil;
        while r1 <> nil do
        begin
          parent := r1;
          r1 := r1.next;
        end;
        parent.next := rover;
      end;
      j := 0;
      lastc := 0;
      while (buf2[i].color <> 0) and (i < size2) do
      begin
        source32[j] := buf2[i].color;
        source[j] := TVideoRoutines.V_FindAproxColorIndex(PLongWordArray(pal), source32[j], 1, 255);
        if source[j] <> lastc then
          if j <> 0 then
            Break;
        lastc := source[j];
        inc(i);
        inc(j);
      end;
      rover.length := j * mip;
      rover.fixedlength := rover.length * FRACUNIT;
      rover.fixedheight := size * FRACUNIT;
      rover.fixedoffset := rover.fixedheight - rover.fixeddelta;
      rover.dc_color := source[0];
      rover.dc_color32 := source32[0];
    end
    else
      inc(i);
  end;

  if mip <> 1 then
    TDelphiRoutines.memfree(Pointer(buf2), size2 * SizeOf(voxelitem_t));

  col := result;
  last := nil;
  while col <> nil do
  begin
    col.drawtop := false;
    col.drawbottom := false;
    if last = nil then
      col.drawtop := true
    else if last.topdelta + last.length < col.topdelta then
    begin
      col.drawtop := true;
      last.drawbottom := true;
    end;
    last := col;
    col := col.next;
  end;

  if last <> nil then
    last.drawbottom := true;

  maxlistsize := 0;
  rover := result;
  while rover <> nil do
  begin
    if rover.length > maxlistsize then
      maxlistsize := rover.length;
    rover := rover.next;
  end;

  rover := result;
  while rover <> nil do
  begin
    rover.maxlistsize := maxlistsize;
    rover := rover.next;
  end;

end;

//==============================================================================
//
// R_ClearVoxelBuffer
//
//==============================================================================
class procedure TRendererVoxelsLocal.R_ClearVoxelBuffer(const voxelbuffer: voxelbuffer_p; const voxelsize: integer);
var
  xx, yy, zz: integer;
  vp: voxelitem_p;
begin
  if voxelsize = MAXVOXELSIZE then
  begin
    TWorkerRoutines.MT_ZeroMemory(voxelbuffer, SizeOf(voxelbuffer_t))
  end
  else
  begin
    for xx := 0 to voxelsize - 1 do
      for yy := -1 to voxelsize - 1 do
      begin
        vp := @voxelbuffer[xx, yy, 0];
        for zz := 0 to voxelsize - 1 do
        begin
          vp.color := 0;
          vp.skip := false;
          Inc(vp);
        end;
      end;
  end;
end;

//==============================================================================
//
// _mt_prepare_optimize_voxel_buffer
//
//==============================================================================
class function TRendererVoxelsLocal._mt_prepare_optimize_voxel_buffer(r: mt_struct1_p): integer; stdcall;
var
  xx, yy, zz: integer;
  voxelsize: integer;
  voxelbuffer: voxelbuffer_p;
begin
  voxelsize := r.voxelsize;
  voxelbuffer := r.voxelbuffer;
  for xx := 1 to voxelsize - 2 do
    for yy := 1 to voxelsize - 2 do
      for zz := r.start to r.finish do
      begin
        if voxelbuffer[xx, yy, zz].color <> 0 then
          if (voxelbuffer[xx - 1, yy, zz].color <> 0) and
             (voxelbuffer[xx + 1, yy, zz].color <> 0) and
             (voxelbuffer[xx, yy - 1, zz].color <> 0) and
             (voxelbuffer[xx, yy + 1, zz].color <> 0) and
             (voxelbuffer[xx, yy, zz - 1].color <> 0) and
             (voxelbuffer[xx, yy, zz + 1].color <> 0) then
          voxelbuffer[xx, yy, zz].skip := true;
      end;
  result := 0;
end;

//==============================================================================
//
// R_OptimizeVoxelBuffer
//
//==============================================================================
class procedure TRendererVoxelsLocal.R_OptimizeVoxelBuffer(const voxelbuffer: voxelbuffer_p; const voxelsize: integer);
var
  xx, yy, zz: integer;
  r1, r2, r3, r4: mt_struct1_t;
begin
  if not TSystemRoutines.usemultithread or (voxelsize < 32) then
  begin
    for xx := 1 to voxelsize - 2 do
      for yy := 1 to voxelsize - 2 do
        for zz := 1 to voxelsize - 2 do
        begin
          if voxelbuffer[xx, yy, zz].color <> 0 then
            if (voxelbuffer[xx - 1, yy, zz].color <> 0) and
               (voxelbuffer[xx + 1, yy, zz].color <> 0) and
               (voxelbuffer[xx, yy - 1, zz].color <> 0) and
               (voxelbuffer[xx, yy + 1, zz].color <> 0) and
               (voxelbuffer[xx, yy, zz - 1].color <> 0) and
               (voxelbuffer[xx, yy, zz + 1].color <> 0) then
            voxelbuffer[xx, yy, zz].skip := true;
        end;
  end
  else
  begin
    r1.voxelbuffer := voxelbuffer;
    r1.voxelsize := voxelsize;
    r1.start := 1;
    r1.finish := voxelsize div 4;
    r2.voxelbuffer := voxelbuffer;
    r2.voxelsize := voxelsize;
    r2.start := r1.finish + 1;
    r2.finish := voxelsize div 2;
    r3.voxelbuffer := voxelbuffer;
    r3.voxelsize := voxelsize;
    r3.start := r2.finish + 1;
    r3.finish := voxelsize div 2 + voxelsize div 4;
    r4.voxelbuffer := voxelbuffer;
    r4.voxelsize := voxelsize;
    r4.start := r3.finish + 1;
    r4.finish := voxelsize - 2;
    TWorkerRoutines.MT_Execute4(
      @_mt_prepare_optimize_voxel_buffer, @r1,
      @_mt_prepare_optimize_voxel_buffer, @r2,
      @_mt_prepare_optimize_voxel_buffer, @r3,
      @_mt_prepare_optimize_voxel_buffer, @r4);
  end;

  for xx := 1 to voxelsize - 2 do
    for yy := 1 to voxelsize - 2 do
      for zz := 1 to voxelsize - 2 do
        if voxelbuffer[xx, yy, zz].skip then
          voxelbuffer[xx, yy, zz].color := 0;

end;

//==============================================================================
//
// _mt_prepare_voxel_columns
//
//==============================================================================
class function TRendererVoxelsLocal._mt_prepare_voxel_columns(r: mt_struct1_p): integer; stdcall;
var
  xx, yy, zz: integer;
  skip: boolean;
  voxelsize: integer;
  voxelbuffer: voxelbuffer_p;
begin
  voxelsize := r.voxelsize;
  voxelbuffer := r.voxelbuffer;
  for xx := r.start to r.finish - 1 do
    for zz := 0 to voxelsize - 1 do
    begin
      skip := true;
      for yy := 0 to voxelsize - 1 do
        if voxelbuffer[xx, yy, zz].color <> 0 then
        begin
          skip := False;
          break;
        end;
      voxelbuffer[xx, -1, zz].skip := skip;
    end;
  result := 0;
end;

//==============================================================================
//
// R_PrepareVoxelColumns
//
//==============================================================================
class procedure TRendererVoxelsLocal.R_PrepareVoxelColumns(const voxelbuffer: voxelbuffer_p; const voxelsize: integer);
var
  xx, yy, zz: integer;
  skip: boolean;
  r1, r2, r3, r4: mt_struct1_t;
begin
  if not TSystemRoutines.usemultithread or (voxelsize < 32) then
  begin
    for xx := 0 to voxelsize - 1 do
      for zz := 0 to voxelsize - 1 do
      begin
        skip := true;
        for yy := 0 to voxelsize - 1 do
          if voxelbuffer[xx, yy, zz].color <> 0 then
          begin
            skip := False;
            break;
          end;
        voxelbuffer[xx, -1, zz].skip := skip;
      end;
  end
  else
  begin
    r1.voxelbuffer := voxelbuffer;
    r1.voxelsize := voxelsize;
    r1.start := 0;
    r1.finish := voxelsize div 4;
    r2.voxelbuffer := voxelbuffer;
    r2.voxelsize := voxelsize;
    r2.start := r1.finish + 1;
    r2.finish := voxelsize div 2;
    r3.voxelbuffer := voxelbuffer;
    r3.voxelsize := voxelsize;
    r3.start := r2.finish + 1;
    r3.finish := voxelsize div 2 + voxelsize div 4;
    r4.voxelbuffer := voxelbuffer;
    r4.voxelsize := voxelsize;
    r4.start := r3.finish + 1;
    r4.finish := voxelsize - 1;
    TWorkerRoutines.MT_Execute4(
      @_mt_prepare_voxel_columns, @r1,
      @_mt_prepare_voxel_columns, @r2,
      @_mt_prepare_voxel_columns, @r3,
      @_mt_prepare_voxel_columns, @r4);
  end;
end;

//==============================================================================
//
// R_QSortDistanceTable
//
//==============================================================================
class procedure TRendererVoxelsLocal.R_QSortDistanceTable(const A: distancetable_p; const len: Integer);

  procedure qsorttbl(l, r: Integer);
  var
    i, j: Integer;
    t: distancetableitem_t;
    dist: Cardinal;
  begin
    repeat
      i := l;
      j := r;
      dist := A[(l + r) shr 1].dist;
      repeat
        while A[i].dist < dist do
          inc(i);
        while A[j].dist > dist do
          dec(j);
        if i <= j then
        begin
          t := A[i];
          A[i] := A[j];
          A[j] := t;
          inc(i);
          dec(j);
        end;
      until i > j;
      if l < j then
        qsorttbl(l, j);
      l := i;
    until i >= r;
  end;

begin
  if len > 1 then
    qsorttbl(0, len - 1);
end;

//==============================================================================
//
// R_CreateVoxelMipSortOrderAngle
//
//==============================================================================
class function TRendererVoxelsLocal.R_CreateVoxelMipSortOrderAngle(const mip: voxelmip_p; const an: integer): boolean;
var
  i: integer;
  distancetable: distancetable_p;  // Holds square distance
  rx, ry: integer;
  dx, dy: integer;
begin
  case an of
    0:
      begin
        rx := 0;
        ry := MAXVOXELSIZE;
      end;
    1:
      begin
        rx := -MAXVOXELSIZE;
        ry := MAXVOXELSIZE;
      end;
    2:
      begin
        rx := -MAXVOXELSIZE;
        ry := 0;
      end;
    3:
      begin
        rx := -MAXVOXELSIZE;
        ry := -MAXVOXELSIZE;
      end;
    4:
      begin
        rx := 0;
        ry := -MAXVOXELSIZE;
      end;
    5:
      begin
        rx := MAXVOXELSIZE;
        ry := -MAXVOXELSIZE;
      end;
    6:
      begin
        rx := MAXVOXELSIZE;
        ry := 0;
      end;
    7:
      begin
        rx := MAXVOXELSIZE;
        ry := MAXVOXELSIZE;
      end;
    else
      begin
        result := false;
        exit;
      end;
  end;

  mip.anglesortorder[an] := TZoneRoutines.Z_Malloc(mip.numcolumns * SizeOf(word), PU_STATIC, nil);
  distancetable := TDelphiRoutines.malloc(mip.numcolumns * SizeOf(distancetableitem_t));

  for i := 0 to mip.numcolumns - 1 do
  begin
    dx := rx - mip.columns[i].ix;
    dy := ry - mip.columns[i].iy;
    distancetable[i].dist := dx * dx + dy * dy;
    distancetable[i].idx := i;
  end;

  R_QSortDistanceTable(distancetable, mip.numcolumns);

  for i := mip.numcolumns - 1 downto 0 do
    mip.anglesortorder[an][i] := distancetable[i].idx;

  mip.columnssortorder[an] := TZoneRoutines.Z_Malloc(mip.numcolumns * SizeOf(voxelcolumn_p), PU_STATIC, nil);
  for i := 0 to mip.numcolumns - 1 do
    mip.columnssortorder[an][i] := mip.columns[mip.anglesortorder[an][i]];

  TDelphiRoutines.memfree(pointer(distancetable), mip.numcolumns * SizeOf(distancetableitem_t));

  result := true;
end;

//==============================================================================
//
// R_CreateVoxelMipSortOrder
//
//==============================================================================
class procedure TRendererVoxelsLocal.R_CreateVoxelMipSortOrder(const mip: voxelmip_p);
var
  i: integer;
begin
  if mip.numcolumns = 0 then
    Exit;

  for i := 0 to 7 do
    R_CreateVoxelMipSortOrderAngle(mip, i);
end;

//==============================================================================
//
// R_VoxelColumnsFromBuffer
//
//==============================================================================
class function TRendererVoxelsLocal.R_VoxelColumnsFromBuffer(const voxelbuffer: voxelbuffer_p; const voxelsize: integer; const offset, scale: fixed_t): voxelcolumns_p;
var
  xx, yy, zz: integer;
  i, j: integer;
  vbuf: voxelbuffer2D_p;
  mid: integer;
  col: voxelcolumn_p;
  buf: TDPointerList;
  rgb: array[0..9] of rgb_t;
  c: Cardinal;
  blacks: integer;
  dist, maxdist: extended;
  skip: boolean;
  sz: integer;
begin
  result := TZoneRoutines.Z_Malloc(SizeOf(voxelcolumns_t), PU_STATIC, nil);
  vbuf := TDelphiRoutines.malloc(SizeOf(voxelbuffer2D_t));
  buf := TDPointerList.Create;
  mid := voxelsize div 2;

  maxdist := 0;
  for xx := 0 to voxelsize - 1 do
    for zz := 0 to voxelsize - 1 do
      if not voxelbuffer[xx, -1, zz].skip then
      begin
        for yy := 0 to voxelsize - 1 do
          vbuf[yy] := voxelbuffer[xx, yy, zz];
        col := R_VoxelColumnFromBuffer(vbuf, voxelsize, 1);
        if col <> nil then
        begin
          col.ix := xx - mid;
          col.iy := zz - mid;
          col.x := (xx - mid) * scale;
          col.y := (zz - mid) * scale;
          dist := Sqr(col.x / FRACUNIT) + Sqr(col.y / FRACUNIT);
          if dist > maxdist then
            maxdist := dist;
{$IFDEF CPUX86}
          col.angle := Round(arctan2(col.y, col.x) * (ANG180 / D_PI));
{$ELSE}
          // issue #40: ArcTan2 and the product have the 64 bits of mantissa of the 32 bit FPU
          col.angle := TRendererX87.VoxelColumnAngle(col.y, col.x);
{$ENDIF}
          col.scale := scale;
          buf.Add(col)
        end;
      end;
  result.mips[0].numcolumns := buf.Count;
  result.mips[0].mipscale := 1;
  result.range := Round(Sqrt(maxdist) + 1) * FRACUNIT;
  if buf.Count > 0 then
  begin
    sz := result.mips[0].numcolumns * SizeOf(voxelcolumn_p);
    result.mips[0].columns := TZoneRoutines.Z_Malloc(sz, PU_STATIC, nil);
    TDelphiRoutines.memcpy(@result.mips[0].columns[0], buf.List, sz);
{    for i := 0 to buf.Count - 1 do
      result.mips[0].columns[i] := voxelcolumn_p(buf.Numbers[i]);}
  end
  else
    result.mips[0].columns := nil;

  buf.Clear;

  for xx := 0 to voxelsize - 1 do
    for zz := 0 to voxelsize - 1 do
    begin
      if Odd(xx) and Odd(zz) then
      begin
        skip := voxelbuffer[xx - 1, -1, zz - 1].skip and
                voxelbuffer[xx - 1, -1, zz].skip and
                voxelbuffer[xx, -1, zz - 1].skip and
                voxelbuffer[xx, -1, zz].skip;
        if not skip then
        begin
          for yy := 0 to voxelsize - 1 do
          begin
            blacks := 0;
            c := voxelbuffer[xx - 1, yy, zz - 1].color;
            if c = 0 then
            begin
              inc(blacks);
              rgb[0].r := 0;
              rgb[0].g := 0;
              rgb[0].b := 0;
            end
            else
            begin
              rgb[0].r := c shr 16;
              rgb[0].g := c shr 8;
              rgb[0].b := c;
            end;
            c := voxelbuffer[xx - 1, yy, zz].color;
            if c = 0 then
            begin
              inc(blacks);
              rgb[1].r := 0;
              rgb[1].g := 0;
              rgb[1].b := 0;
            end
            else
            begin
              rgb[1].r := c shr 16;
              rgb[1].g := c shr 8;
              rgb[1].b := c;
            end;
            c := voxelbuffer[xx, yy, zz - 1].color;
            if c = 0 then
            begin
              inc(blacks);
              rgb[2].r := 0;
              rgb[2].g := 0;
              rgb[2].b := 0;
            end
            else
            begin
              rgb[2].r := c shr 16;
              rgb[2].g := c shr 8;
              rgb[2].b := c;
            end;
            c := voxelbuffer[xx, yy, zz].color;
            if c = 0 then
            begin
              inc(blacks);
              rgb[3].r := 0;
              rgb[3].g := 0;
              rgb[3].b := 0;
            end
            else
            begin
              rgb[3].r := c shr 16;
              rgb[3].g := c shr 8;
              rgb[3].b := c;
            end;
            if blacks < 4 then
            begin
              c := Round((rgb[0].r + rgb[1].r + rgb[2].r + rgb[3].r) / (4 - blacks));
              if c > 255 then
                c := 255;
              rgb[4].r := c;
              c := Round((rgb[0].g + rgb[1].g + rgb[2].g + rgb[3].g) / (4 - blacks));
              if c > 255 then
                c := 255;
              rgb[4].g := c;
              c := Round((rgb[0].b + rgb[1].b + rgb[2].b + rgb[3].b) / (4 - blacks));
              if c > 255 then
                c := 255;
              rgb[4].b := c;
              vbuf[yy].color := rgb[4].r shl 16 + rgb[4].g shl 8 + rgb[4].b;
            end
            else
            begin
              vbuf[yy].color := 0;
            end;
          end;

          col := R_VoxelColumnFromBuffer(vbuf, voxelsize, 2);
          if col <> nil then
          begin
            col.ix := xx - mid;
            col.iy := zz - mid;
            col.x := (xx - mid) * scale;
            col.y := (zz - mid) * scale;
{$IFDEF CPUX86}
            col.angle := Round(arctan2(col.y, col.x) * (ANG180 / D_PI));
{$ELSE}
            // issue #40: ArcTan2 and the product have the 64 bits of mantissa of the 32 bit FPU
            col.angle := TRendererX87.VoxelColumnAngle(col.y, col.x);
{$ENDIF}
            col.scale := scale;
            buf.Add(col);
          end;
        end;
      end;
    end;
  result.mips[1].numcolumns := buf.Count;
  result.mips[1].mipscale := 2;
  if buf.Count > 0 then
  begin
    sz := result.mips[1].numcolumns * SizeOf(voxelcolumn_p);
    result.mips[1].columns := TZoneRoutines.Z_Malloc(sz, PU_STATIC, nil);
    TDelphiRoutines.memcpy(@result.mips[1].columns[0], buf.List, sz);
{    for i := 0 to buf.Count - 1 do
      result.mips[1].columns[i] := voxelcolumn_p(buf.Numbers[i]);}
  end
  else
    result.mips[1].columns := nil;

  buf.Clear;

  for xx := 0 to voxelsize - 1 do
    for zz := 0 to voxelsize - 1 do
    begin
      if ((xx mod 3) = 2) and ((zz mod 3) = 2) then
      begin

        skip := true;

        for j := 0 to 8 do
        begin
          skip := skip and voxelbuffer[xx - (j div 3), -1, zz - (j mod 3)].skip;
          if not skip then
            break;
        end;

        if not skip then
        begin
          for yy := 0 to voxelsize - 1 do
          begin
            blacks := 0;
            for j := 0 to 8 do
            begin
              c := voxelbuffer[xx - (j div 3), yy, zz - (j mod 3)].color;
              if c = 0 then
              begin
                inc(blacks);
                rgb[j].r := 0;
                rgb[j].g := 0;
                rgb[j].b := 0;
              end
              else
              begin
                rgb[j].r := c shr 16;
                rgb[j].g := c shr 8;
                rgb[j].b := c;
              end;
            end;
            if blacks < 9 then
            begin
              c := 0;
              for j := 0 to 8 do
                c := c + rgb[j].r;
              c := Round(c / (9 - blacks));
              if c > 255 then
                c := 255;
              rgb[9].r := c;
              c := 0;
              for j := 0 to 8 do
                c := c + rgb[j].g;
              c := Round(c / (9 - blacks));
              if c > 255 then
                c := 255;
              rgb[9].g := c;
              c := 0;
              for j := 0 to 8 do
                c := c + rgb[j].b;
              c := Round(c / (9 - blacks));
              if c > 255 then
                c := 255;
              rgb[9].b := c;
              vbuf[yy].color := rgb[9].r shl 16 + rgb[9].g shl 8 + rgb[9].b;
            end
            else
            begin
              vbuf[yy].color := 0;
            end;
          end;

          col := R_VoxelColumnFromBuffer(vbuf, voxelsize, 3);
          if col <> nil then
          begin
            col.ix := xx - mid;
            col.iy := zz - mid;
            col.x := (xx - mid) * scale;
            col.y := (zz - mid) * scale;
{$IFDEF CPUX86}
            col.angle := Round(arctan2(col.y, col.x) * (ANG180 / D_PI));
{$ELSE}
            // issue #40: ArcTan2 and the product have the 64 bits of mantissa of the 32 bit FPU
            col.angle := TRendererX87.VoxelColumnAngle(col.y, col.x);
{$ENDIF}
            col.scale := scale;
            buf.Add(col);
          end;
        end;
      end;
    end;
  result.mips[2].numcolumns := buf.Count;
  result.mips[2].mipscale := 3;
  if buf.Count > 0 then
  begin
    sz := result.mips[2].numcolumns * SizeOf(voxelcolumn_p);
    result.mips[2].columns := TZoneRoutines.Z_Malloc(sz, PU_STATIC, nil);
    TDelphiRoutines.memcpy(@result.mips[2].columns[0], buf.List, sz);
{    result.mips[2].columns := Z_Malloc(result.mips[2].numcolumns * SizeOf(voxelcolumn_p), PU_STATIC, nil);
    for i := 0 to buf.Count - 1 do
      result.mips[2].columns[i] := voxelcolumn_p(buf.Numbers[i]);}
  end
  else
    result.mips[2].columns := nil;

  for i := 0 to 2 do
    R_CreateVoxelMipSortOrder(@result.mips[i]);

  buf.Free;
  TDelphiRoutines.memfree(Pointer(vbuf), SizeOf(voxelbuffer2D_t));
end;

//==============================================================================
//
// R_LoadVoxelColumns
// The file is read by the loader of IdTech1\Voxel, the model is put in a cube and the cube
// in the buffer of the renderer
//
//==============================================================================
class function TRendererVoxelsLocal.R_LoadVoxelColumns(const name: string; const offset, scale: fixed_t;
  const loader: IVoxelLoader; const cubes: IVoxelCubeBuilder): voxelcolumns_p;
var
  model: IVoxelModel;
  cube: IVoxelCube;
  cells: TArray<Cardinal>;
  voxelbuffer: voxelbuffer_p;
  voxelsize: integer;
  xx, yy, zz: integer;
  vp: voxelitem_p;
  idx: integer;
begin
  result := nil;
  model := loader.Load(name);
  if model = nil then
    Exit;

  cube := cubes.Build(model, cfRenderer);
  voxelsize := cube.Size;
  cells := cube.Cells;

  voxelbuffer := @vx_membuffer[0];
  R_ClearVoxelBuffer(voxelbuffer, voxelsize);
  idx := 0;
  for xx := 0 to voxelsize - 1 do
    for yy := 0 to voxelsize - 1 do
    begin
      vp := @voxelbuffer[xx, yy, 0];
      for zz := 0 to voxelsize - 1 do
      begin
        vp.color := cells[idx];
        Inc(idx);
        Inc(vp);
      end;
    end;

  // a DDMESH is already optimized
  if model.Format <> vfDdmesh then
    R_OptimizeVoxelBuffer(voxelbuffer, voxelsize);
  R_PrepareVoxelColumns(voxelbuffer, voxelsize);
  result := R_VoxelColumnsFromBuffer(voxelbuffer, voxelsize, offset, scale);
end;

//==============================================================================
//
// TVoxelModel.Create
//
//==============================================================================
constructor TVoxelModel.Create(const name: string; const offset, scale: fixed_t; flags: Cardinal;
  const ALoader: IVoxelLoader; const ACubes: IVoxelCubeBuilder);
var
  ext: string;
  i: integer;
begin
  TDelphiRoutines.printf('  Found external voxel %s'#13#10, [name]);

  ext := TDelphiRoutines.strupper(TDelphiRoutines.fext(name));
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
  for i := 0 to frames.Count - 1 do
    if frames.Pointers[i] <> nil then // a voxel file that is not there has no columns
      if voxelcolumns_p(frames.Pointers[i]).range > fradius then
      fradius := voxelcolumns_p(frames.Pointers[i]).range;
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
  size: integer;
begin
  size := SizeOf(voxelbuffer_t);
  TRendererVoxelsLocal.vx_membuffer := TDelphiRoutines.malloc(size);
  TVoxelRoutines.VX_InitVoxels;
  TDelphiRoutines.memfree(pointer(TRendererVoxelsLocal.vx_membuffer), size);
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
class procedure TRendererVoxelsLocal.R_DrawThingVoxel(const thing: Pmobj_t; const vidx: integer; const depth: Cardinal;
  const renderflags: Cardinal);
var
  info: Pvoxelstate_t;
  voxelinf: Pvoxelmanageritem_t;
  clms: voxelcolumns_p;
  i: integer;
  tr_x: fixed_t;
  tr_y: fixed_t;
  tz: fixed_t;
  vscale: fixed_t;
  rot: Cardinal;
  mip: voxelmip_p;
  mscale: integer;
  footclip: fixed_t;
  mipcols: voxelcolumn_pa;
  angleadd: angle_t;
  spinang: angle_t;
  left, right, top, bottom: integer;
  Xup: integer;
  a_x, a_y: array[0..3] of fixed_t;
  tx: fixed_t;
  col: voxelcolumn_p;
  scale: fixed_t;
  scaley0: fixed_t;
  scaley1: fixed_t;
  scaley2: fixed_t;
  scaley3: fixed_t;
  scaleyz: fixed_t;
  scaleymax: fixed_t;
  scaleymin: fixed_t;
  mipscale: fixed_t;
  mipscale2: fixed_t;
  tmpx: fixed_t;
  asin, acos: fixed_t;
  c_x_asin,
  c_x_acos: fixed_t;
  c_y_asin,
  c_y_acos: fixed_t;
  c_x_asin2,
  c_x_acos2: fixed_t;
  c_y_asin2,
  c_y_acos2: fixed_t;
  x, y1, y2: integer;
  ang: angle_t;
  c_x, c_y: fixed_t;
  c_x2, c_y2: fixed_t;
  dist: fixed_t;
  dx, dy: fixed_t;
  floorz: fixed_t;
  ceilz: fixed_t;
  diffz: fixed_t;
  last_dc_x: integer;
  last_top: smallint;
  last_bot: smallint;
  cur_top: smallint;
  cur_bot: smallint;
  save_dc_x: integer;
  topz, bottomz: fixed_t;
  tr_topz, tr_bottomz: fixed_t;
  gxt: fixed_t;
  gyt: fixed_t;
  xscale: fixed_t;
  t_x, t_y, t_z: fixed_t;
  t_ang: angle_t;
  vprojection, vprojectiony: fixed_t;
  voxelinfscale: fixed_t;
  needsscale: boolean;
  vx: integer;
  vx_localsimpleclip: boolean;
  vx_localceilingclip: fixed_t;
  vx_localfloorclip: fixed_t;
  dovoxelzbuffer: boolean;
begin
  info := @TVoxelRoutines.voxelstates[vidx];
  voxelinf := @TVoxelRoutines.voxelmanager.items[info.voxelidx];

  // the model is made with the voxel (VX_AddVoxel): it is nil only after VX_VoxelsDone
  if voxelinf.voxel = nil then
  begin
    I_Warning('R_DrawThingVoxel(): Can not load voxel %s'#13#10, [voxelinf.name]);
    exit;
  end;

  clms := voxelcolumns_p(voxelinf.voxel.frames.Pointers[info.frame]);
  if clms <> nil then
  begin
    angleadd := voxelinf.angleoffset * ANG1;
{$IFDEF HEXEN}
    if thing.flags2 and MF2_DROPPED <> 0 then
{$ELSE}
    if thing.flags and MF_DROPPED <> 0 then
{$ENDIF}
      spinang := voxelinf.droppedspin
    else
      spinang := voxelinf.placedspin;
    if spinang <> 0 then
    begin
      if not TTickState.isgamesuspended then
{$IFDEF CPUX86}
        spinang := Round(((TTickState.LevelTime + TRendererInterpolation.ticfrac / FRACUNIT) / TICRATE * spinang) * (ANGLE_MAX / 360))
{$ELSE}
        spinang := TRendererX87.VoxelSpinAngle(TTickState.LevelTime, TRendererInterpolation.ticfrac, TICRATE, spinang, True)
{$ENDIF}
      else
{$IFDEF CPUX86}
        spinang := Round((TTickState.LevelTime / TICRATE * spinang) * (ANGLE_MAX / 360));
{$ELSE}
        spinang := TRendererX87.VoxelSpinAngle(TTickState.LevelTime, TRendererInterpolation.ticfrac, TICRATE, spinang, False);
{$ENDIF}
    end;
    angleadd := spinang - angleadd;

    rot := (TRendererMain.R_PointToAngleEx(thing.x, thing.y) - thing.angle + angleadd + Cardinal(ANG45 div 2) * 9) shr 29;

    tr_x := thing.x - TRendererMain.viewx;
    tr_y := thing.y - TRendererMain.viewy;

    tz := TEngineFixedRoutines.FixedMul(tr_x, TRendererMain.viewcos) + TEngineFixedRoutines.FixedMul(tr_y, TRendererMain.viewsin);

    // thing is behind view plane?
    if tz < MINZ{ - 2 * clms.range} then
      exit;

    // scale y
    voxelinfscale := voxelinf.voxel.fscale;
    needsscale := voxelinfscale <> FRACUNIT;
    vprojection := TRendererMain.projection;
    vprojectiony := TRendererMain.projectiony;

    // scale: small at large distances
    vscale := TEngineFixedRoutines.FixedDiv(vprojection, tz);
    if TRendererHires.detailLevel <= DL_LOW then
    begin
      if vscale >= FRACUNIT then
        mip := @clms.mips[1]
      else
        mip := @clms.mips[2];
    end
    else
    begin
      if vscale >= FRACUNIT then
        mip := @clms.mips[0]
      else if vscale >= FRACUNIT div 2 then
        mip := @clms.mips[1]
      else
        mip := @clms.mips[2];
    end;

{$IFDEF HERETIC}
    if (thing.flags2 and MF2_FEETARECLIPPED <> 0) and (thing.z <= Psubsector_t(thing.subsector).sector.floorheight) then
      footclip := 10 * FRACUNIT
    else
      footclip := 0;
{$ELSE}
      footclip := thing.floorclip;
{$ENDIF}

    mscale := mip.mipscale;

    if TRendererDepthBuffer.depthbufferactive then
      // Obtain sorted front to back column list
      mipcols := mip.columnssortorder[(rot + 4) and 7]
    else
      // Obtain sorted back to front column list
      mipcols := mip.columnssortorder[rot];

    floorz := thing.floorz;
    ceilz := thing.ceilingz;
    t_z := thing.z - footclip;
    t_ang := (thing.angle + ANG90 - angleadd) shr ANGLETOFINESHIFT;
    acos := TEngineTableRoutines.finecosine[t_ang];
    asin := TEngineTableRoutines.finesine[t_ang];

    mipscale := mscale * voxelinf.voxel.fscale;
    mipscale2 := mipscale div 2;

    vx_localsimpleclip := vx_simpleclip;
    vx_localceilingclip := vx_ceilingclip;
    vx_localfloorclip := vx_floorclip;

    dovoxelzbuffer := TRendererThings.domaskedzbuffer and (renderflags and VSF_TRANSPARENCY = 0);
    scaleyz := depth;

    // For each voxel column
    for i := 0 to mip.numcolumns - 1 do
    begin
      col := mipcols[i];
      mipscale := mscale * col.scale;
      mipscale2 := mipscale div 2;
      c_x := col.x - mipscale2;
      c_y := col.y - mipscale2;

      t_x := thing.x;
      t_y := thing.y;

      // Precalc some variables
      c_x_asin := TEngineFixedRoutines.FixedMul(c_x, asin);
      c_x_acos := TEngineFixedRoutines.FixedMul(c_x, acos);
      c_y_asin := TEngineFixedRoutines.FixedMul(c_y, asin);
      c_y_acos := TEngineFixedRoutines.FixedMul(c_y, acos);

      a_x[0] := c_x_acos - c_y_asin + t_x;
      a_y[0] := c_x_asin + c_y_acos + t_y;

      // Too far away? Draw a single pixel!
      if col.maxlistsize * vscale < FRACUNIT then
      begin
        while col <> nil do
        begin
          if TRendererProjections.R_PointToScreenBuffer(a_x[0], a_y[0], t_z + col.fixedoffset, left, top) then
            if top > TRendererThings.mceilingclip[left] then
              if top < TRendererThings.mfloorclip[left] then
              begin
                TRendererColorColumns.dc_color := col.dc_color;
                if TRendererDepthBuffer.depthbufferactive then
                begin
                  if depth >= TRendererDepthBuffer.R_DepthBufferAt(left, top) then
                    TRendererColorColumns.putpixelfunc(left, top);
                end
                else
                  TRendererColorColumns.putpixelfunc(left, top);

                if dovoxelzbuffer then
                  TRendererZBuffer.R_DrawVoxelPixelToZBuffer(scaleyz, left, top, thing);
              end;

          col := col.next;
        end;
        Continue;
      end;

      a_x[0] := a_x[0] - TRendererMain.viewx;
      a_y[0] := a_y[0] - TRendererMain.viewy;
      t_x := t_x - TRendererMain.viewx;
      t_y := t_y - TRendererMain.viewy;

      c_y2 := c_y + mipscale;
      c_y_asin2 := TEngineFixedRoutines.FixedMul(c_y2, asin);
      c_y_acos2 := TEngineFixedRoutines.FixedMul(c_y2, acos);

      a_x[1] := c_x_acos - c_y_asin2 + t_x;
      a_y[1] := c_x_asin + c_y_acos2 + t_y;

      c_x2 := c_x + mipscale;
      c_x_asin2 := TEngineFixedRoutines.FixedMul(c_x2, asin);
      c_x_acos2 := TEngineFixedRoutines.FixedMul(c_x2, acos);

      a_x[2] := c_x_acos2 - c_y_asin + t_x;
      a_y[2] := c_x_asin2 + c_y_acos + t_y;

      a_x[3] := c_x_acos2 - c_y_asin2 + t_x;
      a_y[3] := c_x_asin2 + c_y_acos2 + t_y;

      tz := TEngineFixedRoutines.FixedMul(a_x[0], TRendererMain.viewcos) + TEngineFixedRoutines.FixedMul(a_y[0], TRendererMain.viewsin);
      if tz < MINZ then
        Continue;
      scale := TEngineFixedRoutines.FixedDiv2(vprojection, tz);
      tx := TEngineFixedRoutines.FixedMul(a_x[0], TRendererMain.viewsin) - TEngineFixedRoutines.FixedMul(a_y[0], TRendererMain.viewcos);
      left := TEngineFixedRoutines.FixedInt_FixedMul(tx, scale);
      right := left;
      scaley0 := TEngineFixedRoutines.FixedDiv2(vprojectiony, tz);

      tz := TEngineFixedRoutines.FixedMul(a_x[1], TRendererMain.viewcos) + TEngineFixedRoutines.FixedMul(a_y[1], TRendererMain.viewsin);
      if tz < MINZ then
        Continue;
      scale := TEngineFixedRoutines.FixedDiv2(vprojection, tz);
      tx := TEngineFixedRoutines.FixedMul(a_x[1], TRendererMain.viewsin) - TEngineFixedRoutines.FixedMul(a_y[1], TRendererMain.viewcos);
      Xup := TEngineFixedRoutines.FixedInt_FixedMul(tx, scale);
      if left > Xup then
        left := Xup
      else if right < Xup then
        right := Xup;
      scaley1 := TEngineFixedRoutines.FixedDiv2(vprojectiony, tz);

      tz := TEngineFixedRoutines.FixedMul(a_x[2], TRendererMain.viewcos) + TEngineFixedRoutines.FixedMul(a_y[2], TRendererMain.viewsin);
      if tz < MINZ then
        Continue;
      scale := TEngineFixedRoutines.FixedDiv2(vprojection, tz);
      tx := TEngineFixedRoutines.FixedMul(a_x[2], TRendererMain.viewsin) - TEngineFixedRoutines.FixedMul(a_y[2], TRendererMain.viewcos);
      Xup := TEngineFixedRoutines.FixedInt_FixedMul(tx, scale);
      if left > Xup then
        left := Xup
      else if right < Xup then
        right := Xup;
      scaley2 := TEngineFixedRoutines.FixedDiv2(vprojectiony, tz);

      tz := TEngineFixedRoutines.FixedMul(a_x[3], TRendererMain.viewcos) + TEngineFixedRoutines.FixedMul(a_y[3], TRendererMain.viewsin);
      if tz < MINZ then
        Continue;
      scale := TEngineFixedRoutines.FixedDiv2(vprojection, tz);
      tx := TEngineFixedRoutines.FixedMul(a_x[3], TRendererMain.viewsin) - TEngineFixedRoutines.FixedMul(a_y[3], TRendererMain.viewcos);
      Xup := TEngineFixedRoutines.FixedInt_FixedMul(tx, scale);
      if left > Xup then
        left := Xup
      else if right < Xup then
        right := Xup;
      scaley3 := TEngineFixedRoutines.FixedDiv2(vprojectiony, tz);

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

      if right < left then
        Continue;

      left := left + TRendererMain.centerx;
      right := right + TRendererMain.centerx;
      if left < 0 then
        left := 0
      else if left >= TRendererDraw.viewwidth then
        Continue;

      if right >= TRendererDraw.viewwidth then
        right := TRendererDraw.viewwidth - 1
      else if right < 0 then
        Continue;

      scaleymax := scaley0;
      if scaley1 > scaleymax then
        scaleymax := scaley1;
      if scaley2 > scaleymax then
        scaleymax := scaley2;
      if scaley3 > scaleymax then
        scaleymax := scaley3;

      scaleymin := scaley0;
      if scaley1 < scaleymin then
        scaleymin := scaley1;
      if scaley2 < scaleymin then
        scaleymin := scaley2;
      if scaley3 < scaleymin then
        scaleymin := scaley3;

      if vx_simpleclip then
      begin
        TRendererBatchColumnDrawers.num_batch_columns := right - left;
        TRendererColumnDrawers.dc_x := left;
      end
      else
      begin
        vx_localsimpleclip := true;
        vx_localceilingclip := TRendererThings.mceilingclip[left];
        vx_localfloorclip := TRendererThings.mfloorclip[left];
        for vx := left + 1 to right do
        begin
          if TRendererThings.mceilingclip[vx] <> vx_localceilingclip then
          begin
            vx_localsimpleclip := False;
            break;
          end;
          if TRendererThings.mfloorclip[vx] <> vx_localfloorclip then
          begin
            vx_localsimpleclip := False;
            break;
          end;
        end;
        if vx_localsimpleclip then
        begin
          TRendererBatchColumnDrawers.num_batch_columns := right - left;
          TRendererColumnDrawers.dc_x := left;
        end;
      end;

      if dovoxelzbuffer then
      begin
        if TRendererVoxels.r_voxellightmapaccuracy = 0 then
          scaleyz := scaley0 or 4095
        else if TRendererVoxels.r_voxellightmapaccuracy = 1 then
        begin
          if scaley0 > 4 * FRACUNIT then
            scaleyz := scaley0 or 4095 - 2048
          else if scaley0 > 2 * FRACUNIT then
            scaleyz := scaley0 or 1023 - 512
          else
            scaleyz := scaley0 or 255 - 128
        end
        else
          scaleyz := scaley0 or 63 - 32;
      end;

      // Proccess all fractions of the column
      while col <> nil do
      begin
      // Any optimization inside here will give good fps boost
        if needsscale then
        begin
          topz := t_z + TEngineFixedRoutines.FixedMul(col.fixedoffset, voxelinfscale);
          bottomz := topz - TEngineFixedRoutines.FixedMul(col.fixedlength, voxelinfscale);
        end
        else
        begin
          topz := t_z + col.fixedoffset;
          bottomz := topz - col.fixedlength;
        end;
        if topz > ceilz then
          topz := ceilz;
        if bottomz < floorz then
          bottomz := floorz;
        tr_topz := topz - TRendererMain.viewz;
        tr_bottomz := bottomz - TRendererMain.viewz;

        if tr_topz > 0 then
          top := TEngineFixedRoutines.FixedInt_FixedMul(tr_topz, scaleymax)
        else
          top := TEngineFixedRoutines.FixedInt_FixedMul(tr_topz, scaleymin);

        if tr_bottomz > 0 then
          bottom := TEngineFixedRoutines.FixedInt_FixedMul(tr_bottomz, scaleymin)
        else
          bottom := TEngineFixedRoutines.FixedInt_FixedMul(tr_bottomz, scaleymax);

        top := TRendererMain.centery - top;
        bottom := TRendererMain.centery - bottom;

        if top < 0 then
          top := 0
        else if top >= TRendererDraw.viewheight then
        begin
          col := nil; // All columns ahead are below viewheight, set col = nil to advance
          Continue;
        end;

        if bottom >= TRendererDraw.viewheight then
          bottom := TRendererDraw.viewheight - 1
        else if bottom < 0 then
        begin
          col := col.next;
          Continue;
        end;

        if (bottom < TRendererFake3D.fake3dtopclip) or (top > TRendererFake3D.fake3dbottomclip) then
        begin
          col := col.next;
          Continue;
        end;

        TRendererColorColumns.dc_color := col.dc_color;
        TRendererColumnDrawers.dc_source := @TRendererColorColumns.dc_color;
        TRendererColumnDrawers.dc_source32 := @TRendererColorColumns.dc_color32;

        if vx_localsimpleclip then
        begin
          if top <= vx_localceilingclip then
            TRendererColumnDrawers.dc_yl := vx_localceilingclip + 1
          else
            TRendererColumnDrawers.dc_yl := top;
          if bottom >= vx_localfloorclip then
            TRendererColumnDrawers.dc_yh := vx_localfloorclip - 1
          else
            TRendererColumnDrawers.dc_yh := bottom;

          if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
          begin
            if TRendererDepthBuffer.depthbufferactive then
            begin
              if renderflags and VSF_TRANSPARENCY <> 0 then
                TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckOnly(TRendererMain.batchcolfunc, scaley0)
              else
                TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckWrite(TRendererMain.batchcolfunc, scaley0)
            end
            else
              TRendererMain.batchcolfunc();

            if dovoxelzbuffer then
              TRendererZBuffer.R_DrawBatchVoxelColumnToZBuffer(scaleyz, thing);  // Use scaleyz instead of depth for better accuracy
          end;

          col := col.next;

          Continue;
        end;

        TRendererColumnDrawers.dc_x := left;
        last_dc_x := left;
        last_top := top;
        if last_top <= TRendererThings.mceilingclip[left] then
          last_top := TRendererThings.mceilingclip[left] + 1;
        last_bot := bottom;
        if last_bot >= TRendererThings.mfloorclip[left] then
          last_bot := TRendererThings.mfloorclip[left] - 1;
        while TRendererColumnDrawers.dc_x <= right do
        begin
          cur_top := top;
          if cur_top <= TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] then
            cur_top := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] + 1;
          cur_bot := bottom;
          if cur_bot >= TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] then
            cur_bot := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] - 1;

          if (last_top <> cur_top) or
             (last_bot <> cur_bot) then
          begin
            TRendererBatchColumnDrawers.num_batch_columns := TRendererColumnDrawers.dc_x - last_dc_x;
            save_dc_x := last_dc_x;
            last_dc_x := TRendererColumnDrawers.dc_x;
            TRendererColumnDrawers.dc_x := save_dc_x;
            TRendererColumnDrawers.dc_yl := last_top;
            TRendererColumnDrawers.dc_yh := last_bot;

            if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
            begin
              if TRendererDepthBuffer.depthbufferactive then
              begin
                if renderflags and VSF_TRANSPARENCY <> 0 then
                  TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckOnly(TRendererMain.batchcolfunc, scaley0)
                else
                  TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckWrite(TRendererMain.batchcolfunc, scaley0)
              end
              else
                TRendererMain.batchcolfunc();

              if dovoxelzbuffer then
                TRendererZBuffer.R_DrawBatchVoxelColumnToZBuffer(scaleyz, thing);  // Use scaleyz instead of depth for better accuracy
            end;

            last_top := cur_top;
            last_bot := cur_bot;
            TRendererColumnDrawers.dc_x := last_dc_x;
          end;
          inc(TRendererColumnDrawers.dc_x);
        end;

        TRendererBatchColumnDrawers.num_batch_columns := TRendererColumnDrawers.dc_x - last_dc_x - 1;
        if TRendererBatchColumnDrawers.num_batch_columns > 0 then
        begin
          TRendererColumnDrawers.dc_x := last_dc_x;
          TRendererColumnDrawers.dc_yl := last_top;
          TRendererColumnDrawers.dc_yh := last_bot;

          if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
          begin
            if TRendererDepthBuffer.depthbufferactive then
            begin
              if renderflags and VSF_TRANSPARENCY <> 0 then
                TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckOnly(TRendererMain.batchcolfunc, scaley0)
              else
                TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckWrite(TRendererMain.batchcolfunc, scaley0)
            end
            else
              TRendererMain.batchcolfunc();

            if dovoxelzbuffer then
              TRendererZBuffer.R_DrawBatchVoxelColumnToZBuffer(scaleyz, thing);  // Use scaleyz instead of depth for better accuracy
          end;
        end;

        col := col.next;
      end;

    end;

  end;
end;

//==============================================================================
//
// R_DrawThingVoxels
//
//==============================================================================
class procedure TRendererVoxelsLocal.R_DrawThingVoxels(const thing: Pmobj_t; const depth: Cardinal;
  const renderflags: Cardinal);
var
  i: integer;
begin
  for i := 0 to thing.state.voxels.Count - 1 do
    R_DrawThingVoxel(thing, thing.state.voxels.Numbers[i], depth, renderflags);
end;

//==============================================================================
//
// R_DrawVoxel
//
//==============================================================================
class procedure TRendererVoxels.R_DrawVoxel(const vis: Pvissprite_t);
var
  i: integer;
  ds: Pdrawseg_t;
  x: integer;
  r1: integer;
  r2: integer;
  cache: Pvisspritecache_t;
  scale: fixed_t;
  lowscale: fixed_t;
  silhouette: integer;
{$IFDEF DOOM_OR_STRIFE}
  h, mh: fixed_t;
  plheightsec: integer;
{$ENDIF}
  flag: boolean;
  depth: Cardinal;
  size: integer;
  fds_p: integer;
  fdrawsegs: Pdrawsegsbuffer_t;
begin
  size := vis.vx2 - vis.vx1 + 1;
  if size <= 0 then
    exit;
  TDelphiRoutines.memsetsi(@TRendererThings.clipbot[vis.vx1], -2, size);
  TDelphiRoutines.memsetsi(@TRendererThings.cliptop[vis.vx1], -2, size);

  if vis.cache <> nil then
  begin
    cache := vis.cache;
    TRendererThings.R_ExecuteSpriteCache(cache);
    fdrawsegs := cache.fdrawsegs;
    fds_p := cache.fds_p;
  end
  else
    TRendererSegs2.R_GetDrawsegsForRange(vis.vx1, vis.vx2, fdrawsegs, fds_p);

  // Scan drawsegs from end to start for obscuring segs.
  // The first drawseg that has a greater scale
  //  is the clip seg.
  for i := fds_p - 1 downto 0 do
  begin
    ds := fdrawsegs[i];
    // determine if the drawseg obscures the sprite
    if (ds.x1 > vis.vx2) or (ds.x2 < vis.vx1) or ds.maskedquery then
    begin
      // does not cover sprite
      continue;
    end;

    if ds.scale1 > ds.scale2 then
    begin
      lowscale := ds.scale2;
      scale := ds.scale1;
    end
    else
    begin
      lowscale := ds.scale1;
      scale := ds.scale2;
    end;

    if (scale < vis.scale) or
       ((lowscale < vis.scale) and not TRendererMain.R_PointOnSegSide(vis.gx, vis.gy, ds.curline)) then
    begin
      if ds.x1 < vis.vx1 then
        r1 := vis.vx1
      else
        r1 := ds.x1;
      if ds.x2 > vis.vx2 then
        r2 := vis.vx2
      else
        r2 := ds.x2;

      // masked mid texture?
      if ds.thicksidecol <> nil then        // JVAL: 3d Floors
        TRenderer3dFloors.R_RenderThickSideRange(ds, r1, r2); // JVAL: 3d Floors
      if ds.maskedtexturecol <> nil then
        TRendererSegs.R_RenderMaskedSegRange(ds, r1, r2);
      // seg is behind sprite
      continue;
    end;

    if ds.x1 < vis.vx1 then
      r1 := vis.vx1
    else
      r1 := ds.x1;
    if ds.x2 > vis.vx2 then
      r2 := vis.vx2
    else
      r2 := ds.x2;

    // clip this piece of the sprite
    silhouette := ds.silhouette;

    if vis.gz >= ds.bsilheight then
      silhouette := silhouette and not SIL_BOTTOM;

    if vis.gzt <= ds.tsilheight then
      silhouette := silhouette and not SIL_TOP;

    if silhouette = 1 then
    begin
      // bottom sil
      for x := r1 to r2 do
        if TRendererThings.clipbot[x] = -2 then
          TRendererThings.clipbot[x] := ds.sprbottomclip[x];
    end
    else if silhouette = 2 then
    begin
      // top sil
      for x := r1 to r2 do
        if TRendererThings.cliptop[x] = -2 then
          TRendererThings.cliptop[x] := ds.sprtopclip[x];
    end
    else if silhouette = 3 then
    begin
      // both
      for x := r1 to r2 do
      begin
        if TRendererThings.clipbot[x] = -2 then
          TRendererThings.clipbot[x] := ds.sprbottomclip[x];
        if TRendererThings.cliptop[x] = -2 then
          TRendererThings.cliptop[x] := ds.sprtopclip[x];
      end;
    end;
  end;

{$IFDEF DOOM_OR_STRIFE}
  // killough 3/27/98:
  // Clip the sprite against deep water and/or fake ceilings.
  // killough 4/9/98: optimize by adding mh
  // killough 4/11/98: improve sprite clipping for underwater/fake ceilings

  if vis.heightsec <> -1 then  // only things in specially marked sectors
  begin
    plheightsec := Psubsector_t(TRendererMain.viewplayer.mo.subsector).sector.heightsec;
    mh := TSetupBaseRoutines.sectors[vis.heightsec].floorheight;
    if mh > vis.gz then
    begin
      mh := mh - TRendererMain.viewz;
      h := TRendererMain.centeryfrac - TEngineFixedRoutines.FixedMul(mh, vis.scale);
      if h >= 0 then
      begin
        h := h div FRACUNIT;
        if h < TRendererDraw.viewheight then
        begin
          if (mh <= 0) or ((plheightsec <> -1) and (TRendererMain.viewz > TSetupBaseRoutines.sectors[plheightsec].floorheight)) then
          begin
            for x := vis.vx1 to vis.vx2 do
              if (TRendererThings.clipbot[x] = -2) or (h < TRendererThings.clipbot[x]) then
                TRendererThings.clipbot[x] := h;
          end
          else if (plheightsec <> -1) and (TRendererMain.viewz <= TSetupBaseRoutines.sectors[plheightsec].floorheight) then
          begin
            for x := vis.vx1 to vis.vx2 do
              if (TRendererThings.cliptop[x] = -2) or (h > TRendererThings.cliptop[x]) then
                TRendererThings.cliptop[x] := h;
          end;
        end;
      end;
    end;

    mh := TSetupBaseRoutines.sectors[vis.heightsec].ceilingheight;
    if mh < vis.gzt then
    begin
      h := TRendererMain.centeryfrac - TEngineFixedRoutines.FixedMul(mh - TRendererMain.viewz, vis.scale);
      if h >= 0 then
      begin
        h := h div FRACUNIT;
        if h < TRendererDraw.viewheight then
        begin
          if (plheightsec <> -1) and (TRendererMain.viewz >= TSetupBaseRoutines.sectors[plheightsec].ceilingheight) then
          begin
            for x := vis.vx1 to vis.vx2 do
              if (TRendererThings.clipbot[x] = -2) or (h < TRendererThings.clipbot[x]) then
                TRendererThings.clipbot[x] := h;
          end
          else
          begin
            for x := vis.vx1 to vis.vx2 do
              if (TRendererThings.cliptop[x] = -2) or (h > TRendererThings.cliptop[x]) then
                TRendererThings.cliptop[x] := h;
          end;
        end;
      end;
    end;
  end;

  // killough 3/27/98: end special clipping for deep water / fake ceilings
{$ENDIF}

  // all clipping has been performed, so draw the sprite

  // check for unclipped columns
  for x := vis.vx1 to vis.vx2 do
  begin
    if TRendererThings.clipbot[x] = -2 then
      TRendererThings.clipbot[x] := TRendererFake3D.fake3dbottomclip
    else if TRendererThings.clipbot[x] > TRendererFake3D.fake3dbottomclip then
      TRendererThings.clipbot[x] := TRendererFake3D.fake3dbottomclip;

    if TRendererThings.cliptop[x] = -2 then
      TRendererThings.cliptop[x] := TRendererFake3D.fake3dtopclip
    else if TRendererThings.cliptop[x] < TRendererFake3D.fake3dtopclip then
      TRendererThings.cliptop[x] := TRendererFake3D.fake3dtopclip;
  end;

  TRendererThings.mfloorclip := @TRendererThings.clipbot;
  TRendererThings.mceilingclip := @TRendererThings.cliptop;

  TRendererColumnDrawers.dc_colormap := vis.colormap;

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

  flag := false;
  if TRendererColumnDrawers.dc_colormap = nil then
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
  else if vis.mobjflags and MF_SHADOW <> 0 then
  begin
    if vis.mobjflags and MF_TRANSLATION = 0 then
    begin
      if vis.mobjflags and MF_MVIS <> 0 then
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
        (TDelphiRoutines._SHR((vis.mobjflags and MF_TRANSLATION), (MF_TRANSSHIFT - 8))));
      TRendererMain.batchcolfunc := TRendererMain.batchfuzztranscolfunc;
    end;
  end
  else if vis.mobjflags and MF_MVIS <> 0 then
  begin
    TRendererMain.batchcolfunc := TRendererMain.batchfuzzcolfunc2;
  end
{$ENDIF}
  else if vis.mobjflags and MF_TRANSLATION <> 0 then
  begin
    TRendererMain.batchcolfunc := TRendererMain.batchtranscolfunc;
    TRendererDraw.dc_translation := PByteArray(NativeInt(TRendererDraw.translationtables) - 256 +
{$IFDEF HEXEN}vis._class * ((MAXPLAYERS - 1) * 256) +
{$ENDIF}
      (TDelphiRoutines._SHR((vis.mobjflags and MF_TRANSLATION), (MF_TRANSSHIFT - 8))));
  end
  else if TRendererHires.usetransparentsprites and (vis.mo <> nil) and (vis.mo.renderstyle = mrs_translucent) then
  begin
    TRendererColumnDrawers.dc_alpha := vis.mo.alpha;
    TRendererTrans8.curtrans8table := TRendererTrans8.R_GetTransparency8table(TRendererColumnDrawers.dc_alpha);
    TRendererMain.batchcolfunc := TRendererMain.batchtalphacolfunc;
  end
  else if TRendererHires.usetransparentsprites and (vis.mo <> nil) and (vis.mo.renderstyle = mrs_add) then
  begin
    TRendererColumnDrawers.dc_alpha := vis.mo.alpha;
    TRendererTrans8.curadd8table := TRendererTrans8.R_GetAdditive8table(TRendererColumnDrawers.dc_alpha);
    TRendererMain.batchcolfunc := TRendererMain.batchaddcolfunc;
  end
  else if TRendererHires.usetransparentsprites and (vis.mo <> nil) and (vis.mo.renderstyle = mrs_subtract) then
  begin
    TRendererColumnDrawers.dc_alpha := vis.mo.alpha;
    TRendererTrans8.cursubtract8table := TRendererTrans8.R_GetSubtractive8table(TRendererColumnDrawers.dc_alpha);
    TRendererMain.batchcolfunc := TRendererMain.batchsubtractcolfunc;
  end
  else if TRendererHires.usetransparentsprites and (vis.mobjflags_ex and MF_EX_TRANSPARENT <> 0) then
  begin
    TRendererMain.batchcolfunc := TRendererMain.batchtaveragecolfunc;
  end
  else
  begin
    if TRendererHires.videomode = vm32bit then
      TRendererMain.batchcolfunc := @TRendererColorColumns.R_DrawColorColumnHi
    else
      TRendererMain.batchcolfunc := @TRendererColorColumns.R_DrawColorColumnMedium;
    flag := true;
  end;

  if not Assigned(TRendererMain.batchcolfunc) then
  begin
    if TRendererHires.videomode = vm32bit then
      TRendererMain.batchcolfunc := @TRendererColorColumns.R_DrawColorColumnHi
    else
      TRendererMain.batchcolfunc := @TRendererColorColumns.R_DrawColorColumnMedium;
    flag := true;
  end;

  depth := vis.scale;
  if not flag then
  begin
    TRendererColumnDrawers.dc_texturemid := 0;
    TRendererColumnDrawers.dc_iscale := 1;
  end;

  TRendererVoxelsLocal.vx_simpleclip := true;
  TRendererVoxelsLocal.vx_ceilingclip := TRendererThings.mceilingclip[vis.vx1];
  TRendererVoxelsLocal.vx_floorclip := TRendererThings.mfloorclip[vis.vx1];
  for x := vis.vx1 + 1 to vis.vx2 do
  begin
    if TRendererThings.mceilingclip[x] <> TRendererVoxelsLocal.vx_ceilingclip then
    begin
      TRendererVoxelsLocal.vx_simpleclip := False;
      break;
    end;
    if TRendererThings.mfloorclip[x] <> TRendererVoxelsLocal.vx_floorclip then
    begin
      TRendererVoxelsLocal.vx_simpleclip := False;
      break;
    end;
  end;

  TRendererVoxelsLocal.R_DrawThingVoxels(vis.mo, depth, vis.renderflags);
end;

end.
