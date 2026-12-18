{******************************************************************************}
{                                                                              }
{  DelphiDoom: cinematic library - IRoqDecoder                                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Cinematic.RoqDecoder.Intf;

{$I DelphiDoom.Cinematic.inc}

interface

uses
  DelphiDoom.Imaging.Types, DelphiDoom.Cinematic.Types;

type
  /// <summary>Decodes the chunks of a RoQ file one after the other</summary>
  IRoqDecoder = interface
    /// <summary>
    /// Width of the video, 0 until the info chunk has been read.
    /// </summary>
    ['{E3A81F26-7B05-4C9D-92E4-5D16B0C7A3F8}']
    function GetWidth: Integer;
    /// <summary>
    /// Height of the video, 0 until the info chunk has been read.
    /// </summary>
    function GetHeight: Integer;
    /// <summary>
    /// Frame rate from the file header; a default value is used if the header says 0.
    /// </summary>
    function GetFramesPerSecond: Integer;
    /// <summary>
    /// Index of the last frame decoded since the start, from 0; -1 before the first.
    /// </summary>
    function GetFrameIndex: Integer;
    /// <summary>
    /// A copy of the last frame, Width x Height pixels of $AABBGGRR; empty before the first frame.
    /// </summary>
    function GetFrame: TImagingPixels;
    /// <summary>
    ///   Handles the next chunk; False when the file is over. AKind says what it was: after
    ///   rckFrame the property Frame is the new image
    /// </summary>
    function ReadChunk(out AKind: TRoqChunkKind): Boolean;
    /// <summary>Handles chunks until a frame is ready; False if the file ends first</summary>
    function NextFrame: Boolean;
    /// <summary>Starts again from the first chunk (the codebook and the buffers are forgotten)</summary>
    procedure Reset;
    /// <summary>Pixels of the video; 0 until the chunk of the information has been read</summary>
    property Width: Integer read GetWidth;
    /// <summary>
    /// Height of the video in pixels; 0 until the info chunk is read.
    /// </summary>
    property Height: Integer read GetHeight;
    /// <summary>
    /// Playback rate of the video, in frames per second.
    /// </summary>
    property FramesPerSecond: Integer read GetFramesPerSecond;
    /// <summary>Number of the last frame decoded since the start, from 0; -1 before the first</summary>
    property FrameIndex: Integer read GetFrameIndex;
    /// <summary>The last frame, Width * Height pixels $AABBGGRR (the red one is the low byte); a copy that stays valid</summary>
    property Frame: TImagingPixels read GetFrame;
  end;

implementation

end.
