{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the operations of level_edit on a map              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.LevelEditor;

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
  ///   Applies the operations of level_edit, one after the other, to a map read from its lumps:
  ///   add_thing, set_thing, remove_thing, set_sector, set_line and move_vertex. An index is the
  ///   one of the map as the previous operations left it. A mistake is an EMcpToolException that
  ///   starts with the operation ("operations[3]: ...") and leaves the map unchanged
  /// </summary>
  TMcpLevelEditor = class
  strict private
    class function RequireIndex(const AOperation: TJSONObject; ACount: Integer; const AWhat: string): Integer; static;
    class procedure SetThing(var AThing: TMcpMapThing; const AOperation: TJSONObject;
      const AProfile: TMcpGameProfile); static;
    class procedure SetSector(var ASector: TMcpMapSector; const AOperation: TJSONObject); static;
    class procedure SetSide(var AMap: TMcpLevelMap; ALine, ASide: Integer; const ADescription: TMcpSideDescription;
      const AName: string); static;
    class procedure CheckKeys(const AOperation: TJSONObject; const AAllowed: array of string); static;
    class procedure SetLine(var AMap: TMcpLevelMap; ALine: Integer; const AOperation: TJSONObject;
      const AProfile: TMcpGameProfile); static;
    class procedure ApplyOne(var AMap: TMcpLevelMap; const AOperation: TJSONObject;
      const AProfile: TMcpGameProfile); static;
  public
    /// <summary>
    ///   The map AMap after AOperations (a JSON array of objects with "op"); AProfile gives the
    ///   default flags of new things. True when a vertex moved (the geometry changed)
    /// </summary>
    class function Apply(var AMap: TMcpLevelMap; const AOperations: TJSONArray;
      const AProfile: TMcpGameProfile): Boolean; static;
  end;

implementation

uses
  System.Generics.Collections,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments,
  DelphiDoom.Mcp.LevelCheck.Types,
  DelphiDoom.Mcp.LevelDescriptionReader;

const
  OPERATION_ADD_THING = 'add_thing';
  OPERATION_SET_THING = 'set_thing';
  OPERATION_REMOVE_THING = 'remove_thing';
  OPERATION_SET_SECTOR = 'set_sector';
  OPERATION_SET_LINE = 'set_line';
  OPERATION_MOVE_VERTEX = 'move_vertex';
  COORDINATE_MINIMUM = -32768;
  COORDINATE_MAXIMUM = 32767;
  THING_FIELDS: array[0..10] of string = ('op', 'index', 'type', 'x', 'y', 'angle', 'flags', 'tid', 'z',
    'special', 'args');
  INDEX_FIELDS: array[0..1] of string = ('op', 'index');
  SECTOR_FIELDS: array[0..8] of string = ('op', 'index', 'floorHeight', 'ceilingHeight', 'floorTexture',
    'ceilingTexture', 'light', 'special', 'tag');
  LINE_FIELDS: array[0..7] of string = ('op', 'index', 'special', 'tag', 'args', 'flags', 'front', 'back');
  VERTEX_FIELDS: array[0..3] of string = ('op', 'index', 'x', 'y');

resourcestring
  SUnknownField = 'unknown field "%s": the operation takes %s';
  SWhere = 'operations[%d]: %s';
  SNotObject = 'an operation is an object with "op"';
  SUnknownOperation = 'unknown op "%s": use add_thing, set_thing, remove_thing, set_sector, set_line or move_vertex';
  SBadIndex = 'the map has %d %s: index must be from 0 to %d';
  SNoSide = 'line %d has no %s side';
  SThings = 'things';
  SSectors = 'sectors';
  SLines = 'lines';
  SVertices = 'vertices';
  SFront = 'front';
  SBack = 'back';
  SHexenOnly = '"%s" is for Hexen maps';
  SDoomOnly = '"%s" is for Doom maps: Hexen lines keep the tag in "args"';

{ TMcpLevelEditor }

class function TMcpLevelEditor.RequireIndex(const AOperation: TJSONObject; ACount: Integer;
  const AWhat: string): Integer;
begin
  if ACount = 0 then
    raise EMcpToolException.CreateFmt(SBadIndex, [ACount, AWhat, -1]);
  Result := TMcpArguments.OptionalInteger(AOperation, 'index', -1, -1, MaxInt);
  if (Result < 0) or (Result >= ACount) then
    raise EMcpToolException.CreateFmt(SBadIndex, [ACount, AWhat, ACount - 1]);
end;

class procedure TMcpLevelEditor.SetThing(var AThing: TMcpMapThing; const AOperation: TJSONObject;
  const AProfile: TMcpGameProfile);
var
  LArguments: TMcpSpecialArguments;
begin
  AThing.ThingType := TMcpArguments.OptionalInteger(AOperation, 'type', AThing.ThingType, 1, 32767);
  AThing.X := TMcpArguments.OptionalInteger(AOperation, 'x', AThing.X, COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
  AThing.Y := TMcpArguments.OptionalInteger(AOperation, 'y', AThing.Y, COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
  AThing.Angle := TMcpArguments.OptionalInteger(AOperation, 'angle', AThing.Angle, 0, 359);
  AThing.Flags := TMcpArguments.OptionalInteger(AOperation, 'flags', AThing.Flags, 0, $FFFF);
  if AProfile.Format <> TMcpLevelFormat.Hexen then
    Exit;
  AThing.Tid := TMcpArguments.OptionalInteger(AOperation, 'tid', AThing.Tid, 0, 32767);
  AThing.Z := TMcpArguments.OptionalInteger(AOperation, 'z', AThing.Z, COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
  AThing.Special := TMcpArguments.OptionalInteger(AOperation, 'special', AThing.Special, 0, 255);
  if TMcpLevelDescriptionReader.ReadArguments(AOperation, LArguments) then
    AThing.Arguments := LArguments;
end;

class procedure TMcpLevelEditor.SetSector(var ASector: TMcpMapSector; const AOperation: TJSONObject);
begin
  ASector.FloorHeight := TMcpArguments.OptionalInteger(AOperation, 'floorHeight', ASector.FloorHeight,
    COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
  ASector.CeilingHeight := TMcpArguments.OptionalInteger(AOperation, 'ceilingHeight', ASector.CeilingHeight,
    COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
  ASector.FloorTexture := TMcpArguments.OptionalString(AOperation, 'floorTexture', ASector.FloorTexture);
  ASector.CeilingTexture := TMcpArguments.OptionalString(AOperation, 'ceilingTexture', ASector.CeilingTexture);
  ASector.LightLevel := TMcpArguments.OptionalInteger(AOperation, 'light', ASector.LightLevel, 0, 255);
  ASector.Special := TMcpArguments.OptionalInteger(AOperation, 'special', ASector.Special, 0, $FFFF);
  ASector.Tag := TMcpArguments.OptionalInteger(AOperation, 'tag', ASector.Tag, 0, $FFFF);
end;

class procedure TMcpLevelEditor.SetSide(var AMap: TMcpLevelMap; ALine, ASide: Integer;
  const ADescription: TMcpSideDescription; const AName: string);
begin
  if not (ADescription.HasUpper or ADescription.HasMiddle or ADescription.HasLower or ADescription.HasOffsetX or
    ADescription.HasOffsetY) then
    Exit;
  if ASide = MCP_MAP_NONE then
    raise EMcpToolException.CreateFmt(SNoSide, [ALine, AName]);
  if ADescription.HasUpper then
    AMap.Sides[ASide].UpperTexture := ADescription.Upper;
  if ADescription.HasMiddle then
    AMap.Sides[ASide].MiddleTexture := ADescription.Middle;
  if ADescription.HasLower then
    AMap.Sides[ASide].LowerTexture := ADescription.Lower;
  if ADescription.HasOffsetX then
    AMap.Sides[ASide].OffsetX := ADescription.OffsetX;
  if ADescription.HasOffsetY then
    AMap.Sides[ASide].OffsetY := ADescription.OffsetY;
end;

class procedure TMcpLevelEditor.SetLine(var AMap: TMcpLevelMap; ALine: Integer; const AOperation: TJSONObject;
  const AProfile: TMcpGameProfile);
var
  LHexen: Boolean;
  LArguments: TMcpSpecialArguments;
  LFlags: Integer;
begin
  LHexen := AProfile.Format = TMcpLevelFormat.Hexen;
  if LHexen then
    AMap.Lines[ALine].Special := TMcpArguments.OptionalInteger(AOperation, 'special', AMap.Lines[ALine].Special, 0, 255)
  else
    AMap.Lines[ALine].Special := TMcpArguments.OptionalInteger(AOperation, 'special', AMap.Lines[ALine].Special, 0,
      $FFFF);
  if TMcpArguments.Has(AOperation, 'tag') and LHexen then
    raise EMcpToolException.CreateFmt(SDoomOnly, ['tag']);
  AMap.Lines[ALine].Tag := TMcpArguments.OptionalInteger(AOperation, 'tag', AMap.Lines[ALine].Tag, 0, $FFFF);
  if TMcpLevelDescriptionReader.ReadArguments(AOperation, LArguments) then
  begin
    if not LHexen then
      raise EMcpToolException.CreateFmt(SHexenOnly, ['args']);
    AMap.Lines[ALine].Arguments := LArguments;
  end;
  if TMcpArguments.Has(AOperation, 'flags') then
  begin
    LFlags := TMcpArguments.OptionalInteger(AOperation, 'flags', 0, 0, $FFFF);
    // the two-sided flag follows the sides of the line
    AMap.Lines[ALine].Flags := (LFlags and not MCP_LINE_TWO_SIDED) or (AMap.Lines[ALine].Flags and MCP_LINE_TWO_SIDED);
  end;
  SetSide(AMap, ALine, AMap.Lines[ALine].FrontSide, TMcpLevelDescriptionReader.ReadSide(AOperation, 'front'), SFront);
  SetSide(AMap, ALine, AMap.Lines[ALine].BackSide, TMcpLevelDescriptionReader.ReadSide(AOperation, 'back'), SBack);
end;

class procedure TMcpLevelEditor.CheckKeys(const AOperation: TJSONObject; const AAllowed: array of string);
var
  LPair: TJSONPair;
  LName: string;
  LKnown: Boolean;
begin
  // a misspelt field would be ignored without a word: it is refused
  for LPair in AOperation do
  begin
    LKnown := False;
    for LName in AAllowed do
      if LPair.JsonString.Value = LName then
        LKnown := True;
    if not LKnown then
      raise EMcpToolException.CreateFmt(SUnknownField, [LPair.JsonString.Value, string.Join(', ', AAllowed)]);
  end;
end;

class procedure TMcpLevelEditor.ApplyOne(var AMap: TMcpLevelMap; const AOperation: TJSONObject;
  const AProfile: TMcpGameProfile);
var
  LOperation: string;
  LIndex: Integer;
begin
  LOperation := TMcpArguments.RequireString(AOperation, 'op');
  if SameText(LOperation, OPERATION_ADD_THING) then
  begin
    CheckKeys(AOperation, THING_FIELDS);
    AMap.Things := AMap.Things + [TMcpLevelDescriptionReader.ReadThing(AOperation, AProfile)];
  end
  else if SameText(LOperation, OPERATION_SET_THING) then
  begin
    CheckKeys(AOperation, THING_FIELDS);
    SetThing(AMap.Things[RequireIndex(AOperation, Length(AMap.Things), SThings)], AOperation, AProfile);
  end
  else if SameText(LOperation, OPERATION_REMOVE_THING) then
  begin
    CheckKeys(AOperation, INDEX_FIELDS);
    Delete(AMap.Things, RequireIndex(AOperation, Length(AMap.Things), SThings), 1);
  end
  else if SameText(LOperation, OPERATION_SET_SECTOR) then
  begin
    CheckKeys(AOperation, SECTOR_FIELDS);
    SetSector(AMap.Sectors[RequireIndex(AOperation, Length(AMap.Sectors), SSectors)], AOperation);
  end
  else if SameText(LOperation, OPERATION_SET_LINE) then
  begin
    CheckKeys(AOperation, LINE_FIELDS);
    SetLine(AMap, RequireIndex(AOperation, Length(AMap.Lines), SLines), AOperation, AProfile);
  end
  else if SameText(LOperation, OPERATION_MOVE_VERTEX) then
  begin
    CheckKeys(AOperation, VERTEX_FIELDS);
    LIndex := RequireIndex(AOperation, Length(AMap.Vertices), SVertices);
    AMap.Vertices[LIndex].X := TMcpArguments.RequireInteger(AOperation, 'x', COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
    AMap.Vertices[LIndex].Y := TMcpArguments.RequireInteger(AOperation, 'y', COORDINATE_MINIMUM, COORDINATE_MAXIMUM);
  end
  else
    raise EMcpToolException.CreateFmt(SUnknownOperation, [LOperation]);
end;

class function TMcpLevelEditor.Apply(var AMap: TMcpLevelMap; const AOperations: TJSONArray;
  const AProfile: TMcpGameProfile): Boolean;
var
  LIndex: Integer;
  LResult: TMcpLevelMap;
begin
  Result := False;
  // the operations change a copy: a mistake leaves the map as it was
  LResult := AMap;
  LResult.Things := Copy(AMap.Things);
  LResult.Lines := Copy(AMap.Lines);
  LResult.Sides := Copy(AMap.Sides);
  LResult.Sectors := Copy(AMap.Sectors);
  LResult.Vertices := Copy(AMap.Vertices);
  if not Assigned(AOperations) then
    Exit;
  for LIndex := 0 to AOperations.Count - 1 do
    try
      if not (AOperations.Items[LIndex] is TJSONObject) then
        raise EMcpToolException.Create(SNotObject);
      if SameText(TMcpArguments.OptionalString(TJSONObject(AOperations.Items[LIndex]), 'op', ''),
        OPERATION_MOVE_VERTEX) then
        Result := True;
      ApplyOne(LResult, TJSONObject(AOperations.Items[LIndex]), AProfile);
    except
      on E: EMcpToolException do
        raise EMcpToolException.CreateFmt(SWhere, [LIndex, E.Message]);
    end;
  AMap := LResult;
end;

end.
