{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the script events of idWeapon             }
{                                                                              }
{  Port of Doom 3 (id Software): game\Weapon.cpp (the EVENT lines of idWeapon  }
{  and the bodies of Event_GetOwner, Event_AutoReload, Event_IsInvisible,      }
{  Event_GetWorldModel and the others that answer with a value, Event_Melee,   }
{  Event_SetSkin, Event_CreateProjectile). The brass and the network answer    }
{  the neutral value as before.                                                }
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
unit DelphiDoom.D3Game.Weapon.Events;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   The handlers of the events of <c>idWeapon</c>: the states (<c>weaponState</c>, <c>weaponReady</c>...), the
  ///   ammo, the animations of the view model (<c>playAnim</c>, <c>playCycle</c>, <c>animDone</c>, the blend
  ///   frames), <c>createProjectile</c>, <c>launchProjectiles</c>, <c>nextWeapon</c>, <c>getOwner</c>,
  ///   <c>getWorldModel</c>, <c>allowDrop</c>, <c>autoReload</c> and <c>isInvisible</c>
  /// </summary>
  TD3WeaponEvents = class sealed
  public
    /// <summary>The handlers on the type <c>idWeapon</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: ID3EntityGame); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.Weapon, DelphiDoom.D3Game.PlayerGame.Intf;

const
  // ui_autoReload of the user info: "1" by default (a game without user info)
  SAutoReload = 'ui_autoReload';

// gameLocal.userInfo[ owner->entityNumber ].GetBool( "ui_autoReload" )
function AutoReload(const AGame: ID3EntityGame; const AWeapon: TD3Weapon): Single;
var
  LGame: ID3PlayerGame;
  LClient: Integer;
begin
  Result := 1.0;
  LClient := 0;
  if Assigned(AWeapon.Owner) and Assigned(AWeapon.Owner.GetOwnerEntity) then
    LClient := AWeapon.Owner.GetOwnerEntity.EntityNumber;
  if Supports(AGame, ID3PlayerGame, LGame) and not LGame.GetUserInfoBool(LClient, SAutoReload, True) then
    Result := 0.0;
end;

procedure ReturnFloat(const AGame: ID3EntityGame; const AValue: Single);
var
  LThreads: ID3ScriptThreads;
begin
  LThreads := AGame.GetScriptThreads;
  if Assigned(LThreads) then
    LThreads.ReturnFloat(AValue);
end;

procedure ReturnInteger(const AGame: ID3EntityGame; const AValue: Integer);
var
  LThreads: ID3ScriptThreads;
begin
  LThreads := AGame.GetScriptThreads;
  if Assigned(LThreads) then
    LThreads.ReturnInteger(AValue);
end;

procedure ReturnEntity(const AGame: ID3EntityGame; const AEntity: TD3Entity);
var
  LThreads: ID3ScriptThreads;
begin
  LThreads := AGame.GetScriptThreads;
  if not Assigned(LThreads) then
    Exit;
  if Assigned(AEntity) then
    LThreads.ReturnEntity(AEntity.EntityNumber)
  else
    LThreads.ReturnEntity(-1);
end;

