{******************************************************************************}
{                                                                              }
{  DelphiDoom: sound decoder - WAV (RIFF/RIFX)                                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Sound.Format.Wav;

{$I DelphiDoom.Sound.inc}

interface

uses
  System.SysUtils, DelphiDoom.Sndfile.Intf, DelphiDoom.Sound.Samples,
  DelphiDoom.Sound.Format, DelphiDoom.Sound.ByteReader, DelphiDoom.Sound.PcmReader,
  DelphiDoom.Sound.WavLike.Fmt;

type
  /// <summary>
  ///   WAV files: PCM 8/16/24/32 bit, float and double, mu-law and A-law, also
  ///   inside WAVE_FORMAT_EXTENSIBLE, little endian (RIFF) or big endian (RIFX).
  ///   The header is read the way libsndfile does, including the corrections
  ///   it makes to damaged files
  /// </summary>
  TWavFormat = class(TInterfacedObject, ISoundFormat)
    strict private
      class function DecodeAdpcm(const ASource: TBytes; const ALayout: TWavLikeLayout;
        ADataOffset, AHeaderLength, ADataEnd: Int64; out ASamples: TSoundSamples): Integer; static;
    strict private
      // Chunk names as read by the byte reader (four characters, most significant first)
      class var
        FMarkerRiff, FMarkerRifx, FMarkerWave, FMarkerFmt, FMarkerData, FMarkerWvpk,
        FMarkerOggs: Cardinal;
      class constructor Create;
  public
    /// <summary>
    ///   Decodes a WAV file into samples; SNDFILE_ERR_UNRECOGNISED_FORMAT, with no samples, when ASource is not of this format
    /// </summary>
    function Decode(const ASource: TBytes; out ASamples: TSoundSamples): Integer;
  end;

implementation

uses
  DelphiDoom.Sound.Codec.MsAdpcm, DelphiDoom.Sound.Codec.ImaAdpcm,
  DelphiDoom.Sound.Codec.Gsm610, DelphiDoom.Sound.Codec.G72x,
  DelphiDoom.Sound.CodecSamples;

const
  // Stages of the header
  HAVE_RIFF = 1;
  HAVE_WAVE = 2;
  HAVE_FMT = 4;

  MAX_CHANNELS = 1024;

/// <summary>
///   MS and IMA ADPCM. The first measures the data by the header, the second
///   (like the PCM ones) up to the end of the file or of the data chunk
/// </summary>
class constructor TWavFormat.Create;
begin
  FMarkerRiff := TSoundByteReader.MarkerOf('RIFF');
  FMarkerRifx := TSoundByteReader.MarkerOf('RIFX');
  FMarkerWave := TSoundByteReader.MarkerOf('WAVE');
  FMarkerFmt := TSoundByteReader.MarkerOf('fmt ');
  FMarkerData := TSoundByteReader.MarkerOf('data');
  FMarkerWvpk := TSoundByteReader.MarkerOf('wvpk');
  FMarkerOggs := TSoundByteReader.MarkerOf('OggS');
end;

class function TWavFormat.DecodeAdpcm(const ASource: TBytes; const ALayout: TWavLikeLayout;
  ADataOffset, AHeaderLength, ADataEnd: Int64; out ASamples: TSoundSamples): Integer;
var
  LData: TBytes;
  LFrames, LLength: Int64;
begin
  if ALayout.Encoding = SNDFILE_FORMAT_MS_ADPCM then
    Result := TMsAdpcmDecoder.Decode(ASource, ADataOffset, AHeaderLength,
      ALayout.Channels, ALayout.BlockAlign, ALayout.SamplesPerBlock, LData, LFrames)
  else
  begin
    if ADataEnd > 0 then
      LLength := ADataEnd - ADataOffset
    else
      LLength := Length(ASource) - ADataOffset;
    Result := TImaAdpcmDecoder.DecodeWavLike(ASource, ADataOffset, LLength,
      ALayout.Channels, ALayout.BlockAlign, ALayout.SamplesPerBlock, LData, LFrames);
  end;
  if Result = SNDFILE_OK then
    ASamples := TSoundCodecSamples.Wrap(ALayout.Container or ALayout.Encoding,
      ALayout.Channels, ALayout.SampleRate, LFrames, LData,
      (ALayout.Encoding = SNDFILE_FORMAT_MS_ADPCM) and (AHeaderLength mod ALayout.BlockAlign <> 0));
end;

{ TWavFormat }

function TWavFormat.Decode(const ASource: TBytes;
  out ASamples: TSoundSamples): Integer;
var
  LReader: TSoundByteReader;
  LFileLength: Int64;
  LMarker, LChunkSize, LRiffSize: Cardinal;
  LStage: Integer;
  LDone: Boolean;
  LLayout: TWavLikeLayout;
  LPcm: TSoundPcmLayout;
  LDataOffset, LDataLength, LDataEnd: Int64;
  LBlockWidth: Integer;
  LUsable: Int64;
  LGsmData: TBytes;
  LGsmFrames: Int64;
begin
  ASamples := nil;
  LFileLength := Length(ASource);
  LReader := TSoundByteReader.Create(ASource);

  LMarker := LReader.ReadMarker;
  if (LFileLength < 12) or ((LMarker <> FMarkerRiff) and (LMarker <> FMarkerRifx)) then
    Exit(SNDFILE_ERR_UNRECOGNISED_FORMAT);
  LReader.Position := 8;
  if LReader.ReadMarker <> FMarkerWave then
    Exit(SNDFILE_ERR_UNRECOGNISED_FORMAT);

  LReader.Position := 0;
  LReader.BigEndian := LMarker = FMarkerRifx;
  FillChar(LLayout, SizeOf(LLayout), 0);

  LStage := 0;
  LChunkSize := 0;
  LRiffSize := 0;
  LDataOffset := 0;
  LDataLength := 0;
  LDataEnd := 0;
  LDone := False;

  while not LDone do
  begin
    LReader.Skip(LChunkSize and 1);
    LMarker := LReader.ReadMarker;
    LChunkSize := LReader.ReadUInt32;
    if LReader.Overrun then
      LMarker := 0;
    if LMarker = 0 then
      Break;

    if (LMarker = FMarkerRiff) or (LMarker = FMarkerRifx) then
    begin
      if LStage <> 0 then
        Exit(SNDFILE_ERR_MALFORMED_FILE);
      LStage := LStage or HAVE_RIFF;
      LRiffSize := LChunkSize;
      if LReader.ReadMarker <> FMarkerWave then
        Exit(SNDFILE_ERR_MALFORMED_FILE);
      LStage := LStage or HAVE_WAVE;
      LChunkSize := 0;
    end
    else if LMarker = FMarkerFmt then
    begin
      if (LStage and (HAVE_RIFF or HAVE_WAVE)) <> (HAVE_RIFF or HAVE_WAVE) then
        Exit(SNDFILE_ERR_MALFORMED_FILE);
      // A second 'fmt ' chunk is ignored, and not even skipped, as in libsndfile
      if (LStage and HAVE_FMT) = 0 then
      begin
        LStage := LStage or HAVE_FMT;
        Result := TWavLikeFmtChunk.Read(LReader, LChunkSize, LLayout);
        if Result <> SNDFILE_OK then
          Exit;
      end;
    end
    else if LMarker = FMarkerData then
    begin
      if (LStage and (HAVE_RIFF or HAVE_WAVE or HAVE_FMT)) <> (HAVE_RIFF or HAVE_WAVE or HAVE_FMT) then
        Exit(SNDFILE_ERR_MALFORMED_FILE);

      LDataLength := LChunkSize;
      LDataOffset := LReader.Position;
      if LDataOffset > 0 then
      begin
        // A file that was not closed properly has no sizes: the data is the rest
        if (LChunkSize = 0) and (LRiffSize = 8) and (LFileLength > 44) then
          LDataLength := LFileLength - LDataOffset;
        if LDataLength > LFileLength - LDataOffset then
          LDataLength := LFileLength - LDataOffset;
        // Only when something follows the data: libsndfile needs it for mu-law and A-law
        if LDataLength + LDataOffset < LFileLength then
          LDataEnd := LDataLength + LDataOffset;
        Inc(LDataLength, LChunkSize and 1);
        LChunkSize := 0;
      end;
      LReader.Skip(LDataLength);
    end
    else
    begin
      // Every other chunk: skipped. The ones that libsndfile does not know
      // are skipped too when they look like a chunk
      if LChunkSize >= $FFFF0000 then
        LDone := True
      else if TSoundByteReader.IsPrintable(LMarker shr 24) and
              TSoundByteReader.IsPrintable((LMarker shr 16) and $FF) and
              TSoundByteReader.IsPrintable((LMarker shr 8) and $FF) and
              TSoundByteReader.IsPrintable(LMarker and $FF) then
        LReader.Skip(LChunkSize)
      else if (LReader.Position and 3) <> 0 then
        LReader.Skip(-3)
      else
        LDone := True;
    end;

    if LDone then
      Break;
    if LChunkSize >= LFileLength then
      Break;
    if LReader.Position >= LFileLength - 4 then
      Break;
  end;

  if LDataOffset <= 0 then
    Exit(SNDFILE_ERR_MALFORMED_FILE);
  if LLayout.Channels < 1 then
    Exit(SNDFILE_ERR_MALFORMED_FILE);
  if LLayout.Channels >= MAX_CHANNELS then
    Exit(SNDFILE_ERR_MALFORMED_FILE);

  // The data of a WAV is not another container
  LReader.Position := LDataOffset;
  LMarker := LReader.ReadMarker;
  if (LMarker = FMarkerWvpk) or (LMarker = FMarkerOggs) then
    Exit(SNDFILE_ERR_MALFORMED_FILE);

  LUsable := LFileLength - LDataOffset;
  if LUsable < LDataLength then
    LDataLength := LUsable;

  if LLayout.Encoding = SNDFILE_FORMAT_G721_32 then
  begin
    // The decoders measure the data again
    if LLayout.Channels <> 1 then
      Exit(SNDFILE_ERR_MALFORMED_FILE);
    if LDataEnd > 0 then
      LGsmFrames := LDataEnd - LDataOffset
    else
      LGsmFrames := LUsable;
    Result := TG72xDecoder.Decode(ASource, LDataOffset, LGsmFrames, 4, LGsmData, LGsmFrames);
    if Result = SNDFILE_OK then
      ASamples := TSoundCodecSamples.WrapG72x(LLayout.Container or SNDFILE_FORMAT_G721_32,
        1, LLayout.SampleRate, LGsmFrames, LGsmData);
    Exit;
  end;
  if LLayout.Encoding = SNDFILE_FORMAT_GSM610 then
  begin
    Result := TGsm610Decoder.Decode(ASource, LDataOffset, LDataLength, True, LGsmData, LGsmFrames);
    if Result = SNDFILE_OK then
      ASamples := TSoundCodecSamples.WrapGsm(LLayout.Container or SNDFILE_FORMAT_GSM610,
        1, LLayout.SampleRate, LGsmFrames, LGsmData);
    Exit;
  end;
  if (LLayout.Encoding = SNDFILE_FORMAT_MS_ADPCM) or (LLayout.Encoding = SNDFILE_FORMAT_IMA_ADPCM) then
    Exit(DecodeAdpcm(ASource, LLayout, LDataOffset, LDataLength, LDataEnd, ASamples));

  LBlockWidth := LLayout.Channels * LLayout.BytesPerSample;
  if LBlockWidth <= 0 then
    Exit(SNDFILE_ERR_UNSUPPORTED_ENCODING);

  // The decoders of libsndfile measure the data again, without the pad byte
  if LDataEnd > 0 then
    LDataLength := LDataEnd - LDataOffset
  else
    LDataLength := LUsable;

  if not TWavLikeFmtChunk.ResolveEncoding(LLayout, LPcm.Encoding) then
    Exit(SNDFILE_ERR_UNSUPPORTED_ENCODING);
  LPcm.Channels := LLayout.Channels;
  LPcm.SampleRate := LLayout.SampleRate;
  if (LPcm.Encoding = SNDFILE_FORMAT_ULAW) or (LPcm.Encoding = SNDFILE_FORMAT_ALAW) then
    LPcm.BytesPerSample := 1
  else
    LPcm.BytesPerSample := LLayout.BytesPerSample;
  LPcm.Format := LLayout.Container or LPcm.Encoding;
  if LReader.BigEndian then
    LPcm.Format := LPcm.Format or SNDFILE_FORMAT_ENDIAN_BIG;

  Result := TSoundPcmReader.Read(ASource, LPcm, LDataOffset, LDataLength, LFileLength,
    LReader.BigEndian, ASamples);
end;

end.
