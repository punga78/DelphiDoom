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
unit DelphiDoom.War.Model.Combat.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.War.Model.Types;

type
  /// <summary>
  ///   What the spells tell the game around the model (the sounds: the model makes the entities of the effects itself).
  ///   Optional: the events object given to the factory is asked whether it supports it. Never per tic and unit
  /// </summary>
  IWarSpellEvents = interface
    ['{3F81C6A2-7E5D-4B09-A1C4-9D2B60E7F518}']
    /// <summary>WAR_NORMAL_SPELL at a position: a spell has been cast there</summary>
    procedure SpellCast(const APosition: TWarVec2);
    /// <summary>WAR_DEAD_SPIDER_SCORPION: a summoned spider or scorpion ran out of mana and dies</summary>
    procedure SummonExpired(const APosition: TWarVec2; AUnitType: Integer);
  end;

implementation

end.
