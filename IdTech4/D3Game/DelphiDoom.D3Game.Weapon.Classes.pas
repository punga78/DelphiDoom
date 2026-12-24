{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the class idWeapon and the weapon events  }
{  of idPlayer                                                                 }
{                                                                              }
{  Written for the repository: the declarations of the weapon classes for the  }
{  composition root.                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Weapon.Classes;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.Animation.Intf, DelphiDoom.D3Game.SmokeEmitter.Intf;

type
  /// <summary>
  ///   Declares <c>idWeapon</c> (under <c>idAnimatedEntity</c>, which must be declared first) with its events, and the
  ///   weapon events of <c>idPlayer</c>: call it before <c>TD3ClassSystem.Init</c>. Without it a player has no weapon
  ///   entity, as before.
  /// </summary>
  TD3WeaponClasses = class sealed
  public
    /// <summary>
    ///   The class, its factory and spawn, and the events of the weapon and of the player; <c>ASmoke</c> emits the
    ///   strike smoke of the melee (nil: none)
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const ADefinitions: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal; const AAnimation: ID3Animation; const ASmoke: ID3SmokeEmitter = nil); static;
  end;

implementation

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Weapon, DelphiDoom.D3Game.Weapon.Events,
  DelphiDoom.D3Game.Player.WeaponEvents;

const
  SWeaponClass = 'idWeapon';
  SAnimatedEntityClass = 'idAnimatedEntity';
  SPlayerClass = 'idPlayer';

class procedure TD3WeaponClasses.Declare(const AClasses: TD3ClassSystem; const ADefinitions: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal; const AAnimation: ID3Animation; const ASmoke: ID3SmokeEmitter);
var
  LGame: TD3GameLocal;
  LAnimation: ID3Animation;
  LSmoke: ID3SmokeEmitter;
  LPlayerType: TD3TypeInfo;
begin
  LGame := AGame;
  LAnimation := AAnimation;
  LSmoke := ASmoke;
  TD3WeaponEvents.Declare(AClasses.Declare(SWeaponClass, SAnimatedEntityClass,
    function: TD3Class
    begin
      Result := TD3Weapon.Create(LGame, LGame, LAnimation, LSmoke);
    end, TD3Weapon.SpawnClass), ADefinitions, LGame);
  LPlayerType := AClasses.GetClass(SPlayerClass);
  if Assigned(LPlayerType) then
    TD3PlayerWeaponEvents.Declare(LPlayerType, ADefinitions, LGame);
end;

end.
