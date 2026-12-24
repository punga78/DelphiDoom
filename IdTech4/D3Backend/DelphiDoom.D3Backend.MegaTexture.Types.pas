{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the types of the mega textures                 }
{                                                                              }
{  Port of the constants and of megaTextureHeader_t and idTextureTile of       }
{  renderer\MegaTexture.h of the Doom 3 GPL Source Code. Copyright (C)         }
{  1999-2011 id Software LLC, a ZeniMax Media company. This unit is derived    }
{  from the Doom 3 GPL source code and is therefore available under the GNU    }
{  General Public License, version 3 or (at your option) any later version,   }
{  with the additional terms of the Doom 3 Source Code License                 }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and trademarks, }
{  no use of the licensors' names for publicity, warranty disclaimer). The     }
{  repository as a whole is GPL v2 or later.                                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.MegaTexture.Types;

{$I DelphiDoom.D3Backend.inc}

interface

const
  /// <summary>TILE_PER_LEVEL: the tiles of a level image on each side</summary>
  D3_MEGA_TILE_PER_LEVEL = 4;
  /// <summary>MAX_MEGA_CHANNELS: normal, diffuse, specular (declared, not used by the original)</summary>
  D3_MEGA_MAX_CHANNELS = 3;
  /// <summary>MAX_LEVELS: the levels of a mega texture, 0 is the highest resolution</summary>
  D3_MEGA_MAX_LEVELS = 12;
  /// <summary>MAX_LEVEL_WIDTH: the side of the image of a level</summary>
  D3_MEGA_MAX_LEVEL_WIDTH = 512;
  /// <summary>TILE_SIZE: the side of a tile in pixels</summary>
  D3_MEGA_TILE_SIZE = D3_MEGA_MAX_LEVEL_WIDTH div D3_MEGA_TILE_PER_LEVEL;
  /// <summary>The bytes of a tile (TILE_SIZE * TILE_SIZE * 4): also the stride of the tiles in the file</summary>
  D3_MEGA_TILE_BYTES = D3_MEGA_TILE_SIZE * D3_MEGA_TILE_SIZE * 4;
  /// <summary>The bytes of megaTextureHeader_t at the start of the file (slot 0 of the tiles)</summary>
  D3_MEGA_HEADER_BYTES = 12;
  /// <summary>The smallest tileSize that InitFromMegaFile accepts</summary>
  D3_MEGA_MIN_TILE_SIZE = 64;
  /// <summary>The tile coordinate of idTextureLevel::Invalidate: no tile is loaded</summary>
  D3_MEGA_INVALID_TILE = -99999;

type
  /// <summary>megaTextureHeader_t: the 12 bytes at the start of a .mega file (little endian on disk)</summary>
  TD3MegaTextureHeader = packed record
    /// <summary>tileSize: the side of a tile written by makeMegaTexture (the reader always uses TILE_SIZE)</summary>
    TileSize: Integer;
    /// <summary>tilesWide: the tiles of level 0 on the horizontal side</summary>
    TilesWide: Integer;
    /// <summary>tilesHigh: the tiles of level 0 on the vertical side</summary>
    TilesHigh: Integer;
  end;

  /// <summary>idTextureTile: the global coordinates of the tile kept in a slot of a level image</summary>
  TD3MegaTextureTile = record
    /// <summary>x</summary>
    X: Integer;
    /// <summary>y</summary>
    Y: Integer;
  end;

  /// <summary>
  ///   The four floats of a level given to the vertex program (idTextureLevel::parms): the mask offset on s and t,
  ///   unused, and the scale of the level
  /// </summary>
  TD3MegaTextureParms = array[0..3] of Single;

  /// <summary>localViewToTextureCenter: the plane of the view origin for s and for t</summary>
  TD3MegaTextureMapping = array[0..1, 0..3] of Single;

  /// <summary>The four bytes of a fill colour (R, G, B, A)</summary>
  TD3MegaTextureColor = array[0..3] of Byte;

  /// <summary>What an idTextureLevel holds, for the reports and the tests</summary>
  TD3MegaTextureLevelInfo = record
    /// <summary>tileOffset: the slot of the first tile of the level in the file</summary>
    TileOffset: Integer;
    /// <summary>tilesWide</summary>
    TilesWide: Integer;
    /// <summary>tilesHigh</summary>
    TilesHigh: Integer;
    /// <summary>parms</summary>
    Parms: TD3MegaTextureParms;
  end;

implementation

end.
