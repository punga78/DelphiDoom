{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the render models of the animated meshes  }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.RenderModels.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Models.Md5.Intf, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Materials.Intf;

type
  /// <summary>
  ///   What the presentation of the entities asks of <c>renderModelManager</c> for a mesh of a <c>modelDef</c>: the
  ///   render model of an MD5 mesh, the same one for the same mesh (the models of the .proc come from the render
  ///   world itself)
  /// </summary>
  ID3RenderModels = interface
    ['{C5A3E812-74B9-4D06-8F1C-29E6B07D4A53}']
    /// <summary>The render model of the mesh with the materials of the render world; nil when there is none</summary>
    function Md5Model(const AModel: IMd5Model; const AMaterials: ID3RenderMaterials): ID3RenderModel;
  end;

implementation

end.
