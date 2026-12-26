{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the subclasses of idProjectile            }
{                                                                              }
{  The CLASS_DECLARATION lines of game\Projectile.cpp for idGuidedProjectile,  }
{  idSoulCubeMissile (the hierarchy only: their own Spawn, Think, Launch are   }
{  not ported) and idBFGProjectile (TD3BFGProjectile).                         }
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
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.GravityCVar.Intf, DelphiDoom.D3Game.ProjectileStats.Intf, DelphiDoom.D3Game.SmokeEmitter.Intf;

type
  /// <summary>
  ///   Declares <c>idGuidedProjectile</c> and <c>idSoulCubeMissile</c> as projectiles that do what an
  ///   <c>idProjectile</c> does (the guidance and the soul cube are not ported), and <c>idBFGProjectile</c> with its
  ///   beams (TD3BFGProjectile). Without them an entityDef of these classes would not spawn, and a monster whose
  ///   <c>def_projectile</c> names one (the cinematic BFG of mars_city1) would stop the map at its spawn. Call it
  ///   after <c>TD3Projectile.Declare</c>.
  /// </summary>
  TD3ProjectileClasses = class sealed
  public
    /// <summary>The three classes, with the factory and the spawn of idProjectile</summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal; const AGravity: ID3GravityCVar; const AStats: ID3ProjectileStats = nil;
      const ASmoke: ID3SmokeEmitter = nil); static;
  end;

implementation

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Projectile, DelphiDoom.D3Game.Projectile.Bfg;

const
  SProjectileClass = 'idProjectile';
  SGuidedClass = 'idGuidedProjectile';
  SSoulCubeClass = 'idSoulCubeMissile';
  SBfgClass = 'idBFGProjectile';

class procedure TD3ProjectileClasses.Declare(const AClasses: TD3ClassSystem;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal; const AGravity: ID3GravityCVar;
  const AStats: ID3ProjectileStats; const ASmoke: ID3SmokeEmitter);
var
  LFactory: TD3InstanceFactory;
  LGame: TD3GameLocal;
  LRegistry: TDoomScriptEventRegistry;
  LGravity: ID3GravityCVar;
  LStats: ID3ProjectileStats;
  LSmoke: ID3SmokeEmitter;
begin
  LGame := AGame;
  LRegistry := ARegistry;
  LGravity := AGravity;
  LStats := AStats;
  LSmoke := ASmoke;
  LFactory :=
    function: TD3Class
    begin
      Result := TD3Projectile.Create(LGame, LRegistry, LGravity, LStats, LSmoke);
    end;
  AClasses.Declare(SGuidedClass, SProjectileClass, LFactory, TD3Projectile.SpawnClass);
  AClasses.Declare(SSoulCubeClass, SGuidedClass, LFactory, TD3Projectile.SpawnClass);
  TD3BFGProjectile.DeclareEvents(AClasses.Declare(SBfgClass, SProjectileClass,
    function: TD3Class
    begin
      Result := TD3BFGProjectile.Create(LGame, LRegistry, LGravity, LStats, LSmoke);
    end, TD3BFGProjectile.SpawnClass), LRegistry);
end;

end.
