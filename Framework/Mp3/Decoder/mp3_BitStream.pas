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
 *  File:     $RCSfile: BitStream.pas,v $
 *  Revision: $Revision: 1.1.1.1 $
 *  Version : $Id: BitStream.pas,v 1.1.1.1 2002/04/21 12:57:16 fobmagog Exp $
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
{$DEFINE DAMN_INTEL_BYTE_ORDER}
unit mp3_BitStream;

{$I Mp3Codegen.inc}

interface

uses
  System.SysUtils,
  mp3_Source,
  mp3_BitReserve;

type
  TSyncMode = (INITIAL_SYNC, STRICT_SYNC);

const
  BUFFERINTSIZE = 433;
  // max. 1730 bytes per frame: 144 * 384kbit/s / 32000 Hz + 2 Bytes CRC

type
  // Class to extract bitstrings from files:
  TBitStream = class
  strict private
    class function SwapInt32(AValue: Cardinal): Cardinal; static;
  private
    FStream: TMp3Source;

    FBuffer: array[0..BUFFERINTSIZE - 1] of Cardinal;
    FFrameSize: Cardinal;     // number of valid bytes in buffer
    FWordPointer: PCardinal;  // position of next unsigned int for get_bits()
    FBitIndex: Cardinal;      // number (0-31, from MSB to LSB) of next bit for get_bits()
    FSyncWord: Cardinal;
    FSingleChMode: Boolean;
    FCurrentFrameNumber: Integer;
    FLastFrameNumber: Integer;

  public
    NonSeekable: Boolean;
    StreamHandle: Pointer;
    PlayerObj: Pointer;

    /// <summary>
    ///   Number of the current frame, -1 before the first one
    /// </summary>
    property CurrentFrame: Integer read FCurrentFrameNumber;
    /// <summary>
    ///   Highest frame number read so far
    /// </summary>
    property LastFrame: Integer read FLastFrameNumber;

    /// <summary>
    ///   Creates the bit stream over AStream, which the caller keeps and frees
    /// </summary>
    constructor Create(AStream: TMp3Source);
    destructor Destroy; override;

    /// <summary>
    ///   Goes back to the beginning of the stream
    /// </summary>
    function Restart: Boolean;
    /// <summary>
    ///   Reads the next 32 bit frame header; False at the end of the stream
    /// </summary>
    function GetHeader(AHeaderString: PCardinal; ASyncMode: TSyncMode): Boolean;
    /// <summary>
    ///   Fills the buffer with the data of a frame; False at the end of the stream
    /// </summary>
    function ReadFrame(AByteSize: Cardinal): Boolean;
    /// <summary>
    ///   Reads ANumberOfBits (1..16) from the buffer into the lower bits of an unsigned integer;
    ///   the LSB holds the latest bit read
    /// </summary>
    function GetBits(ANumberOfBits: Cardinal): Cardinal;
    /// <summary>
    ///   Same as GetBits, but the bits are returned as the pattern of a Single
    /// </summary>
    function GetBitsFloat(ANumberOfBits: Cardinal): Single;
    /// <summary>
    ///   Sets the word the header is synchronized to, in big-endian byte order
    /// </summary>
    procedure SetSyncWord(ASyncWord: Cardinal);
    /// <summary>
    ///   Size in bytes of the input stream
    /// </summary>
    function FileSize: Cardinal;

    // Stream searching routines (Jeff Tsay)
    /// <summary>
    ///   Seeks to the frame AFrame (stream searching routines by Jeff Tsay)
    /// </summary>
    function Seek(AFrame: Integer; AFrameSize: Integer): Boolean;
    /// <summary>
    ///   Seeks to a frame of the padded 44.1 or 22.05 kHz files
    /// </summary>
    function SeekPad(AFrame: Integer; AFrameSize: Integer; var AHeader: TObject{THeader};
      AOffset: PCardinalArray): Boolean;
  end;

implementation

uses
  mp3_CRC, mp3_Header;

//==============================================================================
//
// SwapInt32
//
//==============================================================================
class function TBitStream.SwapInt32(AValue: Cardinal): Cardinal;
begin
  result := (AValue shl 24) or ((AValue shl 8) and $00ff0000) or
            ((AValue shr 8) and $0000ff00) or (AValue shr 24);
