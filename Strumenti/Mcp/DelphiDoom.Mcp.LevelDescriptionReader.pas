{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the JSON of level_create to a level description    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.LevelDescriptionReader;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.LevelMap.Types,
  DelphiDoom.Mcp.GameProfile.Types,
  DelphiDoom.Mcp.LevelDescription.Types;

type
  /// <summary>
  ///   Reads the arguments of level_create (game, defaults, sectors, lines, things, behavior)
  ///   into a TMcpLevelDescription. Every mistake is an EMcpToolException whose message starts
  ///   with where it is ("sectors[2].points[1]: ...")
  /// </summary>
  TMcpLevelDescriptionReader = class
  strict private
    type
      TRoomDefaults = record
        Wall: string;
        Floor: string;
        Ceiling: string;
        Light: Integer;
        FloorHeight: Integer;
        CeilingHeight: Integer;
      end;
  strict private
    class function ReadDefaults(const AArguments: TJSONObject; const AProfile: TMcpGameProfile): TRoomDefaults; static;
    class function ReadPoint(const AValue: TJSONValue; const AWhere: string): TMcpPoint; static;
    class function ReadRoom(const AValue: TJSONValue; AIndex: Integer;
      const ADefaults: TRoomDefaults): TMcpRoomDescription; static;
    class function ReadLine(const AValue: TJSONValue; const AProfile: TMcpGameProfile): TMcpLineDescription; static;
    class function RequireTexture(const AObject: TJSONObject; const AName, ADefault, AWhat: string): string; static;
  public
    /// <summary>A thing of the description: type, x, y and the optional fields, with the defaults of AProfile</summary>
    class function ReadThing(const AValue: TJSONValue; const AProfile: TMcpGameProfile): TMcpMapThing; static;
    /// <summary>The side AName ("front", "back") of a line: upper, middle, lower, offsetX, offsetY</summary>
    class function ReadSide(const AObject: TJSONObject; const AName: string): TMcpSideDescription; static;
    /// <summary>The "args" array of AObject (at most 5 bytes); False when it is not there</summary>
    class function ReadArguments(const AObject: TJSONObject; out AArguments: TMcpSpecialArguments): Boolean; static;
    /// <summary>The description in the arguments of level_create</summary>
    class function Read(const AArguments: TJSONObject): TMcpLevelDescription; static;
    /// <summary>The BEHAVIOR of a Hexen map without scripts: header, empty script table, no strings</summary>
    class function EmptyBehavior: TBytes; static;
  end;

implementation

uses
  System.Generics.Collections,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments,
  DelphiDoom.Mcp.LumpData,
  DelphiDoom.Mcp.LevelCheck.Types,
  DelphiDoom.Mcp.GameProfiles;

const
  COORDINATE_MINIMUM = -32768;
  COORDINATE_MAXIMUM = 32767;
  DEFAULT_LIGHT = 160;
  DEFAULT_FLOOR_HEIGHT = 0;
  DEFAULT_CEILING_HEIGHT = 128;
  // ML_REPEAT_SPECIAL and the SPAC bits of the Hexen line flags (p_spec of Hexen)
  HEXEN_REPEAT_FLAG = $200;
  HEXEN_ACTIVATION_SHIFT = 10;
  HEXEN_ACTIVATIONS: array[0..5] of string = ('cross', 'use', 'monster', 'impact', 'push', 'pcross');
  HEXEN_THING_FIELDS: array[0..3] of string = ('tid', 'z', 'special', 'args');
  // a BEHAVIOR lump is a few KB: the limit of a lump of wad_create is plenty
  MAX_BEHAVIOR_BYTES = MCP_MAX_WRITE_BYTES;

resourcestring
  SWhere = '%s: %s';
  SNoSectors = 'The argument "sectors" is required: at least one room with its points';
  SNotObject = 'it must be an object';
  SBadPoint = 'a point is [x, y] or {"x": x, "y": y} with integers from -32768 to 32767';
  STooFewPoints = 'a room needs at least 3 points, it has %d';
  SNoTexture = 'no %s texture: give "%s" here or in "defaults"';
  STooManyArguments = 'a special has at most 5 arguments';
  SHexenOnly = '"%s" is for Hexen maps (game hexen)';
  SBadActivation = 'unknown activation "%s": use cross, use, monster, impact, push or pcross';
  SNoLineTag = 'Hexen lines have no tag: the tag of a special is in "args"';

{ TMcpLevelDescriptionReader }

class function TMcpLevelDescriptionReader.EmptyBehavior: TBytes;
begin
  // "ACS\0", the offset of the script table (8), no scripts, no strings: TAcsBehavior.TryReadTable of
  // IdTech1\Acs accepts a table of zero scripts and then reads no strings
  Result := TBytes.Create(Ord('A'), Ord('C'), Ord('S'), 0, 8, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
end;

class function TMcpLevelDescriptionReader.RequireTexture(const AObject: TJSONObject;
  const AName, ADefault, AWhat: string): string;
begin
  Result := TMcpArguments.OptionalString(AObject, AName, ADefault);
  if Result = '' then
    raise EMcpToolException.CreateFmt(SNoTexture, [AWhat, AName]);
end;

class function TMcpLevelDescriptionReader.ReadDefaults(const AArguments: TJSONObject;
  const AProfile: TMcpGameProfile): TRoomDefaults;
var
  LDefaults: TJSONObject;
begin
  LDefaults := TMcpArguments.OptionalObject(AArguments, 'defaults');
  Result.Wall := TMcpArguments.OptionalString(LDefaults, 'wall', AProfile.DefaultWall);
  Result.Floor := TMcpArguments.OptionalString(LDefaults, 'floorTexture', AProfile.DefaultFloor);
  Result.Ceiling := TMcpArguments.OptionalString(LDefaults, 'ceilingTexture', AProfile.DefaultCeiling);
  Result.Light := TMcpArguments.OptionalInteger(LDefaults, 'light', DEFAULT_LIGHT, 0, 255);
  Result.FloorHeight := TMcpArguments.OptionalInteger(LDefaults, 'floorHeight', DEFAULT_FLOOR_HEIGHT,
    COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
  Result.CeilingHeight := TMcpArguments.OptionalInteger(LDefaults, 'ceilingHeight', DEFAULT_CEILING_HEIGHT,
    COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
end;

class function TMcpLevelDescriptionReader.ReadPoint(const AValue: TJSONValue; const AWhere: string): TMcpPoint;
var
  LArray: TJSONArray;
begin
  try
    if AValue is TJSONArray then
    begin
      LArray := TJSONArray(AValue);
      if LArray.Count <> 2 then
        raise EMcpToolException.Create(SBadPoint);
      Result.X := TMcpArguments.IntegerValue(LArray.Items[0], 'x', COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
      Result.Y := TMcpArguments.IntegerValue(LArray.Items[1], 'y', COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
    end
    else if AValue is TJSONObject then
    begin
      Result.X := TMcpArguments.RequireInteger(TJSONObject(AValue), 'x', COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
      Result.Y := TMcpArguments.RequireInteger(TJSONObject(AValue), 'y', COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
    end
    else
      raise EMcpToolException.Create(SBadPoint);
  except
    on E: EMcpToolException do
      raise EMcpToolException.CreateFmt(SWhere, [AWhere, E.Message]);
  end;
end;

class function TMcpLevelDescriptionReader.ReadRoom(const AValue: TJSONValue; AIndex: Integer;
  const ADefaults: TRoomDefaults): TMcpRoomDescription;
var
  LRoom: TJSONObject;
  LPoints: TJSONArray;
  LPoint: Integer;
  LCount: Integer;
  LWhere: string;
begin
  LWhere := Format('sectors[%d]', [AIndex]);
  if not (AValue is TJSONObject) then
    raise EMcpToolException.CreateFmt(SWhere, [LWhere, SNotObject]);
  LRoom := TJSONObject(AValue);
  Result := Default(TMcpRoomDescription);
  try
    LPoints := TMcpArguments.OptionalArray(LRoom, 'points');
    LCount := 0;
    if Assigned(LPoints) then
      LCount := LPoints.Count;
    if LCount < 3 then
      raise EMcpToolException.CreateFmt(STooFewPoints, [LCount]);
    Result.Id := TMcpArguments.OptionalString(LRoom, 'id', IntToStr(AIndex));
    Result.Void := TMcpArguments.OptionalBoolean(LRoom, 'void', False);
    if not Result.Void then
    begin
      Result.WallTexture := RequireTexture(LRoom, 'wall', ADefaults.Wall, 'wall');
      Result.Sector.FloorTexture := RequireTexture(LRoom, 'floorTexture', ADefaults.Floor, 'floor');
      Result.Sector.CeilingTexture := RequireTexture(LRoom, 'ceilingTexture', ADefaults.Ceiling, 'ceiling');
      Result.Sector.FloorHeight := TMcpArguments.OptionalInteger(LRoom, 'floorHeight', ADefaults.FloorHeight,
        COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
      Result.Sector.CeilingHeight := TMcpArguments.OptionalInteger(LRoom, 'ceilingHeight',
        ADefaults.CeilingHeight, COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
      Result.Sector.LightLevel := TMcpArguments.OptionalInteger(LRoom, 'light', ADefaults.Light, 0, 255);
      Result.Sector.Special := TMcpArguments.OptionalInteger(LRoom, 'special', 0, 0, $FFFF);
      Result.Sector.Tag := TMcpArguments.OptionalInteger(LRoom, 'tag', 0, 0, $FFFF);
    end;
  except
    on E: EMcpToolException do
      raise EMcpToolException.CreateFmt(SWhere, [LWhere, E.Message]);
  end;
  SetLength(Result.Points, LCount);
  for LPoint := 0 to LCount - 1 do
    Result.Points[LPoint] := ReadPoint(LPoints.Items[LPoint], Format('%s.points[%d]', [LWhere, LPoint]));
end;

class function TMcpLevelDescriptionReader.ReadSide(const AObject: TJSONObject;
  const AName: string): TMcpSideDescription;
var
  LSide: TJSONObject;
begin
  Result := Default(TMcpSideDescription);
  LSide := TMcpArguments.OptionalObject(AObject, AName);
  if not Assigned(LSide) then
    Exit;
  Result.HasUpper := TMcpArguments.Has(LSide, 'upper');
  Result.Upper := TMcpArguments.OptionalString(LSide, 'upper', MCP_NO_TEXTURE);
  Result.HasMiddle := TMcpArguments.Has(LSide, 'middle');
  Result.Middle := TMcpArguments.OptionalString(LSide, 'middle', MCP_NO_TEXTURE);
  Result.HasLower := TMcpArguments.Has(LSide, 'lower');
  Result.Lower := TMcpArguments.OptionalString(LSide, 'lower', MCP_NO_TEXTURE);
  Result.HasOffsetX := TMcpArguments.Has(LSide, 'offsetX');
  Result.OffsetX := TMcpArguments.OptionalInteger(LSide, 'offsetX', 0, COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
  Result.HasOffsetY := TMcpArguments.Has(LSide, 'offsetY');
  Result.OffsetY := TMcpArguments.OptionalInteger(LSide, 'offsetY', 0, COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
end;

class function TMcpLevelDescriptionReader.ReadArguments(const AObject: TJSONObject;
  out AArguments: TMcpSpecialArguments): Boolean;
var
  LArray: TJSONArray;
  LIndex: Integer;
begin
  FillChar(AArguments, SizeOf(AArguments), 0);
  LArray := TMcpArguments.OptionalArray(AObject, 'args');
  Result := Assigned(LArray);
  if not Result then
    Exit;
  if LArray.Count > MCP_SPECIAL_ARGUMENTS then
    raise EMcpToolException.Create(STooManyArguments);
  for LIndex := 0 to LArray.Count - 1 do
    AArguments[LIndex] := TMcpArguments.IntegerValue(LArray.Items[LIndex], Format('args[%d]', [LIndex]), 0, 255);
end;

class function TMcpLevelDescriptionReader.ReadLine(const AValue: TJSONValue;
  const AProfile: TMcpGameProfile): TMcpLineDescription;
var
  LLine: TJSONObject;
  LActivation: string;
  LIndex: Integer;
  LFound: Boolean;
  LHexen: Boolean;
begin
  if not (AValue is TJSONObject) then
    raise EMcpToolException.Create(SNotObject);
  LLine := TJSONObject(AValue);
  LHexen := AProfile.Format = TMcpLevelFormat.Hexen;
  Result := Default(TMcpLineDescription);
  Result.StartPoint := ReadPoint(LLine.GetValue('from'), 'from');
  Result.EndPoint := ReadPoint(LLine.GetValue('to'), 'to');
  Result.HasSpecial := TMcpArguments.Has(LLine, 'special');
  if LHexen then
    Result.Special := TMcpArguments.OptionalInteger(LLine, 'special', 0, 0, 255)
  else
    Result.Special := TMcpArguments.OptionalInteger(LLine, 'special', 0, 0, $FFFF);
  Result.HasTag := TMcpArguments.Has(LLine, 'tag');
  Result.Tag := TMcpArguments.OptionalInteger(LLine, 'tag', 0, 0, $FFFF);
  if Result.HasTag and LHexen then
    raise EMcpToolException.Create(SNoLineTag);
  Result.HasArguments := ReadArguments(LLine, Result.Arguments);
  if Result.HasArguments and not LHexen then
    raise EMcpToolException.CreateFmt(SHexenOnly, ['args']);
  Result.HasFlags := TMcpArguments.Has(LLine, 'flags');
  Result.Flags := TMcpArguments.OptionalInteger(LLine, 'flags', 0, 0, $FFFF);
  if TMcpArguments.Has(LLine, 'activation') or TMcpArguments.Has(LLine, 'repeat') then
  begin
    if not LHexen then
      raise EMcpToolException.CreateFmt(SHexenOnly, ['activation']);
    LActivation := TMcpArguments.OptionalString(LLine, 'activation', HEXEN_ACTIVATIONS[0]);
    LFound := False;
    for LIndex := 0 to High(HEXEN_ACTIVATIONS) do
      if SameText(HEXEN_ACTIVATIONS[LIndex], LActivation) then
      begin
        Result.Flags := Result.Flags or (LIndex shl HEXEN_ACTIVATION_SHIFT);
        LFound := True;
      end;
    if not LFound then
      raise EMcpToolException.CreateFmt(SBadActivation, [LActivation]);
    if TMcpArguments.OptionalBoolean(LLine, 'repeat', False) then
      Result.Flags := Result.Flags or HEXEN_REPEAT_FLAG;
    Result.HasFlags := True;
  end;
  Result.Front := ReadSide(LLine, 'front');
  Result.Back := ReadSide(LLine, 'back');
end;

class function TMcpLevelDescriptionReader.ReadThing(const AValue: TJSONValue;
  const AProfile: TMcpGameProfile): TMcpMapThing;
var
  LThing: TJSONObject;
  LHexen: Boolean;
  LName: string;
begin
  if not (AValue is TJSONObject) then
    raise EMcpToolException.Create(SNotObject);
  LThing := TJSONObject(AValue);
  LHexen := AProfile.Format = TMcpLevelFormat.Hexen;
  Result := Default(TMcpMapThing);
  Result.ThingType := TMcpArguments.RequireInteger(LThing, 'type', 1, 32767);
  Result.X := TMcpArguments.RequireInteger(LThing, 'x', COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
  Result.Y := TMcpArguments.RequireInteger(LThing, 'y', COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
  Result.Angle := TMcpArguments.OptionalInteger(LThing, 'angle', 0, 0, 359);
  Result.Flags := TMcpArguments.OptionalInteger(LThing, 'flags', AProfile.DefaultThingFlags, 0, $FFFF);
  if not LHexen then
    for LName in HEXEN_THING_FIELDS do
      if TMcpArguments.Has(LThing, LName) then
        raise EMcpToolException.CreateFmt(SHexenOnly, [LName]);
  Result.Tid := TMcpArguments.OptionalInteger(LThing, 'tid', 0, 0, 32767);
  Result.Z := TMcpArguments.OptionalInteger(LThing, 'z', 0, COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
  Result.Special := TMcpArguments.OptionalInteger(LThing, 'special', 0, 0, 255);
  ReadArguments(LThing, Result.Arguments);
end;

class function TMcpLevelDescriptionReader.Read(const AArguments: TJSONObject): TMcpLevelDescription;
var
  LDefaults: TRoomDefaults;
  LArray: TJSONArray;
  LIndex: Integer;
  LBehavior: TJSONObject;
begin
  Result := Default(TMcpLevelDescription);
  Result.Profile := TMcpGameProfiles.Find(TMcpArguments.OptionalString(AArguments, 'game', 'doom'));
  LDefaults := ReadDefaults(AArguments, Result.Profile);

  LArray := TMcpArguments.OptionalArray(AArguments, 'sectors');
  if not Assigned(LArray) or (LArray.Count = 0) then
    raise EMcpToolException.Create(SNoSectors);
  SetLength(Result.Rooms, LArray.Count);
  for LIndex := 0 to LArray.Count - 1 do
    Result.Rooms[LIndex] := ReadRoom(LArray.Items[LIndex], LIndex, LDefaults);

  LArray := TMcpArguments.OptionalArray(AArguments, 'lines');
  if Assigned(LArray) then
  begin
    SetLength(Result.Lines, LArray.Count);
    for LIndex := 0 to LArray.Count - 1 do
      try
        Result.Lines[LIndex] := ReadLine(LArray.Items[LIndex], Result.Profile);
      except
        on E: EMcpToolException do
          raise EMcpToolException.CreateFmt(SWhere, [Format('lines[%d]', [LIndex]), E.Message]);
      end;
  end;

  LArray := TMcpArguments.OptionalArray(AArguments, 'things');
  if Assigned(LArray) then
  begin
    SetLength(Result.Things, LArray.Count);
    for LIndex := 0 to LArray.Count - 1 do
      try
        Result.Things[LIndex] := ReadThing(LArray.Items[LIndex], Result.Profile);
      except
        on E: EMcpToolException do
          raise EMcpToolException.CreateFmt(SWhere, [Format('things[%d]', [LIndex]), E.Message]);
      end;
  end;

  LBehavior := TMcpArguments.OptionalObject(AArguments, 'behavior');
  if Result.Profile.Format = TMcpLevelFormat.Hexen then
  begin
    Result.Behavior := EmptyBehavior;
    if Assigned(LBehavior) then
      try
        Result.Behavior := TMcpLumpData.Decode(LBehavior, MAX_BEHAVIOR_BYTES);
      except
        on E: EMcpToolException do
          raise EMcpToolException.CreateFmt(SWhere, ['behavior', E.Message]);
      end;
  end
  else if Assigned(LBehavior) then
    raise EMcpToolException.CreateFmt(SHexenOnly, ['behavior']);
end;

end.
