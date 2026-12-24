{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idPlayerStart                             }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idPlayerStart: Spawn,  }
{  Event_TeleportPlayer, Event_TeleportStage, TeleportPlayer).                 }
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
unit DelphiDoom.D3Game.PlayerStart;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idPlayerStart (<c>info_player_start</c>, <c>info_player_teleport</c>): where the player starts, and, when it
  ///   is activated, where the player is teleported. With <c>visualFx</c> the teleport goes in three stages over
  ///   <c>teleportDelay</c> and a quarter of a second (the flash, the influence of the view and the fade of the
  ///   sound classes are not ported; the sound of the start is).
  /// </summary>
  /// <remarks>
  ///   The private camera view of <c>visualEffect</c> with <c>visualView</c> is not ported: such a teleport warns
  ///   and goes straight to the exit. The push of multiplayer and the events to the clients are not ported.
  /// </remarks>
  TD3PlayerStart = class(TD3Entity)
  strict private
    FTeleportStage: Integer;
    FTeleportStageEvent: TDoomScriptEventDef;
    procedure TeleportPlayer(const APlayer: TD3Entity);
    procedure EventTeleportPlayer(const AActivator: TD3Entity);
    procedure EventTeleportStage(const APlayer: TD3Entity);
  public
    /// <summary>
    ///   An idPlayerStart of a game; <c>ATeleportStage</c> is the event <c>&lt;TeleportStage&gt;</c> it posts to
    ///   itself
    /// </summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
      const ATeleportStage: TDoomScriptEventDef);
    /// <summary>idPlayerStart::Spawn: no stage of a teleport under way</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idPlayerStart::Save: teleportStage</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idPlayerStart::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>The <c>EVENT</c> lines: <c>activate</c> and <c>&lt;TeleportStage&gt;</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
      const ATeleportStage: TDoomScriptEventDef); static;
    /// <summary>The stage of the teleport with <c>visualFx</c> (0 when none is under way)</summary>
    property TeleportStage: Integer read FTeleportStage;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.MathCore.Float.Angles, DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Player;

const
  STeleportStageNotPlayer = 'idPlayerStart::Event_TeleportStage: entity is not an idPlayer';
  SPrivateCameraNotPorted =
    'idPlayerStart ''%s'': the private camera view of visualEffect is not ported, the player goes to the exit';
  SVisualFx: AnsiString = 'visualFx';
  STeleportDelay: AnsiString = 'teleportDelay';
  SVisualEffect: AnsiString = 'visualEffect';
  SVisualView: AnsiString = 'visualView';
  STeleportStartSound: AnsiString = 'snd_teleport_start';
  // the second stage of Event_TeleportStage
  D3_SOUND_FADE_SECONDS: Single = 0.25;

constructor TD3PlayerStart.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
  const ATeleportStage: TDoomScriptEventDef);
begin
  inherited Create(AWorld, AEventCanceller);
  FTeleportStageEvent := ATeleportStage;
  FTeleportStage := 0;
end;

class procedure TD3PlayerStart.SpawnClass(const AInstance: TD3Class);
begin
  TD3PlayerStart(AInstance).FTeleportStage := 0;
end;

class procedure TD3PlayerStart.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
begin
  ASave.WriteInt(TD3PlayerStart(AInstance).FTeleportStage);
end;

class procedure TD3PlayerStart.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
begin
  TD3PlayerStart(AInstance).FTeleportStage := ARestore.ReadInt;
end;

class procedure TD3PlayerStart.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
  const ATeleportStage: TDoomScriptEventDef);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3PlayerStart(ATarget).EventTeleportPlayer(TD3PlayerStart(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(ATeleportStage,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3PlayerStart(ATarget).EventTeleportStage(TD3PlayerStart(ATarget).EntityFromArg(AArgs[0]));
    end);
end;

procedure TD3PlayerStart.EventTeleportStage(const APlayer: TD3Entity);
var
  LTeleportDelay: Single;
  LLength: Integer;
begin
  if not Assigned(Game) then
    Exit;
  if not (APlayer is TD3Player) then
  begin
    Game.Warning(STeleportStageNotPlayer);
    Exit;
  end;
  LTeleportDelay := SpawnArgs.GetFloat(STeleportDelay);
  case FTeleportStage of
    0:
      begin
        // the flash, the influence (level 3, mtr_teleportFx) and the fade of the sound classes are not ported
        APlayer.StartSound(STeleportStartSound, D3_SND_CHANNEL_BODY2, 0, LLength);
        Inc(FTeleportStage);
        PostEventSec(FTeleportStageEvent, LTeleportDelay, [EntityArg(APlayer)]);
      end;
    1:
      begin
        Inc(FTeleportStage);
        PostEventSec(FTeleportStageEvent, D3_SOUND_FADE_SECONDS, [EntityArg(APlayer)]);
      end;
    2:
      begin
        TeleportPlayer(APlayer);
        APlayer.StopSound(D3_SND_CHANNEL_BODY2);
        FTeleportStage := 0;
      end;
  end;
end;

procedure TD3PlayerStart.TeleportPlayer(const APlayer: TD3Entity);
var
  LViewName: AnsiString;
  LView: TD3Entity;
begin
  LViewName := SpawnArgs.GetString(SVisualView, '');
  LView := nil;
  if LViewName <> '' then
    LView := Game.FindEntity(LViewName);
  if (SpawnArgs.GetFloat(SVisualEffect, '0') <> 0) and Assigned(LView) then
    Game.Warning(AnsiString(Format(SPrivateCameraNotPorted, [string(GetName)])));
  // direct to exit, Teleport will take care of the killbox
  TD3Player(APlayer).Teleport(GetPhysics.GetOrigin, TIdRotationConversions.MatToAngles(GetPhysics.GetAxis), nil);
end;

procedure TD3PlayerStart.EventTeleportPlayer(const AActivator: TD3Entity);
var
  LPlayer: TD3Entity;
begin
  if not Assigned(Game) then
    Exit;
  if AActivator is TD3Player then
    LPlayer := AActivator
  else
    LPlayer := Game.GetLocalPlayer;
  // the local player of a rig may be an entity of another class: only an idPlayer is teleported
  if not (LPlayer is TD3Player) then
    Exit;
  if SpawnArgs.GetBool(SVisualFx) then
  begin
    FTeleportStage := 0;
    EventTeleportStage(LPlayer);
  end
  else
    TeleportPlayer(LPlayer);
end;

end.
