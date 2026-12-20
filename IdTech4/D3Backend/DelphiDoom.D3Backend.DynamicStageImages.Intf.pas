{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the images of the subview stages (contract)    }
{                                                                              }
{  stage->image of a remoteRenderMap, mirrorRenderMap or xrayRenderMap stage:  }
{  the frontend of the original sets it when it renders the subview            }
{  (R_RemoteRender, R_MirrorRender, R_XrayRender of tr_subview.cpp) and the    }
{  backend binds it. Slice 8 of docs\DOOM3_BACKEND_ARB2.md. Written for the    }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.DynamicStageImages.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Material.Intf;

type
  /// <summary>
  ///   The image of every subview stage, shared by the surfaces of the material and kept between the frames (the
  ///   original writes it in the material and never clears it)
  /// </summary>
  ID3BackendDynamicStageImages = interface
    ['{E2A9C470-5B1D-4E83-A6F2-19D07B3C8E45}']
    /// <summary>
    ///   texture->image of the stage now: the one of the last capture, else the image of the material (the map of a
    ///   remote stage; nil for a stage without a map that no subview has rendered)
    /// </summary>
    function StageImage(const AMaterial: ID3BackendMaterial; const AStageIndex: Integer): ID3BackendImage;
    /// <summary>
    ///   The end of R_RemoteRender, R_MirrorRender and R_XrayRender: the stage takes _scratch (a mirror, a remote
    ///   stage without an image), _scratch2 (an xray) or keeps its image (a remote stage with one); the image that
    ///   CaptureRenderToImage copies into
    /// </summary>
    function CaptureImage(const AMaterial: ID3BackendMaterial; const AStageIndex: Integer;
      const AKind: TMaterialDynamicImage): ID3BackendImage;
  end;

implementation

end.
