{******************************************************************************}
{                                                                              }
{  DelphiDoom: Radix game - what a level of Radix has more than one of Doom    }
{  Copyright (C) 2004-2024 by Jim Valavanis (original DelphiDoom, Rad-X)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of RX_LoadRadixMapInfo of radix_map_extra.pas and of the Radix part    }
{  of P_SlopesSetup (p_slopes.pas) of Rad-X: the lump RMAP is read by          }
{  IdTech1\Radix, here its slopes and angles go to the sectors of the engine.  }
{  The rest of the old unit (wall damage, line traces, bounces) is not ported  }
{                                                                              }
{******************************************************************************}
unit radix_map_extra;

{$I Doom32.inc}

interface

uses
  r_defs,
  DelphiDoom.Radix.Intf,
  DelphiDoom.Radix.MapInfo.Types;

var
  // What RMAP says of every sector and line of the level (numsectors and numlines entries,
  // the values of a sector or wall that RMAP does not name for the others)
  radixsectorinfo: array of TRadixSectorInfo;
  radixwallinfo: array of TRadixWallInfo;

//==============================================================================
//
// RX_ConfigureMapInfo
// Gives the unit the reader of RMAP. The composition root calls it; without it
// RX_LoadRadixMapInfo is an I_Error
//
//==============================================================================
procedure RX_ConfigureMapInfo(const AReader: IRadixMapInfoReader);

//==============================================================================
//
// RX_RadixLump
// The lump of a level of Radix (RMAP, RTHINGS, RGRID...) at its place after the
// lumps of Doom; -1 when the lump there has another name (P_RadixLump of Rad-X)
//
//==============================================================================
function RX_RadixLump(const ALumpnum: integer; const ALumpname: string): integer;

//==============================================================================
//
// RX_LoadRadixMapInfo
// Reads RMAP and makes the sloped floors and ceilings of the level. To call
// after the lines are grouped in the sectors and the nodes are loaded
//
//==============================================================================
procedure RX_LoadRadixMapInfo(const ALumpnum: integer);

var
  // True for the level with two halves (E3M2): a point of RADIX.DAT past the split goes to
  // the second half of the Doom map (level_position_hack of Rad-X)
  radix_levelpositionhack: boolean = false;

//==============================================================================
//
// RX_RadixX2Doom, RX_RadixY2Doom
// A point of RADIX.DAT (the parameters of the actions) in the Doom map, map units
//
//==============================================================================
function RX_RadixX2Doom(const AX, AY: integer): integer;

function RX_RadixY2Doom(const AX, AY: integer): integer;

//==============================================================================
//
// RX_SectorIndex
// The number of a sector of the level
//
//==============================================================================
function RX_SectorIndex(const ASec: Psector_t): integer;

//==============================================================================
//
// RX_SetSectorLight
// Gives a sector the light level of Radix l (0..63, more with fog). A sector
// that the level does not have is left alone (the old code did not check)
//
//==============================================================================
procedure RX_SetSectorLight(const ASecid: integer; const AL: integer);

//==============================================================================
//
// RX_LineLengthf
// The length of a line in map units
//
//==============================================================================
function RX_LineLengthf(const ALi: Pline_t): double;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixMapExtraRoutines = class sealed
  strict private
    class procedure RX_SlopeSector(const ASec: Psector_t; const APlane: TRadixSlopePlane; const AFlag: LongWord); static;

  public
    /// <summary>
    ///   Gives the unit the reader of RMAP. The composition root calls it; without it
    ///   RX_LoadRadixMapInfo is an I_Error
    /// </summary>
    class procedure RX_ConfigureMapInfo(const AReader: IRadixMapInfoReader); static;

    /// <summary>
    ///   The lump of a level of Radix (RMAP, RTHINGS, RGRID...) at its place after the
    ///   lumps of Doom; -1 when the lump there has another name (P_RadixLump of Rad-X)
    /// </summary>
    class function RX_RadixLump(const ALumpnum: integer; const ALumpname: string): integer; static;

    /// <summary>
    ///   Reads RMAP and makes the sloped floors and ceilings of the level. To call
    ///   after the lines are grouped in the sectors and the nodes are loaded
    /// </summary>
    class procedure RX_LoadRadixMapInfo(const ALumpnum: integer); static;

    /// <summary>
    ///   RX_RadixX2Doom, RX_RadixY2Doom
    ///   A point of RADIX.DAT (the parameters of the actions) in the Doom map, map units
    /// </summary>
    class function RX_RadixX2Doom(const AX, AY: integer): integer; static;

    /// <summary>Y coordinate of RADIX.DAT in the coordinates of Doom</summary>
    class function RX_RadixY2Doom(const AX, AY: integer): integer; static;

    /// <summary>The number of a sector of the level</summary>
    class function RX_SectorIndex(const ASec: Psector_t): integer; static;

    /// <summary>
    ///   Gives a sector the light level of Radix l (0..63, more with fog). A sector
    ///   that the level does not have is left alone (the old code did not check)
    /// </summary>
    class procedure RX_SetSectorLight(const ASecid: integer; const AL: integer); static;

    /// <summary>The length of a line in map units</summary>
    class function RX_LineLengthf(const ALi: Pline_t): double; static;
  end;

