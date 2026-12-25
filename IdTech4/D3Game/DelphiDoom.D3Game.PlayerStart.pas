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
  ///   <c>teleportDelay</c> and a quarter of a second, under an influence of level 3 with the material
  ///   <c>mtr_teleportFx</c>, a white flash of the view and the world sounds faded by 20 dB until the last stage.
  ///   With <c>visualEffect</c> and <c>visualView</c> the player waits at the camera, which is its private
  ///   view, for <c>visualEffect</c> seconds, then comes out of the teleporter.
  /// </summary>
  /// <remarks>The push of multiplayer and the events to the clients are not ported.</remarks>
  TD3PlayerStart = class(TD3Entity)
  strict private
    FTeleportStage: Integer;
    FTeleportStageEvent: TDoomScriptEventDef;
    FExitTeleporterEvent: TDoomScriptEventDef;
    procedure TeleportPlayer(const APlayer: TD3Entity);
    procedure EventTeleportPlayer(const AActivator: TD3Entity);
    procedure EventTeleportStage(const APlayer: TD3Entity);
    procedure FadeWorldSounds(const ATo, AOverSeconds: Single);
  public
    /// <summary>
    ///   An idPlayerStart of a game; <c>ATeleportStage</c> is the event <c>&lt;TeleportStage&gt;</c> it posts to
    ///   itself, <c>AExitTeleporter</c> the <c>exitTeleporter</c> of idPlayer it posts to the player after the
    ///   private camera view (nil: the player goes straight to the exit)
    /// </summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
      const ATeleportStage: TDoomScriptEventDef; const AExitTeleporter: TDoomScriptEventDef = nil);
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
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Vec4, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.MathCore.Float.Angles, DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.PlayerInfluence, DelphiDoom.D3Sound.Intf;

const
  STeleportStageNotPlayer = 'idPlayerStart::Event_TeleportStage: entity is not an idPlayer';
  SVisualFx: AnsiString = 'visualFx';
  STeleportFxMaterial: AnsiString = 'mtr_teleportFx';
  STeleportEnterSound: AnsiString = 'snd_teleport_enter';
  STeleportDelay: AnsiString = 'teleportDelay';
  SVisualEffect: AnsiString = 'visualEffect';
  SVisualView: AnsiString = 'visualView';
  STeleportStartSound: AnsiString = 'snd_teleport_start';
  // the second stage of Event_TeleportStage
  D3_SOUND_FADE_SECONDS: Single = 0.25;
  // playerView.Flash( colorWhite, 125 ) and FadeSoundClasses( 0, -20.0f, teleportDelay ) of the first stage
  D3_TELEPORT_FLASH_TIME = 125;
  D3_TELEPORT_SOUNDS_DB: Single = -20.0;

constructor TD3PlayerStart.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
  const ATeleportStage: TDoomScriptEventDef; const AExitTeleporter: TDoomScriptEventDef);
begin
  inherited Create(AWorld, AEventCanceller);
  FTeleportStageEvent := ATeleportStage;
  FExitTeleporterEvent := AExitTeleporter;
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
        TD3Player(APlayer).FlashView(TIdVec4.Create(1.0, 1.0, 1.0, 1.0), D3_TELEPORT_FLASH_TIME);
        TD3Player(APlayer).SetInfluenceLevel(D3_INFLUENCE_LEVEL3);
        TD3Player(APlayer).SetInfluenceView(SpawnArgs.GetString(STeleportFxMaterial), '', 0.0, nil);
        FadeWorldSounds(D3_TELEPORT_SOUNDS_DB, LTeleportDelay);
        APlayer.StartSound(STeleportStartSound, D3_SND_CHANNEL_BODY2, 0, LLength);
        Inc(FTeleportStage);
        PostEventSec(FTeleportStageEvent, LTeleportDelay, [EntityArg(APlayer)]);
      end;
    1:
      begin
        FadeWorldSounds(0.0, D3_SOUND_FADE_SECONDS);
        Inc(FTeleportStage);
        PostEventSec(FTeleportStageEvent, D3_SOUND_FADE_SECONDS, [EntityArg(APlayer)]);
      end;
    2:
      begin
        TD3Player(APlayer).SetInfluenceView('', '', 0.0, nil);
        TeleportPlayer(APlayer);
        APlayer.StopSound(D3_SND_CHANNEL_BODY2);
        TD3Player(APlayer).SetInfluenceLevel(D3_INFLUENCE_NONE);
        FTeleportStage := 0;
      end;
  end;
end;

procedure TD3PlayerStart.FadeWorldSounds(const ATo, AOverSeconds: Single);
var
  LSoundWorld: ID3SoundWorld;
begin
  // gameSoundWorld->FadeSoundClasses( 0, to, over ): nothing in a game without sound
  LSoundWorld := Game.GetSoundWorld;
  if Assigned(LSoundWorld) then
    LSoundWorld.FadeSoundClasses(0, ATo, AOverSeconds);
end;

procedure TD3PlayerStart.TeleportPlayer(const APlayer: TD3Entity);
var
  LViewName: AnsiString;
  LView: TD3Entity;
  LDelay: Single;
  LLength: Integer;
begin
  LDelay := SpawnArgs.GetFloat(SVisualEffect, '0');
  LViewName := SpawnArgs.GetString(SVisualView, '');
  LView := nil;
  if LViewName <> '' then
    LView := Game.FindEntity(LViewName);
  if (LDelay <> 0) and Assigned(LView) and Assigned(FExitTeleporterEvent) then
  begin
    // place in private camera view for some time; the entity needs to teleport to where the camera view is to have
    // the PVS right
    TD3Player(APlayer).Teleport(LView.GetPhysics.GetOrigin, TIdAngles.Create(0, 0, 0), Self);
    APlayer.StartSound(STeleportEnterSound, D3_SND_CHANNEL_ANY, 0, LLength);
    TD3Player(APlayer).SetPrivateCameraView(LView);
    // the player entity knows where to spawn from the previous Teleport call
    APlayer.PostEventSec(FExitTeleporterEvent, LDelay, []);
  end
  else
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
