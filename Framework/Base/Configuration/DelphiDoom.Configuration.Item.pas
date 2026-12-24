{******************************************************************************}
{                                                                              }
{  DelphiDoom: configuration library - a row of the table of the options       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Configuration.Item;

interface

uses
  DelphiDoom.Configuration.Types,
  DelphiDoom.Configuration.Intf,
  DelphiDoom.Configuration.ConfigurationValueAccess.Intf, DelphiDoom.Configuration.ConfigurationItem.Intf;

type
  /// <summary>
  ///   A row of the table of the options: the default_t of m_defs without the pointers. The
  ///   variable is reached through an IConfigurationValueAccess; a forced row keeps the value
  ///   seen by the file and the console in its defaults, as the old row did when its pointer was
  ///   moved to its own default
  /// </summary>
  TConfigurationItem = class sealed(TInterfacedObject, IConfigurationItem)
  strict private
    FName: string;
    FKind: TConfigurationItemKind;
    FSetable: Byte;
    FDefaults: TConfigurationDefaults;
    FAccess: IConfigurationValueAccess;
    FForced: Boolean;
    procedure CheckKind(AKind: TConfigurationItemKind);
  public
    /// <summary>
    ///   Creates a row that is not forced, with the given name, kind, permissions, defaults and variable.
    /// </summary>
    /// <param name="AAccess">The variable of the row; nil only for a group</param>
    /// <remarks>Raises EArgumentNilException when a row that is not a group has no access</remarks>
    constructor Create(const AName: string; AKind: TConfigurationItemKind; ASetable: Byte;
      const ADefaults: TConfigurationDefaults; const AAccess: IConfigurationValueAccess);
    /// <summary>
    /// Name of the row as given at creation.
    /// </summary>
    function Name: string;
    /// <summary>
    /// Kind of the row as given at creation.
    /// </summary>
    function Kind: TConfigurationItemKind;
    /// <summary>
    /// CONFIGURATION_SET_* flags saying who may change the row; NEVER once the row is forced.
    /// </summary>
    function Setable: Byte;
    /// <summary>
    /// The defaults of the row; after a force they hold the value the variable had before it.
    /// </summary>
    function Defaults: TConfigurationDefaults;
    /// <summary>
    /// True once any Force* method has been called.
    /// </summary>
    function IsForced: Boolean;
    /// <summary>
    /// Returns the stored default when forced, else the integer variable.
    /// </summary>
    /// <exception cref="EConfigurationException">The row is a group or not an integer.</exception>
    function GetInteger: Integer;
    /// <summary>
    /// Writes the stored default when forced (the variable stays untouched), else the variable.
    /// </summary>
    /// <exception cref="EConfigurationException">The row is a group or not an integer.</exception>
    procedure SetInteger(AValue: Integer);
    /// <summary>
    /// Returns the stored default when forced, else the boolean variable.
    /// </summary>
    /// <exception cref="EConfigurationException">The row is a group or not a boolean.</exception>
    function GetBoolean: Boolean;
    /// <summary>
    /// Writes the stored default when forced (the variable stays untouched), else the variable.
    /// </summary>
    /// <exception cref="EConfigurationException">The row is a group or not a boolean.</exception>
    procedure SetBoolean(AValue: Boolean);
    /// <summary>
    /// Returns the stored default when forced, else the string variable.
    /// </summary>
    /// <exception cref="EConfigurationException">The row is a group or not a string.</exception>
    function GetString: string;
    /// <summary>
    /// Writes the stored default when forced (the variable stays untouched), else the variable.
    /// </summary>
    /// <exception cref="EConfigurationException">The row is a group or not a string.</exception>
    procedure SetString(const AValue: string);
    /// <summary>
    /// Always reads the integer variable, ignoring any force.
    /// </summary>
    /// <exception cref="EConfigurationException">The row is a group or not an integer.</exception>
    function ActualInteger: Integer;
    /// <summary>
    /// Always reads the boolean variable, ignoring any force.
    /// </summary>
    /// <exception cref="EConfigurationException">The row is a group or not a boolean.</exception>
    function ActualBoolean: Boolean;
    /// <summary>
    /// Always reads the string variable, ignoring any force.
    /// </summary>
    /// <exception cref="EConfigurationException">The row is a group or not a string.</exception>
    function ActualString: string;
    /// <summary>
    /// Applies the default of the row through the Set* methods; does nothing for a group.
    /// </summary>
    procedure ResetToDefault;
    /// <summary>
    /// Writes AValue to the variable. The first call saves the current value as default and closes the row.
    /// </summary>
    /// <exception cref="EConfigurationException">The row is a group or not an integer.</exception>
    procedure ForceInteger(AValue: Integer);
    /// <summary>
    /// Writes AValue to the variable. The first call saves the current value as default and closes the row.
    /// </summary>
    /// <exception cref="EConfigurationException">The row is a group or not a boolean.</exception>
    procedure ForceBoolean(AValue: Boolean);
    /// <summary>
    /// Writes AValue to the variable. The first call saves the current value as default and closes the row.
    /// </summary>
    /// <exception cref="EConfigurationException">The row is a group or not a string.</exception>
    procedure ForceString(const AValue: string);
  end;

implementation

uses
  System.SysUtils;

const
  SAccessIsNil = 'TConfigurationItem: the row "%s" has no access to its variable';
  SWrongKind = 'TConfigurationItem: the row "%s" is not of the kind asked for';
  SGroupHasNoValue = 'TConfigurationItem: the row "%s" is a group and has no value';

{ TConfigurationItem }

constructor TConfigurationItem.Create(const AName: string; AKind: TConfigurationItemKind;
  ASetable: Byte; const ADefaults: TConfigurationDefaults;
  const AAccess: IConfigurationValueAccess);
begin
  inherited Create;
  if (AKind <> cikGroup) and not Assigned(AAccess) then
    raise EArgumentNilException.CreateFmt(SAccessIsNil, [AName]);
  FName := AName;
  FKind := AKind;
  FSetable := ASetable;
  FDefaults := ADefaults;
  FAccess := AAccess;
  FForced := False;
end;

procedure TConfigurationItem.CheckKind(AKind: TConfigurationItemKind);
begin
  if FKind = cikGroup then
    raise EConfigurationException.CreateFmt(SGroupHasNoValue, [FName]);
  if FKind <> AKind then
    raise EConfigurationException.CreateFmt(SWrongKind, [FName]);
end;

function TConfigurationItem.Name: string;
begin
  Result := FName;
end;

function TConfigurationItem.Kind: TConfigurationItemKind;
begin
  Result := FKind;
end;

function TConfigurationItem.Setable: Byte;
begin
  Result := FSetable;
end;

function TConfigurationItem.Defaults: TConfigurationDefaults;
begin
  Result := FDefaults;
end;

function TConfigurationItem.IsForced: Boolean;
begin
  Result := FForced;
end;

function TConfigurationItem.GetInteger: Integer;
begin
  CheckKind(cikInteger);
  if FForced then
    Result := FDefaults.IntegerValue
  else
    Result := FAccess.GetInteger;
end;

procedure TConfigurationItem.SetInteger(AValue: Integer);
begin
  CheckKind(cikInteger);
  if FForced then
    FDefaults.IntegerValue := AValue
  else
    FAccess.SetInteger(AValue);
end;

function TConfigurationItem.GetBoolean: Boolean;
begin
  CheckKind(cikBoolean);
  if FForced then
    Result := FDefaults.BooleanValue
  else
    Result := FAccess.GetBoolean;
end;

procedure TConfigurationItem.SetBoolean(AValue: Boolean);
begin
  CheckKind(cikBoolean);
  if FForced then
    FDefaults.BooleanValue := AValue
  else
    FAccess.SetBoolean(AValue);
end;

function TConfigurationItem.GetString: string;
begin
  CheckKind(cikString);
  if FForced then
    Result := FDefaults.StringValue
  else
    Result := FAccess.GetString;
end;

procedure TConfigurationItem.SetString(const AValue: string);
begin
  CheckKind(cikString);
  if FForced then
    FDefaults.StringValue := AValue
  else
    FAccess.SetString(AValue);
end;

function TConfigurationItem.ActualInteger: Integer;
begin
  CheckKind(cikInteger);
  Result := FAccess.GetInteger;
end;

function TConfigurationItem.ActualBoolean: Boolean;
begin
  CheckKind(cikBoolean);
  Result := FAccess.GetBoolean;
end;

function TConfigurationItem.ActualString: string;
begin
  CheckKind(cikString);
  Result := FAccess.GetString;
end;

procedure TConfigurationItem.ResetToDefault;
begin
  case FKind of
    cikInteger: SetInteger(FDefaults.IntegerValue);
    cikBoolean: SetBoolean(FDefaults.BooleanValue);
    cikString: SetString(FDefaults.StringValue);
  end;
end;

procedure TConfigurationItem.ForceInteger(AValue: Integer);
begin
  CheckKind(cikInteger);
  if not FForced then
  begin
    FDefaults.IntegerValue := FAccess.GetInteger;
    FForced := True;
    FSetable := CONFIGURATION_SET_NEVER;
  end;
  FAccess.SetInteger(AValue);
end;

procedure TConfigurationItem.ForceBoolean(AValue: Boolean);
begin
  CheckKind(cikBoolean);
  if not FForced then
  begin
    FDefaults.BooleanValue := FAccess.GetBoolean;
    FForced := True;
    FSetable := CONFIGURATION_SET_NEVER;
  end;
  FAccess.SetBoolean(AValue);
end;

procedure TConfigurationItem.ForceString(const AValue: string);
begin
  CheckKind(cikString);
  if not FForced then
  begin
    FDefaults.StringValue := FAccess.GetString;
    FForced := True;
    FSetable := CONFIGURATION_SET_NEVER;
  end;
  FAccess.SetString(AValue);
end;

end.