class procedure TD3WeaponEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: ID3EntityGame);
var
  LGame: ID3EntityGame;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('weaponState', 'sd', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).EventWeaponState(AArgs[0].StringValue, AArgs[1].IntValue);
    end);
  AType.AddEvent(ARegistry.Define('weaponReady', '', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).EventWeaponReady;
    end);
  AType.AddEvent(ARegistry.Define('weaponOutOfAmmo', '', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).EventWeaponOutOfAmmo;
    end);
  AType.AddEvent(ARegistry.Define('weaponReloading', '', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).EventWeaponReloading;
    end);
  AType.AddEvent(ARegistry.Define('weaponHolstered', '', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).EventWeaponHolstered;
    end);
  AType.AddEvent(ARegistry.Define('weaponRising', '', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).EventWeaponRising;
    end);
  AType.AddEvent(ARegistry.Define('weaponLowering', '', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).EventWeaponLowering;
    end);
  AType.AddEvent(ARegistry.Define('useAmmo', 'd', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).Fire.UseAmmo(AArgs[0].IntValue);
    end);
  AType.AddEvent(ARegistry.Define('addToClip', 'd', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).Fire.AddToClip(AArgs[0].IntValue);
    end);
  AType.AddEvent(ARegistry.Define('ammoInClip', '', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnFloat(LGame, TD3Weapon(ATarget).Fire.AmmoInClip);
    end);
  AType.AddEvent(ARegistry.Define('ammoAvailable', '', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnFloat(LGame, TD3Weapon(ATarget).Fire.AmmoAvailable);
    end);
  AType.AddEvent(ARegistry.Define('totalAmmoCount', '', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnFloat(LGame, TD3Weapon(ATarget).Fire.TotalAmmoCount);
    end);
  AType.AddEvent(ARegistry.Define('clipSize', '', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnFloat(LGame, TD3Weapon(ATarget).Fire.ClipSize);
    end);
  AType.AddEvent(ARegistry.Define('playAnim', 'ds', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).EventPlayAnim(AArgs[0].IntValue, AArgs[1].StringValue, False);
      ReturnInteger(LGame, 0);
    end);
  AType.AddEvent(ARegistry.Define('playCycle', 'ds', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).EventPlayAnim(AArgs[0].IntValue, AArgs[1].StringValue, True);
      ReturnInteger(LGame, 0);
    end);
  AType.AddEvent(ARegistry.Define('animDone', 'dd', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnInteger(LGame, Ord(TD3Weapon(ATarget).EventAnimDone(AArgs[1].IntValue)));
    end);
  AType.AddEvent(ARegistry.Define('setBlendFrames', 'dd', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).Script.BlendFrames := AArgs[1].IntValue;
    end);
  AType.AddEvent(ARegistry.Define('getBlendFrames', 'd', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnInteger(LGame, TD3Weapon(ATarget).Script.BlendFrames);
    end);
  AType.AddEvent(ARegistry.Define('nextWeapon', '', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).EventNext;
    end);
  AType.AddEvent(ARegistry.Define('launchProjectiles', 'dffff', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).Fire.LaunchProjectiles(AArgs[0].IntValue, AArgs[1].FloatValue, AArgs[2].FloatValue,
        AArgs[3].FloatValue, AArgs[4].FloatValue);
    end);
  AType.AddEvent(ARegistry.Define('createProjectile', '', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnEntity(LGame, TD3Weapon(ATarget).EventCreateProjectile);
    end);
  AType.AddEvent(ARegistry.Define('getOwner', '', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LOwner: TD3Entity;
    begin
      LOwner := nil;
      if Assigned(TD3Weapon(ATarget).Owner) then
        LOwner := TD3Weapon(ATarget).Owner.GetOwnerEntity;
      ReturnEntity(LGame, LOwner);
    end);
  AType.AddEvent(ARegistry.Define('getWorldModel', '', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnEntity(LGame, TD3Weapon(ATarget).GetWorldModel);
    end);
  AType.AddEvent(ARegistry.Define('allowDrop', 'd', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).EventAllowDrop(AArgs[0].IntValue <> 0);
    end);
  AType.AddEvent(ARegistry.Define('autoReload', '', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnFloat(LGame, AutoReload(LGame, TD3Weapon(ATarget)));
    end);
  AType.AddEvent(ARegistry.Define('isInvisible', '', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      // the power ups are not ported: never invisible
      ReturnFloat(LGame, 0.0);
    end);
  // single player: the events of the network do nothing
  AType.AddEvent(ARegistry.Define('netReload', '', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
    end);
  AType.AddEvent(ARegistry.Define('netEndReload', '', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
    end);
  AType.AddEvent(ARegistry.Define('flashlight', 'd', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).EventFlashlight(AArgs[0].IntValue <> 0);
    end);
  AType.AddEvent(ARegistry.Define('getLightParm', 'd', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnFloat(LGame, TD3Weapon(ATarget).EventGetLightParm(AArgs[0].IntValue));
    end);
  AType.AddEvent(ARegistry.Define('setLightParm', 'df', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).EventSetLightParm(AArgs[0].IntValue, AArgs[1].FloatValue);
    end);
  AType.AddEvent(ARegistry.Define('setLightParms', 'ffff', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).EventSetLightParms(AArgs[0].FloatValue, AArgs[1].FloatValue, AArgs[2].FloatValue,
        AArgs[3].FloatValue);
    end);
  AType.AddEvent(ARegistry.Define('<clear>', '', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).Clear;
    end);
  // Event_Melee returns its value to the thread itself (idThread::ReturnInt)
  AType.AddEvent(ARegistry.Define('melee', '', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).EventMelee;
    end);
  // the EV_SetSkin of idEntity, with the world model too
  AType.AddEvent(ARegistry.Define('setSkin', 's', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Weapon(ATarget).EventSetSkin(AArgs[0].StringValue);
    end);
end;

end.
