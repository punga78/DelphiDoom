{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idEarthQuake                              }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idEarthQuake).         }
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
unit DelphiDoom.D3Game.EarthQuake;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idEarthQuake (<c>func_earthquake</c>): when activated it activates its targets and plays <c>snd_quake</c>
  ///   everywhere (on the player with <c>playerOriented</c>). With <c>triggered</c> it answers again only after
  ///   <c>wait</c> plus or minus <c>random</c> seconds; without, it repeats itself with that pause and an activation
  ///   of somebody else disables or enables it.
  ///   <para>Difference: the push of the bodies during <c>shakeTime</c> (idGameLocal::RadiusPush of the quake kind,
  ///   by the amplitude of the shakes of the sound world) is not ported: the time of the shake runs, the bodies do
  ///   not move, and the spawn warns. No map of the game has the key.</para>
  /// </summary>
  TD3EarthQuake = class(TD3Entity)
  strict private
    FNextTriggerTime: Integer;
    FShakeStopTime: Integer;
    FWait: Single;
    FRandom: Single;
    FTriggered: Boolean;
    FPlayerOriented: Boolean;
    FDisabled: Boolean;
    FShakeTime: Single;
    procedure SpawnQuake;
    procedure PostNextQuake;
    procedure EventActivate(const AActivator: TD3Entity);
    function RandomWait: Single;
  public
    /// <summary>idEarthQuake::Spawn: one that is not <c>triggered</c> starts by itself after <c>wait</c></summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idEarthQuake::Think: ends the shake, and removes a quake with no <c>wait</c> after it</summary>
    procedure Think; override;
    /// <summary>idEarthQuake::Save</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idEarthQuake::Restore: a shake that is not over goes on</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   Declares <c>idEarthQuake</c> (superclass <c>idEntity</c>) with <c>activate</c>; call it before
    ///   <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal); static;
    /// <summary>The time before which a <c>triggered</c> quake does not answer; 0 for none</summary>
    property NextTriggerTime: Integer read FNextTriggerTime;
    /// <summary>True for a quake that somebody switched off</summary>
    property Disabled: Boolean read FDisabled;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types;

const
  SEarthQuakeClass = 'idEarthQuake';
  SShakeNotPorted = 'idEarthQuake ''%s'': the push of shakeTime is not ported, the bodies do not shake';
  // SSF_GLOBAL of sound.h
  D3_SSF_GLOBAL = 1 shl 3;
  D3_SEC2MS: Single = 1000;

class procedure TD3EarthQuake.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AClasses.Declare(SEarthQuakeClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3EarthQuake.Create(LGame, LGame);
    end, TD3EarthQuake.SpawnClass).AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3EarthQuake(ATarget).EventActivate(TD3EarthQuake(ATarget).EntityFromArg(AArgs[0]));
    end);
end;

class procedure TD3EarthQuake.SpawnClass(const AInstance: TD3Class);
begin
  TD3EarthQuake(AInstance).SpawnQuake;
end;

procedure TD3EarthQuake.SpawnQuake;
begin
  FNextTriggerTime := 0;
  FShakeStopTime := 0;
  FWait := SpawnArgs.GetFloat('wait', '15');
  FRandom := SpawnArgs.GetFloat('random', '5');
  FTriggered := SpawnArgs.GetBool('triggered');
  FPlayerOriented := SpawnArgs.GetBool('playerOriented');
  FDisabled := False;
  FShakeTime := SpawnArgs.GetFloat('shakeTime', '0');
  if FShakeTime > 0 then
    Game.Warning(AnsiString(Format(SShakeNotPorted, [string(GetName)])));

  // the first wait has no default (0 without the key) and no random part
  if not FTriggered then
    PostEventSec(Game.GetEvents.Activate, SpawnArgs.GetFloat('wait'), [EntityArg(Self)]);
  BecomeInactive(D3_TH_THINK);
end;

function TD3EarthQuake.RandomWait: Single;
begin
  Result := FWait + FRandom * Game.CRandomFloat;
end;

procedure TD3EarthQuake.PostNextQuake;
begin
  PostEventSec(Game.GetEvents.Activate, RandomWait, [EntityArg(Self)]);
end;

procedure TD3EarthQuake.EventActivate(const AActivator: TD3Entity);
var
  LPlayer: TD3Entity;
  LShader: AnsiString;
  LLength: Integer;
begin
  if FNextTriggerTime > Game.GetTime then
    Exit;
  if FDisabled and (AActivator = Self) then
    Exit;
  LPlayer := Game.GetLocalPlayer;
  if not Assigned(LPlayer) then
    Exit;

  FNextTriggerTime := 0;

  if not FTriggered and (AActivator <> Self) then
  begin
    // if we are not triggered ( i.e. random ), disable or enable
    FDisabled := not FDisabled;
    if FDisabled then
      Exit;
    PostNextQuake;
  end;

  ActivateTargets(AActivator);

  LShader := SpawnArgs.GetString('snd_quake');
  if FPlayerOriented then
    LPlayer.StartSoundShader(LShader, D3_SND_CHANNEL_ANY, D3_SSF_GLOBAL, LLength)
  else
    StartSoundShader(LShader, D3_SND_CHANNEL_ANY, D3_SSF_GLOBAL, LLength);

  if FShakeTime > 0 then
  begin
    FShakeStopTime := Game.GetTime + Round(FShakeTime * D3_SEC2MS);
    BecomeActive(D3_TH_THINK);
  end;

  if FWait > 0 then
  begin
    if not FTriggered then
      PostNextQuake
    else
      FNextTriggerTime := Game.GetTime + Round(RandomWait * D3_SEC2MS);
  end
  else if FShakeTime = 0 then
    PostEventMS(Game.GetEvents.Remove, 0);
end;

procedure TD3EarthQuake.Think;
begin
  if (ThinkFlags and D3_TH_THINK) = 0 then
    Exit;
  if Game.GetTime > FShakeStopTime then
  begin
    BecomeInactive(D3_TH_THINK);
    if FWait <= 0 then
      PostEventMS(Game.GetEvents.Remove, 0);
  end;
end;

class procedure TD3EarthQuake.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LQuake: TD3EarthQuake;
begin
  LQuake := TD3EarthQuake(AInstance);
  ASave.WriteInt(LQuake.FNextTriggerTime);
  ASave.WriteInt(LQuake.FShakeStopTime);
  ASave.WriteFloat(LQuake.FWait);
  ASave.WriteFloat(LQuake.FRandom);
  ASave.WriteBool(LQuake.FTriggered);
  ASave.WriteBool(LQuake.FPlayerOriented);
  ASave.WriteBool(LQuake.FDisabled);
  ASave.WriteFloat(LQuake.FShakeTime);
end;

class procedure TD3EarthQuake.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LQuake: TD3EarthQuake;
begin
  LQuake := TD3EarthQuake(AInstance);
  LQuake.FNextTriggerTime := ARestore.ReadInt;
  LQuake.FShakeStopTime := ARestore.ReadInt;
  LQuake.FWait := ARestore.ReadFloat;
  LQuake.FRandom := ARestore.ReadFloat;
  LQuake.FTriggered := ARestore.ReadBool;
  LQuake.FPlayerOriented := ARestore.ReadBool;
  LQuake.FDisabled := ARestore.ReadBool;
  LQuake.FShakeTime := ARestore.ReadFloat;
  if LQuake.FShakeStopTime > LQuake.Game.GetTime then
    LQuake.BecomeActive(D3_TH_THINK);
end;

end.
