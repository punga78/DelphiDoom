//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  E-Mail: jimmyvalavanis@yahoo.gr
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

(*
 *  File:     $RCSfile: Header.pas,v $
 *  Revision: $Revision: 1.1.1.1 $
 *  Version : $Id: Header.pas,v 1.1.1.1 2002/04/21 12:57:16 fobmagog Exp $
 *  Author:   $Author: fobmagog $
 *  Homepage: http://delphimpeg.sourceforge.net/
 *
 *  This program is free software; you can redistribute it and/or modify
 *  it under the terms of the GNU General Public License as published by
 *  the Free Software Foundation; either version 2 of the License, or
 *  (at your option) any later version.
 *
 *  This program is distributed in the hope that it will be useful,
 *  but WITHOUT ANY WARRANTY; without even the implied warranty of
 *  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *  GNU General Public License for more details.
 *
 *  You should have received a copy of the GNU General Public License
 *  along with this program; if not, write to the Free Software
 *  Foundation, inc., 675 Mass Ave, Cambridge, MA 02139, USA.
 *)
{$DEFINE SEEK_STOP}

unit mp3_Header;

{$I Mp3Codegen.inc}

interface
uses
  Windows, mp3_CRC, mp3_BitStream, mp3_BitReserve;

type
  TVersion         = (MPEG2_LSF, MPEG1);
  TMode            = (Stereo, JointStereo, DualChannel, SingleChannel);
  TSampleFrequency = (FourtyFourPointOne, FourtyEight, ThirtyTwo, Unknown);

const
  FREQUENCIES: array[TVersion, TSampleFrequency] of Cardinal = (
    (22050, 24000, 16000, 1),
    (44100, 48000, 32000, 1));

type
  // Class for extraction information from a frame header:
  THeader = class
  private
    FLayer: Cardinal;
    FProtectionBit: Cardinal;
    FBitrateIndex: Cardinal;
    FPaddingBit: Cardinal;
    FModeExtension: Cardinal;
    FVersion: TVersion;
    FMode: TMode;
    FSampleFrequency: TSampleFrequency;
    FNumberOfSubbands: Cardinal;
    FIntensityStereoBound: Cardinal;
    FCopyright: Boolean;
    FOriginal: Boolean;
    FInitialSync: Boolean;
    FCRC: TCRC16;
    FOffset: PCardinalArray;
    FChecksum: Cardinal;
    FFrameSize: Cardinal;
    FNumSlots: Cardinal;

    function GetFrequency: Cardinal;
    function GetChecksums: Boolean;
    function GetChecksumOK: Boolean;
    function GetPadding: Boolean;

  public
    /// <summary>
    ///   MPEG version
    /// </summary>
    property Version: TVersion read FVersion;
    /// <summary>
    ///   Layer
    /// </summary>
    property Layer: Cardinal read FLayer;
    /// <summary>
    ///   Index in the table of the bit rates
    /// </summary>
    property BitrateIndex: Cardinal read FBitrateIndex;
    /// <summary>
    ///   Sample frequency
    /// </summary>
    property SampleFrequency: TSampleFrequency read FSampleFrequency;
    /// <summary>
    ///   Sample frequency in Hz
    /// </summary>
    property Frequency: Cardinal read GetFrequency;
    /// <summary>
    ///   Channel mode
    /// </summary>
    property Mode: TMode read FMode;
    /// <summary>
    ///   True if the frame carries a checksum
    /// </summary>
    property Checksums: Boolean read GetChecksums;
    /// <summary>
    ///   Copyright bit
    /// </summary>
    property Copyright: Boolean read FCopyright;
    /// <summary>
    ///   Original bit
    /// </summary>
    property Original: Boolean read FOriginal;
    /// <summary>
    ///   True if the computed checksum matches the one of the stream
    /// </summary>
    property ChecksumOK: Boolean read GetChecksumOK;
    /// <summary>
    ///   True if the frame is padded
    /// </summary>
    property Padding: Boolean read GetPadding;
    /// <summary>
    ///   Number of slots of the frame
    /// </summary>
    property Slots: Cardinal read FNumSlots;
    /// <summary>
    ///   Mode extension bits
    /// </summary>
    property ModeExtension: Cardinal read FModeExtension;
    /// <summary>
    ///   Number of subbands of the current frame
    /// </summary>
    property NumberOfSubbands: Cardinal read FNumberOfSubbands;
    /// <summary>
    ///   Layer II joint stereo only: number of subbands which are in stereo mode,
    ///   the subbands above that limit are in intensity stereo mode
    /// </summary>
    property IntensityStereoBound: Cardinal read FIntensityStereoBound;

    /// <summary>
    ///   Creates an empty header
    /// </summary>
    constructor Create;
    destructor Destroy; override;

    /// <summary>
    ///   Reads a 32 bit header from the bit stream
    /// </summary>
    function ReadHeader(AStream: TBitStream; var ACRC: TCRC16): Boolean;

    /// <summary>
    ///   Bit rate in bits per second
    /// </summary>
    function Bitrate: Cardinal;

    /// <summary>
    ///   Computes the size in bytes of the frame, header excluded
    /// </summary>
    function CalculateFrameSize: Cardinal;

    // Scrolling stuff
    /// <summary>
    ///   Seeks the stream to the frame ASeekPos (used to scroll)
    /// </summary>
    function StreamSeek(AStream: TBitStream; ASeekPos: Cardinal): Boolean;
    /// <summary>
    ///   Highest number of frames the stream can hold
    /// </summary>
    function MaxNumberOfFrames(AStream: TBitStream): Integer;
    /// <summary>
    ///   Lowest number of frames the stream can hold
    /// </summary>
    function MinNumberOfFrames(AStream: TBitStream): Integer;

    /// <summary>
    ///   Milliseconds per frame, for time display
    /// </summary>
    function MSPerFrame: Single;  // milliseconds per frame, for time display
    /// <summary>
    ///   Total duration of the stream in milliseconds
    /// </summary>
    function TotalMS(AStream: TBitStream): Single;
  end;