implementation

uses
  SysUtils,
  d_delphi,
  i_system,
  m_fixed,
  p_setup,
  p_slopes,
  w_wad,
  DelphiDoom.Radix.Types,
  DelphiDoom.Radix.Level.Types,
  DelphiDoom.Radix.MapInfo.Reader,
  DelphiDoom.Radix.SlopePlanes,
  DelphiDoom.Radix.Action.Rules;

var
  radix_mapinforeader: IRadixMapInfoReader = nil;

procedure RX_ConfigureMapInfo(const AReader: IRadixMapInfoReader);
begin
  TRadixMapExtraRoutines.RX_ConfigureMapInfo(AReader);
end;

function RX_RadixLump(const ALumpnum: integer; const ALumpname: string): integer;
begin
  Result := TRadixMapExtraRoutines.RX_RadixLump(ALumpnum, ALumpname);
end;

procedure RX_LoadRadixMapInfo(const ALumpnum: integer);
begin
  TRadixMapExtraRoutines.RX_LoadRadixMapInfo(ALumpnum);
end;

function RX_RadixX2Doom(const AX, AY: integer): integer;
begin
  Result := TRadixMapExtraRoutines.RX_RadixX2Doom(AX, AY);
end;

function RX_RadixY2Doom(const AX, AY: integer): integer;
begin
  Result := TRadixMapExtraRoutines.RX_RadixY2Doom(AX, AY);
end;

function RX_SectorIndex(const ASec: Psector_t): integer;
begin
  Result := TRadixMapExtraRoutines.RX_SectorIndex(ASec);
end;

procedure RX_SetSectorLight(const ASecid: integer; const AL: integer);
begin
  TRadixMapExtraRoutines.RX_SetSectorLight(ASecid, AL);
end;

function RX_LineLengthf(const ALi: Pline_t): double;
begin
  Result := TRadixMapExtraRoutines.RX_LineLengthf(ALi);
end;

//==============================================================================
//
// RX_RadixX2Doom
//
//==============================================================================
class function TRadixMapExtraRoutines.RX_RadixX2Doom(const AX, AY: integer): integer;
begin
  result := TRadixActionRules.RadixToDoomX(AX, radix_levelpositionhack);
end;

//==============================================================================
//
// RX_RadixY2Doom
//
//==============================================================================
class function TRadixMapExtraRoutines.RX_RadixY2Doom(const AX, AY: integer): integer;
begin
  result := TRadixActionRules.RadixToDoomY(AX, AY, radix_levelpositionhack);
end;

//==============================================================================
//
// RX_SectorIndex
//
//==============================================================================
class function TRadixMapExtraRoutines.RX_SectorIndex(const ASec: Psector_t): integer;
begin
  result := TDelphiRoutines.pDiff(ASec, @sectors[0], SizeOf(sector_t));
end;

//==============================================================================
//
// RX_SetSectorLight
//
//==============================================================================
class procedure TRadixMapExtraRoutines.RX_SetSectorLight(const ASecid: integer; const AL: integer);
begin
  if (ASecid < 0) or (ASecid >= numsectors) or (ASecid >= Length(radixsectorinfo)) then
    exit;
  sectors[ASecid].lightlevel := TRadixActionRules.LightLevel(AL, radixsectorinfo[ASecid].Flags);
end;

//==============================================================================
//
// RX_LineLengthf
//
//==============================================================================
class function TRadixMapExtraRoutines.RX_LineLengthf(const ALi: Pline_t): double;
var
  LFx, LFy: double;
begin
  LFx := (ALi.v2.x - ALi.v1.x) / FRACUNIT;
  LFy := (ALi.v2.y - ALi.v1.y) / FRACUNIT;
  result := sqrt(LFx * LFx + LFy * LFy);
end;

//==============================================================================
//
// RX_ConfigureMapInfo
//
//==============================================================================
class procedure TRadixMapExtraRoutines.RX_ConfigureMapInfo(const AReader: IRadixMapInfoReader);
begin
  radix_mapinforeader := AReader;
end;

//==============================================================================
//
// RX_RadixLump
//
//==============================================================================
class function TRadixMapExtraRoutines.RX_RadixLump(const ALumpnum: integer; const ALumpname: string): integer;
begin
  result := -1;
  if (ALumpnum < 0) or (ALumpnum >= TWadRoutines.W_NumLumps) then
    exit;
  if strupper(TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(ALumpnum))) = strupper(ALumpname) then
    result := ALumpnum;
end;

