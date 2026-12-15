{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - the contract of the textures               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Texture.Intf;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Texture.Types;

type
  /// <summary>Makes the texture objects the backend binds (R_FindImageFile and R_CreateImage)</summary>
  IQ3TextureStore = interface
    ['{8D4F1B27-5C93-4A06-B7E8-21F64C0D9A35}']
    /// <summary>
    ///   Fills the texture with this number. It is called once for a number, before it is bound for the first time;
    ///   it may leave it bound on the texture unit in use, it never changes the unit
    /// </summary>
    /// <param name="AName">The name of the image; "$lightmap" is the lightmap of the world with the index given</param>
    procedure Define(ATextureNumber: Integer; const AName: AnsiString; ALightmapIndex: Integer;
      const AParams: TQ3TextureParams);
    /// <summary>The world whose lightmaps "$lightmap" means (nil: none)</summary>
    procedure SetWorld(const AWorld: IQ3RenderWorld);
    /// <summary>R_DeleteTextures: deletes every texture that Define made</summary>
    procedure DeleteAll;
  end;

  /// <summary>The upload of RE_StretchRaw into a scratch texture, for a store that can make one</summary>
  // stile-ok: S05 contratti delle texture
  IQ3RawTextureUpload = interface
    ['{2B7F4C91-E836-4D25-9A1C-60F3B8E527D4}']
    /// <summary>
    ///   Fills the texture with this number with the pixels (bytes R, G, B, A in memory order; GL_RGB8, linear,
    ///   clamped, no mipmap). It leaves the texture bound on the unit in use and never changes the unit; DeleteAll
    ///   deletes it as well
    /// </summary>
    procedure UploadRaw(ATextureNumber, ACols, ARows: Integer; const APixels: TArray<Cardinal>);
  end;

implementation

end.
