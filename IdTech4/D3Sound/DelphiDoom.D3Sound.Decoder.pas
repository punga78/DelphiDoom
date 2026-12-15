{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - samples of the cache as 44 kHz floats      }
{                                                                              }
{  Port of Doom 3 (id Software): idSampleDecoderLocal::Decode and DecodePCM    }
{  (sound\snd_decoder.cpp), idSoundSample::FetchFromCache (snd_cache.cpp) and  }
{  idSIMD_Generic::UpSamplePCMTo44kHz (idlib\math\Simd_Generic.cpp).           }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Sound.Decoder;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  DelphiDoom.Audio.SoundSample.Types;

type
  /// <summary>
  ///   Gives the 16-bit samples of a sample of the cache as floats at 44100 Hz: an 11025 Hz sample repeats each value
  ///   four times, a 22050 Hz one twice, a stereo one keeps the two values of a frame side by side. Offsets and counts
  ///   are in floats of the output (two per frame for a stereo sample). What is past the end of the sample is zero.
  ///   An OGG sample left encoded (real time decoding) gives zeros: the world reads the cache with the samples decoded
  /// </summary>
  TD3SampleDecoder = class sealed
  strict private
    class function DecodePcm(const ASample: TSoundSample; const AOffset44k, ACount44k: Integer;
      const ADest: PSingle): Integer; static;
    class procedure UpSample(const ADest: PSingle; const ASource: PSmallInt; const ACount, ASamplesPerSecond,
      AChannels: Integer); static;
  public
    /// <summary>idSampleDecoderLocal::Decode: ACount44k floats from AOffset44k into ADest</summary>
    class procedure Decode(const ASample: TSoundSample; const AOffset44k, ACount44k: Integer;
      const ADest: PSingle); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Sound.Types;

{$POINTERMATH ON}

{ TD3SampleDecoder }

class procedure TD3SampleDecoder.Decode(const ASample: TSoundSample; const AOffset44k, ACount44k: Integer;
  const ADest: PSingle);
var
  LRead: Integer;
begin
  if ACount44k <= 0 then
    Exit;
  LRead := 0;
  if Assigned(ASample) and not ASample.IsOgg then
    LRead := DecodePcm(ASample, AOffset44k, ACount44k, ADest);
  if LRead < ACount44k then
    FillChar(ADest[LRead], (ACount44k - LRead) * SizeOf(Single), 0);
end;

class function TD3SampleDecoder.DecodePcm(const ASample: TSoundSample; const AOffset44k, ACount44k: Integer;
  const ADest: PSingle): Integer;
var
  LShift: Integer;
  LOffset: Integer;
  LCount: Integer;
  LByteOffset: Integer;
  LSize: Integer;
  LRead: Integer;
begin
  Result := 0;
  LShift := 22050 div Integer(ASample.Format.SamplesPerSecond);
  LOffset := AOffset44k shr LShift;
  LCount := ACount44k shr LShift;
  // FetchFromCache: an even byte offset inside the sample
  LByteOffset := (LOffset * SizeOf(SmallInt)) and not 1;
  if (ASample.SizeInSamples = 0) or (LByteOffset < 0) or (LByteOffset > ASample.SizeInSamples * SizeOf(SmallInt)) or
    (Length(ASample.Data) = 0) then
    Exit;
  LSize := ASample.SizeInSamples * SizeOf(SmallInt) - LByteOffset;
  if LSize > D3_SCACHE_SIZE then
    LSize := D3_SCACHE_SIZE;
  // a file shorter than its header gave fewer bytes than objectSize says
  if LByteOffset + LSize > Length(ASample.Data) then
    LSize := Length(ASample.Data) - LByteOffset;
  if LSize < LCount * SizeOf(SmallInt) then
    LRead := LSize div SizeOf(SmallInt)
  else
    LRead := LCount;
  if LRead <= 0 then
    Exit;
  UpSample(ADest, PSmallInt(@ASample.Data[LByteOffset]), LRead, ASample.Format.SamplesPerSecond,
    ASample.Format.Channels);
  Result := LRead shl LShift;
end;

class procedure TD3SampleDecoder.UpSample(const ADest: PSingle; const ASource: PSmallInt; const ACount,
  ASamplesPerSecond, AChannels: Integer);
var
  LIndex: Integer;
  LLeft: Single;
  LRight: Single;
begin
  if ASamplesPerSecond = 11025 then
  begin
    if AChannels = 1 then
      for LIndex := 0 to ACount - 1 do
      begin
        LLeft := ASource[LIndex];
        ADest[LIndex * 4 + 0] := LLeft;
        ADest[LIndex * 4 + 1] := LLeft;
        ADest[LIndex * 4 + 2] := LLeft;
        ADest[LIndex * 4 + 3] := LLeft;
      end
    else
    begin
      LIndex := 0;
      // two values a frame, each frame four times
      while LIndex + 1 < ACount do
      begin
        LLeft := ASource[LIndex];
        LRight := ASource[LIndex + 1];
        ADest[LIndex * 4 + 0] := LLeft;
        ADest[LIndex * 4 + 2] := LLeft;
        ADest[LIndex * 4 + 4] := LLeft;
        ADest[LIndex * 4 + 6] := LLeft;
        ADest[LIndex * 4 + 1] := LRight;
        ADest[LIndex * 4 + 3] := LRight;
        ADest[LIndex * 4 + 5] := LRight;
        ADest[LIndex * 4 + 7] := LRight;
        Inc(LIndex, 2);
      end;
    end;
  end
  else if ASamplesPerSecond = 22050 then
  begin
    if AChannels = 1 then
      for LIndex := 0 to ACount - 1 do
      begin
        LLeft := ASource[LIndex];
        ADest[LIndex * 2 + 0] := LLeft;
        ADest[LIndex * 2 + 1] := LLeft;
      end
    else
    begin
      LIndex := 0;
      while LIndex + 1 < ACount do
      begin
        LLeft := ASource[LIndex];
        LRight := ASource[LIndex + 1];
        ADest[LIndex * 2 + 0] := LLeft;
        ADest[LIndex * 2 + 2] := LLeft;
        ADest[LIndex * 2 + 1] := LRight;
        ADest[LIndex * 2 + 3] := LRight;
        Inc(LIndex, 2);
      end;
    end;
  end
  else
    for LIndex := 0 to ACount - 1 do
      ADest[LIndex] := ASource[LIndex];
end;

end.
