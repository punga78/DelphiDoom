{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - a mega texture (contract)                      }
{                                                                              }
{  What RB_STD_T_RenderShaderPasses asks of the idMegaTexture of a stage.      }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.MegaTexture.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Geometry.Vec3,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.MegaTexture.Types;

type
  /// <summary>idMegaTexture: the images and the parameters of a megaTexture stage around the view</summary>
  ID3MegaTexture = interface
    ['{5C08E7B4-91A3-4F2D-B6E0-7D24A9C1F385}']
    /// <summary>
    ///   SetMappingForSurface: the plane that turns a point of the surface into a texture coordinate, from the
    ///   vertices with the smallest and largest st (AVertices points to ANumVerts vertices; nil does nothing)
    /// </summary>
    procedure SetMappingForSurface(const AVertices: PD3DrawVert; const ANumVerts: Integer);
    /// <summary>
    ///   BindForViewOrigin: the tiles around AOrigin (the view origin in the space of the surface) uploaded, the mask on
    ///   unit 0, the level images on the units 1 to 7 (blurriest first) and the local parameters 0 to 8 of the vertex
    ///   program
    /// </summary>
    procedure BindForViewOrigin(const AOrigin: TGeoVec3);
    /// <summary>Unbind: no texture on the units 1 to the number of levels</summary>
    procedure Unbind;
    /// <summary>numLevels</summary>
    function NumLevels: Integer;
    /// <summary>The members of a level (0 is the highest resolution)</summary>
    function LevelInfo(const AIndex: Integer): TD3MegaTextureLevelInfo;
    /// <summary>localViewToTextureCenter</summary>
    function Mapping: TD3MegaTextureMapping;
    /// <summary>currentViewOrigin: the origin of the last update of the tiles</summary>
    function ViewOrigin: TGeoVec3;
  end;

implementation

end.
