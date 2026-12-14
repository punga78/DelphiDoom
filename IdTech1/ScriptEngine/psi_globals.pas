//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Pascal Script RTL - global variables.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit psi_globals;
{$I Doom32.inc}

interface

uses
  d_delphi,
  SysUtils,
  Classes,
  ps_compiler,
  ps_runtime,
  DelphiDoom.ScriptHost.Classes.Intf,
  DelphiDoom.ScriptHost.Variables.Intf;

// The variables of the scripts of the map and of the world (Delphi Doom ScriptHost library:
// TScriptVariables, created by PS_InitGlobals); this unit keeps the old API
type
  TGlobalVariablesList = IScriptVariables;

var
  mapvars: IScriptVariables;
  worldvars: IScriptVariables;

//==============================================================================
//
// PS_GetMapStr
//
//==============================================================================
function PS_GetMapStr(const AName: string): string;

//==============================================================================
//
// PS_SetMapStr
//
//==============================================================================
procedure PS_SetMapStr(const AName: string; const AValue: string);

//==============================================================================
//
// PS_GetMapInt
//
//==============================================================================
function PS_GetMapInt(const AName: string): integer;

//==============================================================================
//
// PS_SetMapInt
//
//==============================================================================
procedure PS_SetMapInt(const AName: string; const AValue: integer);

//==============================================================================
//
// PS_GetMapFloat
//
//==============================================================================
function PS_GetMapFloat(const AName: string): float;

//==============================================================================
//
// PS_SetMapFloat
//
//==============================================================================
procedure PS_SetMapFloat(const AName: string; const AValue: float);

//==============================================================================
//
// PS_GetWorldStr
//
//==============================================================================
function PS_GetWorldStr(const AName: string): string;

//==============================================================================
//
// PS_SetWorldStr
//
//==============================================================================
procedure PS_SetWorldStr(const AName: string; const AValue: string);

//==============================================================================
//
// PS_GetWorldInt
//
//==============================================================================
function PS_GetWorldInt(const AName: string): integer;

//==============================================================================
//
// PS_SetWorldInt
//
//==============================================================================
procedure PS_SetWorldInt(const AName: string; const AValue: integer);

//==============================================================================
//
// PS_GetWorldFloat
//
//==============================================================================
function PS_GetWorldFloat(const AName: string): float;

//==============================================================================
//
// PS_SetWorldFloat
//
//==============================================================================
procedure PS_SetWorldFloat(const AName: string; const AValue: float);

//==============================================================================
//
// PS_InitGlobals
//
//==============================================================================
procedure PS_InitGlobals;

//==============================================================================
//
// PS_ShutDownGlobals
//
//==============================================================================
procedure PS_ShutDownGlobals;

// Script Runtime Helpers
// Global strings
type
  TGlobalStrings = class(TObject)
  protected
    FList: IScriptVariables;
    function Get(const AName: string): string; virtual;
    procedure Put(const AName: string; const AValue: string); virtual;
  public
    /// <summary>Binds the accessor to the variables that it reads and writes</summary>
    constructor Create(const AList: IScriptVariables); virtual;
  end;

  // stile-ok: S05 le classi delle variabili degli script sono registrate con questi nomi e stanno in questa unit
  TMapStrings = class(TGlobalStrings)
  public
    /// <summary>Binds the class to the variables of the map or of the world</summary>
    constructor Create; reintroduce;
    /// <summary>The variable with the given name</summary>
    property value[const Name: string]: string read Get write Put; default;
  end;

  TWorldStrings = class(TGlobalStrings)
  public
    /// <summary>Binds the class to the variables of the map or of the world</summary>
    constructor Create; reintroduce;
    /// <summary>The variable with the given name</summary>
    property value[const Name: string]: string read Get write Put; default;
  end;

