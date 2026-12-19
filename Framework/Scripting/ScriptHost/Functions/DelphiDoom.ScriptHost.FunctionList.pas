{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - the functions of one unit of script               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  It is the TProcedureList of ps_proclist.pas, without the manual memory:     }
{  the same rules for the declarations, the names and the "computed" flag.     }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.FunctionList;

interface

uses
  System.Generics.Collections,
  ps_defs,
  ps_compiler,
  ps_runtime,
  DelphiDoom.ScriptHost.Intf,
  DelphiDoom.ScriptHost.Types;

type
  /// <summary>
  ///   The functions of one unit of script, in the order in which they were added. A group writes
  ///   them through IScriptFunctionTable; the registry gives them to the compiler and to the
  ///   interpreter
  /// </summary>
  TScriptFunctionList = class(TObject, IScriptFunctionTable)
  strict private
    FUnitName: string;
    FEntries: TList<TScriptFunctionEntry>;
  public
    // the registry owns the list and hands it to the groups as an interface: no reference counting
    /// <summary>
    /// Answers interface queries by the plain GetInterface lookup; the list is owned by the registry,
    /// not reference counted.
    /// </summary>
    /// <returns>0 on success, E_NOINTERFACE otherwise.</returns>
    function QueryInterface(const AIID: TGUID; out AObject): HResult; stdcall;
    /// <summary>
    /// Does nothing to the lifetime: the registry owns the list, so interface references do not
    /// count.
    /// </summary>
    /// <returns>Always -1.</returns>
    function _AddRef: Integer; stdcall;
    /// <summary>
    /// Does nothing to the lifetime: the registry owns the list, so interface references do not
    /// count.
    /// </summary>
    /// <returns>Always -1.</returns>
    function _Release: Integer; stdcall;
    /// <summary>
    /// Creates an empty function list for a script unit.
    /// </summary>
    /// <param name="AUnitName">Name of the script unit the list belongs to.</param>
    constructor Create(const AUnitName: string);
    destructor Destroy; override;
    /// <summary>
    /// Adds a plain function. The declaration is trimmed and a closing semicolon is added when
    /// missing; an empty declaration is ignored.
    /// </summary>
    /// <param name="ADeclaration">Declaration as the script compiler reads it.</param>
    /// <param name="ACode">Address of the routine the interpreter calls.</param>
    procedure Add(const ADeclaration: string; const ACode: Pointer);
    /// <summary>
    /// Adds a function that returns an object of a script class: the compiler reads the declaration
    /// with the given result type, tools show the export declaration. An empty declaration is
    /// ignored.
    /// </summary>
    /// <param name="AResultType">Class name used as the compiler-side result type.</param>
    /// <param name="AExportDeclaration">Declaration listed by Declarations.</param>
    procedure AddWithCustomResult(const ADeclaration, AResultType, AExportDeclaration: string;
      const ACode: Pointer);
    /// <summary>
    /// Adds a function implemented by a method of an object; the interpreter calls it with AInstance
    /// as Self. An empty declaration is ignored.
    /// </summary>
    /// <param name="AInstance">Object bound as Self; nil raises EArgumentNilException.</param>
    procedure AddMethod(const ADeclaration: string; const AInstance: TObject; const ACode: Pointer);
    /// <summary>
    /// Adds a method of an object that returns an object of a script class (see AddWithCustomResult).
    /// An empty declaration is ignored.
    /// </summary>
    /// <param name="AInstance">Object bound as Self; nil raises EArgumentNilException.</param>
    procedure AddMethodWithCustomResult(const ADeclaration, AResultType, AExportDeclaration: string;
      const AInstance: TObject; const ACode: Pointer);
    /// <summary>Registers every function in the compiler and keeps the names it gives</summary>
    procedure RegisterCompiler(const ACompiler: TPSPascalCompiler);
    /// <summary>Registers in the interpreter the functions that the compiler has registered</summary>
    procedure RegisterExecutor(const AExecutor: TPSExec);
    /// <summary>The functions have to be registered by the compiler again before the interpreter gets them</summary>
    procedure Reset;
    /// <summary>The export declarations, one for each line (CR LF)</summary>
    function Declarations: string;
    /// <summary>
    /// Number of functions added so far.
    /// </summary>
    function Count: Integer;
    /// <summary>
    /// Name of the script unit this list belongs to.
    /// </summary>
    property ListName: string read FUnitName;
  end;

implementation

uses
  System.SysUtils;

{ TScriptFunctionList }

function TScriptFunctionList.QueryInterface(const AIID: TGUID; out AObject): HResult;
begin
  if GetInterface(AIID, AObject) then
    Result := 0
  else
    Result := -2147467262; // E_NOINTERFACE
end;

function TScriptFunctionList._AddRef: Integer;
begin
  Result := -1;
end;

function TScriptFunctionList._Release: Integer;
begin
  Result := -1;
end;

constructor TScriptFunctionList.Create(const AUnitName: string);
begin
  inherited Create;
  FUnitName := AUnitName;
  FEntries := TList<TScriptFunctionEntry>.Create;