implementation

{ THeader }

const
  BITRATES: array[TVersion, 0..2, 0..15] of Cardinal = (
    ((0 {free format}, 32000, 48000, 56000, 64000, 80000, 96000, 112000, 128000, 144000, 160000, 176000, 192000 ,224000, 256000, 0),
     (0 {free format}, 8000, 16000, 24000, 32000, 40000, 48000, 56000, 64000, 80000, 96000, 112000, 128000, 144000, 160000, 0),
     (0 {free format}, 8000, 16000, 24000, 32000, 40000, 48000, 56000, 64000, 80000, 96000, 112000, 128000, 144000, 160000, 0)),
    ((0 {free format}, 32000, 64000, 96000, 128000, 160000, 192000, 224000, 256000, 288000, 320000, 352000, 384000, 416000, 448000, 0),
     (0 {free format}, 32000, 48000, 56000, 64000, 80000, 96000, 112000, 128000, 160000, 192000, 224000, 256000, 320000, 384000, 0),
     (0 {free format}, 32000, 40000, 48000, 56000, 64000, 80000, 96000, 112000, 128000, 160000, 192000, 224000, 256000, 320000, 0))
    );

//==============================================================================
//
// THeader.Bitrate
//
//==============================================================================
function THeader.Bitrate: Cardinal;
begin
  result := BITRATES[FVersion, FLayer - 1, FBitrateIndex];
end;

//==============================================================================
// THeader.CalculateFrameSize
//
// calculates framesize in bytes excluding header size
//
//==============================================================================
function THeader.CalculateFrameSize: Cardinal;
var
  LVal1, LVal2: Cardinal;
