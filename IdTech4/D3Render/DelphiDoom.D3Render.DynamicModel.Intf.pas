{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a model made for each entity (contract)   }
{                                                                              }
{  idRenderModel::IsDynamicModel and InstantiateDynamicModel for the           }
{  frontend. Written for the repository.                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.DynamicModel.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types;

type
  /// <summary>
  ///   A model that is made for each entity from its parameters (an MD5 posed by its joints). A model without
  ///   this contract is static
  /// </summary>
  ID3DynamicRenderModel = interface
    ['{4D61B0C2-7E35-4A18-9F2C-3B5E8D10A712}']
    /// <summary>IsDynamicModel</summary>
    function DynamicKind: TD3DynamicModelKind;
    /// <summary>
    ///   InstantiateDynamicModel: the model of the entity (with ID3RenderModelSurfaces), nil when it cannot be made
    ///   (no joints, or a different number of joints)
    /// </summary>
    function InstantiateDynamicModel(const AParms: TD3RenderEntityParms): ID3RenderModel;
  end;

implementation

end.
