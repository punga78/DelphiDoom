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
 *  File:     $RCSfile: BitReserve.pas,v $
 *  Revision: $Revision: 1.1.1.1 $
 *  Version : $Id: BitReserve.pas,v 1.1.1.1 2002/04/21 12:57:16 fobmagog Exp $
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
unit mp3_BitReserve;

{$I Mp3Codegen.inc}

interface

const
  BUFSIZE = 4096;

type
  PCardinalArray = ^TCardinalArray;
  TCardinalArray = array[0..1024*1024*32] of Cardinal;

  TBitReserve = class
  private
    FOffset, FTotbit, FBufByteIdx: Cardinal;
    FBuf: PCardinalArray;
    FBufBitIdx: Cardinal;
    FPutMask: PCardinalArray;

  public
    /// <summary>
    ///   Number of bits read from the reservoir
    /// </summary>
    property hsstell: Cardinal read FTotBit;

    /// <summary>
    ///   Creates an empty bit reservoir
    /// </summary>
    constructor Create;
    destructor Destroy; override;

    /// <summary>
    ///   Reads AN bits
    /// </summary>
    function hgetbits(AN: Cardinal): Cardinal;
    /// <summary>
    ///   Reads one bit
    /// </summary>
    function hget1bit: Cardinal;
    /// <summary>
    ///   Writes one byte into the reservoir
    /// </summary>
    procedure hputbuf(AVal: Cardinal);

    /// <summary>
    ///   Steps back by AN bits
    /// </summary>
    procedure rewindNbits(AN: Cardinal);
    /// <summary>
    ///   Steps back by AN bytes
    /// </summary>
    procedure rewindNbytes(AN: Cardinal);
  end;

implementation

{ TBitReserve }

//==============================================================================
//
// TBitReserve.Create
//
//==============================================================================
constructor TBitReserve.Create;
var LShiftedOne, LI: Cardinal;
begin
  inherited Create;

  LShiftedOne := 1;
  FOffset := 0;
  FTotbit := 0;
  FBufByteIdx := 0;
  // zeroed: the Huffman reader may go a few bits past the data of a granule, into bytes not
  // written yet (the old GetMem gave there what the heap had)
  FBuf := AllocMem(BUFSIZE * SizeOf(Cardinal));
  FBufBitIdx := 8;
  GetMem(FPutMask, 32 * SizeOf(Cardinal));

  FPutMask[0] := 0;
  for LI := 1 to 31 do
  begin
    FPutMask[LI] := FPutMask[LI-1] + LShiftedOne;
    LShiftedOne := LShiftedOne shl 1;
  end;
end;

//==============================================================================
//
// TBitReserve.Destroy
//
//==============================================================================
destructor TBitReserve.Destroy;
begin
  FreeMem(FPutMask);
  FreeMem(FBuf);

  inherited Destroy;
end;

//==============================================================================
// TBitReserve.hget1bit
//
// read 1 bit from the bit stream
//
//==============================================================================
function TBitReserve.hget1bit: Cardinal;
var LVal: Cardinal;
begin
  inc(FTotbit);

  if FBufBitIdx = 0 then
  begin
    FBufBitIdx := 8;
    inc(FBufByteIdx);
  end;

  // BUFSIZE = 4096 = 2^12, so
  // buf_byte_idx%BUFSIZE == buf_byte_idx & 0xfff
  LVal := FBuf[FBufByteIdx and $fff] and FPutMask[FBufBitIdx];
  dec(FBufBitIdx);
  result := LVal shr FBufBitIdx;
end;

//==============================================================================
// TBitReserve.hgetbits
//
// read N bits from the bit stream
//
//==============================================================================
function TBitReserve.hgetbits(AN: Cardinal): Cardinal;
var LVal: Cardinal;
    LJ, LK, LTmp: Cardinal;
begin
  inc(FTotbit, AN);

  LVal := 0;
  LJ := AN;

  while LJ > 0 do
  begin
    if FBufBitIdx = 0 then
    begin
      FBufBitIdx := 8;
      inc(FBufByteIdx);
    end;

    if (LJ < FBufBitIdx) then
      LK := LJ
    else
      LK := FBufBitIdx;

    // BUFSIZE = 4096 = 2^12, so
    // buf_byte_idx%BUFSIZE == buf_byte_idx & 0xfff
    LTmp := FBuf[FBufByteIdx and $fff] and FPutMask[FBufBitIdx];
    dec(FBufBitIdx, LK);
    LTmp := LTmp shr FBufBitIdx;
    dec(LJ, LK);
    LVal := LVal or (LTmp shl LJ);
  end;

  result := LVal;
end;

//==============================================================================
// TBitReserve.hputbuf
//
// write 8 bits into the bit stream
//
//==============================================================================
procedure TBitReserve.hputbuf(AVal: Cardinal);
begin
  FBuf[FOffset] := AVal;
  FOffset := (FOffset + 1) and $fff;
end;

//==============================================================================
//
// TBitReserve.rewindNbits
//
//==============================================================================
procedure TBitReserve.rewindNbits(AN: Cardinal);
begin
  dec(FTotBit, AN);
  inc(FBufBitIdx, AN);

  while FBufBitIdx >= 8 do
  begin
    dec(FBufBitIdx, 8);
    dec(FBufByteIdx);
  end;
end;

//==============================================================================
//
// TBitReserve.rewindNbytes
//
//==============================================================================
procedure TBitReserve.rewindNbytes(AN: Cardinal);
begin
  dec(FTotBit, (AN shl 3));
  dec(FBufByteIdx, AN);
end;

end.
