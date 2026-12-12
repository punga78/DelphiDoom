{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - the contracts                                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>Clips a column of posts and copies it into a column of pixels</summary>
  IImagingColumnPainter = interface
    ['{8E3F5A12-6B47-4D90-A1C8-2F7D03E96B54}']
    /// <summary>
    ///   Copies the posts of the column that starts at ASourceOffset (the header of its first
    ///   post) into ACache, a column of ACacheHeight pixels that starts at ACacheOffset, with its
    ///   top at AOriginY. When AMarks is not empty the pixels that were written are marked
    ///   with $FF, from AMarksOffset
    /// </summary>
    procedure Paint(const ASource: TBytes; ASourceOffset: Integer; var ACache: TBytes;
      ACacheOffset, AOriginY, ACacheHeight: Integer; const AMarks: TBytes;
      AMarksOffset: Integer);
  end;

  /// <summary>Writes again the posts of a column from the transparency marks of its pixels</summary>
  IImagingColumnRebuilder = interface // stile-ok: S05 the contracts of the library are gathered here
    ['{B41D7C69-0E25-4A38-9F6B-5C18A2D7E403}']
    /// <summary>
    ///   ABlock has, from AColumnOffset, the header of the first post followed by AHeight
    ///   pixels; the posts are written there, in place, from the pixels and the AHeight marks
    ///   that start at AMarksOffset. The column ends with a topdelta of $FF
    /// </summary>
    procedure Rebuild(var ABlock: TBytes; AColumnOffset: Integer; const AMarks: TBytes;
      AMarksOffset, AHeight: Integer);
  end;

  /// <summary>Makes the columns of a texture that the renderer needs at a fixed height</summary>
  IImagingFixedColumnBuilder = interface
    ['{2A96E0B8-D713-4C54-8B2F-91E4C07A5D36}']
    /// <summary>A column of AHeight pixels (1..128) repeated until it is 128 pixels tall</summary>
    function Repeat128(const ASource: TBytes; ASourceOffset, AHeight: Integer): TBytes;
    /// <summary>The pixels of a column of posts laid out in a column of AHeight pixels (0 where there is no post)</summary>
    function FromPosts(const AColumn: TBytes; AColumnOffset, AHeight: Integer): TBytes;
  end;

  /// <summary>Decodes the lump of a patch</summary>
  IImagingPatchReader = interface
    ['{C7058F3D-4AE1-4B96-A2D4-E83B6F10927C}']
    /// <summary>The picture and the opacity mask of the patch</summary>
    function Read(const ALump: TBytes): TImagingPatchImage;
  end;

  /// <summary>Converts the lump of a flat to 32 bit pixels</summary>
  IImagingFlatReader = interface
    ['{5F82D1A4-93C6-4E07-B5A9-7D40C2E8136B}']
    /// <summary>The pixels of the flat</summary>
    /// <param name="ALump">The bytes of the lump</param>
    /// <param name="APalette">The 256 colors of the palette</param>
    /// <param name="AInfoSizeIndex">The size that FLATINFO gave to the flat (0: it comes from the length of the lump)</param>
    function Read(const ALump: TBytes; const APalette: TImagingPixels;
      AInfoSizeIndex: Integer): TImagingFlatImage;
  end;

  /// <summary>Reduces a flat of any size to the 64x64 one</summary>
  IImagingFlatShrinker = interface
    ['{19B4E7C3-5D08-4F72-A691-3E5A8D02B7F4}']
    /// <summary>
    ///   Takes the pixels of the flat (64x64 or 64x128 as they are, from 128x128 to 4096x4096 one
    ///   every so many); false when the size of the lump is not one of the flats
    /// </summary>
    function Shrink(const AFlat: TBytes; out AResult: TBytes): Boolean;
  end;

  /// <summary>Makes bigger the 64x64 flats, with a filter</summary>
  IImagingSpanGrower = interface
    ['{E0A37B58-2C91-4D6F-8B14-A5D7F396C082}']
    /// <summary>The 4096 pixels of a 64x64 flat as 16384 pixels (128x128)</summary>
    function Grow64to128(const ASource: TImagingPixels): TImagingPixels;
    /// <summary>The 4096 pixels of a 64x64 flat as 65536 pixels (256x256)</summary>
    function Grow64to256(const ASource: TImagingPixels): TImagingPixels;
    /// <summary>The 4096 pixels of a 64x64 flat as 262144 pixels (512x512): the slow one</summary>
    function Grow64to512(const ASource: TImagingPixels): TImagingPixels;
  end;

  /// <summary>Interpolates the 128 pixels of a column to a multiple of them</summary>
  IImagingColumnExpander = interface
    ['{4D6C92F1-A387-4B05-9E48-B1F0D3A7C625}']
    /// <summary>
    ///   Expands in place the 128 pixels of ABuffer to 129 * AFactor ones: the buffer must be
    ///   that long
    /// </summary>
    procedure Expand(var ABuffer: TImagingPixels; AFactor: Integer);
  end;

  /// <summary>Makes the tables that blend two colors of a palette</summary>
  IImagingHiResTableBuilder = interface
    ['{A8F5130E-7B94-4C26-95D8-60E2B4C71A39}']
    /// <summary>
    ///   The table of the blends of the colors of APalette (256 colors): IMAGING_HIRES_FACTOR
    ///   levels of 256 x 256 colors, the index of (level, first, second) is
    ///   (level * 256 + first) * 256 + second
    /// </summary>
    function Build(const APalette: TImagingPixels): TImagingPixels;
  end;

  /// <summary>A source of random bytes (the engine gives the one that its demos need)</summary>
  IImagingRandom = interface
    ['{63B90E2A-F514-48D7-A3C6-1D82E57F0B94}']
    /// <summary>The next random byte</summary>
    function NextByte: Byte;
  end;

  /// <summary>The melt of the screen of the end of a level</summary>
  IImagingMeltWipe = interface
    ['{D2417A9C-0E63-4B58-8F17-C95A3E60D482}']
    /// <summary>
    ///   Starts a melt from AStartScreen to AEndScreen (Width * Height pixels each, row after
    ///   row). ADestination is the buffer that the melt fills: it gets the start screen at once
    /// </summary>
    procedure Start(const ASettings: TImagingWipeSettings; const AStartScreen,
      AEndScreen: TImagingPixels; const ADestination: TImagingPixels);
    /// <summary>
    ///   Start on memory that the caller owns (the screen of the engine): the two screens are
    ///   Width * Height pixels, the destination DestinationPitch * Height. The caller keeps
    ///   the three buffers alive until Advance gives true. Nothing is copied at each frame
    /// </summary>
    procedure StartOnBuffers(const ASettings: TImagingWipeSettings; AStartScreen,
      AEndScreen, ADestination: PCardinal);
    /// <summary>Moves the columns for ATicks tics; true when the melt is over</summary>
    function Advance(ATicks: Integer): Boolean;
  end;

  /// <summary>The sines of the engine as 16.16 numbers (fixedsine)</summary>
  IImagingSineTable = interface
    ['{7C1E58B3-92A0-4F6D-B84A-35D9F0E27C16}']
    /// <summary>Entry AIndex (0..IMAGING_SINE_TABLE_SIZE - 1)</summary>
    function Sine(AIndex: Integer): Integer;
  end;

  /// <summary>The scale of the texture of a wall at an angle</summary>
  IImagingWallScale = interface
    ['{F3A6D940-1B58-4E72-A0C3-8E7B5D214F69}']
    /// <summary>The scale in 16.16, with the limits of the engine; AOverflow tells that a limit was hit</summary>
    function FromGlobalAngle(const AContext: TImagingScaleContext; AVisAngle: Cardinal;
      out AOverflow: Boolean): Integer;
    /// <summary>The same without the overflow flag</summary>
    function FromGlobalAngleFixed(const AContext: TImagingScaleContext;
      AVisAngle: Cardinal): Integer;
    /// <summary>The same in floating point</summary>
    function FromGlobalAngleDouble(const AContext: TImagingScaleContext;
      AVisAngle: Cardinal): Double;
  end;

  /// <summary>The color of a palette that is nearest to a given one</summary>
  IImagingColorIndex = interface
    ['{2C84E6B1-5A39-4F70-9D12-B8E0A47C6F35}']
    /// <summary>
    ///   The index (ALow..AHigh) of the color of APalette ($00BBGGRR, 256 entries) that has the
    ///   least squared distance from AColor
    /// </summary>
    function Nearest(const APalette: TImagingPixels; AColor: Cardinal;
      ALow, AHigh: Integer): Integer;
  end;

  /// <summary>Reduces the screen to the picture that the menu shows for a saved game</summary>
  IImagingThumbnailBuilder = interface
    ['{91F3D07A-6E52-4B84-A0C9-3D7B15E8F264}']
    /// <summary>
    ///   APixels holds ScreenHeight rows of ScreenWidth pixels of 4 bytes (B, G, R and one that
    ///   is ignored). One pixel of the view window is taken for every pixel of the thumbnail
    ///   and replaced by its nearest color of APalette (256 entries; the color 0 is never
    ///   chosen). The result holds Height rows of Width palette indices
    /// </summary>
    function Build(const ASettings: TImagingThumbnailSettings; APixels: Pointer;
      const APalette: TImagingPixels): TBytes;
  end;

  /// <summary>Changes the size of a picture (issue #164: what ENDEDIT asked of Graphics32)</summary>
  IImagingResampler = interface
    ['{7D0A93E5-4B28-4C61-A5F8-19E3C6B07D42}']
    /// <summary>
    ///   ASource holds ASourceHeight rows of ASourceWidth pixels $AARRGGBB; the result holds
    ///   ADestinationHeight rows of ADestinationWidth pixels. Every channel, alpha included, is
    ///   resampled on its own. A size smaller than 1, or a picture that does not have the pixels
    ///   its size says, raises EImagingException
    /// </summary>
    function Resample(const ASource: TArray<Cardinal>; ASourceWidth, ASourceHeight,
      ADestinationWidth, ADestinationHeight: Integer): TArray<Cardinal>;
  end;

  /// <summary>Writes a patch of Doom from a picture of palette indices (issue #167: FF_CreateDoomPatch of DD_FONT)</summary>
  IImagingPatchWriter = interface
    ['{C41B8D07-3E59-4A26-9F70-6D18A2E5B3C9}']
    /// <summary>
    ///   APixels holds AHeight rows of AWidth palette indices. The patch has a column for each column of the
    ///   picture; the posts are the runs of pixels that are not 0 (the transparent index), or one post for the
    ///   whole column when ASolid. The offsets are those of the patch (the center of the picture: ALeftOffset
    ///   and ATopOffset, which are the sprite offsets of the engine). A size that is negative, or a height above
    ///   255 (a post can not be longer), or a picture that does not have the pixels its size says, raises
    ///   EImagingException
    /// </summary>
    function Build(const APixels: TBytes; AWidth, AHeight: Integer; ASolid: Boolean; ALeftOffset,
      ATopOffset: Integer): TBytes; overload;
    /// <summary>The same with the offsets that DD_FONT used by default: half of the width and the height</summary>
    function Build(const APixels: TBytes; AWidth, AHeight: Integer; ASolid: Boolean): TBytes; overload;
    /// <summary>
    ///   The patch of W_TextureAsPatch (issue #242): the opaque pixels of AImage (Opaque is not 0), which may be
    ///   index 0, in posts of at most AMaxPostLength pixels (1..255); a column can be taller than 254 rows: from
    ///   the row 254 the top deltas are written as distances from the previous post, with empty posts of top
    ///   delta 254 that move the origin (the format of the tall patches). The width and the height go up to
    ///   32767; a size out of it, a post length out of 1..255 or an image with fewer pixels than its size says
    ///   raises EImagingException
    /// </summary>
    function BuildTall(const AImage: TImagingPatchImage; AMaxPostLength: Integer): TBytes;
  end;

  /// <summary>A patch of Doom from a picture of 32 bit colors (issue #242: W_TextureAsPatch)</summary>
  IImagingColorPatchBuilder = interface
    ['{7A3D5E18-B2C4-4F69-8E01-5C97D4A2B6F3}']
    /// <summary>
    ///   AColors has AHeight rows of AWidth colors ($AABBGGRR or $AARRGGBB: only "no red, green or blue" is
    ///   looked at, which is transparent whatever the alpha). The other colors become the nearest of APalette
    ///   (256 colors; index 0 included, it is an opaque pixel). The posts are at most AMaxPostLength pixels long
    ///   (IMAGING_SPRITE_POST_LENGTH for the sprites). A picture with fewer colors than its size says or a
    ///   palette with fewer than 256 raises EImagingException
    /// </summary>
    function Build(const AColors: TImagingPixels; AWidth, AHeight, ALeftOffset, ATopOffset: Integer;
      const APalette: TImagingPixels; AMaxPostLength: Integer): TBytes;
  end;

  /// <summary>A flat of Doom from a picture of 32 bit colors (issue #266: R_TextureAsFlat)</summary>
  IImagingColorFlatBuilder = interface
    ['{E58B4C16-7D29-4A93-B0F4-2C6A9D1E5B87}']
    /// <summary>
    ///   AColors has AHeight rows of AWidth colors (the top byte is not looked at). False, and AFlat empty, when
    ///   a side is 0 or neither side is a multiple of the other. Otherwise AFlat is a square of palette indices,
    ///   rows from the top, whose side is the longer side of the picture taken up to a power of two from 64 to
    ///   4096 (nearest pixel; above 4096 it shrinks): the shorter side is repeated, black is looked for as
    ///   $010101 and every color becomes the nearest of APalette (256 colors). A picture with fewer colors than
    ///   its size says, a negative size or a palette with fewer than 256 raises EImagingException
    /// </summary>
    function Build(const AColors: TImagingPixels; AWidth, AHeight: Integer; const APalette: TImagingPixels;
      out AFlat: TBytes): Boolean;
  end;

implementation

end.
