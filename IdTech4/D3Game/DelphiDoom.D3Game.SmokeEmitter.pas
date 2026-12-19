{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the smoke an entity emits                 }
{                                                                              }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.SmokeEmitter;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Decl.Intf, DelphiDoom.Decl.Particle.Intf,
  DelphiDoom.D3Game.SmokeParticles, DelphiDoom.D3Game.SmokeEmitter.Intf;

type
  /// <summary>
  ///   ID3SmokeEmitter over the declarations and the smoke of the game (not owned: the smoke outlives the entities, the
  ///   composition frees it after the game)
  /// </summary>
  TD3SmokeEmitter = class(TInterfacedObject, ID3SmokeEmitter)
  strict private
    FFinder: IDeclFinder;
    FSmoke: TD3SmokeParticles;
  public
    /// <summary>Over the declaration finder and the smoke of the game</summary>
    constructor Create(const AFinder: IDeclFinder; const ASmoke: TD3SmokeParticles);
    /// <inheritdoc/>
    function FindSmoke(const AName: AnsiString): IDeclParticle;
    /// <inheritdoc/>
    function EmitSmoke(const ASmoke: IDeclParticle; const ASystemStartTime: Integer; const ADiversity: Single;
      const AOrigin: TIdVec3; const AAxis: TIdMat3): Boolean;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Decl.Types;

const
  SNilFinder = 'AFinder';
  SNilSmoke = 'ASmoke';

constructor TD3SmokeEmitter.Create(const AFinder: IDeclFinder; const ASmoke: TD3SmokeParticles);
begin
  inherited Create;
  if not Assigned(AFinder) then
    raise EArgumentNilException.Create(SNilFinder);
  if not Assigned(ASmoke) then
    raise EArgumentNilException.Create(SNilSmoke);
  FFinder := AFinder;
  FSmoke := ASmoke;
end;

function TD3SmokeEmitter.FindSmoke(const AName: AnsiString): IDeclParticle;
begin
  if not Supports(FFinder.FindType(DECL_PARTICLE, AName, True), IDeclParticle, Result) then
    Result := nil;
end;

function TD3SmokeEmitter.EmitSmoke(const ASmoke: IDeclParticle; const ASystemStartTime: Integer;
  const ADiversity: Single; const AOrigin: TIdVec3; const AAxis: TIdMat3): Boolean;
begin
  Result := FSmoke.EmitSmoke(ASmoke, ASystemStartTime, ADiversity, AOrigin, AAxis);
end;

end.
