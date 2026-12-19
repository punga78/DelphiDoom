{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.ActorSpawner.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>
  ///   The functions that put an actor on the map (Spawn* of kd_keen.c, kd_act1.c and kd_act2.c), one for each
  ///   thing of the info plane. Each takes the next actor of the list ("new") and fills it
  /// </summary>
  IKeenActorSpawner = interface
    /// <summary>Spawns Keen at the given tile with the given direction.</summary>
    ['{F4A6B13D-70C8-4E29-A5B1-08D92C7E3F65}']
    procedure SpawnKeen(ATileX, ATileY, ADirection: Integer);
    /// <summary>Spawns Keen on the world map at the given tile.</summary>
    procedure SpawnWorldKeen(ATileX, ATileY: Integer);
    /// <summary>Spawns a bonus item of the given type at the given tile.</summary>
    procedure SpawnBonus(ATileX, ATileY, AType: Integer);
    /// <summary>Spawns a door at the given tile.</summary>
    procedure SpawnDoor(ATileX, ATileY: Integer);
    /// <summary>Spawns a Broccolash enemy at the given tile.</summary>
    procedure SpawnBrocco(ATileX, ATileY: Integer);
    /// <summary>Spawns a Tomatooth enemy at the given tile.</summary>
    procedure SpawnTomat(ATileX, ATileY: Integer);
    /// <summary>Spawns a Carrot enemy at the given tile.</summary>
    procedure SpawnCarrot(ATileX, ATileY: Integer);
    /// <summary>Spawns an Asparagus enemy at the given tile.</summary>
    procedure SpawnAspar(ATileX, ATileY: Integer);
    /// <summary>Spawns a Grape enemy at the given tile.</summary>
    procedure SpawnGrape(ATileX, ATileY: Integer);
    /// <summary>Spawns a Tater Trooper enemy at the given tile.</summary>
    procedure SpawnTater(ATileX, ATileY: Integer);
    /// <summary>Spawns a Cart enemy at the given tile.</summary>
    procedure SpawnCart(ATileX, ATileY: Integer);
    /// <summary>Spawns a French Tater enemy at the given tile.</summary>
    procedure SpawnFrenchy(ATileX, ATileY: Integer);
    /// <summary>Spawns a Melon enemy at the given tile with the given direction.</summary>
    procedure SpawnMelon(ATileX, ATileY, ADirection: Integer);
    /// <summary>Spawns a Squasher enemy at the given tile.</summary>
    procedure SpawnSquasher(ATileX, ATileY: Integer);
    /// <summary>Spawns an Apple enemy at the given tile.</summary>
    procedure SpawnApel(ATileX, ATileY: Integer);
    /// <summary>Spawns a Pea Pod enemy at the given tile.</summary>
    procedure SpawnPeaPod(ATileX, ATileY: Integer);
    /// <summary>Spawns a Pea Brain enemy at the given tile.</summary>
    procedure SpawnPeaBrain(ATileX, ATileY: Integer);
    /// <summary>Spawns a Boobus enemy at the given tile.</summary>
    procedure SpawnBoobus(ATileX, ATileY: Integer);
  end;

implementation

end.
