{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the render models of the clip (contract)  }
{                                                                              }
{  What idClip asks of the render world for the clip models made from a       }
{  render model (the combat models of the actors): idRenderWorld::ModelTrace.  }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.ClipRenderModels.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Collision.Types;

type
  /// <summary>modelTrace_t: where a trace hit the triangles of a render model</summary>
  TD3RenderModelHit = record
    Fraction: Single;
    /// <summary>The point of the hit, in the world</summary>
    Point: TGeoVec3;
    /// <summary>The normal of the triangle, in the world</summary>
    Normal: TGeoVec3;
    /// <summary>The material of the surface hit as the collision sees it (contents, surface type); owned elsewhere</summary>
    Material: TCollisionMaterial;
    /// <summary>The joint nearest to the triangle hit</summary>
    JointNumber: Integer;
  end;

  /// <summary>idRenderWorld::ModelTrace for the clip</summary>
  // stile-ok: S05 il record e' il risultato dell'interfaccia
  ID3ClipRenderModels = interface
    ['{3F8B2D61-C4A7-4E09-B5D3-91E27A6C0F48}']
    /// <summary>
    ///   idRenderWorld::ModelTrace: the trace from <c>AStart</c> to <c>AEnd</c> (a sphere of <c>ARadius</c>) against
    ///   the triangles of the entity definition of that handle, as the entity <c>AEntity</c> (the owner of the clip
    ///   model) presented it; false if nothing is hit, the handle is bad or the model cannot be made
    /// </summary>
    function ModelTrace(const AHandle: Integer; const AEntity: TObject; const AStart, AEnd: TGeoVec3;
      const ARadius: Single; out AHit: TD3RenderModelHit): Boolean;
  end;

implementation

end.
