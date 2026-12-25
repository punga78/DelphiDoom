{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idSound (speaker)                         }
{                                                                              }
{  Port of Doom 3 (id Software): game\Sound.h, Sound.cpp (idSound).            }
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
unit DelphiDoom.D3Game.Sound;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.EventRegistry,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idSound: the entity of a <c>speaker</c>. <c>activate</c> turns it on and off; with a <c>wait</c> key it
  ///   sounds again every <c>wait</c> seconds, more or less <c>random</c>; <c>SetSound</c> gives it another shader.
  ///   <c>UpdateChangeableSpawnArgs</c> is the one of idEntity: the override of the original acts only on a source
  ///   given (the editor), which the game never passes; <c>Save</c> and <c>Restore</c> hold the timer and the shader,
  ///   not the sound that plays (the sound world is not saved).
  /// </summary>
  TD3Sound = class(TD3Entity)
  strict private
    FWait: Single;
    FRandom: Single;
    FTimerOn: Boolean;
    FPlayingUntilTime: Integer;
    FTimerEvent: TDoomScriptEventDef;
    procedure SpawnSpeaker;
    function IsSoundPlaying: Boolean;
    procedure PostTimer;
    procedure DoSound(const APlay: Boolean);
    procedure EventTrigger;
    procedure EventTimer;
    procedure EventOn;
    procedure EventOff;
  public
    /// <summary>idSound::Spawn (the spawn of idEntity runs first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   idSound::Save: wait, random, timerOn and playingUntilTime, then the shader of refSound (of idEntity::Save in
    ///   the original: SetSound changes it)
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idSound::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>The <c>EVENT</c> lines: <c>activate</c>, <c>On</c>, <c>Off</c>, <c>&lt;timer&gt;</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry); static;
    /// <summary>
    ///   Declares <c>idSound</c> (superclass <c>idEntity</c>); call it before <c>TD3ClassSystem.Init</c>.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal); static;
    /// <summary>idSound::Think: physics only, the speaker never presents itself</summary>
    procedure Think; override;
    /// <summary>
    ///   idSound::SetSound: the shader of that name (another one frees the emitter and stops the sounds), the keys of
    ///   the sound read again, and it plays unless it waits for a trigger or plays already
    /// </summary>
    procedure SetSound(const ASoundName: AnsiString);
    /// <summary>The timer of <c>wait</c> is running</summary>
    property TimerOn: Boolean read FTimerOn;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Scanner.IdDict, DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Types;

const
  SSoundClass = 'idSound';
  SRandomTooBig = 'speaker ''%s'' at (%.0f %.0f %.0f) has random >= wait' + #10;
  RANDOM_MARGIN = 0.001;

class procedure TD3Sound.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  DeclareEvents(AClasses.Declare(SSoundClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3Sound.Create(LGame, LGame);
    end, TD3Sound.SpawnClass), AEvents, ARegistry);
end;

class procedure TD3Sound.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry);
var
  LTimer: TDoomScriptEventDef;
