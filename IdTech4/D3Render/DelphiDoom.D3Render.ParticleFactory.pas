{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the factory of the particle models        }
{                                                                              }
{  The place that knows the concrete classes of the particle systems of the   }
{  render world (the model, its snapshot, the generator of the declarations). }
{  Kept apart from TD3RenderFactory and TD3RenderModelFactory: a caller of the }
{  world needs neither the vertexes of Framework\Formati\Models nor the        }
{  particles.                                                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later (it       }
{  links units derived from the Doom 3 GPL source code)                        }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ParticleFactory;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.Decl.Intf, DelphiDoom.D3Render.ModelResolver.Intf;

type
  /// <summary>Makes the particle models of the render world</summary>
  TD3ParticleFactory = class sealed
  public
    /// <summary>
    ///   The models of the <c>.prt</c> names (idRenderModelPrt), for <c>ID3RenderModelResolution.AddModelResolver</c>
    ///   of a world, over the declarations (the particle type registered); the log (may be nil) receives the message
    ///   of a table that cannot be integrated; <c>ASkipParticles</c> is r_skipParticles for every model made
    /// </summary>
    class function CreateModelResolver(const AFinder: IDeclFinder; const ALog: IIdLibLog;
      const ASkipParticles: Boolean = False): ID3RenderModelResolver; static;
  end;

implementation

uses
  DelphiDoom.Decl.Particle.Generator, DelphiDoom.D3Render.ParticleModels;

{ TD3ParticleFactory }

class function TD3ParticleFactory.CreateModelResolver(const AFinder: IDeclFinder;
  const ALog: IIdLibLog; const ASkipParticles: Boolean): ID3RenderModelResolver;
var
  LResolver: TD3ParticleModelResolver;
begin
  LResolver := TD3ParticleModelResolver.Create(AFinder, TParticleGenerator.Create(ALog));
  LResolver.SkipParticles := ASkipParticles;
  Result := LResolver;
end;

end.
