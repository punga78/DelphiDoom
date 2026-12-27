{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the bounds of a model for an entity       }
{  (contract)                                                                  }
{                                                                              }
{  idRenderModel::Bounds( const renderEntity_t * ) for the models whose        }
{  bounds depend on the parameters of the entity. Written for the repository.  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.EntityBoundsModel.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.Types;

type
  /// <summary>
  ///   A model whose bounds are made from the parameters of the entity (a beam: its end point and width). The entity
  ///   definitions ask it for the reference bounds of an entity without a callback; a model without this contract
  ///   gives its own <c>Bounds</c>
  /// </summary>
  ID3EntityBoundsRenderModel = interface
    ['{5E2B8D41-7A39-4C06-B1F8-3D6A90C4E217}']
    /// <summary>The bounds in the space of the model for these parameters</summary>
    function EntityBounds(const AParms: TD3RenderEntityParms): TGeoBounds;
  end;

implementation

end.
