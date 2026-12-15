{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 sound world - WAV files in memory           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Sound.MemoryFiles;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Audio.WaveFile.Intf;

type
  /// <summary>The files of the samples, in memory, and the WAV files the tests make</summary>
  TD3SoundMemoryFiles = class(TInterfacedObject, IWaveFileSystem)
  strict private
    FFiles: TDictionary<string, TBytes>;
  public
    /// <summary>No file</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Puts a file (the name in any case)</summary>
    procedure SetFile(const AName: string; const AData: TBytes);
    /// <summary>The size, -1 if the file is not there</summary>
    function FileLength(const AName: string): Integer;
    /// <summary>The bytes of the file</summary>
    function TryReadFile(const AName: string; out AData: TBytes): Boolean;
    /// <summary>0: no time</summary>
    function Timestamp(const AName: string): Int64;
    /// <summary>
    ///   A 16-bit WAV of AFrames frames at ARate Hz with AChannels channels; every value is AValue, the second
    ///   channel of a stereo file is -AValue
    /// </summary>
    class function MakeWav(const ARate, AChannels, AFrames: Integer; const AValue: SmallInt): TBytes; static;
    /// <summary>A mono 44100 Hz WAV whose sample i is AFirst + i</summary>
    class function MakeRampWav(const AFrames: Integer; const AFirst: SmallInt): TBytes; static;
  end;

implementation

{ TD3SoundMemoryFiles }

constructor TD3SoundMemoryFiles.Create;
begin
  inherited Create;
  FFiles := TDictionary<string, TBytes>.Create;
end;

destructor TD3SoundMemoryFiles.Destroy;
begin
  FFiles.Free;
  inherited Destroy;
end;

procedure TD3SoundMemoryFiles.SetFile(const AName: string; const AData: TBytes);
begin
  FFiles.AddOrSetValue(LowerCase(AName), AData);
end;

function TD3SoundMemoryFiles.FileLength(const AName: string): Integer;
var
  LData: TBytes;
begin
  if FFiles.TryGetValue(LowerCase(AName), LData) then
    Result := Length(LData)
  else
    Result := -1;
end;

function TD3SoundMemoryFiles.TryReadFile(const AName: string; out AData: TBytes): Boolean;
begin
  Result := FFiles.TryGetValue(LowerCase(AName), AData);
end;

function TD3SoundMemoryFiles.Timestamp(const AName: string): Int64;
begin
  Result := 0;
end;

class function TD3SoundMemoryFiles.MakeWav(const ARate, AChannels, AFrames: Integer; const AValue: SmallInt): TBytes;
var
  LDataSize: Integer;
  LIndex: Integer;
  LValue: SmallInt;

  procedure PutCardinal(const AOffset: Integer; const AWord: Cardinal);
  begin
    PCardinal(@Result[AOffset])^ := AWord;
  end;

  procedure PutWord(const AOffset: Integer; const AWord: Word);
  begin
    PWord(@Result[AOffset])^ := AWord;
  end;

begin
  LDataSize := AFrames * AChannels * 2;
  SetLength(Result, 44 + LDataSize);
  Move(AnsiString('RIFF')[1], Result[0], 4);
  PutCardinal(4, 36 + LDataSize);
  Move(AnsiString('WAVEfmt ')[1], Result[8], 8);
  PutCardinal(16, 16);
  PutWord(20, 1);
  PutWord(22, AChannels);
  PutCardinal(24, ARate);
  PutCardinal(28, ARate * AChannels * 2);
  PutWord(32, AChannels * 2);
  PutWord(34, 16);
  Move(AnsiString('data')[1], Result[36], 4);
  PutCardinal(40, LDataSize);
  for LIndex := 0 to AFrames * AChannels - 1 do
  begin
    LValue := AValue;
    if (AChannels = 2) and Odd(LIndex) then
      LValue := -AValue;
    PSmallInt(@Result[44 + LIndex * 2])^ := LValue;
  end;
end;

class function TD3SoundMemoryFiles.MakeRampWav(const AFrames: Integer; const AFirst: SmallInt): TBytes;
var
  LIndex: Integer;
begin
  Result := MakeWav(44100, 1, AFrames, 0);
  for LIndex := 0 to AFrames - 1 do
    PSmallInt(@Result[44 + LIndex * 2])^ := SmallInt(AFirst + LIndex);
end;

end.
