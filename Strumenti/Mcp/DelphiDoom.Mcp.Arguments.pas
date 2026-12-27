{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - reading the arguments of a tool                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Arguments;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Types;

type
  /// <summary>
  ///   Reads the arguments of a tool with checks: a missing or wrong argument is an
  ///   EMcpToolException with a message that tells the model what to correct
  /// </summary>
  TMcpArguments = class
  public
    /// <summary>A string argument that must be there and not be empty</summary>
    class function RequireString(const AArguments: TJSONObject; const AName: string): string; static;
    /// <summary>A string argument, ADefault when absent or null</summary>
    class function OptionalString(const AArguments: TJSONObject; const AName, ADefault: string): string; static;
    /// <summary>An integer argument between AMinimum and AMaximum, ADefault when absent or null</summary>
    class function OptionalInteger(const AArguments: TJSONObject; const AName: string;
      ADefault, AMinimum, AMaximum: Integer): Integer; static;
    /// <summary>A boolean argument, ADefault when absent or null</summary>
    class function OptionalBoolean(const AArguments: TJSONObject; const AName: string;
      ADefault: Boolean): Boolean; static;
    /// <summary>An integer argument between AMinimum and AMaximum that must be there</summary>
    class function RequireInteger(const AArguments: TJSONObject; const AName: string;
      AMinimum, AMaximum: Integer): Integer; static;
    /// <summary>An array argument, nil when absent or null</summary>
    class function OptionalArray(const AArguments: TJSONObject; const AName: string): TJSONArray; static;
    /// <summary>An object argument, nil when absent or null</summary>
    class function OptionalObject(const AArguments: TJSONObject; const AName: string): TJSONObject; static;
    /// <summary>A JSON value that must be an integer from AMinimum to AMaximum; AName names it in the message</summary>
    class function IntegerValue(const AValue: TJSONValue; const AName: string;
      AMinimum, AMaximum: Integer): Integer; static;
    /// <summary>True when the argument is there and not null</summary>
    class function Has(const AArguments: TJSONObject; const AName: string): Boolean; static;
  end;

implementation

resourcestring
  SMissing = 'The argument "%s" is required';
  SNotString = 'The argument "%s" must be a string';
  SNotInteger = 'The argument "%s" must be an integer';
  SOutOfRange = 'The argument "%s" must be between %d and %d';
  SNotBoolean = 'The argument "%s" must be true or false';
  SNotArray = 'The argument "%s" must be an array';
  SNotObject = 'The argument "%s" must be an object';

{ TMcpArguments }

class function TMcpArguments.Has(const AArguments: TJSONObject; const AName: string): Boolean;
var
  LValue: TJSONValue;
begin
  if not Assigned(AArguments) then
    Exit(False);
  LValue := AArguments.GetValue(AName);
  Result := Assigned(LValue) and not (LValue is TJSONNull);
end;

class function TMcpArguments.RequireString(const AArguments: TJSONObject; const AName: string): string;
begin
  if not Has(AArguments, AName) then
    raise EMcpToolException.CreateFmt(SMissing, [AName]);
  Result := OptionalString(AArguments, AName, '');
  if Result = '' then
    raise EMcpToolException.CreateFmt(SMissing, [AName]);
end;

class function TMcpArguments.OptionalString(const AArguments: TJSONObject;
  const AName, ADefault: string): string;
var
  LValue: TJSONValue;
begin
  if not Has(AArguments, AName) then
    Exit(ADefault);
  LValue := AArguments.GetValue(AName);
  // TJSONNumber descends from TJSONString: a number is not a string argument
  if not (LValue is TJSONString) or (LValue is TJSONNumber) then
    raise EMcpToolException.CreateFmt(SNotString, [AName]);
  Result := TJSONString(LValue).Value;
end;

class function TMcpArguments.IntegerValue(const AValue: TJSONValue; const AName: string;
  AMinimum, AMaximum: Integer): Integer;
var
  LNumber: Double;
begin
  if not (AValue is TJSONNumber) then
    raise EMcpToolException.CreateFmt(SNotInteger, [AName]);
  LNumber := TJSONNumber(AValue).AsDouble;
  if Frac(LNumber) <> 0 then
    raise EMcpToolException.CreateFmt(SNotInteger, [AName]);
  if (LNumber < AMinimum) or (LNumber > AMaximum) then
    raise EMcpToolException.CreateFmt(SOutOfRange, [AName, AMinimum, AMaximum]);
  Result := Trunc(LNumber);
end;

class function TMcpArguments.OptionalInteger(const AArguments: TJSONObject; const AName: string;
  ADefault, AMinimum, AMaximum: Integer): Integer;
begin
  if not Has(AArguments, AName) then
    Exit(ADefault);
  Result := IntegerValue(AArguments.GetValue(AName), AName, AMinimum, AMaximum);
end;

class function TMcpArguments.RequireInteger(const AArguments: TJSONObject; const AName: string;
  AMinimum, AMaximum: Integer): Integer;
begin
  if not Has(AArguments, AName) then
    raise EMcpToolException.CreateFmt(SMissing, [AName]);
  Result := IntegerValue(AArguments.GetValue(AName), AName, AMinimum, AMaximum);
end;

class function TMcpArguments.OptionalObject(const AArguments: TJSONObject; const AName: string): TJSONObject;
var
  LValue: TJSONValue;
begin
  if not Has(AArguments, AName) then
    Exit(nil);
  LValue := AArguments.GetValue(AName);
  if not (LValue is TJSONObject) then
    raise EMcpToolException.CreateFmt(SNotObject, [AName]);
  Result := TJSONObject(LValue);
end;

class function TMcpArguments.OptionalBoolean(const AArguments: TJSONObject; const AName: string;
  ADefault: Boolean): Boolean;
var
  LValue: TJSONValue;
begin
  if not Has(AArguments, AName) then
    Exit(ADefault);
  LValue := AArguments.GetValue(AName);
  if not (LValue is TJSONBool) then
    raise EMcpToolException.CreateFmt(SNotBoolean, [AName]);
  Result := TJSONBool(LValue).AsBoolean;
end;

class function TMcpArguments.OptionalArray(const AArguments: TJSONObject; const AName: string): TJSONArray;
var
  LValue: TJSONValue;
begin
  if not Has(AArguments, AName) then
    Exit(nil);
  LValue := AArguments.GetValue(AName);
  if not (LValue is TJSONArray) then
    raise EMcpToolException.CreateFmt(SNotArray, [AName]);
  Result := TJSONArray(LValue);
end;

end.
