{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - what the parts of the game ask of each other     }
{  Port of xGreed (Jim Valavanis): the calls between                            }
{  raven.pas, spawn.pas, sprites.pas, event.pas, utils.pas and modplay.pas      }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.GreedSpawner.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  DelphiDoom.Greed.Types;

type
  /// <summary>SpawnSprite and DemandLoadMonster of spawn.pas</summary>
  IGreedSpawner = interface
    ['{0B6E1F53-9C2A-47D8-A5E4-31F7C08D6B92}']
    /// <summary>
    ///   SpawnSprite(value, x, y, z, zadj, angle, angle2, active, spawnid): makes what the value says (a sprite, an
    ///   elevator, a door, a spawn area ...). Returns the index of the new sprite in the pool of the sprites, or
    ///   GREED_POOL_NIL where the original returns nil
    /// </summary>
    function SpawnSprite(AValue: Integer; AX, AY, AZ, AZAdjust: TGreedFixed; AAngle, AAngle2: Integer;
      AActive: Boolean; ASpawnId: Integer): Integer;
    /// <summary>DemandLoadMonster(lump, num): the pictures of a monster are asked for before they are drawn</summary>
    procedure DemandLoadMonster(ALump, ACount: Integer);
  end;

implementation

end.