// Script Runtime Helpers
// Global integers
type
  TGlobalIntegers = class(TObject)
  protected
    FList: IScriptVariables;
    function Get(const AName: string): integer; virtual;
    procedure Put(const AName: string; const AValue: integer); virtual;
  public
    /// <summary>Binds the accessor to the variables that it reads and writes</summary>
    constructor Create(const AList: IScriptVariables); virtual;
  end;

  TMapIntegers = class(TGlobalIntegers)
  public
    /// <summary>Binds the class to the variables of the map or of the world</summary>
    constructor Create; reintroduce;
    /// <summary>The variable with the given name</summary>
    property value[const Name: string]: integer read Get write Put; default;
  end;

  TWorldIntegers = class(TGlobalIntegers)
  public
    /// <summary>Binds the class to the variables of the map or of the world</summary>
    constructor Create; reintroduce;
    /// <summary>The variable with the given name</summary>
    property value[const Name: string]: integer read Get write Put; default;
  end;

// Script Runtime Helpers
// Global floats
type
  TGlobalFloats = class(TObject)
  protected
    FList: IScriptVariables;
    function Get(const AName: string): float; virtual;
    procedure Put(const AName: string; const AValue: float); virtual;
  public
    /// <summary>Binds the accessor to the variables that it reads and writes</summary>
    constructor Create(const AList: IScriptVariables); virtual;
  end;

  TMapFloats = class(TGlobalFloats)
  public
    /// <summary>Binds the class to the variables of the map or of the world</summary>
    constructor Create; reintroduce;
    /// <summary>The variable with the given name</summary>
    property value[const Name: string]: float read Get write Put; default;
  end;

  TWorldFloats = class(TGlobalFloats)
  public
    /// <summary>Binds the class to the variables of the map or of the world</summary>
    constructor Create; reintroduce;
    /// <summary>The variable with the given name</summary>
    property value[const Name: string]: float read Get write Put; default;
  end;

//==============================================================================
//
// PS_DescribeGlobalClasses
// The classes of the variables of the scripts (MapStrings, WorldIntegers...)
// for the compiler and the interpreter
//
//==============================================================================
procedure PS_DescribeGlobalClasses(const ACatalog: IScriptClassCatalog);

//==============================================================================
//
// PS_ConfigureVariables
// The files and the failure of the variables, given by the composition root
//
//==============================================================================
procedure PS_ConfigureVariables(const AFiles: IScriptVariablesFiles;
  const AFailure: IScriptVariablesFailure);

