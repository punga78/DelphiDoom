{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - the header of a recorded WAV file          }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Sound.WaveFileHeader;

{$I DelphiDoom.D3Sound.inc}

interface

type
  /// <summary>The 44 bytes at the start of a PCM WAV file (RIFF, fmt and the head of the data chunk)</summary>
  TD3WaveFileHeader = packed record
    Riff: array[0..3] of AnsiChar;
    RiffSize: Cardinal;
    Wave: array[0..3] of AnsiChar;
    Fmt: array[0..3] of AnsiChar;
    FmtSize: Cardinal;
    FormatTag: Word;
    Channels: Word;
    SamplesPerSecond: Cardinal;
    BytesPerSecond: Cardinal;
    BlockAlign: Word;
    BitsPerSample: Word;
    Data: array[0..3] of AnsiChar;
    DataSize: Cardinal;
  end;

implementation

end.