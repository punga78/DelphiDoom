{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idFuncEmitter (func_emitter)              }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idFuncEmitter: Spawn,  }
{  Event_Activate). Save, Restore and the snapshots are not ported; the        }
{  particles themselves belong to the renderer.                                }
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
unit DelphiDoom.D3Game.FuncEmitter;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Local, DelphiDoom.D3Game.StaticEntity, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idFuncEmitter: a static entity whose model is a particle emitter. <c>activate</c> starts and stops it by
  ///   the shader parameters that the particle system reads; with <c>start_off</c> it is born stopped and with
  ///   <c>cycleTrigger</c> every activation starts it again.
  /// </summary>
  TD3FuncEmitter = class(TD3StaticEntity)
  strict private
    FEmitterHidden: Boolean;
    procedure SpawnEmitter;
    function GameSeconds: Single;
  protected
    /// <summary>idFuncEmitter::Event_Activate: it replaces the activate of the static entity</summary>
    procedure ActivateEmitter; virtual;
  public
    /// <summary>idFuncEmitter::Spawn (the spawns of idEntity and idStaticEntity run first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idFuncEmitter::Save: hidden (the emitter is stopped); the shader parameters are of idEntity</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idFuncEmitter::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
    /// <summary>
    ///   Declares <c>idFuncEmitter</c> (superclass <c>idStaticEntity</c>); call it before
    ///   <c>TD3ClassSystem.Init</c>.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal); static;
    /// <summary>The emitter is stopped (it is not the hidden flag of the entity)</summary>
    property EmitterHidden: Boolean read FEmitterHidden;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types;

const
  SEmitterClass = 'idFuncEmitter';
  SStaticClass = 'idStaticEntity';
  // the time of the stop of an emitter that is born stopped
  START_OFF_STOP_TIME = 1;

class procedure TD3FuncEmitter.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  DeclareEvents(AClasses.Declare(SEmitterClass, SStaticClass,
    function: TD3Class
    begin
      Result := TD3FuncEmitter.Create(LGame, LGame);
    end, TD3FuncEmitter.SpawnClass), AEvents);
end;

class procedure TD3FuncEmitter.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3FuncEmitter(ATarget).ActivateEmitter;
    end);
end;

class procedure TD3FuncEmitter.SpawnClass(const AInstance: TD3Class);
begin
  TD3FuncEmitter(AInstance).SpawnEmitter;
end;

class procedure TD3FuncEmitter.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
begin
  ASave.WriteBool(TD3FuncEmitter(AInstance).FEmitterHidden);
end;

class procedure TD3FuncEmitter.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
begin
  TD3FuncEmitter(AInstance).FEmitterHidden := ARestore.ReadBool;
end;

// MS2SEC( gameLocal.time )
function TD3FuncEmitter.GameSeconds: Single;
begin
  Result := 0;
  if Assigned(Game) then
    Result := Game.GetTime * D3_MS2SEC;
end;

procedure TD3FuncEmitter.SpawnEmitter;
var
  LSeconds: Single;
begin
  FEmitterHidden := SpawnArgs.GetBool('start_off');
  if not FEmitterHidden then
    Exit;
  LSeconds := START_OFF_STOP_TIME * D3_MS2SEC;
  SetShaderParm(D3_SHADERPARM_PARTICLE_STOPTIME, LSeconds);
end;

procedure TD3FuncEmitter.ActivateEmitter;
var
  LSeconds: Single;
begin
  LSeconds := GameSeconds;
  if FEmitterHidden or SpawnArgs.GetBool('cycleTrigger') then
  begin
    SetShaderParm(D3_SHADERPARM_PARTICLE_STOPTIME, 0);
    SetShaderParm(D3_SHADERPARM_TIMEOFFSET, -LSeconds);
    FEmitterHidden := False;
  end
  else
  begin
    SetShaderParm(D3_SHADERPARM_PARTICLE_STOPTIME, LSeconds);
    FEmitterHidden := True;
  end;
end;

end.
