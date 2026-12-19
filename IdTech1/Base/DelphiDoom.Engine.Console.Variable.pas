{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - a console variable made of a row of the options       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Console.Variable;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Configuration.Intf,
  DelphiDoom.Configuration.ConfigurationItem.Intf,
  DelphiDoom.Console.Types,
  DelphiDoom.Console.Intf;

type
  /// <summary>
  ///   One row of the table of the options seen by the console: the name, the type, who can
  ///   change it and its value (after a force: the value of before, as the old row did)
  /// </summary>
  TEngineConsoleVariable = class(TInterfacedObject, IConsoleVariable)
  strict private
    FItem: IConfigurationItem;
  public
    /// <summary>
    ///   AItem is the row of the engine option table that this object wraps; every read and write of the variable
    ///   goes to it. Raises EArgumentNilException if AItem is nil.
    /// </summary>
    /// <remarks>Raises EArgumentNilException if AItem is nil</remarks>
    constructor Create(const AItem: IConfigurationItem);
    /// <summary>
    ///   Returns the name of the underlying option row, which is the name the console user types.
    /// </summary>
    function Name: string;
    /// <summary>
    ///   Maps the type of the option row to the console kind: integer and boolean rows keep their kind, any other row
    ///   is reported as a string.
    /// </summary>
    function Kind: TConsoleVariableKind;
    /// <summary>
    ///   Builds the set of situations in which the console may change the variable from the Setable bits of the row:
    ///   single player if the single player bit is set, network if the network bit is set. An empty set means read
    ///   only.
    /// </summary>
    function Access: TConsoleAccess;
    /// <summary>
    ///   Returns the current value of the option row as an integer, read through the row itself.
    /// </summary>
    function GetInteger: Integer;
    /// <summary>
    ///   Stores AValue into the option row as an integer; the row decides how the value is applied to the engine
    ///   variable it points to.
    /// </summary>
    procedure SetInteger(AValue: Integer);
    /// <summary>
    ///   Returns the current value of the option row as a boolean, read through the row itself.
    /// </summary>
    function GetBoolean: Boolean;
    /// <summary>
    ///   Stores AValue into the option row as a boolean; the row decides how the value is applied to the engine
    ///   variable it points to.
    /// </summary>
    procedure SetBoolean(AValue: Boolean);
    /// <summary>
    ///   Returns the current value of the option row as a string, read through the row itself.
    /// </summary>
    function GetString: string;
    /// <summary>
    ///   Stores AValue into the option row as a string; the row decides how the value is applied to the engine
    ///   variable it points to.
    /// </summary>
    procedure SetString(const AValue: string);
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Configuration.Types;

const
  SItemIsNil = 'TEngineConsoleVariable: the row is nil';

{ TEngineConsoleVariable }

constructor TEngineConsoleVariable.Create(const AItem: IConfigurationItem);
begin
  inherited Create;
  if not Assigned(AItem) then
    raise EArgumentNilException.Create(SItemIsNil);
  FItem := AItem;
end;

function TEngineConsoleVariable.Name: string;
begin
  Result := FItem.Name;
end;

function TEngineConsoleVariable.Kind: TConsoleVariableKind;
begin
  case FItem.Kind of
    cikInteger: Result := cvkInteger;
    cikBoolean: Result := cvkBoolean;
  else
    Result := cvkString;
  end;
end;

function TEngineConsoleVariable.Access: TConsoleAccess;
begin
  Result := [];
  if FItem.Setable and CONFIGURATION_SET_SINGLEPLAYER <> 0 then
    Include(Result, camSinglePlayer);
  if FItem.Setable and CONFIGURATION_SET_NETWORK <> 0 then
    Include(Result, camNetwork);
end;

function TEngineConsoleVariable.GetInteger: Integer;
begin
  Result := FItem.GetInteger;
end;

procedure TEngineConsoleVariable.SetInteger(AValue: Integer);
begin
  FItem.SetInteger(AValue);
end;

function TEngineConsoleVariable.GetBoolean: Boolean;
begin
  Result := FItem.GetBoolean;
end;

procedure TEngineConsoleVariable.SetBoolean(AValue: Boolean);
begin
  FItem.SetBoolean(AValue);
end;

function TEngineConsoleVariable.GetString: string;
begin
  Result := FItem.GetString;
end;

procedure TEngineConsoleVariable.SetString(const AValue: string);
begin
  FItem.SetString(AValue);
end;

end.