end;

{ TBitStream }

//==============================================================================
//
// TBitStream.Create
//
//==============================================================================
constructor TBitStream.Create(AStream: TMp3Source);
begin
  FStream := AStream;

  Restart;
  NonSeekable := false;
end;

//==============================================================================
//
// TBitStream.Destroy
//
//==============================================================================
destructor TBitStream.Destroy;
begin
//  FStream.Free;

  inherited Destroy;
end;

//==============================================================================
//
// TBitStream.FileSize
//
//==============================================================================
function TBitStream.FileSize: Cardinal;
begin
  result := FStream.Size;
end;

const
  BitMask: array[0..17] of Cardinal = (
    0,  // dummy
    $00000001, $00000003, $00000007, $0000000F,
    $0000001F, $0000003F, $0000007F, $000000FF,
    $000001FF, $000003FF, $000007FF, $00000FFF,
    $00001FFF, $00003FFF, $00007FFF, $0000FFFF,
    $0001FFFF);

//==============================================================================
//
// TBitStream.GetBits
//
//==============================================================================
function TBitStream.GetBits(ANumberOfBits: Cardinal): Cardinal;
var
  LReturnValue: Cardinal;
  LSum: Cardinal;
begin
  LSum := FBitIndex + ANumberOfBits;

  if LSum <= 32 then
  begin
    // all bits contained in *wordpointer
    result := (FWordPointer^ shr (32 - LSum)) and BitMask[ANumberOfBits];
    inc(FBitIndex, ANumberOfBits);
    if FBitIndex = 32 then
    begin
      FBitIndex := 0;
      inc(FWordPointer);
    end;

    exit;
  end;

{$IFDEF DAMN_INTEL_BYTE_ORDER}
  PWord(@PByteArray(@LReturnValue)[2])^ := PWord(FWordPointer)^;
  inc(FWordPointer);
  PWord(@LReturnValue)^ := PWord(@PByteArray(FWordPointer)[2])^;
{$ELSE}
  PWord(@LReturnValue)^ := PWord(@PByteArray(FWordPointer)[2])^;
  inc(FWordPointer);
  PWord(@PByteArray(@LReturnValue)[2])^ := PWord(FWordPointer)^;
{$ENDIF}

  LReturnValue := LReturnValue shr (48 - LSum);  // returnvalue >>= 16 - (number_of_bits - (32 - bitindex))
  result := LReturnValue and BitMask[ANumberOfBits];
  FBitIndex := LSum - 32;
end;

//==============================================================================
//
// TBitStream.GetBitsFloat
//
//==============================================================================
function TBitStream.GetBitsFloat(ANumberOfBits: Cardinal): Single;
begin
  PCardinal(@result)^ := GetBits(ANumberOfBits);
end;

//==============================================================================
//
// TBitStream.GetHeader
//
//==============================================================================
function TBitStream.GetHeader(AHeaderString: PCardinal;
  ASyncMode: TSyncMode): Boolean;
var
  LSync: Boolean;
  LNumRead: Integer;
begin
  repeat
    // Read 4 bytes from the file, placing the number of bytes actually
    // read in numread
    LNumRead := FStream.Read(AHeaderString^, 4);
    result := LNumRead = 4;
    if not result then
      exit;

    if ASyncMode = INITIAL_SYNC then
      LSync := ((AHeaderString^ and $0000F0FF) = $0000F0FF)
    else
      LSync := ((AHeaderString^ and $000CF8FF) = FSyncWord) and
              (((AHeaderString^ and $C0000000) = $C0000000) = FSingleChMode);

    if not LSync then
      // rewind 3 bytes in the file so we can try to sync again, if
      // successful set result to TRUE
      FStream.Seek(-3, sFromCurrent);
  until LSync or (not result);

  if not result then
    exit;

{$IFDEF DAMN_INTEL_BYTE_ORDER}
  AHeaderString^ := SwapInt32(AHeaderString^);
{$ENDIF}

  inc(FCurrentFrameNumber);

{$IFDEF SEEK_STOP}
  if FLastFrameNumber < FCurrentFrameNumber then
    FLastFrameNumber := FCurrentFrameNumber;
{$ENDIF}

  result := true;
