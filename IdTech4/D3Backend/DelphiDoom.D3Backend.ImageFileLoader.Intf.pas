{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the loading of the image files                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ImageFileLoader.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.Imaging.Rgba.Image;

type
  /// <summary>
  ///   What idImage::ActuallyLoadImage asks of the files: R_LoadImageProgram for a 2D image and R_LoadCubeImages for
  ///   a cube map (slice 9 of docs\DOOM3_BACKEND_ARB2.md)
  /// </summary>
  ID3ImageFileLoader = interface
    ['{4A7D2C91-0B3E-4F68-9A15-6E2C8D07B3F4}']
    /// <summary>
    ///   R_LoadImageProgram: the pixels of the program (a file name or heightmap, addnormals...), sides powers of
    ///   two; ADepth becomes Bump when the program makes a normal map. False when the image could not be loaded
    /// </summary>
    function LoadImageProgram(const AName: AnsiString; out AImage: TImagingRgbaImage;
      var ADepth: TMaterialTextureDepth): Boolean;
    /// <summary>
    ///   R_LoadCubeImages: six square faces of ASize (positive x, negative x, positive y, negative y, positive z,
    ///   negative z), the camera sides turned to the native order. False when a face is missing or the sizes differ
    /// </summary>
    function LoadCubeImages(const AName: AnsiString; const ACubeMap: TMaterialCubeMap; out AFaces: TArray<TBytes>;
      out ASize: Integer): Boolean;
  end;

implementation

end.
