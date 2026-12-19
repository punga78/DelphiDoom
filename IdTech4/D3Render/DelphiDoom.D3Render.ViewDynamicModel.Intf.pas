{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a model made for each view (contract)     }
{                                                                              }
{  idRenderModel::InstantiateDynamicModel with the viewDef_t: the models that  }
{  read the time and the axis of the view (the particle systems). Written for  }
{  the repository.                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ViewDynamicModel.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types;

type
  /// <summary>
  ///   A dynamic model (it also has <c>ID3DynamicRenderModel</c>) that needs the view it is made for: the frontend
  ///   asks this contract inside a view; outside a view (a decal, a trace) it asks
  ///   <c>ID3DynamicRenderModel.InstantiateDynamicModel</c>, as the original with a NULL viewDef
  /// </summary>
  ID3ViewDynamicRenderModel = interface
    ['{8A2F6C31-5D47-4E0B-B19A-7C3E2D58F411}']
    /// <summary>The snapshot of the entity for the view (time and axis); nil when there is nothing to draw</summary>
    function InstantiateForView(const AParms: TD3RenderEntityParms; const AView: TD3RenderView): ID3RenderModel;
  end;

implementation

end.
