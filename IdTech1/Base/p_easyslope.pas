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
//  Easy mapping slope
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_easyslope;

{$I Doom32.inc}

interface

uses
  doomdata,
  p_mobj_h;

const
  MT_RAISEFLOORTOANGLE = 1150;
  MT_LOWERFLOORTOANGLE = 1151;
  MT_RAISECEILINGTOANGLE = 1152;
  MT_LOWERCEILINGTOANGLE = 1153;
  MT_VERTEXRAISEFLOORTOANGLE = 1154;
  MT_VERTEXLOWERFLOORTOANGLE = 1155;
  MT_VERTEXRAISECEILINGTOANGLE = 1156;
  MT_VERTEXLOWERCEILINGTOANGLE = 1157;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TEasySlopeRoutines = class sealed
  public
    /// <summary>True for the thing types that describe an easy slope</summary>
    class function P_IsEasySlopeItem(const ADoomdnum: integer): boolean; static;
    /// <summary>Resets the easy slope things of the level</summary>
    class procedure P_EasySlopeInit; static;
    /// <summary>Builds the slopes described by the easy slope things</summary>
    class procedure P_EasySlopeExecute; static;
    /// <summary>Records an easy slope thing of the map</summary>
    class function P_SpawnEasySlopeThing(AMthing: Pmapthing_t): Pmobj_t; static;
  end;

implementation

uses
  d_delphi,
  d_think,
  m_fixed,
  p_setup,
  p_tick,
  p_mobj,
  p_slopes,
  r_defs;

type
  // stile-ok: S06 historic record name of the engine
  slopeitem_t = record
    numfloorcontrols: integer;
    floorcontrols: array[0..2] of Pmobj_t;
    floorvertexes: array[0..2] of Pvertex_t;
    numceilingcontrols: integer;
    ceilingcontrols: array[0..2] of Pmobj_t;
    ceilingvertexes: array[0..2] of Pvertex_t;
  end;
  Pslopeitem_t = ^slopeitem_t;
  slopeitem_tArray = array[0..$FFF] of slopeitem_t;
  Pslopeitem_tArray = ^slopeitem_tArray;


