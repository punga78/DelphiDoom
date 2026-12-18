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
  DelphiDoom.Configuration.ConfigurationTable.Intf,
  DelphiDoom.Engine.Configuration.Defs.Types,
  DelphiDoom.Engine.Configuration.Locations.Intf;

type
  /// <summary>
  ///   Builds the table of the options from the data of m_defs (the array defaults: name,
  ///   typed pointer to the global, who can change it, values it starts with, kind), in its order.
  ///   The array stays the declaration of the options of each game; after the build only the
  ///   rows are read and written (the force no longer moves the pointers of the array).
  ///   The rows without a variable take it from the renderer of the program; every row is checked
  ///   against its kind by TEngineConfigurationRows (issue #273)
  /// </summary>
  TEngineConfigurationTable = class sealed
  strict private
    class var FExtraKeys: TArray<TEngineConfigurationExtraKey>;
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
    ///   no variable, a variable of another kind, or a variable has no row to take it
    /// </remarks>
    class function Build(const ALocations: IEngineConfigurationLocations): IConfigurationTable; static;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Engine.Configuration.Rows,
  m_defs;

const
  SLocationIsNil = 'TEngineConfigurationTable: the location of the key "%s" is nil';

{ TEngineConfigurationTable }

class procedure TEngineConfigurationTable.RegisterExtraKey(const AName: string; ALocation: PInteger;
  ADefaultValue: Integer);
var
  LKey: TEngineConfigurationExtraKey;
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
begin
  Result := TEngineConfigurationRows.Build(defaults, FExtraKeys, ALocations);
end;

end.
