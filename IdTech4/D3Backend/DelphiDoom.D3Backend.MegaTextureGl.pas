{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the GL calls of the mega textures              }
{                                                                              }
{  ID3MegaTextureGl on the device and on the GL state of the backend. Written  }
{  for the repository.                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.MegaTextureGl;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.MegaTexture.Types,
  DelphiDoom.D3Backend.MegaTextureGl.Intf;

type
  /// <summary>
  ///   The GL calls of the mega textures: the unit and BindNull through the GL state (GL_SelectTexture and
  ///   idImageManager::BindNull), the parameters and the tiles on the device
  /// </summary>
  TD3MegaTextureGl = class(TInterfacedObject, ID3MegaTextureGl)
  strict private
    FDevice: ID3GlDevice;
    FState: ID3GlState;
  public
    /// <summary>EArgumentNilException if the device or the state is nil</summary>
    constructor Create(const ADevice: ID3GlDevice; const AState: ID3GlState);
    /// <summary>GL_SelectTexture</summary>
    procedure SelectTexture(const AUnit: Integer);
    /// <summary>idImageManager::BindNull</summary>
    procedure BindNull;
    /// <summary>glProgramLocalParameter4fvARB of the vertex program</summary>
    procedure VertexProgramLocalParameter(const AIndex: Integer; const AParameters: TD3MegaTextureParms);
    /// <summary>glTexSubImage2D of a square RGBA block</summary>
    procedure TexSubImage2D(const ALevel, AX, AY, ASize: Integer; const APixels: Pointer);
  end;

implementation

uses
  System.SysUtils,
  dglOpenGL;

resourcestring
  SMegaGlDeviceNil = 'The GL calls of the mega textures need a device';
  SMegaGlStateNil = 'The GL calls of the mega textures need the GL state';

{ TD3MegaTextureGl }

constructor TD3MegaTextureGl.Create(const ADevice: ID3GlDevice; const AState: ID3GlState);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SMegaGlDeviceNil);
  if not Assigned(AState) then
    raise EArgumentNilException.Create(SMegaGlStateNil);
  FDevice := ADevice;
  FState := AState;
end;

procedure TD3MegaTextureGl.SelectTexture(const AUnit: Integer);
begin
  FState.SelectTexture(AUnit);
end;

procedure TD3MegaTextureGl.BindNull;
begin
  FState.BindNullImage;
end;

procedure TD3MegaTextureGl.VertexProgramLocalParameter(const AIndex: Integer; const AParameters: TD3MegaTextureParms);
begin
  FDevice.ProgramLocalParameter4fv(GL_VERTEX_PROGRAM_ARB, AIndex, @AParameters[0]);
end;

procedure TD3MegaTextureGl.TexSubImage2D(const ALevel, AX, AY, ASize: Integer; const APixels: Pointer);
begin
  FDevice.TexSubImage2D(GL_TEXTURE_2D, ALevel, AX, AY, ASize, ASize, GL_RGBA, GL_UNSIGNED_BYTE, APixels);
end;

end.