type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the names of the old free routines (issue #266): a
  ///   class of the implementation, so the uses of the interface and the order of initialization stay as they were
  /// </summary>
  TEasySlopeRoutinesLocal = class sealed
  public
    class var
      numslopeitems: integer;
  public
    /// <summary>The point of the lines of the sector closest to the given point</summary>
    class function P_FindClosestSectorPoint(const ASecid: integer; const AMo: Pmobj_t): Pvertex_t; static;
    /// <summary>Height of the plane of an equation at a point</summary>
    class function calcz(const ASecid: integer; const AMo: Pmobj_t; const ADefault: fixed_t = 0): fixed_t; static;
    /// <summary>Builds the plane of a sector from three control points</summary>
    class procedure P_EasySlopeExecute3Points; static;
    /// <summary>The sector whose lines contain the three vertexes</summary>
    class function P_FindSectorFromVertex3(AV: Pvertex_t; var AStart: integer): integer; static;
    /// <summary>Sets the floor plane of a triangular sector from its vertexes</summary>
    class procedure P_FillControlVertexesFloor(const ASec: Psector_t; const AIt: Pslopeitem_t); static;
    /// <summary>Sets the ceiling plane of a triangular sector from its vertexes</summary>
    class procedure P_FillControlVertexesCeiling(const ASec: Psector_t; const AIt: Pslopeitem_t); static;
    /// <summary>Builds the slopes defined by vertex heights</summary>
    class procedure P_EasySlopeExecuteVertex; static;
  end;

//==============================================================================
//
// P_IsEasySlopeItem
//
//==============================================================================
class function TEasySlopeRoutines.P_IsEasySlopeItem(const ADoomdnum: integer): boolean;
begin
  if (ADoomdnum = MT_RAISEFLOORTOANGLE) or (ADoomdnum = MT_LOWERFLOORTOANGLE) or
     (ADoomdnum = MT_RAISECEILINGTOANGLE) or (ADoomdnum = MT_LOWERCEILINGTOANGLE) or
     (ADoomdnum = MT_VERTEXRAISEFLOORTOANGLE) or (ADoomdnum = MT_VERTEXLOWERFLOORTOANGLE) or
     (ADoomdnum = MT_VERTEXRAISECEILINGTOANGLE) or (ADoomdnum = MT_VERTEXLOWERCEILINGTOANGLE) then
  begin
    result := true;
    exit;
  end;
  result := false;
end;

//==============================================================================
//
// P_EasySlopeInit
//
//==============================================================================
class procedure TEasySlopeRoutines.P_EasySlopeInit;
begin
  TEasySlopeRoutinesLocal.numslopeitems := 0;
end;

//==============================================================================
//
// P_FindClosestSectorPoint
//
//==============================================================================
class function TEasySlopeRoutinesLocal.P_FindClosestSectorPoint(const ASecid: integer; const AMo: Pmobj_t): Pvertex_t;
var
  LDist, LMindist: integer;
  LI: integer;
  LSec: Psector_t;

  function _pointdistance(const AV: Pvertex_t): integer;
  var
    LDx, LDy: integer;
  begin
    LDx := AV.x div FRACUNIT - AMo.x div FRACUNIT;
    LDy := AV.y div FRACUNIT - AMo.y div FRACUNIT;
    result := LDx * LDx + LDy * LDy;
  end;

begin
  result := nil;
  LSec := @TSetupBaseRoutines.sectors[ASecid];
  LMindist := MAXINT;
  for LI := 0 to LSec.linecount - 1 do
  begin
    LDist := _pointdistance(LSec.lines[LI].v1);
    if LDist < LMindist then
    begin
      LMindist := LDist;
      result := LSec.lines[LI].v1;
    end;
    LDist := _pointdistance(LSec.lines[LI].v2);
    if LDist < LMindist then
    begin
      LMindist := LDist;
      result := LSec.lines[LI].v2;
    end;
  end;
end;

//==============================================================================
//
// calcz
//
//==============================================================================
class function TEasySlopeRoutinesLocal.calcz(const ASecid: integer; const AMo: Pmobj_t; const ADefault: fixed_t = 0): fixed_t;
var
  LSec: Psector_t;
begin
  if not Assigned(AMo) then
  begin
    result := ADefault;
    exit;
  end;
  if ASecid >= 0 then
    LSec := @TSetupBaseRoutines.sectors[ASecid]
  else
    LSec := PsubSector_t(AMo.subsector).sector;
  case AMo.spawnpoint._type of
    MT_RAISEFLOORTOANGLE, MT_VERTEXRAISEFLOORTOANGLE:
      result := LSec.floorheight + AMo.spawnpoint.angle * FRACUNIT;
    MT_LOWERFLOORTOANGLE, MT_VERTEXLOWERFLOORTOANGLE:
      result := LSec.floorheight - AMo.spawnpoint.angle * FRACUNIT;
    MT_RAISECEILINGTOANGLE, MT_VERTEXRAISECEILINGTOANGLE:
      result := LSec.ceilingheight + AMo.spawnpoint.angle * FRACUNIT;
    MT_LOWERCEILINGTOANGLE, MT_VERTEXLOWERCEILINGTOANGLE:
      result := LSec.ceilingheight - AMo.spawnpoint.angle * FRACUNIT
  else
    result := LSec.floorheight; // Unreachable code
  end;
end;

//==============================================================================
//
// P_EasySlopeExecute3Points
//
//==============================================================================
class procedure TEasySlopeRoutinesLocal.P_EasySlopeExecute3Points;
var
  LSlopeinfo: Pslopeitem_tArray;
  LTh: Pthinker_t;
  LMo: Pmobj_t;
  LSecid: integer;
  LVV: array[0..2] of Pvertex_t;
  LFa, LFb, LFc, LFd: float;
begin
  if TEasySlopeRoutinesLocal.numslopeitems < 3 then
    exit;

  LSlopeinfo := TDelphiRoutines.mallocz(TSetupBaseRoutines.numsectors * SizeOf(slopeitem_t));

  LTh := TTickState.ThinkerCap.next;
  while LTh <> @TTickState.ThinkerCap do
  begin
    if @LTh._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LTh);
      if (LMo.spawnpoint._type = MT_RAISEFLOORTOANGLE) or (LMo.spawnpoint._type = MT_LOWERFLOORTOANGLE) then
      begin
        LSecid := Psubsector_t(LMo.subsector).sector.iSectorID;
        if LSlopeinfo[LSecid].numfloorcontrols < 3 then
        begin
          LSlopeinfo[LSecid].floorcontrols[LSlopeinfo[LSecid].numfloorcontrols] := LMo;
          inc(LSlopeinfo[LSecid].numfloorcontrols);
        end;
      end
      else if (LMo.spawnpoint._type = MT_RAISECEILINGTOANGLE) or (LMo.spawnpoint._type = MT_LOWERCEILINGTOANGLE) then
      begin
        LSecid := Psubsector_t(LMo.subsector).sector.iSectorID;
        if LSlopeinfo[LSecid].numceilingcontrols < 3 then
        begin
          LSlopeinfo[LSecid].ceilingcontrols[LSlopeinfo[LSecid].numceilingcontrols] := LMo;
          inc(LSlopeinfo[LSecid].numceilingcontrols);
        end;
      end;
    end;
    LTh := LTh.next;
  end;

  for LSecid := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    if LSlopeinfo[LSecid].numfloorcontrols = 3 then
    begin
      LVV[0] := P_FindClosestSectorPoint(LSecid, LSlopeinfo[LSecid].floorcontrols[0]);
      LVV[1] := P_FindClosestSectorPoint(LSecid, LSlopeinfo[LSecid].floorcontrols[1]);
      LVV[2] := P_FindClosestSectorPoint(LSecid, LSlopeinfo[LSecid].floorcontrols[2]);
      TSlopeRoutines.calc_slope_plane(
        LVV[0].x / FRACUNIT, LVV[0].y / FRACUNIT, calcz(LSecid, LSlopeinfo[LSecid].floorcontrols[0]) / FRACUNIT,
        LVV[1].x / FRACUNIT, LVV[1].y / FRACUNIT, calcz(LSecid, LSlopeinfo[LSecid].floorcontrols[1]) / FRACUNIT,
        LVV[2].x / FRACUNIT, LVV[2].y / FRACUNIT, calcz(LSecid, LSlopeinfo[LSecid].floorcontrols[2]) / FRACUNIT,
        LFa, LFb, LFc, LFd
      );
      TSetupBaseRoutines.sectors[LSecid].fa := LFa;
      TSetupBaseRoutines.sectors[LSecid].fb := LFb;
      TSetupBaseRoutines.sectors[LSecid].fic := 1 / LFc;
      TSetupBaseRoutines.sectors[LSecid].fd := LFd;
      TSetupBaseRoutines.sectors[LSecid].renderflags := TSetupBaseRoutines.sectors[LSecid].renderflags or SRF_SLOPEFLOOR;
      TSlopeRoutines.P_SlopesAlignPlane(@TSetupBaseRoutines.sectors[LSecid], nil, SRF_SLOPEFLOOR, false);
      TSetupBaseRoutines.sectors[LSecid].slopeline := TSetupBaseRoutines.sectors[LSecid].lines[0];
      TSetupBaseRoutines.sectors[LSecid].slopeline.renderflags := TSetupBaseRoutines.sectors[LSecid].slopeline.renderflags or LRF_SLOPED;
    end;
    if LSlopeinfo[LSecid].numceilingcontrols = 3 then
    begin
      LVV[0] := P_FindClosestSectorPoint(LSecid, LSlopeinfo[LSecid].ceilingcontrols[0]);
      LVV[1] := P_FindClosestSectorPoint(LSecid, LSlopeinfo[LSecid].ceilingcontrols[1]);
      LVV[2] := P_FindClosestSectorPoint(LSecid, LSlopeinfo[LSecid].ceilingcontrols[2]);
      TSlopeRoutines.calc_slope_plane(
        LVV[0].x / FRACUNIT, LVV[0].y / FRACUNIT, calcz(LSecid, LSlopeinfo[LSecid].ceilingcontrols[0]) / FRACUNIT,
        LVV[1].x / FRACUNIT, LVV[1].y / FRACUNIT, calcz(LSecid, LSlopeinfo[LSecid].ceilingcontrols[1]) / FRACUNIT,
        LVV[2].x / FRACUNIT, LVV[2].y / FRACUNIT, calcz(LSecid, LSlopeinfo[LSecid].ceilingcontrols[2]) / FRACUNIT,
        LFa, LFb, LFc, LFd
      );
      TSetupBaseRoutines.sectors[LSecid].ca := LFa;
      TSetupBaseRoutines.sectors[LSecid].cb := LFb;
      TSetupBaseRoutines.sectors[LSecid].cic := 1 / LFc;
      TSetupBaseRoutines.sectors[LSecid].cd := LFd;
      TSetupBaseRoutines.sectors[LSecid].renderflags := TSetupBaseRoutines.sectors[LSecid].renderflags or SRF_SLOPECEILING;
      TSlopeRoutines.P_SlopesAlignPlane(@TSetupBaseRoutines.sectors[LSecid], nil, SRF_SLOPECEILING, false);
      TSetupBaseRoutines.sectors[LSecid].slopeline := TSetupBaseRoutines.sectors[LSecid].lines[0];
      TSetupBaseRoutines.sectors[LSecid].slopeline.renderflags := TSetupBaseRoutines.sectors[LSecid].slopeline.renderflags or LRF_SLOPED;
    end;
  end;

  TDelphiRoutines.memfree(pointer(LSlopeinfo), TSetupBaseRoutines.numsectors * SizeOf(slopeitem_t));
