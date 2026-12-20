{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the variable images of the stages (contract)   }
{                                                                              }
{  What RB_BindVariableStageImage (tr_render.cpp) reads besides the stage: the }
{  image a subview left in a dynamic stage, the cinematic of a stage and the   }
{  images of globalImages it binds (defaultImage, blackImage, cinematicImage). }
{  Slice 8 of docs\DOOM3_BACKEND_ARB2.md. Written for the repository.          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.VariableStageImages.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.CopyImage.Intf,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.Cinematic.Intf;

type
  /// <summary>The images that a stage with a subview or a cinematic binds</summary>
  ID3BackendVariableStageImages = interface
    ['{7F1C3D85-E694-4B2A-8C07-A35B91F6D2E8}']
    /// <summary>texture->image of a remote, mirror or xray stage (nil: nothing is bound)</summary>
    function DynamicStageImage(const AMaterial: ID3BackendMaterial; const AStageIndex: Integer): ID3BackendImage;
    /// <summary>texture->cinematic of a stage with a cinematic; nil if none is given for it</summary>
    function Cinematic(const AMaterial: ID3BackendMaterial; const AStageIndex: Integer): ID3BackendCinematic;
    /// <summary>globalImages->defaultImage (r_skipDynamicTextures)</summary>
    function DefaultImage: ID3BackendImage;
    /// <summary>globalImages->blackImage (a cinematic without an image)</summary>
    function BlackImage: ID3BackendImage;
    /// <summary>globalImages->cinematicImage: the frames are uploaded into it</summary>
    function CinematicImage: ID3BackendCopyImage;
  end;

implementation

end.
