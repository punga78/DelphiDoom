{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - contracts of the attacks and the projectiles      }
{                                                                              }
{  Port of war1 (acoto87/war1), (c) 2019 Alejandro Coto Gutierrez, zlib        }
{  License (see Games\War\LICENSE-war1.txt). This is an altered version.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.CombatEvents.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.War.Model.Types;

type
  /// <summary>
  ///   What the attacks and the projectiles tell the game around the model: sounds and explosions. Optional (the model
  ///   works without one). The calls are rare (a blow, an impact), never per tic and unit
  /// </summary>
  IWarCombatEvents = interface
    ['{5D2E8A47-0B6C-4F19-9A53-C71E6B04D8A2}']
    /// <summary>wa_playAttackSound: the blow of a unit; ASoundStep is the WAR_ACTION_STEP_SOUND_* of the attack action</summary>
    procedure AttackSound(const APosition: TWarVec2; ASoundStep: Integer);
    /// <summary>The sound of an arrow or a spear that hits (WAR_ARROW_SPEAR_HIT)</summary>
    procedure ArrowHit(const APosition: TWarVec2);
    /// <summary>
    ///   An explosion (catapult or rain of fire): the animation entity is made by the model, this is the sound
    ///   (WAR_CATAPULT_FIRE_EXPLOSION)
    /// </summary>
    procedure Explosion(const APosition: TWarVec2; ARainOfFire: Boolean);
  end;

implementation

end.
