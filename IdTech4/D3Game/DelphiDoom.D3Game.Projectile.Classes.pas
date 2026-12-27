{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the subclasses of idProjectile            }
{                                                                              }
{  The CLASS_DECLARATION lines of game\Projectile.cpp for idGuidedProjectile   }
{  (TD3GuidedProjectile), idSoulCubeMissile (TD3SoulCubeMissile) and           }
{  idBFGProjectile (TD3BFGProjectile).                                         }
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
unit DelphiDoom.D3Game.Projectile.Classes;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Game.ClassSystem,
  DelphiDoom.D3Game.Local, DelphiDoom.D3Game.GravityCVar.Intf, DelphiDoom.D3Game.ProjectileStats.Intf,
  DelphiDoom.D3Game.SmokeEmitter.Intf;

type
  /// <summary>
  ///   Declares <c>idGuidedProjectile</c> (the guidance towards the enemy), <c>idSoulCubeMissile</c> (the soul cube:
  ///   guidance, kill and return) and <c>idBFGProjectile</c> with its beams. Without them an entityDef of these
  ///   classes would not spawn, and a monster whose <c>def_projectile</c> names one (the cinematic BFG of mars_city1)
  ///   would stop the map at its spawn. Call it after <c>TD3Projectile.Declare</c>.
  /// </summary>
  TD3ProjectileClasses = class sealed
  public
    /// <summary>
    ///   The three classes, with their factories and spawns; <c>ARenderWorld</c> draws the beams of the BFG (nil: they
    ///   are not drawn)
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal; const AGravity: ID3GravityCVar; const AStats: ID3ProjectileStats = nil;
      const ASmoke: ID3SmokeEmitter = nil; const ARenderWorld: ID3RenderWorld = nil); static;
  end;

implementation

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Projectile, DelphiDoom.D3Game.Projectile.Guided,
  DelphiDoom.D3Game.Projectile.SoulCube, DelphiDoom.D3Game.Projectile.Bfg;

const
  SProjectileClass = 'idProjectile';
  SGuidedClass = 'idGuidedProjectile';
  SSoulCubeClass = 'idSoulCubeMissile';
  SBfgClass = 'idBFGProjectile';

class procedure TD3ProjectileClasses.Declare(const AClasses: TD3ClassSystem;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal; const AGravity: ID3GravityCVar;
  const AStats: ID3ProjectileStats; const ASmoke: ID3SmokeEmitter; const ARenderWorld: ID3RenderWorld);
var
  LGame: TD3GameLocal;
  LRegistry: TDoomScriptEventRegistry;
  LGravity: ID3GravityCVar;
  LStats: ID3ProjectileStats;
  LSmoke: ID3SmokeEmitter;
  LRenderWorld: ID3RenderWorld;
begin
  LGame := AGame;
  LRegistry := ARegistry;
  LGravity := AGravity;
  LStats := AStats;
  LSmoke := ASmoke;
  LRenderWorld := ARenderWorld;
  // idGuidedProjectile::Spawn is empty: the spawn of idProjectile, which CallSpawn does not run twice
  AClasses.Declare(SGuidedClass, SProjectileClass,
    function: TD3Class
    begin
      Result := TD3GuidedProjectile.Create(LGame, LRegistry, LGravity, LStats, LSmoke);
    end, TD3Projectile.SpawnClass);
  AClasses.Declare(SSoulCubeClass, SGuidedClass,
    function: TD3Class
    begin
      Result := TD3SoulCubeMissile.Create(LGame, LRegistry, LGravity, LStats, LSmoke);
    end, TD3SoulCubeMissile.SpawnClass);
  TD3BFGProjectile.DeclareEvents(AClasses.Declare(SBfgClass, SProjectileClass,
    function: TD3Class
    begin
      Result := TD3BFGProjectile.Create(LGame, LRegistry, LGravity, LStats, LSmoke, LRenderWorld);
    end, TD3BFGProjectile.SpawnClass), LRegistry);
end;

end.
