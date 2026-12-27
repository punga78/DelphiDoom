{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the script objects of the actors          }
{                                                                              }
{  Written for this repository: an adapter over the script machine.            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.ScriptActors;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.Machine, DelphiDoom.D3Game.ActorScripts.Intf,
  DelphiDoom.D3Game.ObjectFunctions.Intf;

type
  /// <summary><c>ID3ActorScripts</c> and <c>ID3ObjectFunctions</c> over a script machine (not owned)</summary>
  TD3ScriptActors = class(TInterfacedObject, ID3ActorScripts, ID3ObjectFunctions)
  strict private
    FMachine: TDoomScriptMachine;
    function VariableData(const AEntityNumber: Integer; const AName: AnsiString;
      const AKind: TDoomScriptEType): PByte;
  public
    /// <summary>The adapter of a machine</summary>
    constructor Create(const AMachine: TDoomScriptMachine);
    /// <summary>A new thread of that name</summary>
    function CreateThread(const AName: AnsiString): ID3ScriptThread;
    /// <summary>Whether the object has that function</summary>
    function HasFunction(const AEntityNumber: Integer; const AName: AnsiString): Boolean;
    /// <summary>The type of the object; empty if the entity has none</summary>
    function GetTypeName(const AEntityNumber: Integer): AnsiString;
    /// <summary>idScriptObject::ClearObject</summary>
    procedure ClearObject(const AEntityNumber: Integer);
    /// <summary>Writes a boolean of the object</summary>
    procedure SetBoolean(const AEntityNumber: Integer; const AName: AnsiString; const AValue: Boolean);
    /// <summary>Reads a boolean of the object</summary>
    function GetBoolean(const AEntityNumber: Integer; const AName: AnsiString): Boolean;
    /// <summary>Writes a float of the object</summary>
    procedure SetFloat(const AEntityNumber: Integer; const AName: AnsiString; const AValue: Single);
    /// <summary>Runs <c>destroy</c></summary>
    procedure Deconstruct(const AEntityNumber: Integer);
    /// <summary>
    ///   The checks of idTarget_CallObjectFunction::Event_Activate, then a new thread (it deletes itself) that calls
    ///   the method with a clear stack and starts at once
    /// </summary>
    function StartObjectFunction(const AEntityNumber: Integer; const AName: AnsiString): TD3ObjectCallResult;
  end;

implementation

uses
  DelphiDoom.DoomScript.Defs, DelphiDoom.DoomScript.ScriptObject, DelphiDoom.DoomScript.Thread,
  DelphiDoom.D3Game.ScriptThread;

constructor TD3ScriptActors.Create(const AMachine: TDoomScriptMachine);
begin
  inherited Create;
  FMachine := AMachine;
end;

function TD3ScriptActors.CreateThread(const AName: AnsiString): ID3ScriptThread;
begin
  Result := TD3ScriptThread.Create(FMachine, AName);
end;

function TD3ScriptActors.HasFunction(const AEntityNumber: Integer; const AName: AnsiString): Boolean;
var
  LObject: TDoomScriptObject;
begin
  LObject := FMachine.Entities.ObjectOf(AEntityNumber);
  Result := Assigned(LObject) and Assigned(LObject.GetFunction(AName));
end;

function TD3ScriptActors.GetTypeName(const AEntityNumber: Integer): AnsiString;
var
  LObject: TDoomScriptObject;
begin
  Result := '';
  LObject := FMachine.Entities.ObjectOf(AEntityNumber);
  if Assigned(LObject) and LObject.HasObject then
    Result := LObject.GetTypeName;
end;

procedure TD3ScriptActors.ClearObject(const AEntityNumber: Integer);
var
  LObject: TDoomScriptObject;
begin
  LObject := FMachine.Entities.ObjectOf(AEntityNumber);
  if Assigned(LObject) and LObject.HasObject then
    LObject.ClearObject;
end;

function TD3ScriptActors.VariableData(const AEntityNumber: Integer; const AName: AnsiString;
  const AKind: TDoomScriptEType): PByte;
var
  LObject: TDoomScriptObject;
  LOffset: Integer;
begin
  Result := nil;
  LObject := FMachine.Entities.ObjectOf(AEntityNumber);
  if not Assigned(LObject) then
    Exit;
  LOffset := LObject.GetVariable(AName, AKind);
  if LOffset >= 0 then
    Result := LObject.DataPtr(LOffset, SizeOf(Integer));
end;

procedure TD3ScriptActors.SetBoolean(const AEntityNumber: Integer; const AName: AnsiString; const AValue: Boolean);
var
  LData: PByte;
begin
  LData := VariableData(AEntityNumber, AName, evBoolean);
  if Assigned(LData) then
    PInteger(LData)^ := Ord(AValue);
end;

function TD3ScriptActors.GetBoolean(const AEntityNumber: Integer; const AName: AnsiString): Boolean;
var
  LData: PByte;
begin
  LData := VariableData(AEntityNumber, AName, evBoolean);
  Result := Assigned(LData) and (PInteger(LData)^ <> 0);
end;

procedure TD3ScriptActors.SetFloat(const AEntityNumber: Integer; const AName: AnsiString; const AValue: Single);
var
  LData: PByte;
begin
  LData := VariableData(AEntityNumber, AName, evFloat);
  if Assigned(LData) then
    PSingle(LData)^ := AValue;
end;

procedure TD3ScriptActors.Deconstruct(const AEntityNumber: Integer);
begin
  FMachine.DeconstructScriptObject(AEntityNumber);
end;

function TD3ScriptActors.StartObjectFunction(const AEntityNumber: Integer;
  const AName: AnsiString): TD3ObjectCallResult;
var
  LObject: TDoomScriptObject;
  LFunction: TDoomScriptFunction;
  LThread: TDoomScriptThread;
begin
  LObject := FMachine.Entities.ObjectOf(AEntityNumber);
  if not Assigned(LObject) or not LObject.HasObject then
    Exit(ocrNoObject);
  LFunction := LObject.GetFunction(AName);
  if not Assigned(LFunction) then
    Exit(ocrNoFunction);
  if LFunction.TypeDef.NumParameters <> 1 then
    Exit(ocrWrongParameters);
  if not LObject.GetTypeDef.Inherits(LFunction.TypeDef.GetParmType(0)) then
    Exit(ocrWrongType);
  // a thread that is not manual: it is freed by the machine when the function ends, also after waiting
  LThread := FMachine.CreateThread;
  LThread.CallFunction(AEntityNumber, LFunction, True);
  LThread.Start;
  Result := ocrStarted;
end;

end.
