{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the world events of sys, not ported       }
{                                                                              }
{  Port of Doom 3 (id Software): the events of the CLASS_DECLARATION of        }
{  idThread (game\script\Script_Thread.cpp) that talk to parts of the game     }
{  which are not here.                                                         }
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
unit DelphiDoom.D3Game.SysWorldEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.Machine;

type
  /// <summary>
  ///   Gives the class of the threads a handler for the events of <c>sys</c> that nothing implements here (cvars,
  ///   persistant args, camera, traces, fades, music, damage, debug drawing, multiplayer), so that the real scripts
  ///   compile: the script compiler refuses a <c>sys</c> event without a handler. Such a handler warns (the first
  ///   time of each event, with the place in the script) and returns the neutral value of the return type: 0, an
  ///   empty string, a null vector, no entity. An event that already has a handler is left as it is.
  /// </summary>
  TD3SysWorldEvents = class
  strict private
    class procedure AddNeutral(const AMachine: TDoomScriptMachine; const AEvent: TDoomScriptEventDef); static;
  public
    /// <summary>Call it before the scripts are compiled</summary>
    class procedure Declare(const AMachine: TDoomScriptMachine); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.Types,DelphiDoom.DoomScript.SysEvents,
  DelphiDoom.DoomScript.ScriptProgram, DelphiDoom.DoomScript.Thread;

const
  SNotAvailable = 'sys.%s is not available: it does nothing and returns a neutral value';

class procedure TD3SysWorldEvents.Declare(const AMachine: TDoomScriptMachine);
var
  LSys: TDoomScriptSysEvents;
  LEvent: TDoomScriptEventDef;
begin
  LSys := AMachine.SysEvents;
  // getEntity, spawn, copySpawnArgs and the signals have the handlers of the library (the machine has a world)
  for LEvent in [LSys.Say, LSys.Trigger, LSys.SetCvar, LSys.GetCvar, LSys.ClearPersistantArgs,
    LSys.SetPersistantArg, LSys.GetPersistantString, LSys.GetPersistantFloat, LSys.GetPersistantVector,
    LSys.SetCamera, LSys.FirstPerson, LSys.Trace, LSys.TracePoint, LSys.GetTraceFraction, LSys.GetTraceEndPos,
    LSys.GetTraceNormal, LSys.GetTraceEntity, LSys.GetTraceJoint, LSys.GetTraceBody, LSys.FadeIn, LSys.FadeOut,
    LSys.FadeTo, LSys.SetShaderParm, LSys.StartMusic, LSys.RadiusDamage, LSys.IsClient, LSys.IsMultiplayer,
    LSys.CacheSoundShader, LSys.DebugLine, LSys.DebugArrow, LSys.DebugCircle, LSys.DebugBounds, LSys.DrawText,
    LSys.InfluenceActive] do
    if not AMachine.Context.ThreadClass.RespondsTo(LEvent) then
      AddNeutral(AMachine, LEvent);
end;

class procedure TD3SysWorldEvents.AddNeutral(const AMachine: TDoomScriptMachine;
  const AEvent: TDoomScriptEventDef);
var
  LProgram: TDoomScriptProgram;
  LWarned: Boolean;
begin
  // one call of this method per event: the closure owns its flag
  LProgram := AMachine.ScriptProgram;
  LWarned := False;
  AMachine.Context.ThreadClass.AddEvent(AEvent,
    procedure(const ATarget: TObject; const ADefinition: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      if not LWarned then
      begin
        LWarned := True;
        TDoomScriptThread(ATarget).Warning(Format(SNotAvailable, [string(ADefinition.Name)]));
      end;
      case ADefinition.ReturnType of
        DS_EVENT_INTEGER:
          LProgram.ReturnInteger(0);
        DS_EVENT_FLOAT:
          LProgram.ReturnFloat(0);
        DS_EVENT_VECTOR:
          LProgram.ReturnVector(TIdVec3.Create(0, 0, 0));
        DS_EVENT_STRING:
          LProgram.ReturnString('');
        DS_EVENT_ENTITY, DS_EVENT_ENTITY_NULL:
          LProgram.ReturnEntity(-1);
      end;
    end);
end;

end.
