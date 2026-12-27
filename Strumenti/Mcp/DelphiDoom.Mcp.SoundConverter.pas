{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - sound files to and from DMX lumps                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.SoundConverter;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Sndfile.Intf,
  DelphiDoom.Sndfile.Client,
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.SoundConverter.Intf;

type
  /// <summary>
  ///   IMcpSoundConverter over the reader of Framework\Audio\Formati\Sound (any format it decodes)
  ///   and TWavBuilder of the engine (the 16 bit WAV); the DMX lump is TMcpDmxSound
  /// </summary>
  TMcpSoundConverter = class(TInterfacedObject, IMcpSoundConverter)
  strict private
    FSndfile: TSndfileClient;
  public
    /// <summary>ASndfile decodes the sound files</summary>
    /// <exception cref="EArgumentNilException">ASndfile is nil</exception>
    constructor Create(const ASndfile: ISndfile);
    /// <summary>Frees the client of the reader</summary>
    destructor Destroy; override;
    /// <summary>The DMX lump of a sound file (see IMcpSoundConverter)</summary>
    function ImportToDmx(const AFile: TBytes): TMcpImportedSound;
    /// <summary>The WAV file of a DMX lump (see IMcpSoundConverter)</summary>
    function ExportToWav(const ALump: TBytes): TMcpExportedSound;
  end;

implementation

uses
  DelphiDoom.Audio.WavBuilder,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.DmxSound;

const
  // the middle of an unsigned 8 bit sample
  SILENCE_8_BIT = 128;

resourcestring
  SNotSound = 'The data are not a sound file the server can read (%s)';
  SEmptySound = 'The sound file has no samples';
  SNotDmx = 'The lump is not a DMX sound (format 3, rate, number of samples and the samples)';

{ TMcpSoundConverter }

constructor TMcpSoundConverter.Create(const ASndfile: ISndfile);
begin
  inherited Create;
  if not Assigned(ASndfile) then
    raise EArgumentNilException.Create('ASndfile');
  FSndfile := TSndfileClient.Create(ASndfile);
end;

destructor TMcpSoundConverter.Destroy;
begin
  FSndfile.Free;
  inherited;
end;

function TMcpSoundConverter.ImportToDmx(const AFile: TBytes): TMcpImportedSound;
var
  LInfo: TSoundFileInfo;
  LSamples: TArray<SmallInt>;
  LMono: TBytes;
  LFrames: Integer;
  LFrame: Integer;
  LChannel: Integer;
  LSum: Integer;
begin
  if Length(AFile) = 0 then
    raise EMcpToolException.Create(SEmptySound);
  try
    LSamples := FSndfile.Decode16(AFile, False, LInfo);
  except
    on E: ESndfileException do
      raise EMcpToolException.CreateFmt(SNotSound, [E.Message]);
  end;
  if (LInfo.Channels < 1) or (Length(LSamples) < LInfo.Channels) then
    raise EMcpToolException.Create(SEmptySound);

  LFrames := Length(LSamples) div LInfo.Channels;
  SetLength(LMono, LFrames);
  for LFrame := 0 to LFrames - 1 do
  begin
    LSum := 0;
    for LChannel := 0 to LInfo.Channels - 1 do
      Inc(LSum, LSamples[LFrame * LInfo.Channels + LChannel]);
    // the mean of the channels, from signed 16 bit to unsigned 8 bit (the high byte)
    LMono[LFrame] := Byte(((LSum div LInfo.Channels) + 32768) shr 8);
  end;

  Result.Lump := TMcpDmxSound.Encode(LMono, LInfo.SampleRate);
  Result.SampleRate := LInfo.SampleRate;
  Result.SampleCount := LFrames;
  Result.SourceChannels := LInfo.Channels;
end;

function TMcpSoundConverter.ExportToWav(const ALump: TBytes): TMcpExportedSound;
var
  LSamples: TBytes;
  LRate: Integer;
  LWide: TArray<SmallInt>;
  LIndex: Integer;
begin
  if not TMcpDmxSound.TryDecode(ALump, LSamples, LRate) then
    raise EMcpToolException.Create(SNotDmx);
  SetLength(LWide, Length(LSamples));
  for LIndex := 0 to High(LSamples) do
    LWide[LIndex] := SmallInt((Integer(LSamples[LIndex]) - SILENCE_8_BIT) * 256);
  Result.Wav := TWavBuilder.Build(LWide, 1, LRate);
  Result.SampleRate := LRate;
  Result.SampleCount := Length(LSamples);
end;

end.
