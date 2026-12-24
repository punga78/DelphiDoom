{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idFuncRadioChatter                        }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idFuncRadioChatter:    }
{  Spawn, Save, Restore, Event_Activate, Event_ResetRadioHud).                 }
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
unit DelphiDoom.D3Game.FuncRadioChatter;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idFuncRadioChatter (<c>func_radiochatter</c>): <c>activate</c> puts the radio up on the hud of the player and
  ///   plays <c>snd_radiochatter</c> on the radio channel of the player; after the sound (or <c>time</c> seconds
  ///   without one) the radio goes down and the targets are activated
  /// </summary>
  TD3FuncRadioChatter = class(TD3Entity)
  strict private
    FTime: Single;
    FResetRadioHud: TDoomScriptEventDef;
    procedure EventActivate(const AActivator: TD3Entity);
    procedure EventResetRadioHud(const AActivator: TD3Entity);
    function PlayerOf(const AActivator: TD3Entity): TD3Entity;
  public
    /// <summary>A radio chatter that posts <c>AResetRadioHud</c> (<c>&lt;resetradiohud&gt;</c>) to itself</summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
      const AResetRadioHud: TDoomScriptEventDef);
    /// <summary>idFuncRadioChatter::Spawn: <c>time</c>, 5 seconds by default</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idFuncRadioChatter::Save: time</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idFuncRadioChatter::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   Declares <c>idFuncRadioChatter</c> (superclass <c>idEntity</c>) with its events; call it before
    ///   <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal); static;
    /// <summary>time: the seconds the radio stays up</summary>
    property Time: Single read FTime;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Player;

const
  SRadioChatterClass = 'idFuncRadioChatter';
  SResetRadioHudEvent = '<resetradiohud>';
  SRadioChatterSound: AnsiString = 'snd_radiochatter';
  // SND_CHANNEL_RADIO of Game.h and SSF_GLOBAL of sound.h
  D3_SND_CHANNEL_RADIO = 11;
  D3_SSF_GLOBAL = 1 shl 3;
  // the radio stays up 150 ms after the sound
  RADIO_AFTER_SOUND_MS = 150;
  MS_TO_SEC: Single = 0.001;

constructor TD3FuncRadioChatter.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
  const AResetRadioHud: TDoomScriptEventDef);
begin
  inherited Create(AWorld, AEventCanceller);
  FResetRadioHud := AResetRadioHud;
end;

class procedure TD3FuncRadioChatter.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
  LReset: TDoomScriptEventDef;
  LType: TD3TypeInfo;
begin
  LGame := AGame;
  LReset := ARegistry.Define(SResetRadioHudEvent, 'e');
  LType := AClasses.Declare(SRadioChatterClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3FuncRadioChatter.Create(LGame, LGame, LReset);
    end, TD3FuncRadioChatter.SpawnClass);
  LType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3FuncRadioChatter(ATarget).EventActivate(TD3FuncRadioChatter(ATarget).EntityFromArg(AArgs[0]));
    end);
  LType.AddEvent(LReset,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3FuncRadioChatter(ATarget).EventResetRadioHud(TD3FuncRadioChatter(ATarget).EntityFromArg(AArgs[0]));
    end);
end;

class procedure TD3FuncRadioChatter.SpawnClass(const AInstance: TD3Class);
var
  LSelf: TD3FuncRadioChatter;
begin
  LSelf := TD3FuncRadioChatter(AInstance);
  LSelf.FTime := LSelf.SpawnArgs.GetFloat('time', '5.0');
end;

class procedure TD3FuncRadioChatter.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
begin
  ASave.WriteFloat(TD3FuncRadioChatter(AInstance).FTime);
end;

class procedure TD3FuncRadioChatter.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
begin
  TD3FuncRadioChatter(AInstance).FTime := ARestore.ReadFloat;
end;

function TD3FuncRadioChatter.PlayerOf(const AActivator: TD3Entity): TD3Entity;
begin
  if AActivator is TD3Player then
    Result := AActivator
  else if Assigned(Game) then
    Result := Game.GetLocalPlayer
  else
    Result := nil;
end;

procedure TD3FuncRadioChatter.EventActivate(const AActivator: TD3Entity);
var
  LPlayer: TD3Entity;
  LSound: AnsiString;
  LLength: Integer;
begin
  LPlayer := PlayerOf(AActivator);
  if not (LPlayer is TD3Player) then
    Exit;
  if Assigned(TD3Player(LPlayer).Hud) then
    TD3Player(LPlayer).Hud.RadioChatter(True);
  LSound := SpawnArgs.GetString(SRadioChatterSound, '');
  if LSound <> '' then
  begin
    LPlayer.StartSoundShader(LSound, D3_SND_CHANNEL_RADIO, D3_SSF_GLOBAL, LLength);
    FTime := (LLength + RADIO_AFTER_SOUND_MS) * MS_TO_SEC;
  end;
  // we still put the hud up because this is used with no sound on certain frame commands when the chatter is
  // triggered
  PostEventSec(FResetRadioHud, FTime, [EntityArg(LPlayer)]);
end;

procedure TD3FuncRadioChatter.EventResetRadioHud(const AActivator: TD3Entity);
var
  LPlayer: TD3Entity;
begin
  LPlayer := PlayerOf(AActivator);
  if (LPlayer is TD3Player) and Assigned(TD3Player(LPlayer).Hud) then
    TD3Player(LPlayer).Hud.RadioChatter(False);
  ActivateTargets(AActivator);
end;

end.