end;

//==============================================================================
//
// P_FindSectorFromVertex3
//
//==============================================================================
class function TEasySlopeRoutinesLocal.P_FindSectorFromVertex3(AV: Pvertex_t; var AStart: integer): integer;
var
  LI, LJ: integer;
begin
  for LI := AStart + 1 to TSetupBaseRoutines.numsectors - 1 do
    if TSetupBaseRoutines.sectors[LI].linecount = 3 then
    begin
      for LJ := 0 to TSetupBaseRoutines.sectors[LI].linecount - 1 do
        if (TSetupBaseRoutines.sectors[LI].lines[LJ].v1 = AV) or (TSetupBaseRoutines.sectors[LI].lines[LJ].v2 = AV) then
        begin
          result := LI;
          AStart := result;
          exit;
        end;
    end;

  result := -1;
  AStart := -1;
end;

//==============================================================================
//
// P_FillControlVertexesFloor
//
//==============================================================================
class procedure TEasySlopeRoutinesLocal.P_FillControlVertexesFloor(const ASec: Psector_t; const AIt: Pslopeitem_t);
var
  LI: integer;
  LLst: TDPointerList;
begin
  LLst := TDPointerList.Create;
  for LI := 0 to AIt.numfloorcontrols - 1 do
    LLst.Add(AIt.floorvertexes[LI]);

  for LI := 0 to 2 do
  begin
    if LLst.IndexOf(ASec.lines[LI].v1) < 0 then
    begin
      LLst.Add(ASec.lines[LI].v1);
      if LLst.Count = 3 then
        break;
    end;
    if LLst.IndexOf(ASec.lines[LI].v2) < 0 then
    begin
      LLst.Add(ASec.lines[LI].v2);
      if LLst.Count = 3 then
        break;
    end;
  end;

  if LLst.Count <> 3 then
  begin
    LLst.Free; // Ouch!
    exit;
  end;

  for LI := AIt.numfloorcontrols to 2 do
    AIt.floorvertexes[LI] := LLst.Pointers[LI];
  AIt.numfloorcontrols := 3;

  LLst.Free;
