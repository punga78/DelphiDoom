{******************************************************************************}
{                                                                              }
{  DelphiDoom: the console variables that #CVARFORCE sets                       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Scanner.CvarSetter;

interface

uses
  DelphiDoom.Scanner.Preprocessor.Intf,
  DelphiDoom.Scanner.CvarSetter.Intf,
  DelphiDoom.Engine.Configuration.Intf;

type
  /// <summary>The defaults of the engine (IEngineDefaults) and the evaluation of the console (c_cmds)</summary>
  TEngineCvarSetter = class(TInterfacedObject, ICvarSetter)
  strict private
    FDefaults: IEngineDefaults;
  public
    /// <summary>
    ///   Keeps ADefaults, the configuration table used to force variables for #CVARFORCE; raises
    ///   EArgumentNilException when it is nil.
    /// </summary>
    /// <remarks>Raises EArgumentNilException if ADefaults is nil</remarks>
    constructor Create(const ADefaults: IEngineDefaults);
    /// <summary>
    ///   Interprets AText as a boolean with the console number rules and returns ADefault when the text is not a
    ///   recognised boolean.
    /// </summary>
    function EvaluateBoolean(const AText: string; ADefault: Boolean): Boolean;
    /// <summary>
    ///   Forces the boolean option AName to AValue through IEngineDefaults: the variable takes the value and the
    ///   option can no longer be changed or saved. Returns False when no boolean option has that name.
    /// </summary>
    function TrySetBoolean(const AName: string; AValue: Boolean): Boolean;
    /// <summary>
    ///   Forces the integer option AName to AValue through IEngineDefaults, locking it as ForceBoolean does. Returns
    ///   False when no integer option has that name.
    /// </summary>
    function TrySetInteger(const AName: string; AValue: Integer): Boolean;
    /// <summary>
    ///   Forces the string option AName to AValue through IEngineDefaults, locking it as ForceBoolean does. Returns
    ///   False when no string option has that name.
    /// </summary>
    function TrySetString(const AName: string; const AValue: string): Boolean;
  end;

implementation

uses
  DelphiDoom.Console.Numbers,
  System.SysUtils;

const
  SDefaultsIsNil = 'TEngineCvarSetter: the defaults are nil';

{ TEngineCvarSetter }

constructor TEngineCvarSetter.Create(const ADefaults: IEngineDefaults);
begin
  inherited Create;
  if not Assigned(ADefaults) then
    raise EArgumentNilException.Create(SDefaultsIsNil);
  FDefaults := ADefaults;
end;

function TEngineCvarSetter.EvaluateBoolean(const AText: string; ADefault: Boolean): Boolean;
begin
  Result := TConsoleNumbers.EvaluateBoolean(AText, ADefault);
end;

function TEngineCvarSetter.TrySetBoolean(const AName: string; AValue: Boolean): Boolean;
begin
  Result := FDefaults.ForceBoolean(AName, AValue);
end;

function TEngineCvarSetter.TrySetInteger(const AName: string; AValue: Integer): Boolean;
begin
  Result := FDefaults.ForceInteger(AName, AValue);
end;

function TEngineCvarSetter.TrySetString(const AName: string; const AValue: string): Boolean;
begin
  Result := FDefaults.ForceString(AName, AValue);
end;

end.
