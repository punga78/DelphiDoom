{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the model of a particle system (contract) }
{                                                                              }
{  What the frontend, the backend and the summaries ask of a particle system   }
{  model (idRenderModelPrt). Written for the repository.                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ParticleModel.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Decl.Particle.Intf;

type
  /// <summary>A model of a particle system (idRenderModelPrt): its declaration</summary>
  ID3ParticleRenderModel = interface
    ['{8A2F6C31-5D47-4E0B-B19A-7C3E2D58F421}']
    /// <summary>The declaration of the system (particleSystem)</summary>
    function Particle: IDeclParticle;
    /// <summary>idRenderModelPrt::DepthHack: the depthHack of the declaration</summary>
    function DepthHack: Single;
  end;

implementation

end.