end;

//==============================================================================
//
// P_FillControlVertexesCeiling
//
//==============================================================================
class procedure TEasySlopeRoutinesLocal.P_FillControlVertexesCeiling(const ASec: Psector_t; const AIt: Pslopeitem_t);
var
  LI: integer;
  LLst: TDPointerList;
begin
  LLst := TDPointerList.Create;
  for LI := 0 to AIt.numceilingcontrols - 1 do
    LLst.Add(AIt.ceilingvertexes[LI]);

  for LI := 0 to 2 do
  begin
    if LLst.IndexOf(ASec.lines[LI].v1) < 0 then
    begin
      LLst.Add(ASec.lines[LI].v1);
      if LLst.Count = 3 then
        break;
    end;
    if LLst.IndexOf(ASec.lines[LI].v2) < 0 then
    begin
      LLst.Add(ASec.lines[LI].v2);
      if LLst.Count = 3 then
        break;
    end;
  end;

  if LLst.Count <> 3 then
  begin
    LLst.Free; // Ouch!
    exit;
  end;

  for LI := AIt.numceilingcontrols to 2 do
    AIt.ceilingvertexes[LI] := LLst.Pointers[LI];
  AIt.numceilingcontrols := 3;

  LLst.Free;
end;

//==============================================================================
//
// P_EasySlopeExecuteVertex
//
//==============================================================================
class procedure TEasySlopeRoutinesLocal.P_EasySlopeExecuteVertex;
var
  LSlopeinfo: Pslopeitem_tArray;
  LTh: Pthinker_t;
  LMo: Pmobj_t;
  LS, LSecid: integer;
  LRover: Pvertex_t;
  LVV: array[0..2] of Pvertex_t;
  LFa, LFb, LFc, LFd: float;
  LI: integer;
