{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - where the player can go in a map                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.LevelReachability;

{$I DelphiDoom.Mcp.inc}

interface

uses
  DelphiDoom.Mcp.LevelCheck.Types,
  DelphiDoom.Mcp.LevelMap.Types,
  DelphiDoom.Mcp.GameProfile.Types,
  DelphiDoom.Mcp.SectorLocator;

type
  /// <summary>
  ///   Walks the sectors of a map from the player 1 start. A two-sided line that does not block
  ///   can be crossed when the step up is at most 24 units and the opening at least 56 (the
  ///   height of the player); a sector moved by a special (door, lift, floor: any special with a
  ///   tag, or a manual door on the sector behind its line) is open whatever its heights, once a
  ///   line of that special is reachable; a teleport makes the sectors of its tag (Doom) or of its
  ///   thing id (Hexen) reachable; a locked special works once its key lies in a reachable sector.
  ///   It is an approximation that leans towards "reachable": scripts, crushers, monsters, jumps
  ///   and the way a line is activated are not looked at
  /// </summary>
  TMcpLevelReachability = class
  strict private
    FMap: TMcpLevelMap;
    FProfile: TMcpGameProfile;
    FLocator: TMcpSectorLocator;
    FReachable: TArray<Boolean>;
    FOpened: TArray<Boolean>;
    FActivated: TArray<Boolean>;
    FThingSectors: TArray<Integer>;
    FKeys: TArray<Boolean>;
    function SectorOfSide(ASide: Integer): Integer;
    function CanCross(AFrom, ATo: Integer): Boolean;
    function SpreadOverLines: Boolean;
    function ActivateLines: Boolean;
    function PickKeys: Boolean;
    function MarkReachable(ASector: Integer): Boolean;
    function OpenTag(ATag: Integer): Boolean;
    function TeleportTo(ATarget: Integer): Boolean;
    function LineTag(const ALine: TMcpMapLine): Integer;
    function TouchesReachable(const ALine: TMcpMapLine): Boolean;
    function HasKey(AKey: Integer): Boolean;
  public
    /// <summary>The walk over AMap with the numbers of AProfile; ALocator finds the sectors of the things</summary>
    constructor Create(const AMap: TMcpLevelMap; const AProfile: TMcpGameProfile;
      const ALocator: TMcpSectorLocator);
    /// <summary>Walks until nothing changes and tells what was reached</summary>
    function Walk: TMcpReachability;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Mcp.GameProfiles;

const
  // the highest step a player climbs and the height he needs (p_map, p_mobj)
  MAX_STEP = 24;
  PLAYER_HEIGHT = 56;
  PLAYER1_START = 1;

{ TMcpLevelReachability }

constructor TMcpLevelReachability.Create(const AMap: TMcpLevelMap; const AProfile: TMcpGameProfile;
  const ALocator: TMcpSectorLocator);
begin
  inherited Create;
  if not Assigned(ALocator) then
    raise EArgumentNilException.Create('ALocator');
  FMap := AMap;
  FProfile := AProfile;
  FLocator := ALocator;
end;

function TMcpLevelReachability.SectorOfSide(ASide: Integer): Integer;
begin
  if (ASide < 0) or (ASide > High(FMap.Sides)) then
    Exit(MCP_MAP_NONE);
  Result := FMap.Sides[ASide].Sector;
  if (Result < 0) or (Result > High(FMap.Sectors)) then
    Result := MCP_MAP_NONE;
end;

function TMcpLevelReachability.CanCross(AFrom, ATo: Integer): Boolean;
var
  LFrom: TMcpMapSector;
  LTo: TMcpMapSector;
  LOpening: Integer;
begin
  if FOpened[AFrom] or FOpened[ATo] then
    Exit(True);
  LFrom := FMap.Sectors[AFrom];
  LTo := FMap.Sectors[ATo];
  if LTo.FloorHeight - LFrom.FloorHeight > MAX_STEP then
    Exit(False);
  if LFrom.CeilingHeight < LTo.CeilingHeight then
    LOpening := LFrom.CeilingHeight
  else
    LOpening := LTo.CeilingHeight;
  if LFrom.FloorHeight > LTo.FloorHeight then
    Dec(LOpening, LFrom.FloorHeight)
  else
    Dec(LOpening, LTo.FloorHeight);
  Result := LOpening >= PLAYER_HEIGHT;
end;

function TMcpLevelReachability.MarkReachable(ASector: Integer): Boolean;
begin
  Result := (ASector <> MCP_MAP_NONE) and not FReachable[ASector];
  if Result then
    FReachable[ASector] := True;
end;

function TMcpLevelReachability.SpreadOverLines: Boolean;
var
  LChanged: Boolean;
  LLine: TMcpMapLine;
  LFront: Integer;
  LBack: Integer;
begin
  Result := False;
  repeat
    LChanged := False;
    for LLine in FMap.Lines do
    begin
      if (LLine.Flags and MCP_LINE_BLOCKING) <> 0 then
        Continue;
      LFront := SectorOfSide(LLine.FrontSide);
      LBack := SectorOfSide(LLine.BackSide);
      if (LFront = MCP_MAP_NONE) or (LBack = MCP_MAP_NONE) or (LFront = LBack) then
        Continue;
      if FReachable[LFront] and not FReachable[LBack] and CanCross(LFront, LBack) then
        LChanged := MarkReachable(LBack) or LChanged
      else if FReachable[LBack] and not FReachable[LFront] and CanCross(LBack, LFront) then
        LChanged := MarkReachable(LFront) or LChanged;
    end;
    Result := Result or LChanged;
  until not LChanged;
end;

function TMcpLevelReachability.LineTag(const ALine: TMcpMapLine): Integer;
begin
  if FProfile.ArgumentTags then
    Result := ALine.Arguments[0]
  else
    Result := ALine.Tag;
end;

function TMcpLevelReachability.TouchesReachable(const ALine: TMcpMapLine): Boolean;
var
  LFront: Integer;
  LBack: Integer;
begin
  LFront := SectorOfSide(ALine.FrontSide);
  LBack := SectorOfSide(ALine.BackSide);
  Result := ((LFront <> MCP_MAP_NONE) and FReachable[LFront]) or ((LBack <> MCP_MAP_NONE) and FReachable[LBack]);
end;

function TMcpLevelReachability.HasKey(AKey: Integer): Boolean;
begin
  Result := (AKey = MCP_KEY_NONE) or ((AKey <= High(FKeys)) and FKeys[AKey]);
end;

function TMcpLevelReachability.OpenTag(ATag: Integer): Boolean;
var
  LIndex: Integer;
begin
  Result := False;
  if ATag = 0 then
    Exit;
  for LIndex := 0 to High(FMap.Sectors) do
    if (FMap.Sectors[LIndex].Tag = ATag) and not FOpened[LIndex] then
    begin
      FOpened[LIndex] := True;
      Result := True;
    end;
end;

function TMcpLevelReachability.TeleportTo(ATarget: Integer): Boolean;
var
  LIndex: Integer;
begin
  Result := False;
  if ATarget = 0 then
    Exit;
  if FProfile.ArgumentTags then
  begin
    // Hexen: the destination is a thing with that thing id
    for LIndex := 0 to High(FMap.Things) do
      if FMap.Things[LIndex].Tid = ATarget then
        Result := MarkReachable(FThingSectors[LIndex]) or Result;
  end
  else
    for LIndex := 0 to High(FMap.Sectors) do
      if FMap.Sectors[LIndex].Tag = ATarget then
        Result := MarkReachable(LIndex) or Result;
end;

function TMcpLevelReachability.ActivateLines: Boolean;
var
  LIndex: Integer;
  LLine: TMcpMapLine;
  LTag: Integer;
  LBack: Integer;
begin
  Result := False;
  for LIndex := 0 to High(FMap.Lines) do
  begin
    LLine := FMap.Lines[LIndex];
    if FActivated[LIndex] or (LLine.Special = 0) or not TouchesReachable(LLine) then
      Continue;
    if not HasKey(TMcpGameProfiles.KeyOf(FProfile.LockedSpecials, LLine.Special)) then
      Continue;
    FActivated[LIndex] := True;
    Result := True;
    LTag := LineTag(LLine);
    if TMcpGameProfiles.Contains(FProfile.TeleportSpecials, LLine.Special) then
      TeleportTo(LTag)
    else if TMcpGameProfiles.Contains(FProfile.ManualSpecials, LLine.Special) and
      (not FProfile.ArgumentTags or (LTag = 0)) then
    begin
      LBack := SectorOfSide(LLine.BackSide);
      if LBack <> MCP_MAP_NONE then
        FOpened[LBack] := True;
    end
    else
      OpenTag(LTag);
  end;
end;

function TMcpLevelReachability.PickKeys: Boolean;
var
  LIndex: Integer;
  LKey: Integer;
begin
  Result := False;
  for LIndex := 0 to High(FMap.Things) do
  begin
    LKey := TMcpGameProfiles.KeyOf(FProfile.Keys, FMap.Things[LIndex].ThingType);
    if (LKey = MCP_KEY_NONE) or (FThingSectors[LIndex] = MCP_MAP_NONE) or not FReachable[FThingSectors[LIndex]] then
      Continue;
    if LKey > High(FKeys) then
      SetLength(FKeys, LKey + 1);
    if not FKeys[LKey] then
    begin
      FKeys[LKey] := True;
      Result := True;
    end;
  end;
end;

function TMcpLevelReachability.Walk: TMcpReachability;
var
  LIndex: Integer;
  LChanged: Boolean;
  LLine: TMcpMapLine;
  LKey: Integer;
begin
  Result := Default(TMcpReachability);
  Result.StartSector := MCP_MAP_NONE;
  SetLength(FReachable, Length(FMap.Sectors));
  SetLength(FOpened, Length(FMap.Sectors));
  SetLength(FActivated, Length(FMap.Lines));
  SetLength(FThingSectors, Length(FMap.Things));
  FKeys := nil;
  for LIndex := 0 to High(FMap.Things) do
    FThingSectors[LIndex] := FLocator.Locate(FMap.Things[LIndex].X, FMap.Things[LIndex].Y);
  for LIndex := 0 to High(FMap.Things) do
    if FMap.Things[LIndex].ThingType = PLAYER1_START then
    begin
      Result.StartSector := FThingSectors[LIndex];
      Break;
    end;

  for LLine in FMap.Lines do
    if TMcpGameProfiles.Contains(FProfile.ExitSpecials, LLine.Special) then
      Result.HasExit := True;
  if Result.StartSector = MCP_MAP_NONE then
  begin
    Result.Reachable := FReachable;
    Exit;
  end;

  MarkReachable(Result.StartSector);
  repeat
    LChanged := SpreadOverLines;
    LChanged := PickKeys or LChanged;
    LChanged := ActivateLines or LChanged;
  until not LChanged;

  Result.Reachable := FReachable;
  for LIndex := 0 to High(FReachable) do
    if FReachable[LIndex] then
      Inc(Result.ReachableCount);
  for LIndex := 0 to High(FMap.Lines) do
  begin
    LLine := FMap.Lines[LIndex];
    if not TouchesReachable(LLine) then
      Continue;
    if TMcpGameProfiles.Contains(FProfile.ExitSpecials, LLine.Special) then
      Result.ExitReachable := True;
    LKey := TMcpGameProfiles.KeyOf(FProfile.LockedSpecials, LLine.Special);
    if (LKey <> MCP_KEY_NONE) and not HasKey(LKey) then
      Result.LockedLines := Result.LockedLines + [LIndex];
  end;
  for LIndex := 0 to High(FMap.Things) do
    if (TMcpGameProfiles.KeyOf(FProfile.Keys, FMap.Things[LIndex].ThingType) <> MCP_KEY_NONE) and
      ((FThingSectors[LIndex] = MCP_MAP_NONE) or not FReachable[FThingSectors[LIndex]]) then
      Result.UnreachableKeys := Result.UnreachableKeys + [LIndex];
end;

end.
