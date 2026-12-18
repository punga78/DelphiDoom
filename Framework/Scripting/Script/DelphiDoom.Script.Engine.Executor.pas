{******************************************************************************}
{                                                                              }
{  DelphiDoom: Script - implementation of IScriptExecutor                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Script.Engine.Executor;

{$I DelphiDoom.Script.inc}

interface

uses
  System.SysUtils, DelphiDoom.Script.Intf, DelphiDoom.Script.Native.Executor;

type
  /// <summary>
  ///   Implementation of IScriptExecutor. Never lets an exception cross the
  ///   interface: every failure becomes an error code
  /// </summary>
  TScriptExecutorEngine = class(TInterfacedObject, IScriptExecutor)
  private
    FNative: TScriptNativeExecutor;
    function ReadArguments(AArguments: PScriptValue; AArgumentCount: Cardinal;
      out AValues: TArray<TScriptNativeValue>): Integer;
    function CallLocked(AName: PAnsiChar; AArguments: PScriptValue;
      AArgumentCount: Cardinal; var AResult: TScriptValue): Integer;
  public
    /// <summary>
    /// Creates an executor with an empty interpreter.
    /// </summary>
    constructor Create;
    destructor Destroy; override;

    /// <summary>
    /// Registers a host function before the bytecode is loaded.
    /// </summary>
    /// <returns>
    /// SCRIPT_ERROR_ARGUMENT for a nil text or address, or inside the DLL a function that passes
    /// strings in a way that needs
    /// a shared memory manager.
    /// </returns>
    function AddHostFunction(ADeclaration: PAnsiChar; AAddress: Pointer;
      AConvention: Integer): Integer; stdcall;
    /// <summary>
    /// Copies the bytes as binary data and loads them, replacing the previous bytecode.
    /// </summary>
    /// <returns>SCRIPT_ERROR_ARGUMENT for nil, empty or over 2 GB; SCRIPT_ERROR_LOAD for invalid
    /// bytecode.</returns>
    function LoadBytecode(ABytecode: Pointer; ABytecodeSize: Cardinal): Integer; stdcall;
    /// <summary>
    /// Runs the main block of the loaded script, which initializes its global variables.
    /// </summary>
    /// <returns>SCRIPT_ERROR_STATE if nothing is loaded; SCRIPT_ERROR_RUNTIME if the script
    /// fails.</returns>
    function RunMain: Integer; stdcall;
    /// <summary>
    /// Calls a script procedure or function by name with up to 256 arguments of integer, double or text
    /// kind.
    /// </summary>
    /// <returns>
    /// SCRIPT_ERROR_ARGUMENT for a bad name or arguments; SCRIPT_ERROR_BUFFER if the text result does
    /// not fit, although
    /// the call ran.
    /// </returns>
    function CallProcedure(AName: PAnsiChar; AArguments: PScriptValue;
      AArgumentCount: Cardinal; var AResult: TScriptValue): Integer; stdcall;
    /// <summary>
    /// Copies the text result of the last call into ABuffer, with the zero terminator, updating
    /// ABufferSize.
    /// </summary>
    function GetResultText(ABuffer: PAnsiChar; var ABufferSize: Cardinal): Integer; stdcall;
    /// <summary>
    /// Reads a global integer variable by name; AValue is 0 on failure.
    /// </summary>
    function GetGlobalInteger(AName: PAnsiChar; out AValue: Int64): Integer; stdcall;
    /// <summary>
    /// Writes a global integer variable by name.
    /// </summary>
    function SetGlobalInteger(AName: PAnsiChar; AValue: Int64): Integer; stdcall;
    /// <summary>
    /// Number of global variables reachable by name, which is every global of the source.
    /// </summary>
    function GetGlobalCount(out ACount: Cardinal): Integer; stdcall;
    /// <summary>
    /// Kind and name (upper case) of global variable AIndex, copied to AName with a zero terminator.
    /// </summary>
    function GetGlobalInfo(AIndex: Cardinal; out AKind: Integer;
      AName: PAnsiChar; var ANameSize: Cardinal): Integer; stdcall;
    /// <summary>
    /// Reads a global floating point variable by name; AValue is 0 on failure.
    /// </summary>
    function GetGlobalDouble(AName: PAnsiChar; out AValue: Double): Integer; stdcall;
    /// <summary>
    /// Writes a global floating point variable; the name must not be empty.
    /// </summary>
    function SetGlobalDouble(AName: PAnsiChar; AValue: Double): Integer; stdcall;
    /// <summary>
    /// Reads a global string or char variable by name into ABuffer, with the zero terminator.
    /// </summary>
    function GetGlobalText(AName: PAnsiChar; ABuffer: PAnsiChar;
      var ABufferSize: Cardinal): Integer; stdcall;
    /// <summary>
    /// Writes a global string or char variable by name.
    /// </summary>
    function SetGlobalText(AName, AValue: PAnsiChar): Integer; stdcall;
    /// <summary>
    /// Sets the line and exception callbacks, with the user data given back to them; nil removes a
    /// handler.
    /// </summary>
    function SetEventHandlers(ARunLine: TScriptRunLineHandler;
      AException: TScriptExceptionHandler; AUserData: Pointer): Integer; stdcall;
    /// <summary>
    /// Copies the text of the last load, run or call error into ABuffer.
    /// </summary>
    function GetLastErrorText(ABuffer: PAnsiChar; var ABufferSize: Cardinal): Integer; stdcall;
  end;

implementation

uses
  DelphiDoom.Script.Native;

const
  MAX_BYTECODE_SIZE = Cardinal(High(Integer));
  MAX_ARGUMENTS = 256;

{ TScriptExecutorEngine }

constructor TScriptExecutorEngine.Create;
begin
  inherited Create;
  FNative := TScriptNativeExecutor.Create;
end;

destructor TScriptExecutorEngine.Destroy;
begin
  FreeAndNil(FNative);
  inherited;
end;

function TScriptExecutorEngine.AddHostFunction(ADeclaration: PAnsiChar;
  AAddress: Pointer; AConvention: Integer): Integer;
begin
  if not Assigned(ADeclaration) or not Assigned(AAddress) then
    Exit(SCRIPT_ERROR_ARGUMENT);

{$IFNDEF SCRIPT_SHARED_MEMORY}
  // Inside the DLL the memory manager is the DLL's own: a function that
  // allocates or frees strings of the caller's heap would corrupt it
  if IsLibrary and TScriptNative.NeedsSharedMemory(AnsiString(ADeclaration)) then
    Exit(SCRIPT_ERROR_ARGUMENT);
{$ENDIF}

  try
    Result := FNative.AddHostFunction(AnsiString(ADeclaration), AAddress,
      AConvention);
  except
    on EOutOfMemory do
      Result := SCRIPT_ERROR_MEMORY;
    on Exception do
      Result := SCRIPT_ERROR_INTERNAL;
  end;
end;

function TScriptExecutorEngine.LoadBytecode(ABytecode: Pointer;
  ABytecodeSize: Cardinal): Integer;
var
  LBytecode: AnsiString;
begin
  if not Assigned(ABytecode) or (ABytecodeSize = 0) or
     (ABytecodeSize > MAX_BYTECODE_SIZE) then
    Exit(SCRIPT_ERROR_ARGUMENT);

  try
    // Raw copy of the bytes: the bytecode is binary, not text
    SetString(LBytecode, PAnsiChar(ABytecode), Integer(ABytecodeSize));
    Result := FNative.Load(LBytecode);
  except
    on EOutOfMemory do
      Result := SCRIPT_ERROR_MEMORY;
    on Exception do
      Result := SCRIPT_ERROR_INTERNAL;
  end;
end;

function TScriptExecutorEngine.RunMain: Integer;
begin
  try
    Result := FNative.RunMain;
  except
    on EOutOfMemory do
      Result := SCRIPT_ERROR_MEMORY;
    on Exception do
      Result := SCRIPT_ERROR_INTERNAL;
  end;
end;

function TScriptExecutorEngine.ReadArguments(AArguments: PScriptValue;
  AArgumentCount: Cardinal; out AValues: TArray<TScriptNativeValue>): Integer;
var
  LIndex: Integer;
  LItem: PScriptValue;
begin
  SetLength(AValues, AArgumentCount);
  for LIndex := 0 to Integer(AArgumentCount) - 1 do
  begin
    LItem := PScriptValue(PByte(AArguments) + LIndex * SizeOf(TScriptValue));
    AValues[LIndex].Kind := LItem^.Kind;
    case LItem^.Kind of
      SCRIPT_VALUE_INTEGER:
        AValues[LIndex].IntegerValue := LItem^.IntegerValue;
      SCRIPT_VALUE_DOUBLE:
        AValues[LIndex].DoubleValue := LItem^.DoubleValue;
      SCRIPT_VALUE_TEXT:
        begin
          if not Assigned(LItem^.Text) then
            Exit(SCRIPT_ERROR_ARGUMENT);
          AValues[LIndex].Text := AnsiString(LItem^.Text);
        end;
    else
      Exit(SCRIPT_ERROR_ARGUMENT);
    end;
  end;
  Result := SCRIPT_OK;
end;

function TScriptExecutorEngine.CallLocked(AName: PAnsiChar;
  AArguments: PScriptValue; AArgumentCount: Cardinal;
  var AResult: TScriptValue): Integer;
var
  LValues: TArray<TScriptNativeValue>;
  LResult: TScriptNativeValue;
  LTextBuffer: PAnsiChar;
  LTextCapacity: Cardinal;
begin
  // The buffer for a text result belongs to the caller: keep it, the other
  // fields are overwritten
  LTextBuffer := AResult.Text;
  LTextCapacity := AResult.TextSize;
  AResult.Kind := SCRIPT_VALUE_NONE;
  AResult.IntegerValue := 0;
  AResult.DoubleValue := 0;

  Result := ReadArguments(AArguments, AArgumentCount, LValues);
  if Result <> SCRIPT_OK then
    Exit;

  Result := FNative.Call(AnsiString(AName), LValues, LResult);
  if Result <> SCRIPT_OK then
    Exit;

  AResult.Kind := LResult.Kind;
  AResult.IntegerValue := LResult.IntegerValue;
  AResult.DoubleValue := LResult.DoubleValue;
  if LResult.Kind = SCRIPT_VALUE_TEXT then
  begin
    AResult.TextSize := LTextCapacity;
    // BUFFER here means: the call ran, take the text with GetResultText
    Result := TScriptNative.CopyText(LResult.Text, LTextBuffer, AResult.TextSize);
  end;
end;

function TScriptExecutorEngine.CallProcedure(AName: PAnsiChar;
  AArguments: PScriptValue; AArgumentCount: Cardinal;
  var AResult: TScriptValue): Integer;
begin
  if not Assigned(AName) or (AName^ = #0) or
     (AArgumentCount > MAX_ARGUMENTS) or
     ((AArgumentCount > 0) and not Assigned(AArguments)) then
    Exit(SCRIPT_ERROR_ARGUMENT);

  try
    Result := CallLocked(AName, AArguments, AArgumentCount, AResult);
  except
    on EOutOfMemory do
      Result := SCRIPT_ERROR_MEMORY;
    on Exception do
      Result := SCRIPT_ERROR_INTERNAL;
  end;
end;

function TScriptExecutorEngine.GetResultText(ABuffer: PAnsiChar;
  var ABufferSize: Cardinal): Integer;
begin
  try
    Result := TScriptNative.CopyText(FNative.ResultText, ABuffer, ABufferSize);
  except
    on Exception do
      Result := SCRIPT_ERROR_INTERNAL;
  end;
end;

function TScriptExecutorEngine.GetGlobalInteger(AName: PAnsiChar;
  out AValue: Int64): Integer;
begin
  AValue := 0;
  if not Assigned(AName) or (AName^ = #0) then
    Exit(SCRIPT_ERROR_ARGUMENT);

  try
    Result := FNative.GetGlobalInteger(AnsiString(AName), AValue);
  except
    on EOutOfMemory do
      Result := SCRIPT_ERROR_MEMORY;
    on Exception do
      Result := SCRIPT_ERROR_INTERNAL;
  end;
end;

function TScriptExecutorEngine.SetGlobalInteger(AName: PAnsiChar;
  AValue: Int64): Integer;
begin
  if not Assigned(AName) or (AName^ = #0) then
    Exit(SCRIPT_ERROR_ARGUMENT);

  try
    Result := FNative.SetGlobalInteger(AnsiString(AName), AValue);
  except
    on EOutOfMemory do
      Result := SCRIPT_ERROR_MEMORY;
    on Exception do
      Result := SCRIPT_ERROR_INTERNAL;
  end;
end;

function TScriptExecutorEngine.GetGlobalCount(out ACount: Cardinal): Integer;
begin
  ACount := 0;
  try
    Result := FNative.GetGlobalCount(ACount);
  except
    on Exception do
      Result := SCRIPT_ERROR_INTERNAL;
  end;
end;

function TScriptExecutorEngine.GetGlobalInfo(AIndex: Cardinal;
  out AKind: Integer; AName: PAnsiChar; var ANameSize: Cardinal): Integer;
var
  LName: AnsiString;
begin
  AKind := SCRIPT_GLOBAL_OTHER;
  try
    Result := FNative.GetGlobalInfo(AIndex, AKind, LName);
    if Result = SCRIPT_OK then
      Result := TScriptNative.CopyText(LName, AName, ANameSize);
  except
    on EOutOfMemory do
      Result := SCRIPT_ERROR_MEMORY;
    on Exception do
      Result := SCRIPT_ERROR_INTERNAL;
  end;
end;

function TScriptExecutorEngine.GetGlobalDouble(AName: PAnsiChar;
  out AValue: Double): Integer;
begin
  AValue := 0;
  if not Assigned(AName) or (AName^ = #0) then
    Exit(SCRIPT_ERROR_ARGUMENT);

  try
    Result := FNative.GetGlobalDouble(AnsiString(AName), AValue);
  except
    on EOutOfMemory do
      Result := SCRIPT_ERROR_MEMORY;
    on Exception do
      Result := SCRIPT_ERROR_INTERNAL;
  end;
end;

function TScriptExecutorEngine.SetGlobalDouble(AName: PAnsiChar;
  AValue: Double): Integer;
begin
  if not Assigned(AName) or (AName^ = #0) then
    Exit(SCRIPT_ERROR_ARGUMENT);

  try
    Result := FNative.SetGlobalDouble(AnsiString(AName), AValue);
  except
    on EOutOfMemory do
      Result := SCRIPT_ERROR_MEMORY;
    on Exception do
      Result := SCRIPT_ERROR_INTERNAL;
  end;
end;

function TScriptExecutorEngine.GetGlobalText(AName: PAnsiChar;
  ABuffer: PAnsiChar; var ABufferSize: Cardinal): Integer;
var
  LValue: AnsiString;
begin
  if not Assigned(AName) or (AName^ = #0) then
    Exit(SCRIPT_ERROR_ARGUMENT);

  try
    Result := FNative.GetGlobalText(AnsiString(AName), LValue);
    if Result = SCRIPT_OK then
      Result := TScriptNative.CopyText(LValue, ABuffer, ABufferSize);
  except
    on EOutOfMemory do
      Result := SCRIPT_ERROR_MEMORY;
    on Exception do
      Result := SCRIPT_ERROR_INTERNAL;
  end;
end;

function TScriptExecutorEngine.SetGlobalText(AName, AValue: PAnsiChar): Integer;
begin
  if not Assigned(AName) or (AName^ = #0) or not Assigned(AValue) then
    Exit(SCRIPT_ERROR_ARGUMENT);

  try
    Result := FNative.SetGlobalText(AnsiString(AName), AnsiString(AValue));
  except
    on EOutOfMemory do
      Result := SCRIPT_ERROR_MEMORY;
    on Exception do
      Result := SCRIPT_ERROR_INTERNAL;
  end;
end;

function TScriptExecutorEngine.SetEventHandlers(ARunLine: TScriptRunLineHandler;
  AException: TScriptExceptionHandler; AUserData: Pointer): Integer;
begin
  try
    FNative.SetEventHandlers(ARunLine, AException, AUserData);
    Result := SCRIPT_OK;
  except
    on Exception do
      Result := SCRIPT_ERROR_INTERNAL;
  end;
end;

function TScriptExecutorEngine.GetLastErrorText(ABuffer: PAnsiChar;
  var ABufferSize: Cardinal): Integer;
begin
  try
    Result := TScriptNative.CopyText(FNative.LastError, ABuffer, ABufferSize);
  except
    on Exception do
      Result := SCRIPT_ERROR_INTERNAL;
  end;
end;

end.
