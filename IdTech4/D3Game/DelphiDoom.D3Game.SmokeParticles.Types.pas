{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the types of idSmokeParticles             }
{                                                                              }
{  Port of Doom 3 (id Software): game\SmokeParticles.h (MAX_SMOKE_PARTICLES,   }
{  smokeParticle_SnapshotName, singleSmoke_t).                                 }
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
unit DelphiDoom.D3Game.SmokeParticles.Types;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3;

const
  /// <summary>MAX_SMOKE_PARTICLES: the smokes of the pool</summary>
  D3_MAX_SMOKE_PARTICLES = 10000;
  /// <summary>smokeParticle_SnapshotName: the name of the model of the smoke</summary>
  D3_SMOKE_SNAPSHOT_NAME: AnsiString = '_SmokeParticle_Snapshot_';

type
  /// <summary>singleSmoke_t as it is seen from outside (the tests): one particle of a stage</summary>
  TD3SingleSmoke = record
    /// <summary>Start time for this particular particle</summary>
    PrivateStartTime: Integer;
    /// <summary>Particle index in system, 0 &lt;= index &lt; stage-&gt;totalParticles</summary>
    Index: Integer;
    /// <summary>The seed of its random numbers</summary>
    Seed: Integer;
    Origin: TIdVec3;
    Axis: TIdMat3;
  end;

implementation

end.
