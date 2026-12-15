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
//  OpenGL specific map loading
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit gl_setup;

{$I Doom32.inc}

interface

uses
  d_delphi;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface
  /// </summary>
  TGlSetupRoutines = class sealed
  public
    class var
      glmapnum: integer;
  public
    /// <summary>Loads the vertexes of the map and of the GL nodes</summary>
    class procedure P_GLLoadVertexes(ALump, AGllump: integer); static;
    /// <summary>Length of a segment in map units</summary>
    class function GetDistance(ADx, ADy: integer): float; static;
    /// <summary>Loads the segs of the GL nodes</summary>
    class procedure P_LoadGLSegs(ALump: integer); static;
    /// <summary>Loads the subsectors of GL nodes version 3 to 5</summary>
    class procedure P_LoadSubsectorsV3V5(ALump: integer); static;
    /// <summary>Loads the nodes of GL nodes version 4 and 5</summary>
    class procedure P_LoadNodesV4V5(ALump: integer); static;
  end;


implementation

uses
  doomdata,
  i_system,
  m_fixed,
  nd_main,
  p_setup,
  r_defs,
  r_main,
{$IFNDEF CPUX86}
  DelphiDoom.Renderer.X87,
{$ENDIF}
  w_wad,
  z_zone;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TGlSetupData = class sealed
  public
    class var
      firstglvert: integer;
  end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods (issue #266): their signatures use types that the
  ///   interface section does not see
  /// </summary>
  TGlSetupLocalRoutines = class sealed
  public
    /// <summary>Index of a vertex of a GL seg, map vertexes and GL vertexes in one array</summary>
    class function CheckGLVertex(ANum: integer): integer; static;
    /// <summary>Offset of a seg along its line</summary>
    class function GetOffset(AV1, AV2: Pvertex_t): fixed_t; static;
  end;

//==============================================================================
//
// P_GLLoadVertexes
//
//==============================================================================
class procedure TGlSetupRoutines.P_GLLoadVertexes(ALump, AGllump: integer);
var
  LData: pointer;
  LIndex: integer;
  LMl: Pmapvertex_t;
  LLine: Pvertex_t;
  LNumglverts: integer;
  LMinx: integer;
  LMaxx: integer;
  LMiny: integer;
  LMaxy: integer;
  LDx, LDy: integer;
begin
  // Determine number of lumps:
  //  total lump length / vertex record length.
  if TNodesBuilderState.glnodesver = 1 then
    LNumglverts := TWadRoutines.W_LumpLength(AGllump) div SizeOf(GLVertex1_t)
  else if TNodesBuilderState.glnodesver >= 2 then
    LNumglverts := (TWadRoutines.W_LumpLength(AGllump) - 4) div SizeOf(GLVertex2_t)
  else
    LNumglverts := 0;

  TGlSetupData.firstglvert := TWadRoutines.W_LumpLength(ALump) div SizeOf(mapvertex_t);
  TSetupBaseRoutines.numvertexes := TGlSetupData.firstglvert + LNumglverts;

  // Allocate zone memory for buffer.
  TSetupBaseRoutines.vertexes := TZoneRoutines.Z_Malloc(TSetupBaseRoutines.numvertexes * SizeOf(vertex_t), PU_LEVEL, nil);

  // Load data into cache.
  LData := TWadRoutines.W_CacheLumpNum(ALump, PU_STATIC);

  LMl := Pmapvertex_t(LData);

  // JVAL: 20201228 -> Find map boundaries
  LMinx := 100000;
  LMaxx := -100000;
  LMiny := 100000;
  LMaxy := -100000;

  // Copy and convert vertex coordinates,
  // internal representation as fixed.
  LLine := @TSetupBaseRoutines.vertexes[0];
  for LIndex := 0 to TGlSetupData.firstglvert - 1 do
  begin
    if LMl.x > LMaxx then
      LMaxx := LMl.x;
    if LMl.x < LMinx then
      LMinx := LMl.x;
    if LMl.y > LMaxy then
      LMaxy := LMl.y;
    if LMl.y < LMiny then
      LMiny := LMl.y;
    LLine.x := LMl.x * FRACUNIT;
    LLine.y := LMl.y * FRACUNIT;
    LLine.amvalidcount := 0;
    inc(LMl);
    inc(LLine);
  end;

  LDx := LMaxx - LMinx;
  LDy := LMaxy - LMiny;

  TSetupBaseRoutines.largemap := (LDx < -32767) or (LDx > 32767) or (LDy < -32767) or (LDy > 32767);

  // Free buffer memory.
  TZoneRoutines.Z_Free(LData);

  gld_GetGLVertexes(LLine, AGllump, LNumglverts, TNodesBuilderState.glnodesver);
end;

//==============================================================================
//
// GetDistance
//
//==============================================================================
class function TGlSetupRoutines.GetDistance(ADx, ADy: integer): float;
var
  LFx, LFy: float;
begin
  LFx := ADx / FRACUNIT;
  LFy := ADy / FRACUNIT;
  result := sqrt(LFx * LFx + LFy * LFy);
end;

//==============================================================================
//
// CheckGLVertex
//
//==============================================================================
class function TGlSetupLocalRoutines.CheckGLVertex(ANum: integer): integer;
begin
  if TNodesBuilderState.glnodesver <= 3 then
  begin
    if ANum and (1 shl 15) <> 0 then
    begin
      result := ANum and (1 shl 15 - 1) + TGlSetupData.firstglvert;
      exit;
    end
  end
  else if TNodesBuilderState.glnodesver = 4 then
  begin
    if ANum and (1 shl 30) <> 0 then
    begin
      result := ANum and (1 shl 30 - 1) + TGlSetupData.firstglvert;
      exit;
    end
  end
  else if TNodesBuilderState.glnodesver = 5 then
  begin
    if ANum and (1 shl 31) <> 0 then
    begin
      result := integer(LongWord(ANum) and LongWord(TDelphiRoutines._SHLW(1, 31) - 1)) + TGlSetupData.firstglvert;
      exit;
    end
  end;
  result := ANum;
end;

//==============================================================================
//
// GetOffset
//
//==============================================================================
class function TGlSetupLocalRoutines.GetOffset(AV1, AV2: Pvertex_t): fixed_t;
{$IFDEF CPUX86}
var
  LA, LB: single;
begin
  LA := (AV1.x - AV2.x) / FRACUNIT;
  LB := (AV1.y - AV2.y) / FRACUNIT;
  result := round(sqrt(LA * LA + LB * LB) * FRACUNIT);
{$ELSE}
begin
  // issue #40: a and b are Singles and the root has the 64 bits of mantissa of the 32 bit FPU
  result := TRendererX87.WallOffset(AV1.x - AV2.x, AV1.y - AV2.y);
{$ENDIF}
end;

//==============================================================================
//
// P_LoadGLSegs
//
//==============================================================================
class procedure TGlSetupRoutines.P_LoadGLSegs(ALump: integer);
var
  LData: pointer;
  LIndex: integer;
  LMl: PGLSeg1_t;
  LMl3: PGLSeg3_t;
  LLine: Pseg_t;
  LLdef: Pline_t;
  LLinedef: integer;
  LSide: integer;
  LSidenum: integer;
begin
  // JVAL glbsp V5
  if TNodesBuilderState.glnodesver = 3 then
    TSetupBaseRoutines.numsegs := (TWadRoutines.W_LumpLength(ALump) - 4) div SizeOf(GLSeg3_t)
  else if TNodesBuilderState.glnodesver > 3 then
    TSetupBaseRoutines.numsegs := TWadRoutines.W_LumpLength(ALump) div SizeOf(GLSeg3_t)
  else
    TSetupBaseRoutines.numsegs := TWadRoutines.W_LumpLength(ALump) div SizeOf(GLSeg1_t);
  TSetupBaseRoutines.segs := TZoneRoutines.Z_Malloc(TSetupBaseRoutines.numsegs * SizeOf(seg_t), PU_LEVEL, nil);
  ZeroMemory(TSetupBaseRoutines.segs, TSetupBaseRoutines.numsegs * SizeOf(seg_t));
  LData := TWadRoutines.W_CacheLumpNum(ALump, PU_STATIC);

  if TNodesBuilderState.glnodesver < 3 then
  begin
    LMl := PGLSeg1_t(LData);
    LLine := @TSetupBaseRoutines.segs[0];
    for LIndex := 0 to TSetupBaseRoutines.numsegs - 1 do
    begin
      LLine.v1 := @TSetupBaseRoutines.vertexes[TGlSetupLocalRoutines.CheckGLVertex(LMl.start_vertex)];
      LLine.v2 := @TSetupBaseRoutines.vertexes[TGlSetupLocalRoutines.CheckGLVertex(LMl.end_vertex)];
      LLine.iSegID := LIndex;

      if PWord(@LMl.linedef)^ = word(1 shl 16 - 1) then
      begin
        LLine.miniseg := true;
        LLine.angle := 0;
        LLine.offset := 0;
        LLine.length := 0;
        LLine.linedef := nil;
        LLine.sidedef := nil;
        LLine.frontsector := nil;
        LLine.backsector := nil;
      end
      else
      begin
        LLine.miniseg := false;
        LLine.angle := TRendererMain.R_PointToAngle2(LLine.v1.x, LLine.v1.y, LLine.v2.x, LLine.v2.y);
        LLinedef := LMl.linedef;
        LLdef := @TSetupBaseRoutines.lines[LLinedef];
        if LMl.side <> 0 then
          LLine.offset := TGlSetupLocalRoutines.GetOffset(LLine.v1, LLdef.v2)
        else
          LLine.offset := TGlSetupLocalRoutines.GetOffset(LLine.v1, LLdef.v1);
        LLine.linedef := LLdef;
        LSide := LMl.side;
        LLine.sidedef := @TSetupBaseRoutines.sides[LLdef.sidenum[LSide]];
        LLine.frontsector := LLine.sidedef.sector;
        if LLdef.flags and ML_TWOSIDED <> 0 then
        begin
          LSidenum := LLdef.sidenum[LSide xor 1];
          if LSidenum = -1 then
          begin
            I_Warning('P_LoadGLSegs(): Line %d is marked with ML_TWOSIDED flag without backsector'#13#10, [LLinedef]);
            LLdef.flags := LLdef.flags and not ML_TWOSIDED;
            LLine.backsector := nil;
          end
          else
            LLine.backsector := TSetupBaseRoutines.sides[LSidenum].sector;
        end
        else
          LLine.backsector := nil;
        LLine.length := GetDistance(LLine.v2.x - LLine.v1.x, LLine.v2.y - LLine.v1.y);
      end;
      inc(LMl);
      inc(LLine);
    end;
  end
  else
  begin
    if TNodesBuilderState.glnodesver = 3 then
      LMl3 := PGLSeg3_t(NativeInt(LData) + 4)
    else
      LMl3 := PGLSeg3_t(LData);
    LLine := @TSetupBaseRoutines.segs[0];
    for LIndex := 0 to TSetupBaseRoutines.numsegs - 1 do
    begin
      LLine.v1 := @TSetupBaseRoutines.vertexes[TGlSetupLocalRoutines.CheckGLVertex(LMl3.start_vertex)];
      LLine.v2 := @TSetupBaseRoutines.vertexes[TGlSetupLocalRoutines.CheckGLVertex(LMl3.end_vertex)];
      LLine.iSegID := LIndex;

      if PWord(@LMl3.linedef)^ = word(1 shl 16 - 1) then
      begin
        LLine.miniseg := true;
        LLine.angle := 0;
        LLine.offset := 0;
        LLine.length := 0;
        LLine.linedef := nil;
        LLine.sidedef := nil;
        LLine.frontsector := nil;
        LLine.backsector := nil;
      end
      else
      begin
        LLine.miniseg := false;
        LLine.angle := TRendererMain.R_PointToAngle2(LLine.v1.x, LLine.v1.y, LLine.v2.x, LLine.v2.y);
        LLinedef := LMl3.linedef;
        LLdef := @TSetupBaseRoutines.lines[LLinedef];
        if LMl3.side <> 0 then
          LLine.offset := TGlSetupLocalRoutines.GetOffset(LLine.v1, LLdef.v2)
        else
          LLine.offset := TGlSetupLocalRoutines.GetOffset(LLine.v1, LLdef.v1);
        LLine.linedef := LLdef;
        LSide := LMl3.side;
        LLine.sidedef := @TSetupBaseRoutines.sides[LLdef.sidenum[LSide]];
        LLine.frontsector := LLine.sidedef.sector;
        if LLdef.flags and ML_TWOSIDED <> 0 then
        begin
          LSidenum := LLdef.sidenum[LSide xor 1];
          if LSidenum = -1 then
          begin
            I_Warning('P_LoadGLSegs(): Line %d is marked with ML_TWOSIDED flag without backsector'#13#10, [LLinedef]);
            LLdef.flags := LLdef.flags and not ML_TWOSIDED;
            LLine.backsector := nil;
          end
          else
            LLine.backsector := TSetupBaseRoutines.sides[LSidenum].sector;
        end
        else
          LLine.backsector := nil;
        LLine.length := GetDistance(LLine.v2.x - LLine.v1.x, LLine.v2.y - LLine.v1.y);
      end;
      inc(LMl3);
      inc(LLine);
    end;
  end;

  TZoneRoutines.Z_Free(LData);
end;

//==============================================================================
//
// P_LoadSubsectorsV3V5
//
//==============================================================================
class procedure TGlSetupRoutines.P_LoadSubsectorsV3V5(ALump: integer);
var
  LData: pointer;
  LI: integer;
  LMs: PGLSubSector3_t;
  LSs: Psubsector_t;
begin
  if TNodesBuilderState.glnodesver = 3 then
    TSetupBaseRoutines.numsubsectors := (TWadRoutines.W_LumpLength(ALump) - 4) div SizeOf(GLSubSector3_t)
  else
    TSetupBaseRoutines.numsubsectors := TWadRoutines.W_LumpLength(ALump) div SizeOf(GLSubSector3_t);
  TSetupBaseRoutines.subsectors := TZoneRoutines.Z_Malloc(TSetupBaseRoutines.numsubsectors * SizeOf(subsector_t), PU_LEVEL, nil);
  LData := TWadRoutines.W_CacheLumpNum(ALump, PU_STATIC);

  if TNodesBuilderState.glnodesver = 3 then
    LMs := PGLSubSector3_t(NativeInt(LData) + 4)
  else
    LMs := PGLSubSector3_t(LData);
  ZeroMemory(TSetupBaseRoutines.subsectors, TSetupBaseRoutines.numsubsectors * SizeOf(subsector_t));

  LSs := @TSetupBaseRoutines.subsectors[0];
  for LI := 0 to TSetupBaseRoutines.numsubsectors - 1 do
  begin
    LSs.numlines := LMs.count;
    LSs.firstline := LMs.first_seg;
    inc(LMs);
    inc(LSs);
  end;

  TZoneRoutines.Z_Free(LData);
end;

//==============================================================================
//
// P_LoadNodesV4V5
//
//==============================================================================
class procedure TGlSetupRoutines.P_LoadNodesV4V5(ALump: integer);
var
  LData: pointer;
  LI: integer;
  LK: integer;
  LMn: PGLNode4_t;
  LNo: Pnode_t;
begin
  TSetupBaseRoutines.numnodes := TWadRoutines.W_LumpLength(ALump) div SizeOf(GLNode4_t);
  TSetupBaseRoutines.nodes := TZoneRoutines.Z_Malloc(TSetupBaseRoutines.numnodes * SizeOf(node_t), PU_LEVEL, nil);
  LData := TWadRoutines.W_CacheLumpNum(ALump, PU_STATIC);

  LMn := PGLNode4_t(LData);
  LNo := @TSetupBaseRoutines.nodes[0];
  for LI := 0 to TSetupBaseRoutines.numnodes - 1 do
  begin
    LNo.x := LMn.x * FRACUNIT;
    LNo.y := LMn.y * FRACUNIT;
    LNo.dx := LMn.dx * FRACUNIT;
    LNo.dy := LMn.dy * FRACUNIT;

    LNo.children[0] := LMn.right_child;
    LNo.children[1] := LMn.left_child;
    for LK := 0 to 3 do
      LNo.bbox[0, LK] := LMn.right_bbox[LK] * FRACUNIT;
    for LK := 0 to 3 do
      LNo.bbox[1, LK] := LMn.left_bbox[LK] * FRACUNIT;

    inc(LMn);
    inc(LNo);
  end;

  TZoneRoutines.Z_Free (LData);
end;

end.