type
  /// <summary>
  ///   The routines of the variables of the scripts, as static methods with the names of the old free routines (issue
  ///   #266): the accessors of Map/World variables, the console commands and the accessors of the classes of the
  ///   scripts. The old names stay in the interface as one line delegates
  /// </summary>
  TScriptGlobalImports = class sealed
  strict private
    class function PS_NewVariables: IScriptVariables; static;
    class procedure CmdGetVar(const AFirst, ASecond: string; const AVariables: IScriptVariables;
      const ADescription: string); static;
    class procedure CmdGetWorldVar(const AFirst, ASecond: string); static;
    class procedure CmdGetMapVar(const AFirst, ASecond: string); static;
    class procedure CmdSetVar(const AFirst, ASecond: string; const AVariables: IScriptVariables;
      const ADescription: string); static;
    class procedure CmdSetWorldVar(const AFirst, ASecond: string); static;
    class procedure CmdSetMapVar(const AFirst, ASecond: string); static;
    class procedure TWorldFloatsvalue_W(Self: TWorldFloats; const AValue: single; const AName: string); static;
    class procedure TWorldFloatsvalue_R(Self: TWorldFloats; var AValue: single; const AName: string); static;
    class procedure TMapFloatsvalue_W(Self: TMapFloats; const AValue: single; const AName: string); static;
    class procedure TMapFloatsvalue_R(Self: TMapFloats; var AValue: single; const AName: string); static;
    class procedure TWorldIntegersvalue_W(Self: TWorldIntegers; const AValue: integer; const AName: string); static;
    class procedure TWorldIntegersvalue_R(Self: TWorldIntegers; var AValue: integer; const AName: string); static;
    class procedure TMapIntegersvalue_W(Self: TMapIntegers; const AValue: integer; const AName: string); static;
    class procedure TMapIntegersvalue_R(Self: TMapIntegers; var AValue: integer; const AName: string); static;
    class procedure TWorldStringsvalue_W(Self: TWorldStrings; const AValue: string; const AName: string); static;
    class procedure TWorldStringsvalue_R(Self: TWorldStrings; var AValue: string; const AName: string); static;
    class procedure TMapStringsvalue_W(Self: TMapStrings; const AValue: string; const AName: string); static;
    class procedure TMapStringsvalue_R(Self: TMapStrings; var AValue: string; const AName: string); static;
  public
    /// <summary>Gives the files and the failure of the variables (composition root)</summary>
    class procedure PS_ConfigureVariables(const AFiles: IScriptVariablesFiles;
      const AFailure: IScriptVariablesFailure); static;
    /// <summary>Script function GetMapStr of the variables</summary>
    class function PS_GetMapStr(const AName: string): string; static;
    /// <summary>Script function SetMapStr of the variables</summary>
    class procedure PS_SetMapStr(const AName: string; const AValue: string); static;
    /// <summary>Script function GetMapInt of the variables</summary>
    class function PS_GetMapInt(const AName: string): integer; static;
    /// <summary>Script function SetMapInt of the variables</summary>
    class procedure PS_SetMapInt(const AName: string; const AValue: integer); static;
    /// <summary>Script function GetMapFloat of the variables</summary>
    class function PS_GetMapFloat(const AName: string): float; static;
    /// <summary>Script function SetMapFloat of the variables</summary>
    class procedure PS_SetMapFloat(const AName: string; const AValue: float); static;
    /// <summary>Script function GetWorldStr of the variables</summary>
    class function PS_GetWorldStr(const AName: string): string; static;
    /// <summary>Script function SetWorldStr of the variables</summary>
    class procedure PS_SetWorldStr(const AName: string; const AValue: string); static;
    /// <summary>Script function GetWorldInt of the variables</summary>
    class function PS_GetWorldInt(const AName: string): integer; static;
    /// <summary>Script function SetWorldInt of the variables</summary>
    class procedure PS_SetWorldInt(const AName: string; const AValue: integer); static;
    /// <summary>Script function GetWorldFloat of the variables</summary>
    class function PS_GetWorldFloat(const AName: string): float; static;
    /// <summary>Script function SetWorldFloat of the variables</summary>
    class procedure PS_SetWorldFloat(const AName: string; const AValue: float); static;
    /// <summary>Creates the variables of the map and of the world and adds their console commands</summary>
    class procedure PS_InitGlobals; static;
    /// <summary>Releases what PS_InitGlobals created</summary>
    class procedure PS_ShutDownGlobals; static;
    /// <summary>The classes of the variables of the scripts (MapStrings, WorldIntegers...)</summary>
    class procedure PS_DescribeGlobalClasses(const ACatalog: IScriptClassCatalog); static;
  end;

implementation

uses
  c_cmds,
  i_system,
  DelphiDoom.ScriptHost.Factory;

var
  // given by the composition root
  ps_variables_files: IScriptVariablesFiles = nil;
  ps_variables_failure: IScriptVariablesFailure = nil;

//==============================================================================
//
// PS_ConfigureVariables
//
//==============================================================================
class procedure TScriptGlobalImports.PS_ConfigureVariables(const AFiles: IScriptVariablesFiles;
  const AFailure: IScriptVariablesFailure);
begin
  ps_variables_files := AFiles;
  ps_variables_failure := AFailure;
end;

procedure PS_ConfigureVariables(const AFiles: IScriptVariablesFiles;
  const AFailure: IScriptVariablesFailure);
begin
  TScriptGlobalImports.PS_ConfigureVariables(AFiles, AFailure);
end;

//==============================================================================
//
// TScriptGlobalImports.PS_NewVariables
//
//==============================================================================
class function TScriptGlobalImports.PS_NewVariables: IScriptVariables;
begin
  if (not Assigned(ps_variables_files)) or (not Assigned(ps_variables_failure)) then
    I_Error('PS_ConfigureVariables() was not called: the variables of the scripts are missing');
  Result := TScriptHostFactory.CreateVariables(ps_variables_files, ps_variables_failure);
end;

