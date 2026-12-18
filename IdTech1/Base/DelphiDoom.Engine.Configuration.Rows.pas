{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rows of the table of the options, checked by kind  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Configuration.Rows;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Configuration.Intf,
  DelphiDoom.Configuration.ConfigurationTable.Intf, DelphiDoom.Configuration.ConfigurationValueAccess.Intf, DelphiDoom.Configuration.ConfigurationItem.Intf,
  DelphiDoom.Engine.Configuration.Defs.Types,
  DelphiDoom.Engine.Configuration.Locations.Intf;

type
  /// <summary>
  ///   Builds the table of the options from the rows of m_defs (issue #273): every row is checked against its
  ///   kind before it becomes an item of Framework\Base\Configuration. The compiler checks the type of the
  ///   variable against the field (m_defs is compiled with typed addresses); this class checks the field
  ///   against the kind of the row, so a row can not read or write its variable with another type
  /// </summary>
  TEngineConfigurationRows = class sealed
  strict private
    class function VariableOf(const ARow: default_t; out ALocation: Pointer): Boolean; static;
  public
    /// <summary>The rows, in their order, then the extra keys</summary>
    /// <param name="ARows">The rows of m_defs</param>
    /// <param name="AExtraKeys">The integer keys that only one game has, after the rows</param>
    /// <param name="ALocations">The variables of the rows that depend on the renderer</param>
    /// <remarks>
    ///   Raises EArgumentNilException if ALocations is nil, EEngineConfigurationException if a row has no
    ///   variable, more than one, a variable of another kind (in its field or from the renderer), a group has a
    ///   variable, or a variable of the renderer has no row to take it
    /// </remarks>
    class function Build(const ARows: array of default_t; const AExtraKeys: array of TEngineConfigurationExtraKey;
      const ALocations: IEngineConfigurationLocations): IConfigurationTable; static;
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.Configuration.Types,
  DelphiDoom.Configuration.Factory,
  DelphiDoom.Engine.Configuration.Locations.Types,
  DelphiDoom.Engine.Configuration.Global;

const
  SLocationsIsNil = 'TEngineConfigurationRows: the locations of the renderer are nil';
  SVariableTwice = 'TEngineConfigurationRows: the renderer gives two variables to the row "%s"';
  SRowWithoutVariable = 'TEngineConfigurationRows: the row "%s" has no variable';
  SVariableWithoutRow = 'TEngineConfigurationRows: %d variables of the renderer have no row';
  STwoFields = 'TEngineConfigurationRows: the row "%s" has more than one variable';
  SGroupWithVariable = 'TEngineConfigurationRows: the group "%s" has a variable';
  SWrongField = 'TEngineConfigurationRows: the row "%s" is of kind %s but its variable is of kind %s';
  SExtraKeyIsNil = 'TEngineConfigurationRows: the extra key "%s" has no variable';
  KIND_NAMES: array[ttype_t] of string = ('tString', 'tInteger', 'tBoolean', 'tGroup');
  KINDS: array[ttype_t] of TConfigurationItemKind = (cikString, cikInteger, cikBoolean, cikGroup);

{ TEngineConfigurationRows }

class function TEngineConfigurationRows.VariableOf(const ARow: default_t; out ALocation: Pointer): Boolean;
var
  LCount: Integer;
  LKind: ttype_t;
begin
  LCount := 0;
  LKind := tGroup;
  ALocation := nil;
  if Assigned(ARow.integerlocation) then
  begin
    Inc(LCount);
    LKind := tInteger;
    ALocation := ARow.integerlocation;
  end;
  if Assigned(ARow.cardinallocation) then
  begin
    Inc(LCount);
    LKind := tInteger;
    ALocation := ARow.cardinallocation;
  end;
  if Assigned(ARow.booleanlocation) then
  begin
    Inc(LCount);
    LKind := tBoolean;
    ALocation := ARow.booleanlocation;
  end;
  if Assigned(ARow.stringlocation) then
  begin
    Inc(LCount);
    LKind := tString;
    ALocation := ARow.stringlocation;
  end;
  if LCount > 1 then
    raise EEngineConfigurationException.CreateFmt(STwoFields, [ARow.name]);
  Result := LCount = 1;
  if ARow._type = tGroup then
  begin
    if Result then
      raise EEngineConfigurationException.CreateFmt(SGroupWithVariable, [ARow.name]);
  end
  else if Result and (LKind <> ARow._type) then
    raise EEngineConfigurationException.CreateFmt(SWrongField,
      [ARow.name, KIND_NAMES[ARow._type], KIND_NAMES[LKind]]);
end;

class function TEngineConfigurationRows.Build(const ARows: array of default_t;
  const AExtraKeys: array of TEngineConfigurationExtraKey;
  const ALocations: IEngineConfigurationLocations): IConfigurationTable;
var
  LItems: TArray<IConfigurationItem>;
  LIndex: Integer;
  LDefaults: TConfigurationDefaults;
  LAccess: IConfigurationValueAccess;
  LVariables: TDictionary<string, TEngineConfigurationLocation>;
  LVariable: TEngineConfigurationLocation;
  LLocation: Pointer;
  LTaken: Integer;
begin
  if not Assigned(ALocations) then
    raise EArgumentNilException.Create(SLocationsIsNil);
  SetLength(LItems, Length(ARows) + Length(AExtraKeys));
  for LIndex := 0 to High(AExtraKeys) do
  begin
    if not Assigned(AExtraKeys[LIndex].Location) then
      raise EEngineConfigurationException.CreateFmt(SExtraKeyIsNil, [AExtraKeys[LIndex].Name]);
    LDefaults := Default(TConfigurationDefaults);
    LDefaults.IntegerValue := AExtraKeys[LIndex].DefaultValue;
    LItems[Length(ARows) + LIndex] := TConfigurationFactory.CreateItem(AExtraKeys[LIndex].Name, cikInteger,
      DFS_NEVER, LDefaults, TEngineConfigurationGlobal.Create(AExtraKeys[LIndex].Location));
  end;
  LVariables := TDictionary<string, TEngineConfigurationLocation>.Create;
  try
    for LVariable in ALocations.Locations do
    begin
      if LVariables.ContainsKey(LVariable.Name) then
        raise EEngineConfigurationException.CreateFmt(SVariableTwice, [LVariable.Name]);
      LVariables.Add(LVariable.Name, LVariable);
    end;
    LTaken := 0;
    for LIndex := 0 to High(ARows) do
    begin
      LDefaults.StringValue := ARows[LIndex].defaultsvalue;
      LDefaults.IntegerValue := ARows[LIndex].defaultivalue;
      LDefaults.BooleanValue := ARows[LIndex].defaultbvalue;
      LAccess := nil;
      if not VariableOf(ARows[LIndex], LLocation) and (ARows[LIndex]._type <> tGroup) then
      begin
        if not LVariables.TryGetValue(ARows[LIndex].name, LVariable) then
          raise EEngineConfigurationException.CreateFmt(SRowWithoutVariable, [ARows[LIndex].name]);
        if LVariable.Kind <> ARows[LIndex]._type then
          raise EEngineConfigurationException.CreateFmt(SWrongField,
            [ARows[LIndex].name, KIND_NAMES[ARows[LIndex]._type], KIND_NAMES[LVariable.Kind]]);
        LLocation := LVariable.Location;
        Inc(LTaken);
      end;
      if ARows[LIndex]._type <> tGroup then
        LAccess := TEngineConfigurationGlobal.Create(LLocation);
      LItems[LIndex] := TConfigurationFactory.CreateItem(ARows[LIndex].name, KINDS[ARows[LIndex]._type],
        ARows[LIndex].setable, LDefaults, LAccess);
    end;
    if LTaken <> LVariables.Count then
      raise EEngineConfigurationException.CreateFmt(SVariableWithoutRow, [LVariables.Count - LTaken]);
  finally
    LVariables.Free;
  end;
  Result := TConfigurationFactory.CreateTable(LItems);
end;

end.