begin
  LTimer := AEvents.Timer;
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Sound(ATarget).EventTrigger;
    end);
  AType.AddEvent(ARegistry.Define('On'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Sound(ATarget).EventOn;
    end);
  AType.AddEvent(ARegistry.Define('Off'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Sound(ATarget).EventOff;
    end);
  AType.AddEvent(LTimer,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Sound(ATarget).EventTimer;
    end);
end;

class procedure TD3Sound.SpawnClass(const AInstance: TD3Class);
begin
  TD3Sound(AInstance).SpawnSpeaker;
end;

class procedure TD3Sound.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LSound: TD3Sound;
begin
  LSound := TD3Sound(AInstance);
  ASave.WriteFloat(LSound.FWait);
  ASave.WriteFloat(LSound.FRandom);
  ASave.WriteBool(LSound.FTimerOn);
  ASave.WriteInt(LSound.FPlayingUntilTime);
  ASave.WriteString(LSound.RefSound.Shader);
end;

class procedure TD3Sound.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LSound: TD3Sound;
  LShader: AnsiString;
begin
  LSound := TD3Sound(AInstance);
  LSound.FWait := ARestore.ReadFloat;
  LSound.FRandom := ARestore.ReadFloat;
  LSound.FTimerOn := ARestore.ReadBool;
  LSound.FPlayingUntilTime := ARestore.ReadInt;
  LShader := ARestore.ReadString;
  // the shader of the spawn stays with its flags; another one is the one SetSound gave
  if LShader <> LSound.RefSound.Shader then
    LSound.ParseRefSound(LShader);
end;

procedure TD3Sound.SpawnSpeaker;
var
  LMove: TIdVec3;
  LRotate: TIdVec3;
  LOrigin: TIdVec3;
begin
  if Assigned(Game) then
    FTimerEvent := Game.GetEvents.Timer;
  // idAngles, read as three numbers: only whether it is zero matters
  LMove := SpawnArgs.GetVector('move', '0 0 0');
  LRotate := SpawnArgs.GetVector('rotate', '0 0 0');
  FRandom := SpawnArgs.GetFloat('random');
  FWait := SpawnArgs.GetFloat('wait');

  if (FWait > 0) and (FRandom >= FWait) then
  begin
    FRandom := FWait - RANDOM_MARGIN;
    LOrigin := GetPhysics.GetOrigin;
    if Assigned(Game) then
      Game.Warning(AnsiString(Format(SRandomTooBig, [string(GetName), LOrigin.X, LOrigin.Y, LOrigin.Z],
        TFormatSettings.Invariant)));
  end;

  if (LRotate.X <> 0) or (LRotate.Y <> 0) or (LRotate.Z <> 0) or (LMove.X <> 0) or (LMove.Y <> 0) or
    (LMove.Z <> 0) then
    BecomeActive(D3_TH_THINK);

  FTimerOn := (not RefSound.WaitForTrigger) and (FWait > 0);
  if FTimerOn then
    PostTimer;
end;

procedure TD3Sound.Think;
begin
  RunPhysics;
  BecomeInactive(D3_TH_UPDATEVISUALS);
end;

procedure TD3Sound.PostTimer;
var
  LSeconds: Single;
begin
  if not Assigned(Game) then
    Exit;
  LSeconds := FWait + Game.CRandomFloat * FRandom;
  PostEventSec(FTimerEvent, LSeconds);
end;

function TD3Sound.IsSoundPlaying: Boolean;
begin
  Result := SoundCurrentlyPlaying;
end;

procedure TD3Sound.DoSound(const APlay: Boolean);
var
  LLength: Integer;
begin
  if APlay then
  begin
    StartSoundShader(RefSound.Shader, D3_SND_CHANNEL_ANY, RefSound.Flags, LLength);
    FPlayingUntilTime := LLength;
    if Assigned(Game) then
      Inc(FPlayingUntilTime, Game.GetTime);
  end
  else
  begin
    StopSound(D3_SND_CHANNEL_ANY);
    FPlayingUntilTime := 0;
  end;
end;

procedure TD3Sound.SetSound(const ASoundName: AnsiString);
begin
  // the decls are found without the case of the name: the same shader keeps the emitter
  if not SameText(string(ASoundName), string(RefSound.Shader)) then
    FreeSoundEmitter;
  ParseRefSound(ASoundName);
  // start it if it isn't already playing, and we aren't waitForTrigger
  if not RefSound.WaitForTrigger and not IsSoundPlaying then
    DoSound(True);
end;

// this toggles an idle speaker on and off
procedure TD3Sound.EventTrigger;
begin
  if FWait > 0 then
  begin
    if FTimerOn then
    begin
      FTimerOn := False;
      CancelEvent(FTimerEvent);
    end
    else
    begin
      FTimerOn := True;
      DoSound(True);
      PostTimer;
    end;
  end
  else if Assigned(Game) and Game.IsMultiplayer then
    DoSound(not (Assigned(SoundEmitter) and (Game.GetTime < FPlayingUntilTime)))
  else
    DoSound(not IsSoundPlaying);
end;

procedure TD3Sound.EventTimer;
begin
  DoSound(True);
  PostTimer;
end;

procedure TD3Sound.EventOn;
begin
  if FWait > 0 then
  begin
    FTimerOn := True;
    PostTimer;
  end;
  DoSound(True);
end;

procedure TD3Sound.EventOff;
begin
  if FTimerOn then
  begin
    FTimerOn := False;
    CancelEvent(FTimerEvent);
  end;
  DoSound(False);
end;

end.
