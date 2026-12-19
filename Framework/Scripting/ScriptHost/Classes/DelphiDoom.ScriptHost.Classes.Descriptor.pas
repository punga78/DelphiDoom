{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - the table of the members of a class of scripts    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.Classes.Descriptor;

{$I DelphiDoom.ScriptHost.inc}

interface

uses
  System.Generics.Collections,
  ps_defs,
  ps_compiler,
  ps_runtime,
  DelphiDoom.ScriptHost.Classes.Intf,
  DelphiDoom.ScriptHost.Types;

type
  /// <summary>
  ///   The members of one class that scripts see, as data: the same list registers the class in
  ///   the compiler and in the interpreter
  /// </summary>
  TScriptClassDescriptor = class(TInterfacedObject, IScriptClassDescriptor)
  strict private
    type
      TMemberKind = (mkProperty, mkDefaultProperty, mkMethod, mkConstructor, mkVirtualMethod, mkVirtualConstructor);

      TMember = record
        Kind: TMemberKind;
        Name: string;
        Declaration: string;
        PropertyType: string;
        Access: TPSPropType;
        Reader: Pointer;
        Writer: Pointer;
        Code: Pointer;
        CompilerGames: TScriptGameSet;
        RuntimeGames: TScriptGameSet;
      end;

      TVariable = record
        Name: string;
        Instance: TScriptInstanceProvider;
      end;
  strict private
    FScriptName: string;
    FMembers: TList<TMember>;
    FVariables: TList<TVariable>;
    procedure AddMember(const AMember: TMember);
  public
    /// <summary>
    /// Creates a descriptor for one script class.
    /// </summary>
    /// <param name="AScriptName">
    ///   Name of the class for the compiler; an empty name raises EScriptHostException.
    /// </param>
    constructor Create(const AScriptName: string);
    destructor Destroy; override;
    /// <summary>
    /// The name of the class as the compiler knows it.
    /// </summary>
    function ScriptName: string;
    /// <summary>
    /// Adds a property that the compiler and the interpreter see in the same set of games.
    /// </summary>
    procedure AddProperty(const AName, AType: string; const AAccess: TPSPropType;
      const AReader, AWriter: Pointer;
      const AGames: TScriptGameSet = [sgDoom, sgHeretic, sgHexen, sgStrife]); overload;
    /// <summary>
    /// Adds a property whose compiler games may differ from its runtime games.
    /// </summary>
    procedure AddProperty(const AName, AType: string; const AAccess: TPSPropType;
      const AReader, AWriter: Pointer; const ACompilerGames, ARuntimeGames: TScriptGameSet); overload;
    /// <summary>
    /// Adds a property that only the interpreter registers: it is stored with an empty type and no
    /// compiler games.
    /// </summary>
    procedure AddRuntimeProperty(const AName: string; const AReader, AWriter: Pointer);
    /// <summary>
    /// Marks a property as the default (indexed) one of the class; it is registered for the compiler
    /// only.
    /// </summary>
    procedure AddDefaultProperty(const AName: string);
    /// <summary>
    /// Adds a method: the declaration goes to the compiler, the name and code address to the
    /// interpreter.
    /// </summary>
    procedure AddMethod(const ADeclaration, AName: string; const ACode: Pointer);
    /// <summary>
    /// Adds a method that the interpreter registers as virtual.
    /// </summary>
    procedure AddVirtualMethod(const ADeclaration, AName: string; const ACode: Pointer);
    /// <summary>
    /// Adds the constructor Create, declared as "Constructor Create" to the compiler.
    /// </summary>
    procedure AddConstructor(const ACode: Pointer);
    /// <summary>
    /// Adds a constructor that the interpreter registers as virtual.
    /// </summary>
    procedure AddVirtualConstructor(const ACode: Pointer);
    /// <summary>
    /// Adds a variable of this class that every script has; the instance is requested when a script
    /// is loaded.
    /// </summary>
    /// <param name="AInstance">Provider of the object bound to the variable; must not be nil.</param>
    procedure AddVariable(const AName: string; const AInstance: TScriptInstanceProvider);
    /// <summary>
    /// Lists the names of the properties the compiler has for a game, in the order they were added.
    /// </summary>
    function CompilerProperties(const AGame: TScriptGame): TArray<string>;
    /// <summary>
    /// Lists the names of the properties the interpreter has for a game, in the order they were
    /// added.
    /// </summary>
    function RuntimeProperties(const AGame: TScriptGame): TArray<string>;
    /// <summary>
    /// Registers the properties, the default property and the methods that exist for the game in a
    /// compile-time class, and declares the variables of this class.
    /// </summary>
    procedure RegisterCompiler(const ACompiler: TPSPascalCompiler; const AClass: TPSCompileTimeClass;
      const AGame: TScriptGame);
    /// <summary>
    /// Registers the properties and the methods that exist for the game in a runtime class.
    /// </summary>
    procedure RegisterRuntime(const AClass: TPSRuntimeClass; const AGame: TScriptGame);
    /// <summary>
    /// Binds each variable of this class to the object its provider returns now.
    /// </summary>
    procedure BindVariables(const AExec: TPSExec);
  end;

implementation

uses
  System.SysUtils;

{ TScriptClassDescriptor }

constructor TScriptClassDescriptor.Create(const AScriptName: string);
begin
  inherited Create;
  if AScriptName = '' then
    raise EScriptHostException.Create(SScriptClassWithoutName);
  FScriptName := AScriptName;
  FMembers := TList<TMember>.Create;
  FVariables := TList<TVariable>.Create;
end;

destructor TScriptClassDescriptor.Destroy;
begin
  FVariables.Free;
  FMembers.Free;
  inherited Destroy;
end;

function TScriptClassDescriptor.ScriptName: string;
begin
  Result := FScriptName;
end;

procedure TScriptClassDescriptor.AddMember(const AMember: TMember);
begin
  FMembers.Add(AMember);
end;

procedure TScriptClassDescriptor.AddProperty(const AName, AType: string;
  const AAccess: TPSPropType; const AReader, AWriter: Pointer; const AGames: TScriptGameSet);
begin
  AddProperty(AName, AType, AAccess, AReader, AWriter, AGames, AGames);
end;

procedure TScriptClassDescriptor.AddProperty(const AName, AType: string;
  const AAccess: TPSPropType; const AReader, AWriter: Pointer; const ACompilerGames,
  ARuntimeGames: TScriptGameSet);
var
  LMember: TMember;
begin
  LMember := Default(TMember);
  LMember.Kind := mkProperty;
  LMember.Name := AName;
  LMember.PropertyType := AType;
  LMember.Access := AAccess;
  LMember.Reader := AReader;
  LMember.Writer := AWriter;
  LMember.CompilerGames := ACompilerGames;
  LMember.RuntimeGames := ARuntimeGames;
  AddMember(LMember);
end;

procedure TScriptClassDescriptor.AddRuntimeProperty(const AName: string; const AReader,
  AWriter: Pointer);
begin
  AddProperty(AName, '', iptRW, AReader, AWriter, [], SCRIPT_ALL_GAMES);
end;

procedure TScriptClassDescriptor.AddDefaultProperty(const AName: string);
var
  LMember: TMember;
begin
  LMember := Default(TMember);
  LMember.Kind := mkDefaultProperty;
  LMember.Name := AName;
  LMember.CompilerGames := SCRIPT_ALL_GAMES;
  AddMember(LMember);
end;

procedure TScriptClassDescriptor.AddMethod(const ADeclaration, AName: string; const ACode: Pointer);
var
  LMember: TMember;
begin
  LMember := Default(TMember);
  LMember.Kind := mkMethod;
  LMember.Name := AName;
  LMember.Declaration := ADeclaration;
  LMember.Code := ACode;
  LMember.CompilerGames := SCRIPT_ALL_GAMES;
  LMember.RuntimeGames := SCRIPT_ALL_GAMES;
  AddMember(LMember);
end;

procedure TScriptClassDescriptor.AddVirtualMethod(const ADeclaration, AName: string; const ACode: Pointer);
var
  LMember: TMember;
begin
  AddMethod(ADeclaration, AName, ACode);
  LMember := FMembers.Last;
  LMember.Kind := mkVirtualMethod;
  FMembers[FMembers.Count - 1] := LMember;
end;

procedure TScriptClassDescriptor.AddVirtualConstructor(const ACode: Pointer);
var
  LMember: TMember;
begin
  AddConstructor(ACode);
  LMember := FMembers.Last;
  LMember.Kind := mkVirtualConstructor;
  FMembers[FMembers.Count - 1] := LMember;
end;

procedure TScriptClassDescriptor.AddConstructor(const ACode: Pointer);
var
  LMember: TMember;
begin
  LMember := Default(TMember);
  LMember.Kind := mkConstructor;
  LMember.Name := 'Create';
  LMember.Declaration := 'Constructor Create';
  LMember.Code := ACode;
  LMember.CompilerGames := SCRIPT_ALL_GAMES;
  LMember.RuntimeGames := SCRIPT_ALL_GAMES;
  AddMember(LMember);
end;

procedure TScriptClassDescriptor.AddVariable(const AName: string;
  const AInstance: TScriptInstanceProvider);
var
  LVariable: TVariable;
begin
  if not Assigned(AInstance) then
    raise EArgumentNilException.Create('AInstance');
  LVariable.Name := AName;
  LVariable.Instance := AInstance;
  FVariables.Add(LVariable);
end;

function TScriptClassDescriptor.CompilerProperties(const AGame: TScriptGame): TArray<string>;
var
  LMember: TMember;
  LNames: TList<string>;
begin
  LNames := TList<string>.Create;
  try
    for LMember in FMembers do
      if (LMember.Kind = mkProperty) and (AGame in LMember.CompilerGames) then
        LNames.Add(LMember.Name);
    Result := LNames.ToArray;
  finally
    LNames.Free;
  end;
end;

function TScriptClassDescriptor.RuntimeProperties(const AGame: TScriptGame): TArray<string>;
var
  LMember: TMember;
  LNames: TList<string>;
begin
  LNames := TList<string>.Create;
  try
    for LMember in FMembers do
      if (LMember.Kind = mkProperty) and (AGame in LMember.RuntimeGames) then
        LNames.Add(LMember.Name);
    Result := LNames.ToArray;
  finally
    LNames.Free;
  end;
end;

procedure TScriptClassDescriptor.RegisterCompiler(const ACompiler: TPSPascalCompiler;
  const AClass: TPSCompileTimeClass; const AGame: TScriptGame);
var
  LMember: TMember;
  LVariable: TVariable;
begin
  for LMember in FMembers do
  begin
    if not (AGame in LMember.CompilerGames) then
      Continue;
    case LMember.Kind of
      mkProperty:
        AClass.RegisterProperty(TbtString(LMember.Name), TbtString(LMember.PropertyType), LMember.Access);
      mkDefaultProperty:
        AClass.SetDefaultPropery(TbtString(LMember.Name));
      mkMethod, mkConstructor, mkVirtualMethod, mkVirtualConstructor:
        AClass.RegisterMethod(TbtString(LMember.Declaration));
    end;
  end;
  for LVariable in FVariables do
    AddImportedClassVariable(ACompiler, TbtString(LVariable.Name), TbtString(FScriptName));
end;

procedure TScriptClassDescriptor.RegisterRuntime(const AClass: TPSRuntimeClass;
  const AGame: TScriptGame);
var
  LMember: TMember;
begin
  for LMember in FMembers do
  begin
    if not (AGame in LMember.RuntimeGames) then
      Continue;
    case LMember.Kind of
      mkProperty:
        AClass.RegisterPropertyHelper(LMember.Reader, LMember.Writer, TbtString(LMember.Name));
      mkMethod:
        AClass.RegisterMethod(LMember.Code, TbtString(LMember.Name));
      mkConstructor:
        AClass.RegisterConstructor(LMember.Code, TbtString(LMember.Name));
      mkVirtualMethod:
        AClass.RegisterVirtualMethod(LMember.Code, TbtString(LMember.Name));
      mkVirtualConstructor:
        AClass.RegisterVirtualConstructor(LMember.Code, TbtString(LMember.Name));
    end;
  end;
end;

procedure TScriptClassDescriptor.BindVariables(const AExec: TPSExec);
var
  LVariable: TVariable;
begin
  for LVariable in FVariables do
    SetVariantToClass(AExec.GetVarNo(AExec.GetVar(TbtString(LVariable.Name))), LVariable.Instance());
end;

end.
