{******************************************************************************}
{                                                                              }
{  DelphiDoom: cinematic library - FLIC animations: the contracts (issue #199) }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Cinematic.Flic.Intf;

interface

uses
  System.SysUtils,
  DelphiDoom.Imaging.Types,
  DelphiDoom.Cinematic.Flic.Types;

type
  /// <summary>Decodes the frames of a FLI/FLC file one after the other</summary>
  IFlicDecoder = interface
    /// <summary>
    /// Picture width in pixels from the file header.
    /// </summary>
    ['{6D2B9A41-0C73-4E58-B1F6-A83D5E7C0924}']
    function GetWidth: Integer;
    /// <summary>
    /// Picture height in pixels from the file header.
    /// </summary>
    function GetHeight: Integer;
    /// <summary>
    /// Number of frames the header declares, not counting the ring frame.
    /// </summary>
    function GetHeaderFrames: Integer;
    /// <summary>
    /// Number of frames NextFrame gives; the header count if smaller than the frames found, otherwise
    /// all found.
    /// </summary>
    function GetFrameCount: Integer;
    /// <summary>
    /// Index of the last frame decoded, from 0; -1 before the first.
    /// </summary>
    function GetFrameIndex: Integer;
    /// <summary>
    /// Milliseconds the last frame stays on screen; a delay of 0 is replaced by a default.
    /// </summary>
    function GetFrameDelay: Integer;
    /// <summary>
    /// True for the original FLI type, False for FLC.
    /// </summary>
    function GetIsFli: Boolean;
    /// <summary>
    /// A copy of the 8-bit picture, Width x Height palette indices, rows from top to bottom.
    /// </summary>
    function GetIndices: TBytes;
    /// <summary>
    /// The palette after the last frame, 256 entries, black until a frame sets a color.
    /// </summary>
    function GetPalette: TFlicPalette;
    /// <summary>
    /// The picture converted through the palette to 32-bit pixels $AABBGGRR with alpha $FF.
    /// </summary>
    function GetFrame: TImagingPixels;
    /// <summary>Decodes the next frame; False when there are no more (the last one stays)</summary>
    function NextFrame: Boolean;
    /// <summary>Starts again from the first frame (picture and palette are cleared)</summary>
    procedure Reset;
    /// <summary>
    /// Picture width in pixels, limited so that Width x Height stays within the library maximum.
    /// </summary>
    property Width: Integer read GetWidth;
    /// <summary>
    /// Picture height in pixels.
    /// </summary>
    property Height: Integer read GetHeight;
    /// <summary>The number of frames that the header says (the ring frame is not counted)</summary>
    property HeaderFrames: Integer read GetHeaderFrames;
    /// <summary>The frames that NextFrame gives: the ones of the file, without the ring frame unless it was asked for</summary>
    property FrameCount: Integer read GetFrameCount;
    /// <summary>Number of the last frame decoded, from 0; -1 before the first</summary>
    property FrameIndex: Integer read GetFrameIndex;
    /// <summary>Milliseconds that the last frame stays on screen (the header speed, or the delay of the frame in a FLI)</summary>
    property FrameDelay: Integer read GetFrameDelay;
    /// <summary>
    /// True if the file is of the FLI type (320x200, speed in 1/70 s), False for FLC.
    /// </summary>
    property IsFli: Boolean read GetIsFli;
    /// <summary>The picture of the last frame, one byte per pixel (Width * Height, no padding); a copy</summary>
    property Indices: TBytes read GetIndices;
    /// <summary>The palette after the last frame</summary>
    property Palette: TFlicPalette read GetPalette;
    /// <summary>The last frame in 32 bits, Width * Height pixels $AABBGGRR (alpha $FF); a copy that stays valid</summary>
    property Frame: TImagingPixels read GetFrame;
  end;

  TFlicPlayerStatus = (fpsPlaying, fpsEnded);

  /// <summary>What the player shows at a time</summary>
  TFlicPlayerImage = record
    Width: Integer;
    Height: Integer;
    /// <summary>Number of the frame shown, from 0</summary>
    FrameIndex: Integer;
    Status: TFlicPlayerStatus;
    Pixels: TImagingPixels;
  end;

  /// <summary>
  ///   Gives the image of an animation for a time that the caller provides: the player
  ///   never reads a clock
  /// </summary>
  IFlicPlayer = interface
    ['{B4E07C93-52A1-4D68-9F3B-1C6A8D2E7F05}']
    /// <summary>The frame that is on screen at AMilliseconds, a time on the clock of the caller</summary>
    function ImageForTime(AMilliseconds: Integer): TFlicPlayerImage;
    /// <summary>The next call to ImageForTime is the start of the animation</summary>
    procedure ResetTime;
  end;

implementation

end.
