{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the images of every view                       }
{                                                                              }
{  ID3BackendImages with the images given (slice 2: the image manager that    }
{  makes them is slice 4) and BindNull on the GL state. Written for the        }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Images;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Images.Intf;

type
  /// <summary>The white and the alpha notch images, given by whoever made them, and BindNull</summary>
  TD3BackendImages = class(TInterfacedObject, ID3BackendImages)
  strict private
    FState: ID3GlState;
    FWhiteImage: ID3BackendImage;
    FAlphaNotchImage: ID3BackendImage;
  public
    /// <summary>EArgumentNilException if a dependency is nil</summary>
    constructor Create(const AState: ID3GlState; const AWhiteImage, AAlphaNotchImage: ID3BackendImage);
    /// <summary>The white image</summary>
    function WhiteImage: ID3BackendImage;
    /// <summary>The alpha notch image</summary>
    function AlphaNotchImage: ID3BackendImage;
    /// <summary>ID3GlState.BindNullImage</summary>
    procedure BindNull;
  end;

implementation

uses
  System.SysUtils;

resourcestring
  SImagesStateNil = 'The images of the backend need the GL state';
  SImagesWhiteNil = 'The images of the backend need the white image';
  SImagesAlphaNotchNil = 'The images of the backend need the alpha notch image';

{ TD3BackendImages }

constructor TD3BackendImages.Create(const AState: ID3GlState; const AWhiteImage, AAlphaNotchImage: ID3BackendImage);
begin
  inherited Create;
  if not Assigned(AState) then
    raise EArgumentNilException.Create(SImagesStateNil);
  if not Assigned(AWhiteImage) then
    raise EArgumentNilException.Create(SImagesWhiteNil);
  if not Assigned(AAlphaNotchImage) then
    raise EArgumentNilException.Create(SImagesAlphaNotchNil);
  FState := AState;
  FWhiteImage := AWhiteImage;
  FAlphaNotchImage := AAlphaNotchImage;
end;

function TD3BackendImages.WhiteImage: ID3BackendImage;
begin
  Result := FWhiteImage;
end;

function TD3BackendImages.AlphaNotchImage: ID3BackendImage;
begin
  Result := FAlphaNotchImage;
end;

procedure TD3BackendImages.BindNull;
begin
  FState.BindNullImage;
end;

end.