begin
  if (FLayer = 1) then
  begin
    FFramesize := (12 * BITRATES[FVersion, 0, FBitrateIndex]) div FREQUENCIES[FVersion, FSampleFrequency];

    if (FPaddingBit <> 0) then
      inc(FFrameSize);

    FFrameSize := FFrameSize shl 2;  // one slot is 4 bytes long

    FNumSlots := 0;
  end
  else
  begin
    FFrameSize := (144 * BITRATES[FVersion, FLayer - 1, FBitrateIndex]) div FREQUENCIES[FVersion, FSampleFrequency];

    if (FVersion = MPEG2_LSF) then
      FFrameSize := FFrameSize shr 1;

    if (FPaddingBit <> 0) then
      inc(FFrameSize);

    // Layer III slots
    if FLayer = 3 then
    begin
      if FVersion = MPEG1 then
      begin
        if FMode = SingleChannel then
          LVal1 := 17
        else
          LVal1 := 32;

        if FProtectionBit <> 0 then
          LVal2 := 0
        else
          LVal2 := 2;

        FNumSlots := FFramesize - LVal1 - LVal2 - 4;  // header size
      end
      else
      begin  // MPEG-2 LSF
        if FMode = SingleChannel then
          LVal1 := 9
        else
          LVal1 := 17;

        if FProtectionBit <> 0 then
          LVal2 := 0
        else
          LVal2 := 2;

        FNumSlots := FFramesize - LVal1 - LVal2 - 4;  // header size
      end;
    end
    else
      FNumSlots := 0;
  end;

  dec(FFrameSize, 4);  // subtract header size

  result := FFrameSize;
end;

//==============================================================================
//
// THeader.Create
//
//==============================================================================
constructor THeader.Create;
begin
  FFrameSize := 0;
  FNumSlots := 0;
  FCRC := nil;
  FOffset := nil;
  FInitialSync := false;
end;

//==============================================================================
//
// THeader.Destroy
//
//==============================================================================
destructor THeader.Destroy;
begin
  if Assigned(FOffset) then
    FreeMem(FOffset);

  inherited;
end;

//==============================================================================
//
// THeader.GetChecksumOK
//
//==============================================================================
function THeader.GetChecksumOK: Boolean;
begin
  result := (FChecksum = FCRC.Checksum);
end;

//==============================================================================
//
// THeader.GetChecksums
//
//==============================================================================
function THeader.GetChecksums: Boolean;
begin
  result := (FProtectionBit = 0);
end;

//==============================================================================
//
// THeader.GetFrequency
//
//==============================================================================
function THeader.GetFrequency: Cardinal;
begin
  result := FREQUENCIES[FVersion, FSampleFrequency];
end;

//==============================================================================
//
// THeader.GetPadding
//
//==============================================================================
function THeader.GetPadding: Boolean;
begin
  result := (FPaddingBit <> 0);
end;

//==============================================================================
// THeader.MaxNumberOfFrames
//
// Returns the maximum number of frames in the stream
//
//==============================================================================
function THeader.MaxNumberOfFrames(AStream: TBitStream): Integer;
begin
  result := AStream.FileSize div (FFrameSize + 4 - FPaddingBit);
end;

//==============================================================================
// THeader.MinNumberOfFrames
//
// Returns the minimum number of frames in the stream
//
//==============================================================================
function THeader.MinNumberOfFrames(AStream: TBitStream): Integer;
begin
  result := AStream.FileSize div (FFrameSize + 5 - FPaddingBit);
end;

const
  MSPerFrameArray: array[0..2, TSampleFrequency] of Single = (
    (8.707483,  8.0, 12.0, 0),
    (26.12245, 24.0, 36.0, 0),
    (26.12245, 24.0, 36.0, 0));

//==============================================================================
//
// THeader.MSPerFrame
//
//==============================================================================
function THeader.MSPerFrame: Single;
begin
  result := MSperFrameArray[FLayer-1, FSampleFrequency];
end;

//==============================================================================
//
// THeader.ReadHeader
//
//==============================================================================
function THeader.ReadHeader(AStream: TBitStream; var ACRC: TCRC16): Boolean;
var
  LHeaderString, LChannelBitrate: Cardinal;
  LMax, LCf, LLf, LI: Integer;
