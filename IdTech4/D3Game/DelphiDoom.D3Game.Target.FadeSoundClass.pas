{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget_FadeSoundClass                   }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp                     }
{  (idTarget_FadeSoundClass: Event_Activate, Event_RestoreVolume).             }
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
unit DelphiDoom.D3Game.Target.FadeSoundClass;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Target, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   idTarget_FadeSoundClass (<c>target_fadesoundclass</c>): <c>activate</c> fades the sounds of the sound class
  ///   <c>fadeClass</c> of the world by <c>fadeDB</c> (up with <c>fadeIn</c>, down otherwise) in <c>fadeTime</c>
  ///   seconds and, with <c>fadeDuration</c>, brings the class 0 back to <c>fadeDB</c> after those seconds (the
  ///   original fades the class 0 back, whatever the class it faded). Nothing without <c>fadeTime</c> or without a
  ///   sound world. No member is saved: the fades of the classes are of the sound world, which the original does
  ///   not save either.
  /// </summary>
  TD3TargetFadeSoundClass = class(TD3Target)
  strict private
    FRestoreVolume: TDoomScriptEventDef;
    procedure EventActivate;
    procedure EventRestoreVolume;
    procedure FadeSoundClasses(const ASoundClass: Integer; const ATo, AOverSeconds: Single);
  public
    /// <summary>A target that posts <c>ARestoreVolume</c> (<c>&lt;RestoreVolume&gt;</c>) to itself</summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
      const ARestoreVolume: TDoomScriptEventDef);
    /// <summary>
    ///   Declares <c>idTarget_FadeSoundClass</c> (superclass <c>idTarget</c>, declared before) with its events; call
    ///   it before <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.D3Sound.Intf;

const
  SFadeSoundClassClass = 'idTarget_FadeSoundClass';
  STargetClass = 'idTarget';
  SRestoreVolumeEvent = '<RestoreVolume>';

constructor TD3TargetFadeSoundClass.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
  const ARestoreVolume: TDoomScriptEventDef);
begin
  inherited Create(AWorld, AEventCanceller);
  FRestoreVolume := ARestoreVolume;
end;

class procedure TD3TargetFadeSoundClass.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
  LRestore: TDoomScriptEventDef;
  LType: TD3TypeInfo;
begin
  LGame := AGame;
  LRestore := ARegistry.Define(SRestoreVolumeEvent);
  LType := AClasses.Declare(SFadeSoundClassClass, STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetFadeSoundClass.Create(LGame, LGame, LRestore);
    end, TD3Entity.SpawnClass);
  LType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetFadeSoundClass(ATarget).EventActivate;
    end);
  LType.AddEvent(LRestore,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetFadeSoundClass(ATarget).EventRestoreVolume;
    end);
end;

procedure TD3TargetFadeSoundClass.FadeSoundClasses(const ASoundClass: Integer; const ATo, AOverSeconds: Single);
var
  LSoundWorld: ID3SoundWorld;
begin
  if not Assigned(Game) then
    Exit;
  LSoundWorld := Game.GetSoundWorld;
  // a class out of 0..3 is the error of the original (ED3SoundException)
  if Assigned(LSoundWorld) then
    LSoundWorld.FadeSoundClasses(ASoundClass, ATo, AOverSeconds);
end;

procedure TD3TargetFadeSoundClass.EventActivate;
var
  LFadeTime, LFadeDb, LFadeDuration: Single;
  LFadeClass: Integer;
begin
  LFadeTime := SpawnArgs.GetFloat('fadeTime');
  LFadeDb := SpawnArgs.GetFloat('fadeDB');
  LFadeDuration := SpawnArgs.GetFloat('fadeDuration');
  LFadeClass := SpawnArgs.GetInt('fadeClass');
  // start any sound fading now
  if LFadeTime = 0 then
    Exit;
  if SpawnArgs.GetBool('fadeIn') then
    FadeSoundClasses(LFadeClass, LFadeDb, LFadeTime)
  else
    FadeSoundClasses(LFadeClass, 0.0 - LFadeDb, LFadeTime);
  if LFadeDuration <> 0 then
    PostEventSec(FRestoreVolume, LFadeDuration);
end;

procedure TD3TargetFadeSoundClass.EventRestoreVolume;
begin
  // restore volume: the class 0 to fadeDB, as the original
  FadeSoundClasses(0, SpawnArgs.GetFloat('fadeDB'), SpawnArgs.GetFloat('fadeTime'));
end;

end.
