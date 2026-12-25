{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget_EnableLevelWeapons               }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp                     }
{  (idTarget_EnableLevelWeapons).                                              }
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
unit DelphiDoom.D3Game.Target.EnableLevelWeapons;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Target, DelphiDoom.D3Game.Local;

type
  /// <summary>The player events that idTarget_EnableLevelWeapons sends</summary>
  TD3LevelWeaponEvents = record  // stile-ok: S05 record di supporto della sola classe
    EnableWeapon: TDoomScriptEventDef;
    DisableWeapon: TDoomScriptEventDef;
    SelectWeapon: TDoomScriptEventDef;
  end;

  /// <summary>
  ///   idTarget_EnableLevelWeapons (<c>target_enableweapons</c>): <c>activate</c> writes <c>no_Weapons</c> of the
  ///   world with the value of <c>disable</c>; with <c>disable</c> the players put their weapon away
  ///   (<c>disableWeapon</c>), otherwise they take it again (<c>enableWeapon</c>) and, with a <c>weapon</c> key,
  ///   select that weapon half a second later. The players are the clients of the game: the local player in single
  ///   player. No member of its own: the world saves its keys.
  /// </summary>
  // stile-ok: S05 la sola classe della unit: il record sopra e' di supporto
  TD3TargetEnableLevelWeapons = class(TD3Target)
  strict private
    FEvents: TD3LevelWeaponEvents;
    procedure EventActivate;
  public
    /// <summary>A target that sends the player events of <c>AEvents</c></summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
      const AEvents: TD3LevelWeaponEvents);
    /// <summary>
    ///   Declares <c>idTarget_EnableLevelWeapons</c> (superclass <c>idTarget</c>, declared before) with
    ///   <c>activate</c>; call it before <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types;

const
  SEnableLevelWeaponsClass = 'idTarget_EnableLevelWeapons';
  STargetClass = 'idTarget';
  SNoWeaponsKey: AnsiString = 'no_Weapons';
  // PostEventSec( &EV_Player_SelectWeapon, 0.5f, weap )
  SELECT_WEAPON_DELAY: Single = 0.5;

constructor TD3TargetEnableLevelWeapons.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
  const AEvents: TD3LevelWeaponEvents);
begin
  inherited Create(AWorld, AEventCanceller);
  FEvents := AEvents;
end;

class procedure TD3TargetEnableLevelWeapons.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
  LEvents: TD3LevelWeaponEvents;
begin
  LGame := AGame;
  LEvents.EnableWeapon := ARegistry.Define('enableWeapon', '', #0);
  LEvents.DisableWeapon := ARegistry.Define('disableWeapon', '', #0);
  LEvents.SelectWeapon := ARegistry.Define('selectWeapon', 's', #0);
  AClasses.Declare(SEnableLevelWeaponsClass, STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetEnableLevelWeapons.Create(LGame, LGame, LEvents);
    end, TD3Entity.SpawnClass).AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetEnableLevelWeapons(ATarget).EventActivate;
    end);
end;

procedure TD3TargetEnableLevelWeapons.EventActivate;
var
  LWorldEntity: TD3Entity;
  LPlayer: TD3Entity;
  LDisable: Boolean;
  LWeapon: AnsiString;
begin
  LDisable := SpawnArgs.GetBool('disable');
  LWorldEntity := World.GetWorldEntity;
  if Assigned(LWorldEntity) then
    LWorldEntity.SpawnArgs.SetBool(SNoWeaponsKey, LDisable);
  // gameLocal.entities[ 0 .. numClients - 1 ]: the local player in single player
  LPlayer := Game.GetLocalPlayer;
  if not Assigned(LPlayer) then
    Exit;
  if LDisable then
    LPlayer.ProcessEvent(FEvents.DisableWeapon)
  else
  begin
    LWeapon := SpawnArgs.GetString('weapon');
    LPlayer.ProcessEvent(FEvents.EnableWeapon);
    if Length(LWeapon) > 0 then
      LPlayer.PostEventSec(FEvents.SelectWeapon, SELECT_WEAPON_DELAY, [TDoomScriptConvert.StringArg(LWeapon)]);
  end;
end;

end.
