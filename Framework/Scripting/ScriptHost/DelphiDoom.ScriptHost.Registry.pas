{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - the registry of the host functions                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  It is the "units" list of ps_import.pas (a sorted list of names with the    }
{  list of functions of each) as a class.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.Registry;

interface

uses
  System.Classes,
  ps_compiler,
  ps_runtime,
  DelphiDoom.ScriptHost.Intf,
  DelphiDoom.ScriptHost.ScriptFunctionGroup.Intf, DelphiDoom.ScriptHost.ScriptFunctionRegistry.Intf;

type
  /// <summary>The functions that scripts can call, by unit of script, in alphabetical order</summary>
  TScriptFunctionRegistry = class(TInterfacedObject, IScriptFunctionRegistry)
  strict private
    FUnits: TStringList;
    function ListOf(const AUnitName: string): TObject;
  public
    /// <summary>
    /// Creates an empty registry; unit names are kept sorted and compared ignoring case.
    /// </summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    /// Registers a script unit: asks the group for its functions and stores them under the
    /// upper-cased unit name.
    /// </summary>
    /// <param name="AGroup">
    ///   Group to register; nil, an empty unit name or a name already registered raise
    ///   EScriptHostException.
    /// </param>
    procedure AddGroup(const AGroup: IScriptFunctionGroup);
    /// <summary>
    /// Forgets a script unit and its functions; does nothing if it is not registered.
    /// </summary>
    procedure RemoveGroup(const AUnitName: string);
    /// <summary>
    /// Tells whether a unit with that name is registered, ignoring case.
    /// </summary>
    function Contains(const AUnitName: string): Boolean;
    /// <summary>
    /// Lists the registered unit names in alphabetical order.
    /// </summary>
    function UnitNames: TArray<string>;
    /// <summary>
    /// Lists the unit names that a script loads with uses all: every registered unit except SYSTEM,
    /// upper-cased, in alphabetical order.
    /// </summary>
    function CompilerUnitNames: TArray<string>;
    /// <summary>
    /// Gives the export declarations of a unit, one per line separated by CR LF.
    /// </summary>
    /// <returns>The text, empty if the unit is not registered.</returns>
    function Declarations(const AUnitName: string): string;
    /// <summary>
    /// Marks every function of every unit as not yet registered by the compiler.
    /// </summary>
    procedure Reset;
    /// <summary>
    /// Gives the declarations of a unit to the compiler.
    /// </summary>
    /// <returns>False if the unit is not registered.</returns>
    function RegisterCompiler(const AUnitName: string; const ACompiler: TPSPascalCompiler): Boolean;
    /// <summary>
    /// Gives the interpreter the routines of a unit, only for functions registered by the compiler
    /// since the last Reset.
    /// </summary>
    /// <returns>False if the unit is not registered.</returns>
    function RegisterExecutor(const AUnitName: string; const AExecutor: TPSExec): Boolean;
    /// <summary>
    /// Gives the interpreter the compiler-registered functions of every registered unit, SYSTEM
    /// included.
    /// </summary>
    procedure RegisterExecutorForAll(const AExecutor: TPSExec);
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.ScriptHost.FunctionList,
  DelphiDoom.ScriptHost.Types;

{ TScriptFunctionRegistry }

constructor TScriptFunctionRegistry.Create;
begin
  inherited Create;
  FUnits := TStringList.Create;
  // the case of a name does not matter and the names are always in order
  FUnits.Sorted := True;
  FUnits.Duplicates := dupError;
end;

destructor TScriptFunctionRegistry.Destroy;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FUnits.Count - 1 do
    FUnits.Objects[LIndex].Free;
  FUnits.Free;
  inherited Destroy;
end;

function TScriptFunctionRegistry.ListOf(const AUnitName: string): TObject;
var
  LIndex: Integer;
begin
  LIndex := FUnits.IndexOf(AUnitName);
  if LIndex < 0 then
    Result := nil
  else
    Result := FUnits.Objects[LIndex];
end;

procedure TScriptFunctionRegistry.AddGroup(const AGroup: IScriptFunctionGroup);
var
  LList: TScriptFunctionList;
  LName: string;
begin
  if not Assigned(AGroup) then
    raise EScriptHostException.Create(SScriptGroupIsNil);
  LName := UpperCase(AGroup.UnitName);
  if LName = '' then
    raise EScriptHostException.Create(SScriptUnitWithoutName);
  if Contains(LName) then
    raise EScriptHostException.CreateFmt(SScriptUnitAlreadyRegistered, [LName]);
  LList := TScriptFunctionList.Create(LName);
  try
    AGroup.Describe(LList);
  except
    LList.Free;
    raise;
  end;
  FUnits.AddObject(LName, LList);
end;

procedure TScriptFunctionRegistry.RemoveGroup(const AUnitName: string);
var
  LIndex: Integer;
begin
  LIndex := FUnits.IndexOf(AUnitName);
  if LIndex < 0 then
    Exit;
  FUnits.Objects[LIndex].Free;
  FUnits.Delete(LIndex);
end;

function TScriptFunctionRegistry.Contains(const AUnitName: string): Boolean;
begin
  Result := FUnits.IndexOf(AUnitName) >= 0;
end;

function TScriptFunctionRegistry.UnitNames: TArray<string>;
var
  LIndex: Integer;
begin
  SetLength(Result, FUnits.Count);
  for LIndex := 0 to FUnits.Count - 1 do
    Result[LIndex] := FUnits[LIndex];
end;

function TScriptFunctionRegistry.CompilerUnitNames: TArray<string>;
var
  LIndex: Integer;
  LCount: Integer;
begin
  SetLength(Result, FUnits.Count);
  LCount := 0;
  for LIndex := 0 to FUnits.Count - 1 do
    if UpperCase(FUnits[LIndex]) <> SCRIPT_UNIT_SYSTEM then
    begin
      Result[LCount] := UpperCase(FUnits[LIndex]);
      Inc(LCount);
    end;
  SetLength(Result, LCount);
end;

function TScriptFunctionRegistry.Declarations(const AUnitName: string): string;
var
  LList: TObject;
begin
  LList := ListOf(AUnitName);
  if not Assigned(LList) then
    Result := ''
  else
    Result := TScriptFunctionList(LList).Declarations;
end;

procedure TScriptFunctionRegistry.Reset;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FUnits.Count - 1 do
    TScriptFunctionList(FUnits.Objects[LIndex]).Reset;
end;

function TScriptFunctionRegistry.RegisterCompiler(const AUnitName: string;
  const ACompiler: TPSPascalCompiler): Boolean;
var
  LList: TObject;
begin
  LList := ListOf(AUnitName);
  Result := Assigned(LList);
  if Result then
    TScriptFunctionList(LList).RegisterCompiler(ACompiler);
end;

function TScriptFunctionRegistry.RegisterExecutor(const AUnitName: string;
  const AExecutor: TPSExec): Boolean;
var
  LList: TObject;
begin
  LList := ListOf(AUnitName);
  Result := Assigned(LList);
  if Result then
    TScriptFunctionList(LList).RegisterExecutor(AExecutor);
end;

procedure TScriptFunctionRegistry.RegisterExecutorForAll(const AExecutor: TPSExec);
var
  LIndex: Integer;
begin
  for LIndex := 0 to FUnits.Count - 1 do
    TScriptFunctionList(FUnits.Objects[LIndex]).RegisterExecutor(AExecutor);
end;

end.
