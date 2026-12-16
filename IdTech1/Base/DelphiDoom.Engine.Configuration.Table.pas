{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the table of the options as rows of Framework\Base\Configuration }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Configuration.Table;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Configuration.Intf,
  DelphiDoom.Engine.Configuration.Locations.Intf;

type
  /// <summary>
  ///   Builds the table of the options from the data of m_defs (the array defaults: name,
  ///   pointer to the global, who can change it, values it starts with, kind), in its order.
  ///   The array stays the declaration of the options of each game; after the build only the
  ///   rows are read and written (the force no longer moves the pointers of the array).
  ///   The rows with a nil location take their variable from the renderer of the program
  /// </summary>
  TEngineConfigurationTable = class sealed
  strict private type
    TExtraKey = record
      Name: string;
      Location: PInteger;
      DefaultValue: Integer;
    end;
  strict private
    class var FExtraKeys: TArray<TExtraKey>;
  public
    /// <summary>
    ///   A key that only one game has (Radix: afterburner, plasma bomb): an integer row that
    ///   Build puts after the rows of m_defs, so the file of the other games does not change.
    ///   The unit of the game that owns the variable calls it from its initialization, as the
    ///   table is built before the game is composed
    /// </summary>
    /// <remarks>Raises EArgumentNilException if ALocation is nil</remarks>
    class procedure RegisterExtraKey(const AName: string; ALocation: PInteger; ADefaultValue: Integer); static;
    /// <summary>The rows of m_defs, in their order, then the extra keys</summary>
    /// <param name="ALocations">The variables of the rows that depend on the renderer</param>
    /// <remarks>
    ///   Raises EArgumentNilException if ALocations is nil, EEngineConfigurationException if a row has
    ///   no variable or a variable has no row to take it
    /// </remarks>
    class function Build(const ALocations: IEngineConfigurationLocations): IConfigurationTable; static;
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.Configuration.Types,
  DelphiDoom.Configuration.Factory,
  DelphiDoom.Engine.Configuration.Locations.Types,
  DelphiDoom.Engine.Configuration.Global,
  m_defs;

const
  SLocationIsNil = 'TEngineConfigurationTable: the location of the key "%s" is nil';
  SLocationsIsNil = 'TEngineConfigurationTable: the locations of the renderer are nil';
  SVariableTwice = 'TEngineConfigurationTable: the renderer gives two variables to the row "%s"';
  SRowWithoutVariable = 'TEngineConfigurationTable: the row "%s" has no variable';
  SVariableWithoutRow = 'TEngineConfigurationTable: %d variables of the renderer have no row';

{ TEngineConfigurationTable }

class procedure TEngineConfigurationTable.RegisterExtraKey(const AName: string; ALocation: PInteger;
  ADefaultValue: Integer);
var
  LKey: TExtraKey;
begin
  if not Assigned(ALocation) then
    raise EArgumentNilException.CreateFmt(SLocationIsNil, [AName]);
  LKey.Name := AName;
  LKey.Location := ALocation;
  LKey.DefaultValue := ADefaultValue;
  FExtraKeys := FExtraKeys + [LKey];
end;

class function TEngineConfigurationTable.Build(
  const ALocations: IEngineConfigurationLocations): IConfigurationTable;
const
  KINDS: array[ttype_t] of TConfigurationItemKind = (cikString, cikInteger, cikBoolean, cikGroup);
var
  LItems: TArray<IConfigurationItem>;
  LIndex: Integer;
  LDefaults: TConfigurationDefaults;
  LAccess: IConfigurationValueAccess;
  LVariables: TDictionary<string, Pointer>;
  LVariable: TEngineConfigurationLocation;
  LLocation: Pointer;
  LTaken: Integer;
begin
  if not Assigned(ALocations) then
    raise EArgumentNilException.Create(SLocationsIsNil);
  SetLength(LItems, NUMDEFAULTS + Length(FExtraKeys));
  for LIndex := 0 to High(FExtraKeys) do
  begin
    LDefaults := Default(TConfigurationDefaults);
    LDefaults.IntegerValue := FExtraKeys[LIndex].DefaultValue;
    LItems[NUMDEFAULTS + LIndex] := TConfigurationFactory.CreateItem(FExtraKeys[LIndex].Name, cikInteger,
      DFS_NEVER, LDefaults, TEngineConfigurationGlobal.Create(FExtraKeys[LIndex].Location));
  end;
  LVariables := TDictionary<string, Pointer>.Create;
  try
    for LVariable in ALocations.Locations do
    begin
      if LVariables.ContainsKey(LVariable.Name) then
        raise EEngineConfigurationException.CreateFmt(SVariableTwice, [LVariable.Name]);
      LVariables.Add(LVariable.Name, LVariable.Location);
    end;
    LTaken := 0;
    for LIndex := 0 to NUMDEFAULTS - 1 do
    begin
      LDefaults.StringValue := defaults[LIndex].defaultsvalue;
      LDefaults.IntegerValue := defaults[LIndex].defaultivalue;
      LDefaults.BooleanValue := defaults[LIndex].defaultbvalue;
      if defaults[LIndex]._type = tGroup then
        LAccess := nil
      else
      begin
        LLocation := defaults[LIndex].location;
        if not Assigned(LLocation) then
        begin
          if not LVariables.TryGetValue(defaults[LIndex].name, LLocation) then
            raise EEngineConfigurationException.CreateFmt(SRowWithoutVariable, [defaults[LIndex].name]);
          Inc(LTaken);
        end;
        LAccess := TEngineConfigurationGlobal.Create(LLocation);
      end;
      LItems[LIndex] := TConfigurationFactory.CreateItem(defaults[LIndex].name,
        KINDS[defaults[LIndex]._type], defaults[LIndex].setable, LDefaults, LAccess);
    end;
    if LTaken <> LVariables.Count then
      raise EEngineConfigurationException.CreateFmt(SVariableWithoutRow, [LVariables.Count - LTaken]);
  finally
    LVariables.Free;
  end;
  Result := TConfigurationFactory.CreateTable(LItems);
end;

end.
