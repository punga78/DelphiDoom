{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the smoke an entity emits                 }
{                                                                              }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.SmokeEmitter.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Decl.Particle.Intf;

type
  /// <summary>
  ///   What an entity asks of gameLocal.smokeParticles and of declManager for its smoke (the fly smoke of a projectile,
  ///   the muzzle smoke of a weapon)
  /// </summary>
  ID3SmokeEmitter = interface
    ['{7A3E95C1-2B48-4D6F-9E07-C5B18D24F3A6}']
    /// <summary>
    ///   declManager-&gt;FindType( DECL_PARTICLE, name ): a default declaration for a name that is not found
    /// </summary>
    function FindSmoke(const AName: AnsiString): IDeclParticle;
    /// <summary>
    ///   idSmokeParticles::EmitSmoke: false if the system will not emit any more particles in the future
    /// </summary>
    function EmitSmoke(const ASmoke: IDeclParticle; const ASystemStartTime: Integer; const ADiversity: Single;
      const AOrigin: TIdVec3; const AAxis: TIdMat3): Boolean;
  end;

implementation

end.
