{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - an image already uploaded                      }
{                                                                              }
{  ID3BackendImage for a texture that exists (its kind and its GL name): Bind  }
{  is the GL part of idImage::Bind. The loading, the partial images and the    }
{  LRU of the original are slice 4. Written for the repository.                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Image;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.Image.Intf;

type
  /// <summary>An uploaded image: its name, its kind and its texture number (texnum)</summary>
  TD3BackendImage = class(TInterfacedObject, ID3BackendImage)
  strict private
    FState: ID3GlState;
    FName: AnsiString;
    FTextureType: TD3TextureType;
    FTexture: Cardinal;
  public
    /// <summary>The image binds through the GL state; EArgumentNilException if it is nil</summary>
    constructor Create(const AState: ID3GlState; const AName: AnsiString; const ATextureType: TD3TextureType;
      const ATexture: Cardinal);
    /// <summary>idImage::Bind of an image that is loaded: ID3GlState.BindImage with its kind and its texture</summary>
    procedure Bind;
    /// <summary>The name</summary>
    function Name: AnsiString;
    /// <summary>The kind of the texture</summary>
    property TextureType: TD3TextureType read FTextureType;
    /// <summary>The GL name of the texture</summary>
    property Texture: Cardinal read FTexture;
  end;

implementation

uses
  System.SysUtils;

resourcestring
  SImageStateNil = 'An image of the backend needs the GL state';

{ TD3BackendImage }

constructor TD3BackendImage.Create(const AState: ID3GlState; const AName: AnsiString;
  const ATextureType: TD3TextureType; const ATexture: Cardinal);
begin
  inherited Create;
  if not Assigned(AState) then
    raise EArgumentNilException.Create(SImageStateNil);
  FState := AState;
  FName := AName;
  FTextureType := ATextureType;
  FTexture := ATexture;
end;

procedure TD3BackendImage.Bind;
begin
  FState.BindImage(FTextureType, FTexture);
end;

function TD3BackendImage.Name: AnsiString;
begin
  Result := FName;
end;

end.