//==============================================================================
//
// PS_GetMapStr
//
//==============================================================================
class function TScriptGlobalImports.PS_GetMapStr(const AName: string): string;
begin
  Result := mapvars.StrVal[AName];
end;

function PS_GetMapStr(const AName: string): string;
begin
  Result := TScriptGlobalImports.PS_GetMapStr(AName);
end;

//==============================================================================
//
// PS_SetMapStr
//
//==============================================================================
class procedure TScriptGlobalImports.PS_SetMapStr(const AName: string; const AValue: string);
begin
  mapvars.StrVal[AName] := AValue;
end;

procedure PS_SetMapStr(const AName: string; const AValue: string);
begin
  TScriptGlobalImports.PS_SetMapStr(AName, AValue);
end;

//==============================================================================
//
// PS_GetMapInt
//
//==============================================================================
class function TScriptGlobalImports.PS_GetMapInt(const AName: string): integer;
begin
  Result := mapvars.IntVal[AName];
end;

function PS_GetMapInt(const AName: string): integer;
begin
  Result := TScriptGlobalImports.PS_GetMapInt(AName);
end;

//==============================================================================
//
// PS_SetMapInt
//
//==============================================================================
class procedure TScriptGlobalImports.PS_SetMapInt(const AName: string; const AValue: integer);
begin
  mapvars.IntVal[AName] := AValue;
end;

procedure PS_SetMapInt(const AName: string; const AValue: integer);
begin
  TScriptGlobalImports.PS_SetMapInt(AName, AValue);
end;

//==============================================================================
//
// PS_GetMapFloat
//
//==============================================================================
class function TScriptGlobalImports.PS_GetMapFloat(const AName: string): float;
begin
  Result := mapvars.FloatVal[AName];
end;

function PS_GetMapFloat(const AName: string): float;
begin
  Result := TScriptGlobalImports.PS_GetMapFloat(AName);
end;

//==============================================================================
//
// PS_SetMapFloat
//
//==============================================================================
class procedure TScriptGlobalImports.PS_SetMapFloat(const AName: string; const AValue: float);
begin
  mapvars.FloatVal[AName] := AValue;
end;

procedure PS_SetMapFloat(const AName: string; const AValue: float);
begin
  TScriptGlobalImports.PS_SetMapFloat(AName, AValue);
end;

//==============================================================================
//
// PS_GetWorldStr
//
//==============================================================================
class function TScriptGlobalImports.PS_GetWorldStr(const AName: string): string;
begin
  Result := worldvars.StrVal[AName];
end;

function PS_GetWorldStr(const AName: string): string;
begin
  Result := TScriptGlobalImports.PS_GetWorldStr(AName);
end;

//==============================================================================
//
// PS_SetWorldStr
//
//==============================================================================
class procedure TScriptGlobalImports.PS_SetWorldStr(const AName: string; const AValue: string);
begin
  worldvars.StrVal[AName] := AValue;
end;

procedure PS_SetWorldStr(const AName: string; const AValue: string);
begin
  TScriptGlobalImports.PS_SetWorldStr(AName, AValue);
end;

//==============================================================================
//
// PS_GetWorldInt
//
//==============================================================================
class function TScriptGlobalImports.PS_GetWorldInt(const AName: string): integer;
begin
  Result := worldvars.IntVal[AName];
end;

function PS_GetWorldInt(const AName: string): integer;
begin
  Result := TScriptGlobalImports.PS_GetWorldInt(AName);
end;

//==============================================================================
//
// PS_SetWorldInt
//
//==============================================================================
class procedure TScriptGlobalImports.PS_SetWorldInt(const AName: string; const AValue: integer);
begin
  worldvars.IntVal[AName] := AValue;
end;

procedure PS_SetWorldInt(const AName: string; const AValue: integer);
begin
  TScriptGlobalImports.PS_SetWorldInt(AName, AValue);
end;

//==============================================================================
//
// PS_GetWorldFloat
//
//==============================================================================
class function TScriptGlobalImports.PS_GetWorldFloat(const AName: string): float;
begin
  Result := worldvars.FloatVal[AName];
end;

function PS_GetWorldFloat(const AName: string): float;
begin
  Result := TScriptGlobalImports.PS_GetWorldFloat(AName);
