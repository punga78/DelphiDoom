{******************************************************************************}
{                                                                              }
{  DelphiDoom: anm library - shared types (issue #291)                         }
{  Port of Base\anm_lib.pas of Mars3D (GPL v2 or later, Jim Valavanis)         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Anm.Types;

{$I DelphiDoom.Anm.inc}

interface

uses
  System.SysUtils;

const
  /// <summary>Width of the screen of an animation: the only one the player uses</summary>
  ANM_SCREEN_WIDTH = 320;
  /// <summary>Height of the screen of an animation</summary>
  ANM_SCREEN_HEIGHT = 200;

type
  /// <summary>
  ///   The bytes are not a Deluxe Paint animation, or a frame reads past its large page or writes outside the
  ///   screen
  /// </summary>
  EAnmFormatException = class(Exception);

  /// <summary>The 128 bytes at the start of a large page file</summary>
  TAnmFileHeader = packed record
    Id: array[0..3] of AnsiChar;
    MaxLargePages: Word;
    LargePages: Word;
    Records: Cardinal;
    MaxRecordsPerPage: Word;
    PageTableOffset: Word;
    ContentType: array[0..3] of AnsiChar;
    Width: Word;
    Height: Word;
    Variant: Byte;
    Version: Byte;
    HasLastDelta: Byte;
    LastDeltaValid: Byte;
    PixelType: Byte;
    CompressionType: Byte;
    OtherRecordsPerFrame: Byte;
    BitmapType: Byte;
    RecordTypes: array[0..31] of Byte;
    Frames: Cardinal;
    FramesPerSecond: Word;
    Padding: array[0..28] of Word;
  end;

  /// <summary>One entry of the table of the large pages, repeated at the start of the page itself</summary>
  TAnmPageDescriptor = packed record
    BaseRecord: Word;
    Records: Word;
    Bytes: Word;
  end;

implementation

end.