end;

destructor TScriptFunctionList.Destroy;
begin
  FEntries.Free;
  inherited Destroy;
end;

procedure TScriptFunctionList.Add(const ADeclaration: string; const ACode: Pointer);
var
  LEntry: TScriptFunctionEntry;
  LDeclaration: string;
begin
  LDeclaration := Trim(ADeclaration);
  if LDeclaration = '' then
    Exit;
  if LDeclaration[Length(LDeclaration)] <> ';' then
    LDeclaration := LDeclaration + ';';
  LEntry.Code := ACode;
  LEntry.Instance := nil;
  LEntry.Declaration := LDeclaration;
  LEntry.ResultType := '';
  LEntry.ExportDeclaration := LDeclaration;
  LEntry.Name := '';
  LEntry.Computed := True;
  FEntries.Add(LEntry);
end;

procedure TScriptFunctionList.AddWithCustomResult(const ADeclaration, AResultType,
  AExportDeclaration: string; const ACode: Pointer);
var
  LEntry: TScriptFunctionEntry;
  LDeclaration: string;
begin
  LDeclaration := Trim(ADeclaration);
  if LDeclaration = '' then
    Exit;
  if LDeclaration[Length(LDeclaration)] <> ';' then
    LDeclaration := LDeclaration + ';';
  LEntry.Code := ACode;
  LEntry.Instance := nil;
  LEntry.Declaration := LDeclaration;
  LEntry.ResultType := AResultType;
  LEntry.ExportDeclaration := AExportDeclaration;
  LEntry.Name := '';
  LEntry.Computed := True;
  FEntries.Add(LEntry);
end;

procedure TScriptFunctionList.AddMethod(const ADeclaration: string; const AInstance: TObject;
  const ACode: Pointer);
var
  LCount: Integer;
  LEntry: TScriptFunctionEntry;
begin
  if not Assigned(AInstance) then
    raise EArgumentNilException.Create('AInstance');
  LCount := FEntries.Count;
  Add(ADeclaration, ACode);
  // an empty declaration is ignored by Add
  if FEntries.Count > LCount then
  begin
    LEntry := FEntries[LCount];
    LEntry.Instance := AInstance;
    FEntries[LCount] := LEntry;
  end;
end;

procedure TScriptFunctionList.AddMethodWithCustomResult(const ADeclaration, AResultType,
  AExportDeclaration: string; const AInstance: TObject; const ACode: Pointer);
var
  LCount: Integer;
  LEntry: TScriptFunctionEntry;
begin
  if not Assigned(AInstance) then
    raise EArgumentNilException.Create('AInstance');
  LCount := FEntries.Count;
  AddWithCustomResult(ADeclaration, AResultType, AExportDeclaration, ACode);
  if FEntries.Count > LCount then
  begin
    LEntry := FEntries[LCount];
    LEntry.Instance := AInstance;
    FEntries[LCount] := LEntry;
  end;
end;

procedure TScriptFunctionList.RegisterCompiler(const ACompiler: TPSPascalCompiler);
var
  LIndex: Integer;
  LEntry: TScriptFunctionEntry;
  LRegistered: TPSRegProc;
begin
  for LIndex := 0 to FEntries.Count - 1 do
  begin
    LEntry := FEntries[LIndex];
    if LEntry.ResultType <> '' then
      LRegistered := ACompiler.AddDelphiFunctionWithRTLObjectResult(TbtString(LEntry.Declaration),
        TbtString(LEntry.ResultType))
    else
      LRegistered := ACompiler.AddDelphiFunction(TbtString(LEntry.Declaration));
    if Assigned(LRegistered) then
    begin
      LEntry.Name := string(LRegistered.Name);
      LEntry.Computed := True;
      FEntries[LIndex] := LEntry;
    end;
  end;
end;

procedure TScriptFunctionList.RegisterExecutor(const AExecutor: TPSExec);
var
  LIndex: Integer;
begin
  for LIndex := 0 to FEntries.Count - 1 do
    if FEntries[LIndex].Computed then
      // RegisterDelphiFunction is RegisterDelphiMethod with a nil Self
      AExecutor.RegisterDelphiMethod(FEntries[LIndex].Instance, FEntries[LIndex].Code,
        TbtString(FEntries[LIndex].Name), cdRegister);
end;

procedure TScriptFunctionList.Reset;
var
  LIndex: Integer;
  LEntry: TScriptFunctionEntry;
begin
  for LIndex := 0 to FEntries.Count - 1 do
  begin
    LEntry := FEntries[LIndex];
    LEntry.Computed := False;
    FEntries[LIndex] := LEntry;
  end;
end;

function TScriptFunctionList.Declarations: string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := 0 to FEntries.Count - 1 do
    Result := Result + FEntries[LIndex].ExportDeclaration + #13#10;
end;

function TScriptFunctionList.Count: Integer;
begin
  Result := FEntries.Count;
end;

end.
