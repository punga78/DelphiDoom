{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - types of the resource tools (images, sounds,       }
{  music, scripts)                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Resource.Types;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils;

const
  /// <summary>Bytes of a palette: 256 colors of red, green and blue</summary>
  MCP_PALETTE_BYTES = 768;
  /// <summary>Colors of a palette</summary>
  MCP_PALETTE_COLORS = 256;
  /// <summary>Alpha under which a pixel of a PNG is transparent in a patch</summary>
  MCP_ALPHA_THRESHOLD = 128;
  /// <summary>Side of the flat of the original games; the larger ones are read by DelphiDoom</summary>
  MCP_FLAT_SIDE = 64;
  /// <summary>Largest side of a flat (FLATINFO and the PK3 flats of DelphiDoom)</summary>
  MCP_MAX_FLAT_SIDE = 4096;
  /// <summary>Longest post of the patches the server writes (the sprites of W_TextureAsPatch)</summary>
  MCP_PATCH_POST_LENGTH = 128;
  /// <summary>Largest width or height of a patch (the header has 16 bit signed numbers)</summary>
  MCP_MAX_PATCH_SIDE = 32767;
  /// <summary>Highest sample rate of a DMX sound (16 bit field)</summary>
  MCP_MAX_DMX_RATE = 65535;
  /// <summary>Format number of a DMX digital sound</summary>
  MCP_DMX_FORMAT = 3;
  /// <summary>Bytes of the header of a DMX sound: format, rate, number of samples</summary>
  MCP_DMX_HEADER_BYTES = 8;
  /// <summary>Copies of the first and of the last sample around the samples of a DMX sound</summary>
  MCP_DMX_PADDING = 16;
  /// <summary>Most compiler messages script_compile reports one by one (the total is always given)</summary>
  MCP_MAX_SCRIPT_MESSAGES = 200;

type
  /// <summary>The range of markers a lump must be in for the engine to find it</summary>
  TMcpLumpNamespace = (
    /// <summary>Anywhere: patches, graphics, sounds, music, scripts</summary>
    None,
    /// <summary>Between S_START and S_END (SS_START and SS_END in a PWAD)</summary>
    Sprites,
    /// <summary>Between F_START and F_END (FF_START and FF_END in a PWAD)</summary>
    Flats);

  /// <summary>Where a lump went in a WAD</summary>
  TMcpLumpPlacement = record
    Index: Integer;
    /// <summary>replaced, added or inserted</summary>
    Action: string;
    /// <summary>True when the markers of the namespace were added</summary>
    MarkersAdded: Boolean;
  end;

  /// <summary>The default offsets of an imported patch, when neither the call nor the PNG gives them</summary>
  TMcpOffsetRule = (
    /// <summary>0, 0: the patches of the walls and the graphics of the menus</summary>
    Zero,
    /// <summary>Half the width and the whole height: a sprite stands on its bottom centre</summary>
    BottomCenter);

  /// <summary>The offsets asked for an imported patch</summary>
  TMcpPatchOffsets = record
    /// <summary>True when the call gives Left and Top</summary>
    Explicit: Boolean;
    Left: Integer;
    Top: Integer;
    /// <summary>Used when the offsets are not explicit and the PNG has no grAb chunk</summary>
    DefaultRule: TMcpOffsetRule;
  end;

  /// <summary>A picture turned into a lump of the game</summary>
  TMcpImportedImage = record
    /// <summary>The bytes of the patch or of the flat</summary>
    Lump: TBytes;
    Width: Integer;
    Height: Integer;
    LeftOffset: Integer;
    TopOffset: Integer;
    /// <summary>Pixels left out of the patch (alpha under MCP_ALPHA_THRESHOLD)</summary>
    TransparentPixels: Integer;
    /// <summary>Pixels whose color is not in the palette and became the nearest one</summary>
    ApproximatedPixels: Integer;
  end;

  /// <summary>A lump of the game turned into a PNG file</summary>
  TMcpExportedImage = record
    Png: TBytes;
    Width: Integer;
    Height: Integer;
    /// <summary>The offsets of the patch (0 for a flat)</summary>
    LeftOffset: Integer;
    TopOffset: Integer;
  end;

  /// <summary>A sound file turned into a DMX lump</summary>
  TMcpImportedSound = record
    Lump: TBytes;
    SampleRate: Integer;
    /// <summary>Samples of the sound, without the padding of the DMX format</summary>
    SampleCount: Integer;
    /// <summary>Channels of the source file, mixed into one</summary>
    SourceChannels: Integer;
  end;

  /// <summary>A DMX lump turned into a WAV file</summary>
  TMcpExportedSound = record
    Wav: TBytes;
    SampleRate: Integer;
    SampleCount: Integer;
  end;

  /// <summary>The format of a piece of music</summary>
  TMcpMusicFormat = (
    Unknown,
    /// <summary>The MUS of DMX, what Doom, Heretic, Hexen and Strife play</summary>
    Mus,
    /// <summary>A standard MIDI file, which DelphiDoom also plays</summary>
    Midi,
    /// <summary>Extended MIDI of the Miles Sound System, CMF or SOP: converted to MIDI first</summary>
    Xmi);

  /// <summary>A music file turned into a lump</summary>
  TMcpImportedMusic = record
    Lump: TBytes;
    SourceFormat: TMcpMusicFormat;
    LumpFormat: TMcpMusicFormat;
  end;

  /// <summary>How serious a message of a script compiler is</summary>
  TMcpScriptMessageKind = (Error, Warning, Hint, Information);

  /// <summary>A message of a script compiler with its position; 0 where the compiler gives none</summary>
  TMcpScriptMessage = record
    Kind: TMcpScriptMessageKind;
    /// <summary>The file the message is about (the main script or an included file); empty when not known</summary>
    FileName: string;
    Line: Integer;
    Column: Integer;
    Text: string;
  end;

  /// <summary>The outcome of a script compilation</summary>
  TMcpScriptResult = record
    Compiled: Boolean;
    /// <summary>The compiled code; empty when Compiled is false</summary>
    Code: TBytes;
    Messages: TArray<TMcpScriptMessage>;
  end;

implementation

end.
