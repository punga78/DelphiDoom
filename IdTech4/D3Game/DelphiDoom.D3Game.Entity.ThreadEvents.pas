{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the thread events of idEntity             }
{                                                                              }
{  Port of Doom 3 (id Software): game\Entity.cpp (Event_WaitFrame, Event_Wait, }
{  Event_HasFunction, Event_CallFunction). A script calls them inside a method }
{  of an object, where a bare waitFrame() is an event of the object itself.    }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Entity.ThreadEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.Machine, DelphiDoom.DoomScript.Thread, DelphiDoom.D3Game.ClassBase;

type
  /// <summary>
  ///   The events of <c>idEntity</c> that act on the thread that sends them: <c>waitFrame</c>, <c>wait</c>,
  ///   <c>hasFunction</c> and <c>callFunction</c>. Without them a loop of a script object never waits.
  /// </summary>
  TD3EntityThreadEvents = class sealed
  strict private
    class function RunningThread(const AMachine: TDoomScriptMachine): TDoomScriptThread; static;
    class procedure HasFunction(const AMachine: TDoomScriptMachine; const AEntityNumber: Integer;
      const AName: AnsiString); static;
    class procedure CallFunction(const AMachine: TDoomScriptMachine; const AEntityNumber: Integer;
      const AName: AnsiString); static;
  public
    /// <summary>The handlers on the type <c>idEntity</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const AMachine: TDoomScriptMachine); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.Defs,
  DelphiDoom.DoomScript.ScriptObject, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Types;

const
  SWaitOutsideThread = 'Event ''wait'' called from outside thread';
  SCallOutsideThread = 'Event ''callFunction'' called from outside thread';
  SUnknownFunction = 'Unknown function ''%s'' in ''%s''';
  SWrongParameterCount = 'Function ''%s'' has the wrong number of parameters for ''callFunction''';
  SWrongType = 'Function ''%s'' is the wrong type for ''callFunction''';

class function TD3EntityThreadEvents.RunningThread(const AMachine: TDoomScriptMachine): TDoomScriptThread;
begin
  Result := TDoomScriptThread.CurrentThread(AMachine.Context);
end;

class procedure TD3EntityThreadEvents.HasFunction(const AMachine: TDoomScriptMachine; const AEntityNumber: Integer;
  const AName: AnsiString);
var
  LObject: TDoomScriptObject;
begin
  LObject := AMachine.Entities.ObjectOf(AEntityNumber);
  AMachine.ScriptProgram.ReturnFloat(Ord(Assigned(LObject) and Assigned(LObject.GetFunction(AName))));
end;

class procedure TD3EntityThreadEvents.CallFunction(const AMachine: TDoomScriptMachine; const AEntityNumber: Integer;
  const AName: AnsiString);
var
  LThread: TDoomScriptThread;
  LObject: TDoomScriptObject;
  LFunction: TDoomScriptFunction;
  LTypeName: AnsiString;
begin
  LThread := RunningThread(AMachine);
  if not Assigned(LThread) then
    raise ED3GameException.Create(SCallOutsideThread);
  LObject := AMachine.Entities.ObjectOf(AEntityNumber);
  LFunction := nil;
  LTypeName := '';
  if Assigned(LObject) and LObject.HasObject then
  begin
    LFunction := LObject.GetFunction(AName);
    LTypeName := LObject.GetTypeName;
  end;
  if not Assigned(LFunction) then
    raise ED3GameException.CreateFmt(SUnknownFunction, [string(AName), string(LTypeName)]);
  if LFunction.TypeDef.NumParameters <> 1 then
    raise ED3GameException.CreateFmt(SWrongParameterCount, [string(AName)]);
  if not LObject.GetTypeDef.Inherits(LFunction.TypeDef.GetParmType(0)) then
    raise ED3GameException.CreateFmt(SWrongType, [string(AName)]);
  // the arguments of the event are not valid after this call
  LThread.CallFunction(AEntityNumber, LFunction, False);
end;

class procedure TD3EntityThreadEvents.Declare(const AType: TD3TypeInfo; const AMachine: TDoomScriptMachine);
var
  LMachine: TDoomScriptMachine;
begin
  LMachine := AMachine;
  AType.AddEvent(LMachine.Events.Define('waitFrame'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThread: TDoomScriptThread;
    begin
      LThread := RunningThread(LMachine);
      if Assigned(LThread) then
        LThread.WaitFrame;
    end);
  AType.AddEvent(LMachine.Events.Define('wait', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThread: TDoomScriptThread;
    begin
      LThread := RunningThread(LMachine);
      if not Assigned(LThread) then
        raise ED3GameException.Create(SWaitOutsideThread);
      LThread.WaitSec(AArgs[0].FloatValue);
    end);
  AType.AddEvent(LMachine.Events.Define('hasFunction', 's', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      HasFunction(LMachine, TD3Entity(ATarget).EntityNumber, AArgs[0].StringValue);
    end);
  AType.AddEvent(LMachine.Events.Define('callFunction', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      CallFunction(LMachine, TD3Entity(ATarget).EntityNumber, AArgs[0].StringValue);
    end);
end;

end.
