{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the GL calls of the mega textures (contract)   }
{                                                                              }
{  The GL calls of idMegaTexture and idTextureLevel: GL_SelectTexture,         }
{  idImageManager::BindNull, qglProgramLocalParameter4fvARB of the vertex      }
{  program and qglTexSubImage2D of the tiles. Written for the repository.      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.MegaTextureGl.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.MegaTexture.Types;

type
  /// <summary>What the mega textures ask of GL beyond the binding of their images</summary>
  ID3MegaTextureGl = interface
    ['{3D7A9C42-E815-4F60-B2A7-6E94C1D03F58}']
    /// <summary>GL_SelectTexture</summary>
    procedure SelectTexture(const AUnit: Integer);
    /// <summary>globalImages->BindNull(): no texture on the current unit</summary>
    procedure BindNull;
    /// <summary>qglProgramLocalParameter4fvARB( GL_VERTEX_PROGRAM_ARB, AIndex, AParameters )</summary>
    procedure VertexProgramLocalParameter(const AIndex: Integer; const AParameters: TD3MegaTextureParms);
    /// <summary>
    ///   qglTexSubImage2D( GL_TEXTURE_2D, ALevel, AX, AY, ASize, ASize, GL_RGBA, GL_UNSIGNED_BYTE, APixels ) on the
    ///   texture bound on the current unit
    /// </summary>
    procedure TexSubImage2D(const ALevel, AX, AY, ASize: Integer; const APixels: Pointer);
  end;

implementation

end.
