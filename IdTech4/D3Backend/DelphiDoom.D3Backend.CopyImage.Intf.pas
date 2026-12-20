{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - an image that receives the frame buffer or a   }
{  cinematic (contract)                                                        }
{                                                                              }
{  What RB_CopyRender, the copy of _currentRender and RB_BindVariableStageImage}
{  ask of idImage besides Bind: CopyFramebuffer, UploadScratch and the upload  }
{  size (slice 8 of docs\DOOM3_BACKEND_ARB2.md). Written for the repository.   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.CopyImage.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.D3Backend.Image.Intf;

type
  /// <summary>
  ///   An image whose texture is written by the backend: the scratch images that a subview copies into, _currentRender,
  ///   _cinematic. TD3GlImage implements it; an image that does not is an ED3BackendException where a copy is asked
  /// </summary>
  ID3BackendCopyImage = interface(ID3BackendImage)
    ['{9A3E5C17-62D4-4B0F-8E21-C7B4F05D3A96}']
    /// <summary>
    ///   idImage::CopyFramebuffer: the rectangle of the back buffer in the texture, enlarged to a power of two;
    ///   ALowResFullscreenFx is the cvar g_lowresFullscreenFX that the original reads inside (512 x 512)
    /// </summary>
    procedure CopyFramebuffer(const AX, AY, AImageWidth, AImageHeight: Integer; const AUseOversizedBuffer,
      ALowResFullscreenFx: Boolean);
    /// <summary>
    ///   idImage::UploadScratch: ACols x ARows RGBA pixels (a cube map of six faces one under the other if ARows is
    ///   ACols * 6)
    /// </summary>
    procedure UploadScratch(const APixels: TBytes; const ACols, ARows: Integer);
    /// <summary>uploadWidth</summary>
    function GetUploadWidth: Integer;
    /// <summary>uploadHeight</summary>
    function GetUploadHeight: Integer;
  end;

implementation

end.
