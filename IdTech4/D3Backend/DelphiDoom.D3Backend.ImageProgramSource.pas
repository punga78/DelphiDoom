{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the images an image program names             }
{                                                                              }
{  The R_LoadImage( name, pic, ..., true ) of R_ParseImageProgram_r: the       }
{  source of TImagingImageProgram on the loader of Framework\Formati\Texture   }
{  (TIdImageLoader), always with the sides made powers of two. Written for     }
{  the repository.                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ImageProgramSource;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Imaging.Rgba.Image,
  DelphiDoom.Imaging.ImageProgram.Intf,
  DelphiDoom.Texture.IdImage.Intf;

type
  /// <summary>
  ///   IImagingProgramSource on IIdImageLoader: the images of the programs of the materials as R_LoadImage gives them
  ///   to R_ParseImageProgram_r (makePowerOf2 true)
  /// </summary>
  TD3ImageProgramSource = class(TInterfacedObject, IImagingProgramSource)
  strict private
    FLoader: IIdImageLoader;
  public
    /// <summary>Over the loader; EArgumentNilException if it is nil</summary>
    constructor Create(const ALoader: IIdImageLoader);
    /// <summary>
    ///   R_LoadImage of AName with the sides made powers of two (the pixels only when AWantPixels); False when the
    ///   file is not there or nothing was loaded
    /// </summary>
    function TryLoad(const AName: string; const AWantPixels: Boolean; out AImage: TImagingRgbaImage;
      out ATimestamp: Int64): Boolean;
  end;

implementation

uses
  System.SysUtils;

resourcestring
  SImageProgramSourceNil = 'The source of the image programs needs a loader of images';

{ TD3ImageProgramSource }

constructor TD3ImageProgramSource.Create(const ALoader: IIdImageLoader);
begin
  inherited Create;
  if not Assigned(ALoader) then
    raise EArgumentNilException.Create(SImageProgramSourceNil);
  FLoader := ALoader;
end;

function TD3ImageProgramSource.TryLoad(const AName: string; const AWantPixels: Boolean;
  out AImage: TImagingRgbaImage; out ATimestamp: Int64): Boolean;
begin
  AImage := Default(TImagingRgbaImage);
  if AWantPixels then
    Exit(FLoader.Load(AName, True, AImage, ATimestamp));
  ATimestamp := FLoader.Timestamp(AName);
  Result := ATimestamp <> IMAGING_TIMESTAMP_NOT_FOUND;
end;

end.
