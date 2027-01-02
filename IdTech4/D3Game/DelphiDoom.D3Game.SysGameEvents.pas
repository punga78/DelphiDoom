{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the events of sys that reach the game     }
{                                                                              }
{  Port of Doom 3 (id Software): game\script\Script_Thread.cpp                 }
{  (idThread::Event_Trigger, Event_CacheSoundShader, Event_InfluenceActive,    }
{  Event_FadeIn, Event_FadeOut, Event_FadeTo).                                 }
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
unit DelphiDoom.D3Game.SysGameEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.Machine, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   The handlers of the class of the threads for the events of <c>sys</c> that act on the game:
  ///   <c>trigger</c>, <c>cacheSoundShader</c>, <c>influenceActive</c> (the local player is under an influence) and
  ///   <c>fadeIn</c>, <c>fadeOut</c>, <c>fadeTo</c> (the fade of the view of the local player).
  /// </summary>
  TD3SysGameEvents = class
  public
    /// <summary>
    ///   Call it before <c>TD3SysWorldEvents.Declare</c>, which gives a neutral handler to what has none, and
    ///   before the scripts are compiled. The game is not owned and must live as long as the scripts run.
    /// </summary>
    class procedure Declare(const AMachine: TDoomScriptMachine; const AGame: TD3GameLocal); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.Thread,
  DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Camera, DelphiDoom.D3Game.SoundShaders.Intf,
  DelphiDoom.D3Game.Player, DelphiDoom.D3Game.Types, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Vec4;

const
  SEntityNotFound = 'Entity not found';
  SNotACamera = 'Entity is not a camera';

// idThread::Event_FadeIn, Event_FadeOut, Event_FadeTo: player->playerView.Fade( color and alpha, SEC2MS( time ) )
procedure FadeLocalPlayer(const AGame: TD3GameLocal; const AColor: TIdVec3; const AAlpha, ATime: Single);
var
  LPlayer: TD3Entity;
begin
  LPlayer := AGame.GetLocalPlayer;
  if LPlayer is TD3Player then
    TD3Player(LPlayer).FadeView(TIdVec4.Create(AColor.X, AColor.Y, AColor.Z, AAlpha),
      TDoomScriptConvert.SecToMs(ATime));
end;

class procedure TD3SysGameEvents.Declare(const AMachine: TDoomScriptMachine; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AMachine.Context.ThreadClass.AddEvent(AMachine.SysEvents.Trigger,
    procedure(const ATarget: TObject; const ADefinition: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LEntity: TD3Entity;
    begin
      // the interpreter has already ended the thread for a name with no entity
      LEntity := LGame.GetEntityByNumber(AArgs[0].IntValue);
      if not Assigned(LEntity) then
        Exit;
      LEntity.Signal(D3_SIG_TRIGGER);
      LEntity := LGame.GetEntityByNumber(AArgs[0].IntValue);
      if not Assigned(LEntity) then
        Exit;
      // the activator of a sys.trigger is the local player, not the thread nor the entity
      LEntity.ProcessEntityEvent(LGame.GetEvents.Activate, LGame.GetLocalPlayer);
      // ent->TriggerGuis(), on the entity if the activation has not removed it
      LEntity := LGame.GetEntityByNumber(AArgs[0].IntValue);
      if Assigned(LEntity) then
        LEntity.TriggerGuis;
    end);
  AMachine.Context.ThreadClass.AddEvent(AMachine.SysEvents.CacheSoundShader,
    procedure(const ATarget: TObject; const ADefinition: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LShaders: ID3SoundShaders;
    begin
      LShaders := LGame.GetSoundShaders;
      if Assigned(LShaders) then
        LShaders.FindShader(AArgs[0].StringValue);
    end);
  AMachine.Context.ThreadClass.AddEvent(AMachine.SysEvents.SetCamera,
    procedure(const ATarget: TObject; const ADefinition: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LEntity: TD3Entity;
    begin
      LEntity := LGame.GetEntityByNumber(AArgs[0].IntValue);
      if not Assigned(LEntity) then
        TDoomScriptThread(ATarget).Error(SEntityNotFound)
      else if not (LEntity is TD3Camera) then
        TDoomScriptThread(ATarget).Error(SNotACamera)
      else
        LGame.SetCamera(LEntity);
    end);
  AMachine.Context.ThreadClass.AddEvent(AMachine.SysEvents.InfluenceActive,
    procedure(const ATarget: TObject; const ADefinition: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LPlayer: TD3Entity;
    begin
      // player && player->GetInfluenceLevel()
      LThreads := LGame.GetScriptThreads;
      LPlayer := LGame.GetLocalPlayer;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(Ord((LPlayer is TD3Player) and (TD3Player(LPlayer).GetInfluenceLevel <> 0)));
    end);
  AMachine.Context.ThreadClass.AddEvent(AMachine.SysEvents.FirstPerson,
    procedure(const ATarget: TObject; const ADefinition: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      LGame.SetCamera(nil);
    end);
  AMachine.Context.ThreadClass.AddEvent(AMachine.SysEvents.FadeIn,
    procedure(const ATarget: TObject; const ADefinition: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      FadeLocalPlayer(LGame, AArgs[0].VectorValue, 0.0, AArgs[1].FloatValue);
    end);
  AMachine.Context.ThreadClass.AddEvent(AMachine.SysEvents.FadeOut,
    procedure(const ATarget: TObject; const ADefinition: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      FadeLocalPlayer(LGame, AArgs[0].VectorValue, 1.0, AArgs[1].FloatValue);
    end);
  AMachine.Context.ThreadClass.AddEvent(AMachine.SysEvents.FadeTo,
    procedure(const ATarget: TObject; const ADefinition: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      FadeLocalPlayer(LGame, AArgs[0].VectorValue, AArgs[1].FloatValue, AArgs[2].FloatValue);
    end);
end;

end.
