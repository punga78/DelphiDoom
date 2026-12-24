{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - the mixing recorded in a WAV file          }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Sound.WaveFileOutput;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.D3Sound.Output.Intf, DelphiDoom.D3Sound.WaveFileHeader;

type
  /// <summary>
  ///   A device that writes the blocks to a stream as a WAV file: 16-bit PCM at 44100 Hz, one channel per speaker.
  ///   The header is written first with the sizes at zero and rewritten by <c>Finish</c> (and by the destructor),
  ///   so the stream must be seekable. Nothing is played
  /// </summary>
  TD3WaveFileSoundOutput = class(TInterfacedObject, ID3SoundOutput)
  strict private
    FStream: TStream;
    FOwnsStream: Boolean;
    FSpeakers: Integer;
    FStart: Int64;
    FDataBytes: Int64;
    FFinished: Boolean;
    function MakeHeader: TD3WaveFileHeader;
  public
    /// <summary>
    ///   Writes to AStream from where it is now (raises <c>EArgumentNilException</c> if nil); with AOwnsStream the
    ///   stream is freed by the destructor
    /// </summary>
    constructor Create(const AStream: TStream; const AOwnsStream: Boolean; const ASpeakers: Integer = 2);
    /// <summary>Finishes the file and frees the stream it owns</summary>
    destructor Destroy; override;
    /// <summary>The speakers of the constructor</summary>
    function GetNumberOfSpeakers: Integer;
    /// <summary>The samples of the block, low byte first; nothing after <c>Finish</c></summary>
    procedure Write(const ASamples: PSmallInt; const ACount: Integer);
    /// <summary>Writes the sizes into the header; the blocks after it are not recorded</summary>
    procedure Finish;
    /// <summary>The bytes of samples written</summary>
    property DataBytes: Int64 read FDataBytes;
  end;

implementation

const
  SStreamNil = 'AStream';
  // WAVE_FORMAT_PCM
  WAVE_FORMAT_PCM = 1;
  // PRIMARYFREQ
  WAVE_FREQUENCY = 44100;
  // the size of fmt for PCM and of RIFF without its first 8 bytes and the data
  WAVE_FMT_SIZE = 16;
  WAVE_RIFF_HEAD = 36;

{ TD3WaveFileSoundOutput }

constructor TD3WaveFileSoundOutput.Create(const AStream: TStream; const AOwnsStream: Boolean;
  const ASpeakers: Integer);
var
  LHeader: TD3WaveFileHeader;
begin
  inherited Create;
  if not Assigned(AStream) then
    raise EArgumentNilException.Create(SStreamNil);
  FStream := AStream;
  FOwnsStream := AOwnsStream;
  FSpeakers := ASpeakers;
  FStart := FStream.Position;
  LHeader := MakeHeader;
  FStream.WriteBuffer(LHeader, SizeOf(LHeader));
end;

destructor TD3WaveFileSoundOutput.Destroy;
begin
  if Assigned(FStream) then
  begin
    Finish;
    if FOwnsStream then
      FStream.Free;
  end;
  inherited Destroy;
end;

function TD3WaveFileSoundOutput.MakeHeader: TD3WaveFileHeader;
begin
  Result := Default(TD3WaveFileHeader);
  Result.Riff := 'RIFF';
  Result.RiffSize := Cardinal(WAVE_RIFF_HEAD + FDataBytes);
  Result.Wave := 'WAVE';
  Result.Fmt := 'fmt ';
  Result.FmtSize := WAVE_FMT_SIZE;
  Result.FormatTag := WAVE_FORMAT_PCM;
  Result.Channels := FSpeakers;
  Result.SamplesPerSecond := WAVE_FREQUENCY;
  Result.BlockAlign := FSpeakers * SizeOf(SmallInt);
  Result.BytesPerSecond := WAVE_FREQUENCY * Result.BlockAlign;
  Result.BitsPerSample := 16;
  Result.Data := 'data';
  Result.DataSize := Cardinal(FDataBytes);
end;

function TD3WaveFileSoundOutput.GetNumberOfSpeakers: Integer;
begin
  Result := FSpeakers;
end;

procedure TD3WaveFileSoundOutput.Write(const ASamples: PSmallInt; const ACount: Integer);
begin
  if FFinished or (ACount <= 0) then
    Exit;
  // the samples of Win32 and Win64 are little endian, as the file
  FStream.WriteBuffer(ASamples^, ACount * SizeOf(SmallInt));
  Inc(FDataBytes, ACount * SizeOf(SmallInt));
end;

procedure TD3WaveFileSoundOutput.Finish;
var
  LHeader: TD3WaveFileHeader;
  LEnd: Int64;
begin
  if FFinished then
    Exit;
  FFinished := True;
  LEnd := FStream.Position;
  LHeader := MakeHeader;
  FStream.Position := FStart;
  FStream.WriteBuffer(LHeader, SizeOf(LHeader));
  FStream.Position := LEnd;
end;

end.