begin
  result := false;
  if not FInitialSync then
  begin
    if not AStream.GetHeader(@LHeaderString, INITIAL_SYNC) then
      exit;

    FVersion := TVersion((LHeaderString shr 19) and 1);
    FSampleFrequency := TSampleFrequency((LHeaderString shr 10) and 3);
    if (FSampleFrequency = Unknown) then
    begin
      // report error - not supported header
      exit;
    end;

    AStream.SetSyncWord(LHeaderString and $FFF80CC0);

    FInitialSync := true;
  end
  else
  begin
    if not AStream.GetHeader(@LHeaderString, STRICT_SYNC) then
    begin
      exit;
    end;
  end;

  FLayer := 4 - (LHeaderString shr 17) and 3;
  FProtectionBit := (LHeaderString shr 16) and 1;
  FBitrateIndex := (LHeaderString shr 12) and $F;
  FPaddingBit := (LHeaderString shr 9) and 1;
  FMode := TMode((LHeaderString shr 6) and 3);
  FModeExtension := (LHeaderString shr 4) and 3;

  if FMode = JointStereo then
    FIntensityStereoBound := (FModeExtension shl 2) + 4
  else
    FIntensityStereoBound := 0;  // should never be used

  FCopyright := ((LHeaderString shr 3) and 1 <> 0);
  FOriginal := ((LHeaderString shr 2) and 1 <> 0);

  // calculate number of subbands:
  if FLayer = 1 then
    FNumberOfSubbands := 32
  else
  begin
    LChannelBitrate := FBitrateIndex;

    // calculate bitrate per channel:
    if FMode <> SingleChannel then
      if LChannelBitrate = 4 then
        LChannelBitrate := 1
      else
        dec(LChannelBitrate, 4);

    if (LChannelBitrate = 1) or (LChannelBitrate = 2) then
    begin
      if FSampleFrequency = ThirtyTwo then
        FNumberOfSubbands := 12
      else
        FNumberOfSubbands := 8;
    end
    else
    begin
      if (FSampleFrequency = FourtyEight) or ((LChannelBitrate >= 3) and (LChannelBitrate <= 5)) then
        FNumberOfSubbands := 27
      else
        FNumberOfSubbands := 30;
    end;
  end;

  if (FIntensityStereoBound > FNumberOfSubbands) then
    FIntensityStereoBound := FNumberOfSubbands;

  // calculate framesize and nSlots
  CalculateFrameSize;

  // read framedata:
  if not AStream.ReadFrame(FFrameSize) then
  begin
    exit;
  end;

  if FProtectionBit = 0 then
  begin
    // frame contains a crc checksum
    FChecksum := AStream.GetBits(16);
    if not Assigned(FCRC) then
      FCRC := TCRC16.Create;

    FCRC.AddBits(LHeaderString, 16);
    ACRC := FCRC;
  end
  else
    ACRC := nil;

{$IFDEF SEEK_STOP}
  if FSampleFrequency = FourtyFourPointOne then
  begin
    if not Assigned(FOffset) then
    begin
      LMax := MaxNumberOfFrames(AStream);
      GetMem(FOffset, LMax * sizeof(Cardinal));

      for LI := 0 to LMax - 1 do
        FOffset[LI] := 0;
    end;

    LCf := AStream.CurrentFrame;
    LLf := AStream.LastFrame;
    if (LCf > 0) and (LCf = LLf) then
      FOffset[LCf] := FOffset[LCf - 1] + FPaddingBit
    else
      FOffset[0] := FPaddingBit;
  end;
{$ENDIF}

  result := true;
end;

//==============================================================================
// THeader.StreamSeek
//
// Stream searching routines
//
//==============================================================================
function THeader.StreamSeek(AStream: TBitStream;
  ASeekPos: Cardinal): Boolean;
begin
  if FSampleFrequency = FourtyFourPointOne then
    result := AStream.SeekPad(ASeekPos, FFrameSize - FPaddingBit, TObject(Self), FOffset)
  else
    result := AStream.Seek(ASeekPos, FFrameSize);
end;

//==============================================================================
//
// THeader.TotalMS
//
//==============================================================================
function THeader.TotalMS(AStream: TBitStream): Single;
begin
  result := MaxNumberOfFrames(AStream) * MSPerFrame;
end;

end.