end;

//==============================================================================
//
// TBitStream.ReadFrame
//
//==============================================================================
function TBitStream.ReadFrame(AByteSize: Cardinal): Boolean;
var LNumRead: Integer;
{$IFDEF DAMN_INTEL_BYTE_ORDER}
    LWordP: PCardinal;
{$ENDIF}
begin
  // read bytesize bytes from the file, placing the number of bytes
  // actually read in numread and setting result to TRUE if
  // successful
  LNumRead := FStream.Read(FBuffer, AByteSize);

  FWordPointer := @FBuffer;
  FBitIndex := 0;
  FFrameSize := AByteSize;

{$IFDEF DAMN_INTEL_BYTE_ORDER}
  LWordP := @FBuffer[(AByteSize - 1) shr 2];
  while NativeUInt(LWordP) >= NativeUInt(@FBuffer) do
  begin
    LWordP^ := SwapInt32(LWordP^);
    dec(LWordP);
  end;
{$ENDIF}

  result := Cardinal(LNumRead) = FFrameSize;
end;

//==============================================================================
//
// TBitStream.Restart
//
//==============================================================================
function TBitStream.Restart: Boolean;
begin
  FStream.Seek(0, sFromBeginning);
  FWordPointer := @FBuffer;
  FBitIndex := 0;

  // Seeking variables
  FCurrentFrameNumber := -1;
  FLastFrameNumber := -1;
  result := true;
end;

//==============================================================================
//
// TBitStream.Seek
//
//==============================================================================
function TBitStream.Seek(AFrame, AFrameSize: Integer): Boolean;
begin
  FCurrentFrameNumber := AFrame - 1;
  if NonSeekable then
  begin
    result := false;
    exit;
  end;

  FStream.Seek(AFrame * (AFrameSize + 4), sFromBeginning);
  result := true;
end;

//==============================================================================
//
// TBitStream.SeekPad
//
//==============================================================================
function TBitStream.SeekPad(AFrame, AFrameSize: Integer;
  var AHeader: TObject; AOffset: PCardinalArray): Boolean;
var
  LCRC: TCRC16;
  LTotalFrameSize: Integer;
  LDiff: Integer;
begin
  // base_frame_size is the frame size _without_ padding.
  if NonSeekable then
  begin
    result := false;
    exit;
  end;

  LCRC := nil;

  LTotalFrameSize := AFrameSize + 4;

  if FLastFrameNumber < AFrame then
  begin
    if FLastFrameNumber >= 0 then
      LDiff := AOffset[FLastFrameNumber]
    else
      LDiff := 0;

    // set the file pointer to ((last_frame_number+1) * total_frame_size)
    // bytes after the beginning of the file
    FStream.Seek((FLastFrameNumber + 1) * LTotalFrameSize + LDiff, sFromBeginning);
    FCurrentFrameNumber := FLastFrameNumber;

    repeat
      if not THeader(AHeader).ReadHeader(Self, LCRC) then
      begin
        result := false;
        exit;
      end;
    until (FLastFrameNumber >= AFrame);

    result := true;
  end
  else
  begin
    if (AFrame > 0) then
      LDiff := AOffset[AFrame - 1]
    else
      LDiff := 0;

    // set the file pointer to (frame * total_frame_size  + diff) bytes
    // after the beginning of the file
    FStream.Seek(AFrame * LTotalFrameSize + LDiff, sFrombeginning);
    FCurrentFrameNumber := AFrame - 1;
    result := THeader(AHeader).ReadHeader(Self, LCRC);
  end;

  if Assigned(LCRC) then
    FreeAndNil(LCRC);
end;

//==============================================================================
//
// TBitStream.SetSyncWord
//
//==============================================================================
procedure TBitStream.SetSyncWord(ASyncWord: Cardinal);
begin
{$IFDEF DAMN_INTEL_BYTE_ORDER}
  FSyncWord := SwapInt32(ASyncWord and $FFFFFF3F);
{$ELSE}
  FSyncWord := ASyncWord and $FFFFFF3F;
{$ENDIF}

  FSingleChMode := ((ASyncWord and $000000C0) = $000000C0);
end;

end.
