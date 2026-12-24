{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the images of the mega textures                }
{                                                                              }
{  ID3MegaTextureImages on the table of the images. Written for the            }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.MegaTextureImages;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.GeneratedImage.Intf,
  DelphiDoom.D3Backend.ImageManager.Intf,
  DelphiDoom.D3Backend.MegaTextureImages.Intf;

type
  /// <summary>
  ///   The images of the mega textures in the table of the images: the built in _borderClamp, _white and _black (taken
  ///   when the object is made: ED3BackendException if the table has one of them not) and the level images made with
  ///   ImageFromFunction (loaded when first bound)
  /// </summary>
  TD3MegaTextureImages = class(TInterfacedObject, ID3MegaTextureImages)
  strict private
    FManager: ID3ImageManager;
    FBorderClampImage: ID3BackendImage;
    FWhiteImage: ID3BackendImage;
    FBlackImage: ID3BackendImage;
    function RequireImage(const AName: AnsiString): ID3BackendImage;
  public
    /// <summary>EArgumentNilException if the table is nil</summary>
    constructor Create(const AManager: ID3ImageManager);
    /// <summary>_borderClamp</summary>
    function BorderClampImage: ID3BackendImage;
    /// <summary>_white</summary>
    function WhiteImage: ID3BackendImage;
    /// <summary>_black</summary>
    function BlackImage: ID3BackendImage;
    /// <summary>idImageManager::ImageFromFunction</summary>
    function LevelImage(const AName: AnsiString; const AGenerator: TD3ImageGenerator): ID3BackendImage;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Backend.Types;

resourcestring
  SMegaImagesManagerNil = 'The images of the mega textures need the table of the images';
  SMegaImagesNoImage = 'The table of the images has no %s for the mega textures';

{ TD3MegaTextureImages }

constructor TD3MegaTextureImages.Create(const AManager: ID3ImageManager);
begin
  inherited Create;
  if not Assigned(AManager) then
    raise EArgumentNilException.Create(SMegaImagesManagerNil);
  FManager := AManager;
  FBorderClampImage := RequireImage('_borderClamp');
  FWhiteImage := RequireImage('_white');
  FBlackImage := RequireImage('_black');
end;

function TD3MegaTextureImages.RequireImage(const AName: AnsiString): ID3BackendImage;
begin
  Result := FManager.GetImage(AName);
  if not Assigned(Result) then
    raise ED3BackendException.CreateFmt(SMegaImagesNoImage, [string(AName)]);
end;

function TD3MegaTextureImages.BorderClampImage: ID3BackendImage;
begin
  Result := FBorderClampImage;
end;

function TD3MegaTextureImages.WhiteImage: ID3BackendImage;
begin
  Result := FWhiteImage;
end;

function TD3MegaTextureImages.BlackImage: ID3BackendImage;
begin
  Result := FBlackImage;
end;

function TD3MegaTextureImages.LevelImage(const AName: AnsiString; const AGenerator: TD3ImageGenerator): ID3BackendImage;
begin
  Result := FManager.ImageFromFunction(AName, AGenerator);
end;

end.