begin
  if TEasySlopeRoutinesLocal.numslopeitems <= 0 then
    exit;

  LSlopeinfo := TDelphiRoutines.mallocz(TSetupBaseRoutines.numsectors * SizeOf(slopeitem_t));

  LTh := TTickState.ThinkerCap.next;
  while LTh <> @TTickState.ThinkerCap do
  begin
    if @LTh._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LTh);
      if (LMo.spawnpoint._type = MT_VERTEXRAISEFLOORTOANGLE) or (LMo.spawnpoint._type = MT_VERTEXLOWERFLOORTOANGLE) then
      begin
        LSecid := Psubsector_t(LMo.subsector).sector.iSectorID;
        LRover := P_FindClosestSectorPoint(LSecid, LMo);
        LS := -1;
        while P_FindSectorFromVertex3(LRover, LS) > -1 do
          if LSlopeinfo[LS].numfloorcontrols < 3 then
          begin
            LSlopeinfo[LS].floorcontrols[LSlopeinfo[LS].numfloorcontrols] := LMo;
            LSlopeinfo[LS].floorvertexes[LSlopeinfo[LS].numfloorcontrols] := LRover;
            inc(LSlopeinfo[LS].numfloorcontrols);
          end;
      end
      else if (LMo.spawnpoint._type = MT_VERTEXRAISECEILINGTOANGLE) or (LMo.spawnpoint._type = MT_VERTEXLOWERCEILINGTOANGLE) then
      begin
        LSecid := Psubsector_t(LMo.subsector).sector.iSectorID;
        LRover := P_FindClosestSectorPoint(LSecid, LMo);
        LS := -1;
        while P_FindSectorFromVertex3(LRover, LS) > -1 do
          if LSlopeinfo[LS].numceilingcontrols < 3 then
          begin
            LSlopeinfo[LS].ceilingcontrols[LSlopeinfo[LSecid].numceilingcontrols] := LMo;
            LSlopeinfo[LS].ceilingvertexes[LSlopeinfo[LSecid].numceilingcontrols] := LRover;
            inc(LSlopeinfo[LS].numceilingcontrols);
          end;
      end;
    end;
    LTh := LTh.next;
  end;

  for LSecid := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    if LSlopeinfo[LSecid].numfloorcontrols > 0 then
    begin
      P_FillControlVertexesFloor(@TSetupBaseRoutines.sectors[LSecid], @LSlopeinfo[LSecid]);
      if LSlopeinfo[LSecid].numfloorcontrols = 3 then
      begin
        LVV[0] := LSlopeinfo[LSecid].floorvertexes[0];
        LVV[1] := LSlopeinfo[LSecid].floorvertexes[1];
        LVV[2] := LSlopeinfo[LSecid].floorvertexes[2];
        TSlopeRoutines.calc_slope_plane(
          LVV[0].x / FRACUNIT, LVV[0].y / FRACUNIT, calcz(LSecid, LSlopeinfo[LSecid].floorcontrols[0], TSetupBaseRoutines.sectors[LSecid].floorheight) / FRACUNIT,
          LVV[1].x / FRACUNIT, LVV[1].y / FRACUNIT, calcz(LSecid, LSlopeinfo[LSecid].floorcontrols[1], TSetupBaseRoutines.sectors[LSecid].floorheight) / FRACUNIT,
          LVV[2].x / FRACUNIT, LVV[2].y / FRACUNIT, calcz(LSecid, LSlopeinfo[LSecid].floorcontrols[2], TSetupBaseRoutines.sectors[LSecid].floorheight) / FRACUNIT,
          LFa, LFb, LFc, LFd
        );
        TSetupBaseRoutines.sectors[LSecid].fa := LFa;
        TSetupBaseRoutines.sectors[LSecid].fb := LFb;
        TSetupBaseRoutines.sectors[LSecid].fic := 1 / LFc;
        TSetupBaseRoutines.sectors[LSecid].fd := LFd;
        TSetupBaseRoutines.sectors[LSecid].renderflags := TSetupBaseRoutines.sectors[LSecid].renderflags or SRF_SLOPEFLOOR;
        TSlopeRoutines.P_SlopesAlignPlane(@TSetupBaseRoutines.sectors[LSecid], nil, SRF_SLOPEFLOOR, false);
        TSetupBaseRoutines.sectors[LSecid].slopeline := TSetupBaseRoutines.sectors[LSecid].lines[0];
        TSetupBaseRoutines.sectors[LSecid].slopeline.renderflags := TSetupBaseRoutines.sectors[LSecid].slopeline.renderflags or LRF_SLOPED;
        for LI := 0 to TSetupBaseRoutines.sectors[LSecid].linecount - 1 do
          if Assigned(TSetupBaseRoutines.sectors[LSecid].lines[LI].frontsector) then
            if Assigned(TSetupBaseRoutines.sectors[LSecid].lines[LI].backsector) then
              TSetupBaseRoutines.sectors[LSecid].lines[LI].flags := TSetupBaseRoutines.sectors[LSecid].lines[LI].flags or ML_NOCLIP;
      end;
    end;
    if LSlopeinfo[LSecid].numceilingcontrols > 0 then
    begin
      P_FillControlVertexesCeiling(@TSetupBaseRoutines.sectors[LSecid], @LSlopeinfo[LSecid]);
      if LSlopeinfo[LSecid].numceilingcontrols = 3 then
      begin
        LVV[0] := LSlopeinfo[LSecid].ceilingvertexes[0];
        LVV[1] := LSlopeinfo[LSecid].ceilingvertexes[1];
        LVV[2] := LSlopeinfo[LSecid].ceilingvertexes[2];
        TSlopeRoutines.calc_slope_plane(
          LVV[0].x / FRACUNIT, LVV[0].y / FRACUNIT, calcz(LSecid, LSlopeinfo[LSecid].ceilingcontrols[0], TSetupBaseRoutines.sectors[LSecid].ceilingheight) / FRACUNIT,
          LVV[1].x / FRACUNIT, LVV[1].y / FRACUNIT, calcz(LSecid, LSlopeinfo[LSecid].ceilingcontrols[1], TSetupBaseRoutines.sectors[LSecid].ceilingheight) / FRACUNIT,
          LVV[2].x / FRACUNIT, LVV[2].y / FRACUNIT, calcz(LSecid, LSlopeinfo[LSecid].ceilingcontrols[2], TSetupBaseRoutines.sectors[LSecid].ceilingheight) / FRACUNIT,
          LFa, LFb, LFc, LFd
        );
        TSetupBaseRoutines.sectors[LSecid].ca := LFa;
        TSetupBaseRoutines.sectors[LSecid].cb := LFb;
        TSetupBaseRoutines.sectors[LSecid].cic := 1 / LFc;
        TSetupBaseRoutines.sectors[LSecid].cd := LFd;
        TSetupBaseRoutines.sectors[LSecid].renderflags := TSetupBaseRoutines.sectors[LSecid].renderflags or SRF_SLOPECEILING;
        TSlopeRoutines.P_SlopesAlignPlane(@TSetupBaseRoutines.sectors[LSecid], nil, SRF_SLOPECEILING, false);
        TSetupBaseRoutines.sectors[LSecid].slopeline := TSetupBaseRoutines.sectors[LSecid].lines[0];
        TSetupBaseRoutines.sectors[LSecid].slopeline.renderflags := TSetupBaseRoutines.sectors[LSecid].slopeline.renderflags or LRF_SLOPED;
        for LI := 0 to TSetupBaseRoutines.sectors[LSecid].linecount - 1 do
          if Assigned(TSetupBaseRoutines.sectors[LSecid].lines[LI].frontsector) then
            if Assigned(TSetupBaseRoutines.sectors[LSecid].lines[LI].backsector) then
              TSetupBaseRoutines.sectors[LSecid].lines[LI].flags := TSetupBaseRoutines.sectors[LSecid].lines[LI].flags or ML_NOCLIP;
      end;
    end;
  end;

  TDelphiRoutines.memfree(pointer(LSlopeinfo), TSetupBaseRoutines.numsectors * SizeOf(slopeitem_t));
end;

//==============================================================================
//
// P_EasySlopeExecute
//
//==============================================================================
class procedure TEasySlopeRoutines.P_EasySlopeExecute;
begin
  TEasySlopeRoutinesLocal.P_EasySlopeExecute3Points;
  TEasySlopeRoutinesLocal.P_EasySlopeExecuteVertex;
end;

//==============================================================================
//
// P_SpawnEasySlopeThing
//
//==============================================================================
class function TEasySlopeRoutines.P_SpawnEasySlopeThing(AMthing: Pmapthing_t): Pmobj_t;
begin
  result := TMobjBaseRoutines.P_SpawnMapThing(AMthing, nil);
  if Assigned(result) then
    inc(TEasySlopeRoutinesLocal.numslopeitems);
end;

end.
