{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cvars of the mega textures (contract)      }
{                                                                              }
{  The static cvars of idMegaTexture that SetViewOrigin, UpdateTile and        }
{  BindForViewOrigin read. Written for the repository.                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.MegaTextureSettings.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

type
  /// <summary>
  ///   The cvars of the mega textures, shared by every mega texture (they are static members of idMegaTexture).
  ///   r_megaTextureLevel is not here: the original declares it and never reads it
  /// </summary>
  ID3MegaTextureSettings = interface
    ['{F2486C1D-9B37-4E05-A6D8-0C71E3B54A92}']
    /// <summary>r_showMegaTexture (default 0): the level images are white and black by turns</summary>
    function ShowMegaTexture: Boolean;
    /// <summary>r_showMegaTextureLabels (default 0): a coloured block in the middle of every uploaded tile</summary>
    function ShowMegaTextureLabels: Boolean;
    /// <summary>
    ///   r_showMegaTextureLabels.IsModified(): true from the start (a cvar is made modified) and after every change
    /// </summary>
    function ShowMegaTextureLabelsModified: Boolean;
    /// <summary>r_showMegaTextureLabels.ClearModified()</summary>
    procedure ClearShowMegaTextureLabelsModified;
    /// <summary>r_skipMegaTexture (an integer cvar read with GetBool, default 0): the tiles are not updated</summary>
    function SkipMegaTexture: Boolean;
    /// <summary>
    ///   r_terrainScale (an integer cvar read with GetFloat, default 3): the third parameter of the program
    /// </summary>
    function TerrainScale: Integer;
  end;

implementation

end.
