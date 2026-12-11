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

implementation

end.
