{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - what a map with valid indices still does wrong     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.LevelAnalyzer;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.Generics.Collections,
  DelphiDoom.Mcp.LevelCheck.Types,
  DelphiDoom.Mcp.LevelMap.Types,
  DelphiDoom.Mcp.GameProfile.Types;

type
  /// <summary>
  ///   The checks of a map that need its geometry and not only its indices: sectors whose lines
  ///   do not close, one-sided lines that face away from their sector, missing wall textures,
  ///   things that appear in no skill, and the walk from the start (exit, keys and locked lines
  ///   that cannot be reached). Everything it finds is a warning: the engine loads such a map
  /// </summary>
  TMcpLevelAnalyzer = class
  strict private
    FIssues: TList<TMcpLevelIssue>;
    procedure Add(const ACode, AMessage: string; AObjectIndex: Integer);
    procedure CheckClosedSectors(const AMap: TMcpLevelMap);
    procedure CheckTextures(const AMap: TMcpLevelMap);
    procedure CheckThingFlags(const AMap: TMcpLevelMap; const AProfile: TMcpGameProfile);
    class function IsMissing(const ATexture: string): Boolean; static;
  public
    /// <summary>Creates the list of the problems</summary>
    constructor Create;
    /// <summary>Frees the list</summary>
    destructor Destroy; override;
    /// <summary>
    ///   The warnings of AMap with the numbers of AProfile; AReachability receives the walk from
    ///   the start. AMap must have valid indices (no errors in TMcpLevelChecker)
    /// </summary>
    function Analyze(const AMap: TMcpLevelMap; const AProfile: TMcpGameProfile;
      out AReachability: TMcpReachability): TArray<TMcpLevelIssue>;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Mcp.GameProfiles,
  DelphiDoom.Mcp.SectorLocator,
  DelphiDoom.Mcp.LevelReachability;

const
  SKY_FLAT = 'F_SKY1';

resourcestring
  SSectorNotClosed = 'The lines of sector %d do not close: vertex %d ends an odd number of them';
  SLineFacing = 'Linedef %d is one-sided but its front (right) side faces away from sector %d: ' +
    'swap its vertices';
  SNoMiddle = 'Linedef %d is one-sided and its front side has no middle texture';
  SNoUpper = 'Linedef %d shows an upper wall on its %s side without a texture';
  SNoLower = 'Linedef %d shows a lower wall on its %s side without a texture';
  SFrontName = 'front';
  SBackName = 'back';
  SThingNoSkill = 'Thing %d (type %d) has none of the skill flags (%d) and never appears';
  SStartOutside = 'The player 1 start is inside no sector';
  SExitUnreachable = 'No line that ends the level can be reached from the start';
  SKeyUnreachable = 'Thing %d (type %d) is a key that cannot be reached from the start';
  SLockedLine = 'Linedef %d needs a key that cannot be picked up before it';

{ TMcpLevelAnalyzer }

constructor TMcpLevelAnalyzer.Create;
begin
  inherited Create;
  FIssues := TList<TMcpLevelIssue>.Create;
end;

destructor TMcpLevelAnalyzer.Destroy;
begin
  FIssues.Free;
  inherited Destroy;
end;

procedure TMcpLevelAnalyzer.Add(const ACode, AMessage: string; AObjectIndex: Integer);
var
  LIssue: TMcpLevelIssue;
begin
  LIssue.Severity := TMcpLevelSeverity.Warning;
  LIssue.Code := ACode;
  LIssue.Message := AMessage;
  LIssue.ObjectIndex := AObjectIndex;
  FIssues.Add(LIssue);
end;

class function TMcpLevelAnalyzer.IsMissing(const ATexture: string): Boolean;
begin
  Result := (ATexture = '') or (ATexture = MCP_NO_TEXTURE);
end;

procedure TMcpLevelAnalyzer.CheckClosedSectors(const AMap: TMcpLevelMap);
var
  LDegrees: TArray<TArray<Integer>>;
  LSelfReferencing: TArray<Boolean>;
  LLine: TMcpMapLine;
  LFront: Integer;
  LBack: Integer;
  LSector: Integer;
  LVertex: Integer;

  procedure Count(ASector: Integer);
  begin
    if ASector = MCP_MAP_NONE then
      Exit;
    if Length(LDegrees[ASector]) = 0 then
      SetLength(LDegrees[ASector], Length(AMap.Vertices));
    Inc(LDegrees[ASector][LLine.Vertex1]);
    Inc(LDegrees[ASector][LLine.Vertex2]);
  end;

begin
  SetLength(LDegrees, Length(AMap.Sectors));
  SetLength(LSelfReferencing, Length(AMap.Sectors));
  for LLine in AMap.Lines do
  begin
    LFront := MCP_MAP_NONE;
    LBack := MCP_MAP_NONE;
    if LLine.FrontSide <> MCP_MAP_NONE then
      LFront := AMap.Sides[LLine.FrontSide].Sector;
    if LLine.BackSide <> MCP_MAP_NONE then
      LBack := AMap.Sides[LLine.BackSide].Sector;
    if LFront = LBack then
    begin
      // a line with the sector on both sides is a trick of the mappers: the sector is not checked
      if LFront <> MCP_MAP_NONE then
        LSelfReferencing[LFront] := True;
      Continue;
    end;
    Count(LFront);
    Count(LBack);
  end;
  for LSector := 0 to High(LDegrees) do
  begin
    if LSelfReferencing[LSector] then
      Continue;
    for LVertex := 0 to High(LDegrees[LSector]) do
      if Odd(LDegrees[LSector][LVertex]) then
      begin
        Add('SECTOR_NOT_CLOSED', Format(SSectorNotClosed, [LSector, LVertex]), LSector);
        Break;
      end;
  end;
end;

procedure TMcpLevelAnalyzer.CheckTextures(const AMap: TMcpLevelMap);
var
  LIndex: Integer;
  LLine: TMcpMapLine;
  LFront: TMcpMapSide;
  LBack: TMcpMapSide;
  LFrontSector: TMcpMapSector;
  LBackSector: TMcpMapSector;
  LBothSky: Boolean;
begin
  for LIndex := 0 to High(AMap.Lines) do
  begin
    LLine := AMap.Lines[LIndex];
    if LLine.FrontSide = MCP_MAP_NONE then
      Continue;
    LFront := AMap.Sides[LLine.FrontSide];
    if LLine.BackSide = MCP_MAP_NONE then
    begin
      if IsMissing(LFront.MiddleTexture) then
        Add('SIDEDEF_NO_MIDDLE', Format(SNoMiddle, [LIndex]), LIndex);
      Continue;
    end;
    LBack := AMap.Sides[LLine.BackSide];
    LFrontSector := AMap.Sectors[LFront.Sector];
    LBackSector := AMap.Sectors[LBack.Sector];
    // the sky hack: between two sky ceilings the upper wall is not drawn
    LBothSky := SameText(LFrontSector.CeilingTexture, SKY_FLAT) and SameText(LBackSector.CeilingTexture, SKY_FLAT);
    if not LBothSky and (LFrontSector.CeilingHeight > LBackSector.CeilingHeight) and IsMissing(LFront.UpperTexture) then
      Add('SIDEDEF_NO_UPPER', Format(SNoUpper, [LIndex, SFrontName]), LIndex);
    if not LBothSky and (LBackSector.CeilingHeight > LFrontSector.CeilingHeight) and IsMissing(LBack.UpperTexture) then
      Add('SIDEDEF_NO_UPPER', Format(SNoUpper, [LIndex, SBackName]), LIndex);
    if (LFrontSector.FloorHeight < LBackSector.FloorHeight) and IsMissing(LFront.LowerTexture) then
      Add('SIDEDEF_NO_LOWER', Format(SNoLower, [LIndex, SFrontName]), LIndex);
    if (LBackSector.FloorHeight < LFrontSector.FloorHeight) and IsMissing(LBack.LowerTexture) then
      Add('SIDEDEF_NO_LOWER', Format(SNoLower, [LIndex, SBackName]), LIndex);
  end;
end;

procedure TMcpLevelAnalyzer.CheckThingFlags(const AMap: TMcpLevelMap; const AProfile: TMcpGameProfile);
var
  LIndex: Integer;
  LThing: TMcpMapThing;
begin
  for LIndex := 0 to High(AMap.Things) do
  begin
    LThing := AMap.Things[LIndex];
    if TMcpGameProfiles.Contains(AProfile.StartTypes, LThing.ThingType) then
      Continue;
    if (LThing.Flags and AProfile.SkillFlags) = 0 then
      Add('THING_NO_SKILL', Format(SThingNoSkill, [LIndex, LThing.ThingType, AProfile.SkillFlags]), LIndex);
  end;
end;

function TMcpLevelAnalyzer.Analyze(const AMap: TMcpLevelMap; const AProfile: TMcpGameProfile;
  out AReachability: TMcpReachability): TArray<TMcpLevelIssue>;
var
  LLocator: TMcpSectorLocator;
  LWalk: TMcpLevelReachability;
  LIndex: Integer;
  LLine: TMcpMapLine;
  LSector: Integer;
  LX: Double;
  LY: Double;
  LHasStart: Boolean;
  LThing: TMcpMapThing;
begin
  FIssues.Clear;
  CheckClosedSectors(AMap);
  CheckTextures(AMap);
  CheckThingFlags(AMap, AProfile);
  LLocator := TMcpSectorLocator.Create(AMap);
  try
    for LIndex := 0 to High(AMap.Lines) do
    begin
      LLine := AMap.Lines[LIndex];
      if (LLine.FrontSide = MCP_MAP_NONE) or (LLine.BackSide <> MCP_MAP_NONE) then
        Continue;
      if (AMap.Vertices[LLine.Vertex1].X = AMap.Vertices[LLine.Vertex2].X) and
        (AMap.Vertices[LLine.Vertex1].Y = AMap.Vertices[LLine.Vertex2].Y) then
        Continue;
      LSector := AMap.Sides[LLine.FrontSide].Sector;
      LLocator.SidePoint(LIndex, True, LX, LY);
      if not LLocator.IsInside(LX, LY, LSector) then
        Add('LINEDEF_FACING', Format(SLineFacing, [LIndex, LSector]), LIndex);
    end;

    LWalk := TMcpLevelReachability.Create(AMap, AProfile, LLocator);
    try
      AReachability := LWalk.Walk;
    finally
      LWalk.Free;
    end;
  finally
    LLocator.Free;
  end;

  LHasStart := False;
  for LThing in AMap.Things do
    if LThing.ThingType = 1 then
      LHasStart := True;
  if LHasStart and (AReachability.StartSector = MCP_MAP_NONE) then
    Add('PLAYER_START_OUTSIDE', SStartOutside, -1)
  else if AReachability.StartSector <> MCP_MAP_NONE then
  begin
    if AReachability.HasExit and not AReachability.ExitReachable then
      Add('EXIT_UNREACHABLE', SExitUnreachable, -1);
    for LIndex in AReachability.UnreachableKeys do
      Add('KEY_UNREACHABLE', Format(SKeyUnreachable, [LIndex, AMap.Things[LIndex].ThingType]), LIndex);
    for LIndex in AReachability.LockedLines do
      Add('LOCKED_WITHOUT_KEY', Format(SLockedLine, [LIndex]), LIndex);
  end;
  Result := FIssues.ToArray;
end;

end.
