{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - what a view draws (contract)              }
{                                                                              }
{  The frontend part of idRenderWorld::RenderScene: the surfaces a view draws, }
{  without drawing them. Written for the repository.                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Scenes.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types;

type
  /// <summary>
  ///   The frontend of a render world (get it with <c>Supports(World, ID3RenderScenes, Scenes)</c>): the
  ///   entities, lights, ambient surfaces and light and shadow surfaces of a view
  /// </summary>
  ID3RenderScenes = interface
    ['{4D61B0C2-7E35-4A18-9F2C-3B5E8D10A721}']
    /// <summary>R_RenderView without the backend; every call is a new frame</summary>
    function RenderScene(const AView: TD3RenderView): TD3SceneResult;
    /// <summary>The interactions the world keeps (made by the views, freed when a definition changes)</summary>
    function NumInteractions: Integer;
    /// <summary>
    ///   A model of the .proc file by name (renderModelManager->CheckModel for "_areaN", the inline models and
    ///   the shadow models "_prelight_NAME"); nil if none
    /// </summary>
    function FindProcModel(const AName: AnsiString): ID3RenderModel;
  end;

implementation

end.
