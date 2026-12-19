{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.Graphics.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes,
  DelphiDoom.Keen.ChunkSource.Intf;

type
  /// <summary>The graphics of the game, by what they are: tables, pictures, tiles</summary>
  IKeenGraphics = interface
    /// <summary>Returns the chunk source.</summary>
    ['{6E0B35C9-A281-47D4-B8F6-3D95C1A07E82}']
    function GetChunks: IKeenChunkSource;
    /// <summary>Returns the table of pictures.</summary>
    function GetPictureTable: TArray<TKeenPictureEntry>;
    /// <summary>Returns the table of masked pictures.</summary>
    function GetMaskedPictureTable: TArray<TKeenPictureEntry>;
    /// <summary>Returns the table of sprites.</summary>
    function GetSpriteTable: TArray<TKeenSpriteEntry>;
    /// <summary>Planar bytes of a picture: 4 planes of Width * Height bytes</summary>
    function PicturePlanar(AIndex: Integer): TBytes;
    /// <summary>Planar bytes of a masked picture: the mask and 4 planes of Width * Height bytes</summary>
    function MaskedPicturePlanar(AIndex: Integer): TBytes;
    /// <summary>The planar bytes of a sprite, without shifts: the mask and 4 planes of Width * Height bytes</summary>
    function SpritePlanar(AIndex: Integer): TBytes;
    /// <summary>32 bytes of an 8x8 tile; empty if the tile has no data</summary>
    function Tile8(AIndex: Integer): TBytes;
    /// <summary>40 bytes of a masked 8x8 tile</summary>
    function Tile8Masked(AIndex: Integer): TBytes;
    /// <summary>128 bytes of a 16x16 tile of the background; empty if the tile has no data</summary>
    function Tile16(AIndex: Integer): TBytes;
    /// <summary>160 bytes of a masked 16x16 tile of the foreground; empty if the tile has no data</summary>
    function Tile16Masked(AIndex: Integer): TBytes;
    /// <summary>Chunk source.</summary>
    property Chunks: IKeenChunkSource read GetChunks;
    /// <summary>Table of pictures.</summary>
    property PictureTable: TArray<TKeenPictureEntry> read GetPictureTable;
    /// <summary>Table of masked pictures.</summary>
    property MaskedPictureTable: TArray<TKeenPictureEntry> read GetMaskedPictureTable;
    /// <summary>Table of sprites.</summary>
    property SpriteTable: TArray<TKeenSpriteEntry> read GetSpriteTable;
  end;

implementation

end.
