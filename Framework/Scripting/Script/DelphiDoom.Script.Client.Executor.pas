{******************************************************************************}
{                                                                              }
{  DelphiDoom: Script - the executor class the engine uses                     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Script.Client.Executor;

{$I DelphiDoom.Script.inc}

interface

uses
  System.SysUtils, DelphiDoom.Script.Intf;

type
  /// <summary>
  ///   Argument or result of a call, with its own storage for the text
  /// </summary>
  TScriptData = record
    /// <summary>SCRIPT_VALUE_*</summary>
    Kind: Integer;
    IntegerValue: Int64;
    DoubleValue: Double;
    Text: AnsiString;
    /// <summary>
    /// Makes an integer argument or result value.
    /// </summary>
    class function FromInteger(AValue: Int64): TScriptData; static;
    /// <summary>
    /// Makes a floating point argument or result value.
    /// </summary>
    class function FromDouble(AValue: Double): TScriptData; static;
    /// <summary>
    /// Makes a string argument or result value; the text keeps its own storage in the record.
    /// </summary>
    class function FromText(const AValue: AnsiString): TScriptData; static;
  end;

  /// <summary>
  ///   Stands for the interpreter in the rest of the engine: works with
  ///   AnsiString and TBytes and raises EScriptException instead of returning
  ///   error codes
  /// </summary>
  /// <remarks>
  ///   Depends only on IScriptExecutor, so it works the same with the DLL
  ///   (see TScriptLoader), with an engine linked in the executable, or with a
  ///   fake in the tests
  /// </remarks>
  TScriptExecutorClient = class
  private
    FExecutor: IScriptExecutor;
    procedure Check(ACode: Integer);
    function LastErrorText: string;
  public
    /// <summary>
    /// Creates the client over an executor interface.
    /// </summary>
    /// <exception cref="EArgumentNilException">AExecutor is nil.</exception>
    constructor Create(const AExecutor: IScriptExecutor);

    /// <summary>
    ///   Registers a function of the application: the declaration, its
    ///   address and its calling convention (SCRIPT_CALL_*). Before Load
    /// </summary>
    procedure AddHostFunction(const ADeclaration: AnsiString; AAddress: Pointer;
      AConvention: Integer = SCRIPT_CALL_REGISTER);

    /// <summary>
    /// Loads bytecode, replacing any loaded before; global variables are lost and nothing runs.
    /// </summary>
    /// <exception cref="EScriptException">The bytecode is invalid or uses a host function that was not
    /// registered.</exception>
    procedure Load(const ABytecode: TBytes);

    /// <summary>
    ///   Runs the main block of the script
    /// </summary>
    procedure RunMain;

    /// <summary>
    ///   Calls a procedure or function of the script. A procedure returns a
    ///   value of kind SCRIPT_VALUE_NONE
    /// </summary>
    function Call(const AName: AnsiString;
      const AArguments: array of TScriptData): TScriptData;

    /// <summary>
    /// Value of an integer global variable of the script, by name.
    /// </summary>
    /// <exception cref="EScriptException">The variable does not exist or nothing is loaded.</exception>
    function GetGlobalInteger(const AName: AnsiString): Int64;
    /// <summary>
    /// Assigns an integer global variable of the script, by name.
    /// </summary>
    procedure SetGlobalInteger(const AName: AnsiString; AValue: Int64);
    /// <summary>
    /// Value of a floating point global variable of the script, by name.
    /// </summary>
    function GetGlobalDouble(const AName: AnsiString): Double;
    /// <summary>
    /// Assigns a floating point global variable of the script, by name.
    /// </summary>
    procedure SetGlobalDouble(const AName: AnsiString; AValue: Double);
    /// <summary>
    /// Reads a string or char global by name; it starts with a 256-byte buffer and asks again with the
    /// size the DLL reports.
    /// </summary>
    function GetGlobalText(const AName: AnsiString): AnsiString;
    /// <summary>
    /// Assigns a string or char global variable of the script, by name.
    /// </summary>
    procedure SetGlobalText(const AName, AValue: AnsiString);

    /// <summary>
    ///   Number of the globals reachable by name
    /// </summary>
    function GlobalCount: Integer;

    /// <summary>
    ///   Name (upper case) and kind (SCRIPT_GLOBAL_*) of global AIndex
    /// </summary>
    function GlobalName(AIndex: Integer): AnsiString;
    /// <summary>
    /// Kind of the global at the index, taken from GetGlobalInfo (one of the SCRIPT_GLOBAL_ constants).
    /// </summary>
    function GlobalKind(AIndex: Integer): Integer;

    /// <summary>
    ///   Handlers called while the script runs; nil removes one
    /// </summary>
    procedure SetEventHandlers(ARunLine: TScriptRunLineHandler;
      AException: TScriptExceptionHandler; AUserData: Pointer);
  end;

implementation

const
  // First guess of the size of a text; if it is not enough the DLL tells the
  // exact size and the text is taken with the call made for the purpose
  MIN_TEXT_CAPACITY = 256;

{ TScriptData }

class function TScriptData.FromInteger(AValue: Int64): TScriptData;
begin
  Result.Kind := SCRIPT_VALUE_INTEGER;
  Result.IntegerValue := AValue;
  Result.DoubleValue := 0;
  Result.Text := '';
end;

class function TScriptData.FromDouble(AValue: Double): TScriptData;
begin
  Result.Kind := SCRIPT_VALUE_DOUBLE;
  Result.IntegerValue := 0;
  Result.DoubleValue := AValue;
  Result.Text := '';
end;

class function TScriptData.FromText(const AValue: AnsiString): TScriptData;
begin
  Result.Kind := SCRIPT_VALUE_TEXT;
  Result.IntegerValue := 0;
  Result.DoubleValue := 0;
  Result.Text := AValue;
end;

{ TScriptExecutorClient }

constructor TScriptExecutorClient.Create(const AExecutor: IScriptExecutor);
begin
  inherited Create;
  if not Assigned(AExecutor) then
    raise EArgumentNilException.Create('AExecutor');
  FExecutor := AExecutor;
end;

function TScriptExecutorClient.LastErrorText: string;
var
  LText: AnsiString;
  LSize: Cardinal;
  LCode: Integer;
begin
  SetLength(LText, MIN_TEXT_CAPACITY);
  LSize := Length(LText);
  LCode := FExecutor.GetLastErrorText(PAnsiChar(LText), LSize);
  if LCode = SCRIPT_ERROR_BUFFER then
  begin
    SetLength(LText, LSize);
    LCode := FExecutor.GetLastErrorText(PAnsiChar(LText), LSize);
  end;
  if LCode <> SCRIPT_OK then
    Exit('');

  // LSize counts the zero terminator
  Result := string(Copy(LText, 1, LSize - 1));
end;

procedure TScriptExecutorClient.Check(ACode: Integer);
begin
  if ACode = SCRIPT_OK then
    Exit;

  if (ACode = SCRIPT_ERROR_LOAD) or (ACode = SCRIPT_ERROR_RUNTIME) then
    raise EScriptException.CreateCode(ACode, LastErrorText);
  raise EScriptException.CreateCode(ACode);
end;

procedure TScriptExecutorClient.AddHostFunction(const ADeclaration: AnsiString;
  AAddress: Pointer; AConvention: Integer);
var
  LCode: Integer;
begin
  LCode := FExecutor.AddHostFunction(PAnsiChar(ADeclaration), AAddress,
    AConvention);
  if LCode <> SCRIPT_OK then
    raise EScriptException.CreateCode(LCode, string(ADeclaration));
end;

procedure TScriptExecutorClient.Load(const ABytecode: TBytes);
begin
  Check(FExecutor.LoadBytecode(Pointer(ABytecode), Length(ABytecode)));
end;

procedure TScriptExecutorClient.RunMain;
begin
  Check(FExecutor.RunMain);
end;

function TScriptExecutorClient.Call(const AName: AnsiString;
  const AArguments: array of TScriptData): TScriptData;
var
  LValues: TArray<TScriptValue>;
  LResult: TScriptValue;
  LBuffer: AnsiString;
  LIndex: Integer;
  LSize: Cardinal;
  LCode: Integer;
begin
  SetLength(LValues, Length(AArguments));
  for LIndex := 0 to High(AArguments) do
  begin
    LValues[LIndex].Kind := AArguments[LIndex].Kind;
    LValues[LIndex].TextSize := 0;
    LValues[LIndex].IntegerValue := AArguments[LIndex].IntegerValue;
    LValues[LIndex].DoubleValue := AArguments[LIndex].DoubleValue;
    // The strings live in AArguments until the call returns
    LValues[LIndex].Text := PAnsiChar(AArguments[LIndex].Text);
  end;

  SetLength(LBuffer, MIN_TEXT_CAPACITY);
  LResult.Kind := SCRIPT_VALUE_NONE;
  LResult.IntegerValue := 0;
  LResult.DoubleValue := 0;
  LResult.Text := PAnsiChar(LBuffer);
  LResult.TextSize := Length(LBuffer);

  LCode := FExecutor.CallProcedure(PAnsiChar(AName), PScriptValue(LValues),
    Length(LValues), LResult);
  if LCode = SCRIPT_ERROR_BUFFER then
  begin
    // The procedure has run; only the text did not fit: take it, the call
    // must not be repeated
    SetLength(LBuffer, LResult.TextSize);
    LSize := LResult.TextSize;
    LCode := FExecutor.GetResultText(PAnsiChar(LBuffer), LSize);
    LResult.TextSize := LSize;
  end;
  Check(LCode);

  Result.Kind := LResult.Kind;
  Result.IntegerValue := LResult.IntegerValue;
  Result.DoubleValue := LResult.DoubleValue;
  Result.Text := '';
  if LResult.Kind = SCRIPT_VALUE_TEXT then
    // TextSize counts the zero terminator
    Result.Text := Copy(LBuffer, 1, LResult.TextSize - 1);
end;

function TScriptExecutorClient.GetGlobalInteger(const AName: AnsiString): Int64;
begin
  Check(FExecutor.GetGlobalInteger(PAnsiChar(AName), Result));
end;

function TScriptExecutorClient.GetGlobalDouble(const AName: AnsiString): Double;
begin
  Check(FExecutor.GetGlobalDouble(PAnsiChar(AName), Result));
end;

procedure TScriptExecutorClient.SetGlobalDouble(const AName: AnsiString;
  AValue: Double);
begin
  Check(FExecutor.SetGlobalDouble(PAnsiChar(AName), AValue));
end;

function TScriptExecutorClient.GetGlobalText(const AName: AnsiString): AnsiString;
var
  LBuffer: array[0..255] of AnsiChar;
  LSize: Cardinal;
  LCode: Integer;
begin
  LSize := SizeOf(LBuffer);
  LCode := FExecutor.GetGlobalText(PAnsiChar(AName), @LBuffer[0], LSize);
  if LCode = SCRIPT_ERROR_BUFFER then
  begin
    // LSize is now the size needed
    SetLength(Result, LSize);
    LCode := FExecutor.GetGlobalText(PAnsiChar(AName), PAnsiChar(Result), LSize);
    Check(LCode);
    Result := AnsiString(PAnsiChar(Result));
    Exit;
  end;
  Check(LCode);
  Result := AnsiString(PAnsiChar(@LBuffer[0]));
end;

procedure TScriptExecutorClient.SetGlobalText(const AName, AValue: AnsiString);
begin
  Check(FExecutor.SetGlobalText(PAnsiChar(AName), PAnsiChar(AValue)));
end;

function TScriptExecutorClient.GlobalCount: Integer;
var
  LCount: Cardinal;
begin
  Check(FExecutor.GetGlobalCount(LCount));
  Result := Integer(LCount);
end;

function TScriptExecutorClient.GlobalName(AIndex: Integer): AnsiString;
var
  LKind: Integer;
  LBuffer: array[0..255] of AnsiChar;
  LSize: Cardinal;
begin
  LSize := SizeOf(LBuffer);
  Check(FExecutor.GetGlobalInfo(Cardinal(AIndex), LKind, @LBuffer[0], LSize));
  Result := AnsiString(PAnsiChar(@LBuffer[0]));
end;

function TScriptExecutorClient.GlobalKind(AIndex: Integer): Integer;
var
  LBuffer: array[0..255] of AnsiChar;
  LSize: Cardinal;
begin
  LSize := SizeOf(LBuffer);
  Check(FExecutor.GetGlobalInfo(Cardinal(AIndex), Result, @LBuffer[0], LSize));
end;

procedure TScriptExecutorClient.SetEventHandlers(ARunLine: TScriptRunLineHandler;
  AException: TScriptExceptionHandler; AUserData: Pointer);
begin
  Check(FExecutor.SetEventHandlers(ARunLine, AException, AUserData));
end;

procedure TScriptExecutorClient.SetGlobalInteger(const AName: AnsiString;
  AValue: Int64);
begin
  Check(FExecutor.SetGlobalInteger(PAnsiChar(AName), AValue));
end;

end.