end;

//==============================================================================
//
// PS_SetWorldFloat
//
//==============================================================================
class procedure TScriptGlobalImports.PS_SetWorldFloat(const AName: string; const AValue: float);
begin
  worldvars.FloatVal[AName] := AValue;
end;

procedure PS_SetWorldFloat(const AName: string; const AValue: float);
begin
  TScriptGlobalImports.PS_SetWorldFloat(AName, AValue);
end;

//==============================================================================
//
// TScriptGlobalImports.CmdGetVar
//
//==============================================================================
class procedure TScriptGlobalImports.CmdGetVar(const AFirst, ASecond: string; const AVariables: IScriptVariables;
  const ADescription: string);
var
  LNames: string;
  LName, LRest: string;
begin
  if AFirst = '' then
  begin
    printf('Please specify the names of the %s variables to display.'#13#10, [ADescription]);
    Exit;
  end;

  LNames := UpperCase(Trim(AFirst + ' ' + ASecond));
  repeat
    splitstring_ch(LNames, LName, LRest);
    if LName <> '' then
    begin
      if AVariables.HasString(LName) then
        printf('[%s]=%s'#13#10, [LName, AVariables.StrVal[LName]])
      else if AVariables.HasInteger(LName) then
        printf('[%s]=%d'#13#10, [LName, AVariables.IntVal[LName]])
      else if AVariables.HasFloat(LName) then
        printf('[%s]=%2.3f'#13#10, [LName, AVariables.FloatVal[LName]])
      else
        printf('[%s] - (undeclared %s variable)'#13#10, [LName, ADescription]);
    end;
    LNames := strtrim(LRest);
  until LNames = '';
end;

//==============================================================================
//
// TScriptGlobalImports.CmdGetWorldVar
//
//==============================================================================
class procedure TScriptGlobalImports.CmdGetWorldVar(const AFirst, ASecond: string);
begin
  CmdGetVar(AFirst, ASecond, worldvars, 'world');
end;

//==============================================================================
//
// TScriptGlobalImports.CmdGetMapVar
//
//==============================================================================
class procedure TScriptGlobalImports.CmdGetMapVar(const AFirst, ASecond: string);
begin
  CmdGetVar(AFirst, ASecond, mapvars, 'map');
end;

//==============================================================================
//
// TScriptGlobalImports.CmdSetVar
//
//==============================================================================
class procedure TScriptGlobalImports.CmdSetVar(const AFirst, ASecond: string; const AVariables: IScriptVariables;
  const ADescription: string);
begin
  if AFirst = '' then
  begin
    printf('Please specify the names of the %s variable to set.'#13#10, [ADescription]);
    Exit;
  end;

  if ASecond = '' then
  begin
    AVariables.StrVal[AFirst] := '';
    Exit;
  end;

  if CharPos(' ', ASecond) > 0 then
  begin
    AVariables.StrVal[AFirst] := ASecond;
    Exit;
  end;

  if AVariables.HasString(AFirst) then
    AVariables.StrVal[AFirst] := ASecond
  else if AVariables.HasInteger(AFirst) then
    AVariables.IntVal[AFirst] := atoi(ASecond)
  else if AVariables.HasFloat(AFirst) then
    AVariables.FloatVal[AFirst] := atof(ASecond)
  else
  begin
    if StrIsInteger(ASecond) then
      AVariables.IntVal[AFirst] := atoi(ASecond)
    else if TDelphiRoutines.StrIsFloat(ASecond) then
      AVariables.FloatVal[AFirst] := atof(ASecond)
    else
      AVariables.StrVal[AFirst] := ASecond
  end;
end;

//==============================================================================
//
// TScriptGlobalImports.CmdSetWorldVar
//
//==============================================================================
class procedure TScriptGlobalImports.CmdSetWorldVar(const AFirst, ASecond: string);
begin
  CmdSetVar(AFirst, ASecond, worldvars, 'world');
end;

//==============================================================================
//
// TScriptGlobalImports.CmdSetMapVar
//
//==============================================================================
class procedure TScriptGlobalImports.CmdSetMapVar(const AFirst, ASecond: string);
begin
  CmdSetVar(AFirst, ASecond, mapvars, 'map');
end;

var
  RTL_MapVarS: TMapStrings;
  RTL_WorldVarS: TWorldStrings;
  RTL_MapVarI: TMapIntegers;
  RTL_WorldVarI: TWorldIntegers;
  RTL_MapVarF: TMapFloats;
  RTL_WorldVarF: TWorldFloats;

//==============================================================================
//
// PS_InitGlobals
//
//==============================================================================
class procedure TScriptGlobalImports.PS_InitGlobals;
begin
  mapvars := PS_NewVariables;
  worldvars := PS_NewVariables;

  RTL_MapVarS := TMapStrings.Create;
  RTL_WorldVarS := TWorldStrings.Create;
  RTL_MapVarI := TMapIntegers.Create;
  RTL_WorldVarI := TWorldIntegers.Create;
  RTL_MapVarF := TMapFloats.Create;
  RTL_WorldVarF := TWorldFloats.Create;

  C_AddCmd('getworldvar', @TScriptGlobalImports.CmdGetWorldVar);
  C_AddCmd('getmapvar', @TScriptGlobalImports.CmdGetMapVar);
  C_AddCmd('setworldvar', @TScriptGlobalImports.CmdSetWorldVar);
  C_AddCmd('setmapvar', @TScriptGlobalImports.CmdSetMapVar);
end;

procedure PS_InitGlobals;
begin
  TScriptGlobalImports.PS_InitGlobals;
end;

//==============================================================================
//
// PS_ShutDownGlobals
//
//==============================================================================
class procedure TScriptGlobalImports.PS_ShutDownGlobals;
begin
  RTL_MapVarS.Free;
  RTL_WorldVarS.Free;
  RTL_MapVarI.Free;
  RTL_WorldVarI.Free;
  RTL_MapVarF.Free;
  RTL_WorldVarF.Free;

  mapvars := nil;
  worldvars := nil;
end;

procedure PS_ShutDownGlobals;
begin
  TScriptGlobalImports.PS_ShutDownGlobals;
end;

//==============================================================================
// TGlobalStrings.Create
//
// Script Runtime Helpers
// Global strings
//
//==============================================================================
constructor TGlobalStrings.Create(const AList: IScriptVariables);
begin
  FList := AList;
  inherited Create;
end;

//==============================================================================
//
// TGlobalStrings.Get
//
//==============================================================================
function TGlobalStrings.Get(const AName: string): string;
begin
  Result := FList.GetString(AName);
end;

//==============================================================================
//
// TGlobalStrings.Put
//
//==============================================================================
procedure TGlobalStrings.Put(const AName: string; const AValue: string);
begin
  FList.PutString(AName, AValue);
end;

//==============================================================================
//
// TMapStrings.Create
//
//==============================================================================
constructor TMapStrings.Create;
begin
  inherited Create(mapvars);
end;

//==============================================================================
//
// TWorldStrings.Create
//
//==============================================================================
constructor TWorldStrings.Create;
begin
  inherited Create(worldvars);
end;

//==============================================================================
// TGlobalIntegers.Create
//
// Script Runtime Helpers
// Global integers
//
//==============================================================================
constructor TGlobalIntegers.Create(const AList: IScriptVariables);
begin
  FList := AList;
  inherited Create;
end;

//==============================================================================
//
// TGlobalIntegers.Get
//
//==============================================================================
function TGlobalIntegers.Get(const AName: string): integer;
begin
  Result := FList.GetInteger(AName);
end;

//==============================================================================
//
// TGlobalIntegers.Put
//
//==============================================================================
procedure TGlobalIntegers.Put(const AName: string; const AValue: integer);
begin
  FList.PutInteger(AName, AValue);
end;

//==============================================================================
//
// TMapIntegers.Create
//
//==============================================================================
constructor TMapIntegers.Create;
begin
  inherited Create(mapvars);
end;

//==============================================================================
//
// TWorldIntegers.Create
//
//==============================================================================
constructor TWorldIntegers.Create;
begin
  inherited Create(worldvars);
end;

//==============================================================================
// TGlobalFloats.Create
//
// Script Runtime Helpers
// Global floats
//
//==============================================================================
constructor TGlobalFloats.Create(const AList: IScriptVariables);
begin
  FList := AList;
  inherited Create;
end;

//==============================================================================
//
// TGlobalFloats.Get
//
//==============================================================================
function TGlobalFloats.Get(const AName: string): float;
begin
  Result := FList.GetFloat(AName);
end;

//==============================================================================
//
// TGlobalFloats.Put
//
//==============================================================================
procedure TGlobalFloats.Put(const AName: string; const AValue: float);
begin
  FList.PutFloat(AName, AValue);
end;

//==============================================================================
//
// TMapFloats.Create
//
//==============================================================================
constructor TMapFloats.Create;
begin
  inherited Create(mapvars);
end;

//==============================================================================
//
// TWorldFloats.Create
//
//==============================================================================
constructor TWorldFloats.Create;
begin
  inherited Create(worldvars);
end;

(* === run-time registration functions === *)

//==============================================================================
//
// TScriptGlobalImports.TWorldFloatsvalue_W
//
//==============================================================================
class procedure TScriptGlobalImports.TWorldFloatsvalue_W(Self: TWorldFloats; const AValue: single; const AName: string);
begin
  Self.value[AName] := AValue;
end;

//==============================================================================
//
// TScriptGlobalImports.TWorldFloatsvalue_R
//
//==============================================================================
class procedure TScriptGlobalImports.TWorldFloatsvalue_R(Self: TWorldFloats; var AValue: single; const AName: string);
begin
  AValue := Self.value[AName];
end;

//==============================================================================
//
// TScriptGlobalImports.TMapFloatsvalue_W
//
//==============================================================================
class procedure TScriptGlobalImports.TMapFloatsvalue_W(Self: TMapFloats; const AValue: single; const AName: string);
begin
  Self.value[AName] := AValue;
end;

//==============================================================================
//
// TScriptGlobalImports.TMapFloatsvalue_R
//
//==============================================================================
class procedure TScriptGlobalImports.TMapFloatsvalue_R(Self: TMapFloats; var AValue: single; const AName: string);
begin
  AValue := Self.value[AName];
end;

//==============================================================================
//
// TScriptGlobalImports.TWorldIntegersvalue_W
//
//==============================================================================
class procedure TScriptGlobalImports.TWorldIntegersvalue_W(Self: TWorldIntegers; const AValue: integer; const AName: string);
begin
  Self.value[AName] := AValue;
end;

//==============================================================================
//
// TScriptGlobalImports.TWorldIntegersvalue_R
//
//==============================================================================
class procedure TScriptGlobalImports.TWorldIntegersvalue_R(Self: TWorldIntegers; var AValue: integer; const AName: string);
begin
  AValue := Self.value[AName];
end;

//==============================================================================
//
// TScriptGlobalImports.TMapIntegersvalue_W
//
//==============================================================================
class procedure TScriptGlobalImports.TMapIntegersvalue_W(Self: TMapIntegers; const AValue: integer; const AName: string);
begin
  Self.value[AName] := AValue;
end;

//==============================================================================
//
// TScriptGlobalImports.TMapIntegersvalue_R
//
//==============================================================================
class procedure TScriptGlobalImports.TMapIntegersvalue_R(Self: TMapIntegers; var AValue: integer; const AName: string);
begin
  AValue := Self.value[AName];
end;

//==============================================================================
//
// TScriptGlobalImports.TWorldStringsvalue_W
//
//==============================================================================
class procedure TScriptGlobalImports.TWorldStringsvalue_W(Self: TWorldStrings; const AValue: string; const AName: string);
begin
  Self.value[AName] := AValue;
end;

//==============================================================================
//
// TScriptGlobalImports.TWorldStringsvalue_R
//
//==============================================================================
class procedure TScriptGlobalImports.TWorldStringsvalue_R(Self: TWorldStrings; var AValue: string; const AName: string);
begin
  AValue := Self.value[AName];
end;

//==============================================================================
//
// TScriptGlobalImports.TMapStringsvalue_W
//
//==============================================================================
class procedure TScriptGlobalImports.TMapStringsvalue_W(Self: TMapStrings; const AValue: string; const AName: string);
begin
  Self.value[AName] := AValue;
end;

//==============================================================================
//
// TScriptGlobalImports.TMapStringsvalue_R
//
//==============================================================================
class procedure TScriptGlobalImports.TMapStringsvalue_R(Self: TMapStrings; var AValue: string; const AName: string);
begin
  AValue := Self.value[AName];
end;

//==============================================================================
//
// PS_DescribeGlobalClasses
// The classes of the variables of the scripts (MapStrings, WorldIntegers...)
//
//==============================================================================
class procedure TScriptGlobalImports.PS_DescribeGlobalClasses(const ACatalog: IScriptClassCatalog);
var
  LClass: IScriptClassDescriptor;
begin
  LClass := ACatalog.AddClass('!TMapStrings', TMapStrings);
  LClass.AddConstructor(@TMapStrings.Create);
  LClass.AddProperty('value', 'string string', iptRW, @TScriptGlobalImports.TMapStringsvalue_R, @TScriptGlobalImports.TMapStringsvalue_W);
  LClass.AddDefaultProperty('value');
  LClass.AddVariable('MapStrings',
    function: TObject
    begin
      Result := RTL_MapVarS;
    end);

  LClass := ACatalog.AddClass('!TWorldStrings', TWorldStrings);
  LClass.AddConstructor(@TWorldStrings.Create);
  LClass.AddProperty('value', 'string string', iptRW, @TScriptGlobalImports.TWorldStringsvalue_R, @TScriptGlobalImports.TWorldStringsvalue_W);
  LClass.AddDefaultProperty('value');
  LClass.AddVariable('WorldStrings',
    function: TObject
    begin
      Result := RTL_WorldVarS;
    end);

  LClass := ACatalog.AddClass('!TMapIntegers', TMapIntegers);
  LClass.AddConstructor(@TMapIntegers.Create);
  LClass.AddProperty('value', 'integer string', iptRW, @TScriptGlobalImports.TMapIntegersvalue_R, @TScriptGlobalImports.TMapIntegersvalue_W);
  LClass.AddDefaultProperty('value');
  LClass.AddVariable('MapIntegers',
    function: TObject
    begin
      Result := RTL_MapVarI;
    end);

  LClass := ACatalog.AddClass('!TWorldIntegers', TWorldIntegers);
  LClass.AddConstructor(@TWorldIntegers.Create);
  LClass.AddProperty('value', 'integer string', iptRW, @TScriptGlobalImports.TWorldIntegersvalue_R, @TScriptGlobalImports.TWorldIntegersvalue_W);
  LClass.AddDefaultProperty('value');
  LClass.AddVariable('WorldIntegers',
    function: TObject
    begin
      Result := RTL_WorldVarI;
    end);

  LClass := ACatalog.AddClass('!TMapFloats', TMapFloats);
  LClass.AddConstructor(@TMapFloats.Create);
  LClass.AddProperty('value', 'single string', iptRW, @TScriptGlobalImports.TMapFloatsvalue_R, @TScriptGlobalImports.TMapFloatsvalue_W);
  LClass.AddDefaultProperty('value');
  LClass.AddVariable('MapFloats',
    function: TObject
    begin
      Result := RTL_MapVarF;
    end);

  LClass := ACatalog.AddClass('!TWorldFloats', TWorldFloats);
  LClass.AddConstructor(@TWorldFloats.Create);
  LClass.AddProperty('value', 'single string', iptRW, @TScriptGlobalImports.TWorldFloatsvalue_R, @TScriptGlobalImports.TWorldFloatsvalue_W);
  LClass.AddDefaultProperty('value');
  LClass.AddVariable('WorldFloats',
    function: TObject
    begin
      Result := RTL_WorldVarF;
    end);
end;

procedure PS_DescribeGlobalClasses(const ACatalog: IScriptClassCatalog);
begin
  TScriptGlobalImports.PS_DescribeGlobalClasses(ACatalog);
end;

end.