//==============================================================================
//
// RX_SlopeSector
// A sloped floor or ceiling from its plane (the Radix part of P_SlopesSetup)
//
//==============================================================================
class procedure TRadixMapExtraRoutines.RX_SlopeSector(const ASec: Psector_t; const APlane: TRadixSlopePlane; const AFlag: LongWord);
begin
  if not APlane.Valid then
  begin
    I_Warning('RX_LoadRadixMapInfo(): The three points of the slope of sector %d are on a line'#13#10,
      [ASec.iSectorID]);
    exit;
  end;

  if AFlag = SRF_SLOPEFLOOR then
  begin
    ASec.fa := APlane.A;
    ASec.fb := APlane.B;
    ASec.fic := APlane.InverseC;
    ASec.fd := APlane.D;
  end
  else
  begin
    ASec.ca := APlane.A;
    ASec.cb := APlane.B;
    ASec.cic := APlane.InverseC;
    ASec.cd := APlane.D;
  end;
  ASec.renderflags := ASec.renderflags or AFlag;
  TSlopeRoutines.P_SlopesAlignPlane(ASec, nil, AFlag, false);
  if ASec.linecount > 0 then
  begin
    ASec.slopeline := ASec.lines[0];
    ASec.slopeline.renderflags := ASec.slopeline.renderflags or LRF_SLOPED;
  end;
end;

//==============================================================================
//
// RX_LoadRadixMapInfo
//
//==============================================================================
class procedure TRadixMapExtraRoutines.RX_LoadRadixMapInfo(const ALumpnum: integer);
var
  LInfo: TRadixMapInfo;
  LIndex: integer;
  LId: integer;
  LSec: Psector_t;
begin
  if not Assigned(radix_mapinforeader) then
    I_Error('RX_LoadRadixMapInfo(): RX_ConfigureMapInfo was not called');

  SetLength(radixsectorinfo, numsectors);
  for LIndex := 0 to numsectors - 1 do
    radixsectorinfo[LIndex] := TRadixMapInfoReader.DefaultSector(LIndex);
  SetLength(radixwallinfo, 0); // clears the entries of the previous level
  SetLength(radixwallinfo, numlines);
  for LIndex := 0 to numlines - 1 do
    radixwallinfo[LIndex].WallId := LIndex;
  radix_levelpositionhack := false;

  if ALumpnum < 0 then
    exit;

  try
    LInfo := radix_mapinforeader.Read(TWadRoutines.W_TextLumpNum(ALumpnum));
  except
    on e: ERadixException do
    begin
      I_Warning('RX_LoadRadixMapInfo(): %s'#13#10, [e.Message]);
      exit;
    end;
  end;

  for LIndex := 0 to Length(LInfo.Walls) - 1 do
  begin
    LId := LInfo.Walls[LIndex].WallId;
    if (LId >= 0) and (LId < numlines) then
      radixwallinfo[LId] := LInfo.Walls[LIndex]
    else
      I_Warning('RX_LoadRadixMapInfo(): Wall %d is not a line of the map'#13#10, [LId]);
  end;

  for LIndex := 0 to Length(LInfo.Sectors) - 1 do
  begin
    LId := LInfo.Sectors[LIndex].SectorId;
    if (LId < 0) or (LId >= numsectors) then
    begin
      I_Warning('RX_LoadRadixMapInfo(): Sector %d is not a sector of the map'#13#10, [LId]);
      continue;
    end;
    radixsectorinfo[LId] := LInfo.Sectors[LIndex];
    if LInfo.Sectors[LIndex].YAdd = RADIX_MAP_Y_ADD2 then
      radix_levelpositionhack := true;
    LSec := @sectors[LId];

    if rssFloorAngle in LInfo.Sectors[LIndex].Statements then
      LSec.floorangle := TRadixSlopePlanes.ToEngineAngle(LInfo.Sectors[LIndex].FloorAngle);
    if rssCeilingAngle in LInfo.Sectors[LIndex].Statements then
      LSec.ceilingangle := TRadixSlopePlanes.ToEngineAngle(LInfo.Sectors[LIndex].CeilingAngle);

    // the plane comes from the three points of the sector, not from the equation of RADIX.DAT
    if LInfo.Sectors[LIndex].Statements * [rssFloorSlope, rssHeightNodesX, rssHeightNodesY, rssFloorHeights] =
      [rssFloorSlope, rssHeightNodesX, rssHeightNodesY, rssFloorHeights] then
      RX_SlopeSector(LSec, TRadixSlopePlanes.Floor(LInfo.Sectors[LIndex]), SRF_SLOPEFLOOR);
    if LInfo.Sectors[LIndex].Statements * [rssCeilingSlope, rssHeightNodesX, rssHeightNodesY, rssCeilingHeights] =
      [rssCeilingSlope, rssHeightNodesX, rssHeightNodesY, rssCeilingHeights] then
      RX_SlopeSector(LSec, TRadixSlopePlanes.Ceiling(LInfo.Sectors[LIndex]), SRF_SLOPECEILING);
  end;
end;

end.
