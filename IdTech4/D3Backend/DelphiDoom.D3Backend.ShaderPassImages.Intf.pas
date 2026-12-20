{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the images of the shader passes (contract)     }
{                                                                              }
{  The images of globalImages that the shader passes, the texgens of a stage   }
{  and the fog lights bind (scratchImage, scratchImage2, currentRenderImage,   }
{  fogImage, fogEnterImage), and the copy of the frame buffer in               }
{  _currentRender (idImage::CopyFramebuffer). Making and loading them is slice }
{  4 of docs\DOOM3_BACKEND_ARB2.md. Written for the repository.                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ShaderPassImages.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Image.Intf;

type
  /// <summary>The images of globalImages that the passes after the light loop read</summary>
  ID3BackendShaderPassImages = interface
    ['{6C02F7A9-58D3-4E1B-93AF-B4E81D2C5076}']
    /// <summary>globalImages->scratchImage (the glass warp, unit 2)</summary>
    function ScratchImage: ID3BackendImage;
    /// <summary>globalImages->scratchImage2 (the glass warp, unit 1)</summary>
    function ScratchImage2: ID3BackendImage;
    /// <summary>globalImages->fogImage</summary>
    function FogImage: ID3BackendImage;
    /// <summary>globalImages->fogEnterImage</summary>
    function FogEnterImage: ID3BackendImage;
    /// <summary>
    ///   globalImages->currentRenderImage->CopyFramebuffer(AX, AY, AWidth, AHeight, true): the view copied in
    ///   _currentRender before the first post process surface
    /// </summary>
    procedure CopyCurrentRender(const AX, AY, AWidth, AHeight: Integer);
    /// <summary>currentRenderImage->uploadWidth (RB_SetProgramEnvironment)</summary>
    function CurrentRenderUploadWidth: Integer;
    /// <summary>currentRenderImage->uploadHeight</summary>
    function CurrentRenderUploadHeight: Integer;
  end;

implementation

end.
