{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a surface of particles (contract)         }
{                                                                              }
{  What the backend and the summaries ask of a surface of the snapshot of a    }
{  particle system. Written for the repository.                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ParticleSurface.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Decl.Particle.Types;

type
  /// <summary>
  ///   A surface of the snapshot of a particle system: one stage at the time of a view, four vertexes for every quad
  ///   (position, texture coordinates, colour) and six indexes
  /// </summary>
  ID3ParticleSurface = interface
    ['{8A2F6C31-5D47-4E0B-B19A-7C3E2D58F422}']
    /// <summary>The number of the stage (the id of the surface)</summary>
    function StageNum: Integer;
    /// <summary>The particles that made vertexes (a faded one makes none)</summary>
    function NumParticles: Integer;
    /// <summary>The vertexes as the particle code made them (shared: do not change)</summary>
    function ParticleVerts: TArray<TParticleVertex>;
  end;

implementation

end.
