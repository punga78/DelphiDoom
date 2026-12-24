//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 2004-2019 by Jim Valavanis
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
 *  File:     $RCSfile: Layer3.pas,v $
 *  Revision: $Revision: 1.1.1.1 $
 *  Version : $Id: Layer3.pas,v 1.1.1.1 2002/04/21 12:57:21 fobmagog Exp $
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
unit mp3_Layer3;

{$I Mp3Codegen.inc}

interface

uses
  mp3_Shared, mp3_BitReserve, mp3_BitStream, mp3_Header, mp3_OBuffer, mp3_SynthFilter, mp3_L3Type;

const
  SSLIMIT = 18;
  SBLIMIT = 32;

  // Size of the table of whole numbers raised to 4/3 power.
  // This may be adjusted for performance without any problems.
  POW_TABLE_LIMIT = 512;

type
  PSArray = ^TSArray;
  TSArray = array[0..SBLIMIT - 1, 0..SSLIMIT - 1] of Single;

  TLayerIII_Decoder = class
  private
    FRO: array[0..1] of TSArray;
    FLR: array[0..1] of TSArray;
    FIS_1D: array[0..(SBLIMIT * SSLIMIT) - 1] of Integer;
    FOut_1D: array[0..(SBLIMIT * SSLIMIT) - 1] of Single;
    FPrevBlock: array[0..1, 0..(SBLIMIT * SSLIMIT) - 1] of Single;
    FK: array[0..1, 0..(SBLIMIT * SSLIMIT) - 1] of Single;
    FNonZero: array[0..1] of Integer;

    FStream: TBitStream;
    FHeader: THeader;
    FFilter1, FFilter2: TSynthesisFilter;
    FBuffer: TOBuffer;
    FWhichChannels: TChannels;
    FBR: TBitReserve;
    FSI: PIIISideInfo;
    FScaleFac: TIIIScaleFac;

    FMaxGr: Cardinal;
    FFrameStart: Integer;
    FPart2Start: Cardinal;
    FChannels: Cardinal;
    FFirstChannel: Cardinal;
    FLastChannel: Cardinal;
    FSFreq: Cardinal;

    // scratch of the scale factors of the LSF frames, shared by GetLSFScaleData and GetLSFScaleFactors
    class var FScaleFacBuffer: array[0..53] of Cardinal;

    function GetSideInfo: Boolean;
    procedure GetScaleFactors(ACh: Cardinal; AGr: Cardinal);
    procedure GetLSFScaleData(ACh: Cardinal; AGr: Cardinal);
    procedure GetLSFScaleFactors(ACh: Cardinal; AGr: Cardinal);
    procedure HuffmanDecode(ACh: Cardinal; AGr: Cardinal);
    procedure IStereoKValues(AIsPos: Cardinal; AIOType: Cardinal; AI: Cardinal);
    procedure DequantizeSample(var AXr: TSArray; ACh: Cardinal; AGr: Cardinal);
    procedure Reorder(AXr: PSArray; ACh: Cardinal; AGr: Cardinal);
    procedure Stereo(AGr: Cardinal);
    procedure Antialias(ACh: Cardinal; AGr: Cardinal);
    procedure Hybrid(ACh: Cardinal; AGr: Cardinal);
    procedure DoDownmix;
    procedure CreateBitReserve;

  public
    /// <summary>
    ///   Creates the layer III decoder over the given stream, header, filters and output buffer
    /// </summary>
    constructor Create(AStream: TBitStream; AHeader: THeader; AFilterA, AFilterB: TSynthesisFilter;
                       ABuffer: TOBuffer; AWhichCh: TChannels);
    destructor Destroy; override;

    /// <summary>
    ///   Notifies the decoder that a seek is being made
    /// </summary>
    procedure SeekNotify;

    /// <summary>
    ///   Decodes one frame, filling the buffer with the output samples
    /// </summary>
    procedure Decode;
  end;

implementation

uses
  System.SysUtils,
  Winapi.Windows,
  mp3_Huffman,
  Math,
  mp3_InvMDT,
  mp3_L3Tables;

const
  SCannotCreateBitReserve = 'TLayerIII_Decoder.CreateBitReserve(): Can not create FBR';

{ TLayerIII_Decoder }

//==============================================================================
//
// TLayerIII_Decoder.Antialias
//
//==============================================================================
procedure TLayerIII_Decoder.Antialias(ACh, AGr: Cardinal);
var LSs, LSb18, LSb18lim: Cardinal;
    LGrInfo: PGRInfo;
    LBu, LBd: Single;
    LSrcIdx1, LSrcIdx2: Integer;
begin
  LGrInfo := @FSI.ch[ACh].gr[AGr];

  // 31 alias-reduction operations between each pair of sub-bands
  // with 8 butterflies between each pair
  if (LGrInfo.window_switching_flag <> 0) and (LGrInfo.block_type = 2) and (LGrInfo.mixed_block_flag = 0) then
    exit;

  if (LGrInfo.window_switching_flag <> 0) and (LGrInfo.mixed_block_flag <> 0) and (LGrInfo.block_type = 2) then
    LSb18lim := 18
  else
    LSb18lim := 558;

  LSb18 := 0;
  while LSb18 < LSb18lim do
  begin
    for LSs := 0 to 7 do
    begin
      LSrcIdx1 := LSb18 + 17 - LSs;
      LSrcIdx2 := LSb18 + 18 + LSs;
      LBu := FOut_1D[LSrcIdx1];
      LBd := FOut_1D[LSrcIdx2];
      FOut_1D[LSrcIdx1] := (LBu * cs[LSs]) - (LBd * ca[LSs]);
      FOut_1D[LSrcIdx2] := (LBd * cs[LSs]) + (LBu * ca[LSs]);
    end;

    inc(LSb18, 18);
  end;
end;

//==============================================================================
//
// TLayerIII_Decoder.Create
//
//==============================================================================
constructor TLayerIII_Decoder.Create(AStream: TBitStream; AHeader: THeader;
  AFilterA, AFilterB: TSynthesisFilter; ABuffer: TOBuffer;
  AWhichCh: TChannels);
begin
  FStream := AStream;
  FHeader := AHeader;
  FFilter1 := AFilterA;
  FFilter2 := AFilterB;
  FBuffer := ABuffer;
  FWhichChannels := AWhichCh;

  FFrameStart := 0;
  if (FHeader.Mode = SingleChannel) then
    FChannels := 1
  else
    FChannels := 2;

  if (FHeader.Version = MPEG1) then
    FMaxGr := 2
  else
    FMaxGr := 1;

  FSFreq := Cardinal(FHeader.SampleFrequency);//FHeader.Frequency;
  if FHeader.Version = MPEG1 then
    FSFreq := FSFreq + 3;

  if FChannels = 2 then
  begin
    case FWhichChannels of
      Left,
      Downmix:
        begin
          FFirstChannel := 0;
          FLastChannel := 0;
        end;

      Right:
        begin
          FFirstChannel := 1;
          FLastChannel := 1;
        end;

      Both:
        begin
          FFirstChannel := 0;
          FLastChannel := 1;
        end;

      else
        begin
          FFirstChannel := 0;
          FLastChannel := 1;
        end;
    end;
  end
  else
  begin
    FFirstChannel := 0;
    FLastChannel := 0;
  end;

  FillChar(FPrevBlock, Sizeof(FPrevBlock), 0);
  FNonZero[0] := 576;
  FNonZero[1] := 576;

  CreateBitReserve;
  GetMem(FSI, Sizeof(TIIISideInfo));
end;

//==============================================================================
//
// TLayerIII_Decoder.CreateBitReserve
//
//==============================================================================
procedure TLayerIII_Decoder.CreateBitReserve;
var
  LCnt: integer;
  LDone: boolean;
begin
  LCnt := 0;
  LDone := True;
  repeat
    try
      FBR := TBitReserve.Create;
    except
      Sleep(100);
      inc(LCnt);
      LDone := false;
    end;
  until LDone or (LCnt > 32);
  if not LDone then
    raise Exception.Create(SCannotCreateBitReserve);
end;

//==============================================================================
//
// TLayerIII_Decoder.Decode
//
//==============================================================================
procedure TLayerIII_Decoder.Decode;
var
  LNSlots: Cardinal;
  LFlushMain, LCh, LSs, LSb, LSb18: Cardinal;
  LMainDataEnd: Integer;
  LBytesToDiscard: Integer;
  LI, LGr: Cardinal;
begin
  LNSlots := FHeader.Slots;
  GetSideInfo;

  for LI := 0 to LNSlots - 1 do
    FBR.hputbuf(FStream.GetBits(8));

  LMainDataEnd := FBR.hsstell shr 3;  // of previous frame

  LFlushMain := FBR.hsstell and 7;
  if LFlushMain <> 0 then
  begin
    FBR.hgetbits(8 - LFlushMain);
    inc(LMainDataEnd);
  end;

  LBytesToDiscard := FFrameStart - LMainDataEnd - FSI.main_data_begin;
  inc(FFrameStart, LNSlots);

  if LBytesToDiscard < 0 then
    exit;

  if LMainDataEnd > 4096 then
  begin
    dec(FFrameStart, 4096);
    FBR.rewindNbytes(4096);
  end;

  while LBytesToDiscard > 0 do
  begin
    FBR.hgetbits(8);
    dec(LBytesToDiscard);
  end;

  for LGr := 0 to FMaxGr - 1 do
  begin
    for LCh := 0 to FChannels - 1 do
    begin
      FPart2Start := FBR.hsstell;

      if FHeader.version = MPEG1 then
        GetScaleFactors(LCh, LGr)
      else  // MPEG-2 LSF
        GetLSFScaleFactors(LCh, LGr);

      HuffmanDecode(LCh, LGr);
      DequantizeSample(FRO[LCh], LCh, LGr);
    end;

    Stereo(LGr);

    if (FWhichChannels = Downmix) and (FChannels > 1) then
      DoDownmix;

    for LCh := FFirstChannel to FLastChannel do
    begin
      Reorder(@FLR[LCh], LCh, LGr);
      Antialias(LCh, LGr);
      Hybrid(LCh, LGr);

      LSb18 := 18;
      while LSb18 < 576 do
      begin  // Frequency inversion
        LSs := 1;
        while LSs < SSLIMIT do
        begin
          FOut_1D[LSb18 + LSs] := -FOut_1D[LSb18 + LSs];
          inc(LSs, 2);
        end;

        inc(LSb18, 36);
      end;

      if (LCh = 0) or (FWhichChannels = Right) then
      begin
        for LSs := 0 to SSLIMIT - 1 do
        begin  // Polyphase synthesis
          LSb := 0;
          LSb18 := 0;
          while LSb18 < 576 do
          begin
            FFilter1.InputSample(FOut_1D[LSb18 + LSs], LSb);
            inc(LSb18, 18);
            inc(LSb);
          end;

          FFilter1.CalculatePCMSamples(FBuffer);
        end;
      end
      else
      begin
        for LSs := 0 to SSLIMIT - 1 do
        begin  // Polyphase synthesis
          LSb := 0;
          LSb18 := 0;
          while LSb18 < 576 do
          begin
            FFilter2.InputSample(FOut_1D[LSb18 + LSs], LSb);
            inc(LSb18, 18);
            inc(LSb);
          end;

          FFilter2.CalculatePCMSamples(FBuffer);
        end;
      end;
    end;
  end;

  FBuffer.WriteBuffer;
end;

//==============================================================================
//
// TLayerIII_Decoder.DequantizeSample
//
//==============================================================================
procedure TLayerIII_Decoder.DequantizeSample(var AXr: TSArray; ACh,
  AGr: Cardinal);
var
  LGrInfo: PGRInfo;
  LCb: Integer;
  LJ, LNextCbBoundary, LCbBegin, LCbWidth: Integer;
  LIndex, LTIndex: integer;
  LGGain: Single;
  LXr1d: PSingleArray;
  LAbv, LIdx: Cardinal;
  LMixedLongBands: Integer;
begin
  LGrInfo := @FSI.ch[ACh].gr[AGr];
  LCb := 0;
  LIndex := 0;
  LCbBegin := 0;
  LCbWidth := 0;
  LXr1d := @AXr[0, 0];
  // The long part of a mixed block is the first 36 lines: 8 long bands in MPEG-1, 6 in MPEG-2.
  // The old code took 8 for both, so a mixed block of MPEG-2 never reached its short part and
  // divided by a band of width 0
  if FHeader.Version = MPEG1 then
    LMixedLongBands := 8
  else
    LMixedLongBands := 6;

  // choose correct scalefactor band per block type, initalize boundary
  if (LGrInfo.window_switching_flag <> 0) and (LGrInfo.block_type = 2) then
  begin
    if LGrInfo.mixed_block_flag <> 0 then
      LNextCbBoundary := sfBandIndex[FSFreq].l[1]  // LONG blocks: 0,1,3
    else
    begin
      LCbWidth := sfBandIndex[FSFreq].s[1];
      LNextCbBoundary := (LCbWidth shl 2) - LCbWidth;
      LCbBegin := 0;
    end;
  end
  else
    LNextCbBoundary := sfBandIndex[FSFreq].l[1];  // LONG blocks: 0,1,3

  // Compute overall (global) scaling.
  LGGain := Power(2.0, (0.25 * (LGrInfo.global_gain - 210.0)));

  for LJ := 0 to FNonZero[ACh] - 1 do
  begin
    if FIS_1D[LJ] = 0 then
      LXr1d[LJ] := 0.0
    else
    begin
      LAbv := FIS_1D[LJ];
      if FIS_1D[LJ] > 0 then
        LXr1d[LJ] := LGGain * t_43[LAbv]
      else
      begin
        // -abv on a Cardinal wraps in 32 bit and goes negative in 64 bit: negate the Integer instead
        LAbv := Cardinal(-FIS_1D[LJ]);
        LXr1d[LJ] := -LGGain * t_43[LAbv];
      end;
    end;
  end;

  // apply formula per block type
  for LJ := 0 to FNonZero[ACh] - 1 do
  begin
    if LIndex = LNextCbBoundary then
    begin  // Adjust critical band boundary
      if (LGrInfo.window_switching_flag <> 0) and (LGrInfo.block_type = 2) then
      begin
        if LGrInfo.mixed_block_flag <> 0 then
        begin
          if LIndex = sfBandIndex[FSFreq].l[LMixedLongBands] then
          begin
            LNextCbBoundary := sfBandIndex[FSFreq].s[4];
            LNextCbBoundary := (LNextCbBoundary shl 2) - LNextCbBoundary;
            LCb := 3;
            LCbWidth := sfBandIndex[FSFreq].s[4] - sfBandIndex[FSFreq].s[3];
            LCbBegin := sfBandIndex[FSFreq].s[3];
            LCbBegin := (LCbBegin shl 2) - LCbBegin;
          end
          else if LIndex < sfBandIndex[FSFreq].l[LMixedLongBands] then
          begin
            inc(LCb);
            LNextCbBoundary := sfBandIndex[FSFreq].l[LCb + 1];
          end
          else
          begin
            inc(LCb);
            LNextCbBoundary := sfBandIndex[FSFreq].s[LCb + 1];
            LNextCbBoundary := (LNextCbBoundary shl 2) - LNextCbBoundary;
            LCbBegin := sfBandIndex[FSFreq].s[LCb];
            LCbWidth := sfBandIndex[FSFreq].s[LCb + 1] - LCbBegin;
            LCbBegin := (LCbBegin shl 2) - LCbBegin;
          end;
        end
        else
        begin
          inc(LCb);
          LNextCbBoundary := sfBandIndex[FSFreq].s[LCb + 1];
          LNextCbBoundary := (LNextCbBoundary shl 2) - LNextCbBoundary;
          LCbBegin := sfBandIndex[FSFreq].s[LCb];
          LCbWidth := sfBandIndex[FSFreq].s[LCb+1] - LCbBegin;
          LCbBegin := (LCbBegin shl 2) - LCbBegin;
        end;
      end
      else
      begin  // long blocks
        inc(LCb);
        LNextCbBoundary := sfBandIndex[FSFreq].l[LCb+1];
      end;
    end;

    // Do long/short dependent scaling operations
    if (LGrInfo.window_switching_flag <> 0) and (((LGrInfo.block_type = 2) and (LGrInfo.mixed_block_flag = 0)) or
       ((LGrInfo.block_type = 2) and (LGrInfo.mixed_block_flag <> 0) and (LJ >= 36))) then
    begin
      LTIndex := (LIndex - LCbBegin) div LCbWidth;
(*            xr[sb][ss] *= pow(2.0, ((-2.0 * gr_info->subblock_gain[t_index])
                                    -(0.5 * (1.0 + gr_info->scalefac_scale)
                                      * scalefac[ch].s[t_index][cb]))); *)
      LIdx := FScaleFac[ACh].s[LTIndex][LCb] shl LGrInfo.scalefac_scale;
      LIdx := LIdx + (LGrInfo.subblock_gain[LTIndex] shl 2);
      LXr1d[LJ] := LXr1d[LJ] * two_to_negative_half_pow[LIdx];
    end
    else
    begin  // LONG block types 0,1,3 & 1st 2 subbands of switched blocks
(*        xr[sb][ss] *= pow(2.0, -0.5 * (1.0+gr_info->scalefac_scale)
                                * (scalefac[ch].l[cb]
                                + gr_info->preflag * pretab[cb])); *)
      LIdx := FScaleFac[ACh].l[LCb];
      if (LGrInfo.preflag <> 0) then
        LIdx := LIdx + pretab[LCb];

      LIdx := LIdx shl LGrInfo.scalefac_scale;
      LXr1d[LJ] := LXr1d[LJ] * two_to_negative_half_pow[LIdx];
    end;
    inc(LIndex);
  end;

  for LJ := FNonZero[ACh] to 576 - 1 do
    LXr1d[LJ] := 0.0;
end;

//==============================================================================
//
// TLayerIII_Decoder.Destroy
//
//==============================================================================
destructor TLayerIII_Decoder.Destroy;
begin
  FreeAndNil(FBR);
  FreeMem(FSI);

  inherited Destroy;
end;

//==============================================================================
//
// TLayerIII_Decoder.DoDownmix
//
//==============================================================================
procedure TLayerIII_Decoder.DoDownmix;
var
  LSs, LSb: Cardinal;
begin
  for LSb := 0 to SBLIMIT - 1 do
  begin
    LSs := 0;
    while LSs < SSLIMIT do
    begin
      FLR[0][LSb][LSs]   := (FLR[0][LSb][LSs]   + FLR[1][LSb][LSs])   * 0.5;
      FLR[0][LSb][LSs+1] := (FLR[0][LSb][LSs+1] + FLR[1][LSb][LSs+1]) * 0.5;
      FLR[0][LSb][LSs+2] := (FLR[0][LSb][LSs+2] + FLR[1][LSb][LSs+2]) * 0.5;
      inc(LSs, 3);
    end;
  end;
end;

const
  NrOfSFBBlock: array[0..5, 0..2, 0..3] of Cardinal = (
    (( 6, 5, 5, 5), ( 9, 9, 9, 9), ( 6, 9, 9, 9)),
    (( 6, 5, 7, 3), ( 9, 9,12, 6), ( 6, 9,12, 6)),
    ((11,10, 0, 0), (18,18, 0, 0), (15,18, 0, 0)),
    (( 7, 7, 7, 0), (12,12,12, 0), ( 6,15,12, 0)),
    (( 6, 6, 6, 3), (12, 9, 9, 6), ( 6,12, 9, 6)),
    (( 8, 8, 5, 0), (15,12, 9, 0), ( 6,18, 9, 0)));

//==============================================================================
//
// TLayerIII_Decoder.GetLSFScaleData
//
//==============================================================================
procedure TLayerIII_Decoder.GetLSFScaleData(ACh, AGr: Cardinal);
var
  LNewSlen: array[0..3] of Cardinal;
  LScalefacComp, LIntScalefacComp: Cardinal;
  LModeExt: Cardinal;
  LM: Integer;
  LBlocktypenumber, LBlocknumber: Integer;
  LGrInfo: PGRInfo;
  LX, LI, LJ: Cardinal;
begin
  LModeExt := FHeader.ModeExtension;
  LGrInfo := @FSI.ch[ACh].gr[AGr];
  LScalefacComp := LGrInfo.scalefac_compress;
  LBlocknumber := 0;

  if LGrInfo.block_type = 2 then
  begin
    if (LGrInfo.mixed_block_flag = 0) then
      LBlocktypenumber := 1
    else if (LGrInfo.mixed_block_flag = 1) then
      LBlocktypenumber := 2
    else
      LBlocktypenumber := 0;
  end
  else
    LBlocktypenumber := 0;

  if not (((LModeExt = 1) or (LModeExt = 3)) and (ACh = 1)) then
  begin
    if LScalefacComp < 400 then
    begin
      LNewSlen[0] := (LScalefacComp shr 4) div 5;
      LNewSlen[1] := (LScalefacComp shr 4) mod 5;
      LNewSlen[2] := (LScalefacComp and $F) shr 2;
      LNewSlen[3] := (LScalefacComp and 3);
      FSI.ch[ACh].gr[AGr].preflag := 0;
      LBlocknumber := 0;
    end
    else if LScalefacComp < 500 then
    begin
      LNewSlen[0] := ((LScalefacComp - 400) shr 2) div 5;
      LNewSlen[1] := ((LScalefacComp - 400) shr 2) mod 5;
      LNewSlen[2] := (LScalefacComp - 400) and 3;
      LNewSlen[3] := 0;
      FSI.ch[ACh].gr[AGr].preflag := 0;
      LBlocknumber := 1;
    end
    else if LScalefacComp < 512 then
    begin
      LNewSlen[0] := (LScalefacComp - 500) div 3;
      LNewSlen[1] := (LScalefacComp - 500) mod 3;
      LNewSlen[2] := 0;
      LNewSlen[3] := 0;
      FSI.ch[ACh].gr[AGr].preflag := 1;
      LBlocknumber := 2;
    end;
  end;

  if ((LModeExt = 1) or (LModeExt = 3)) and (ACh = 1) then
  begin
    LIntScalefacComp := LScalefacComp shr 1;

    if LIntScalefacComp < 180 then
    begin
      LNewSlen[0] := LIntScalefacComp div 36;
      LNewSlen[1] := (LIntScalefacComp mod 36 ) div 6;
      LNewSlen[2] := (LIntScalefacComp mod 36) mod 6;
      LNewSlen[3] := 0;
      FSI.ch[ACh].gr[AGr].preflag := 0;
      LBlocknumber := 3;
    end
    else if LIntScalefacComp < 244 then
    begin
      LNewSlen[0] := ((LIntScalefacComp - 180) and $3F) shr 4;
      LNewSlen[1] := ((LIntScalefacComp - 180) and $F) shr 2;
      LNewSlen[2] := (LIntScalefacComp - 180) and 3;
      LNewSlen[3] := 0;
      FSI.ch[ACh].gr[AGr].preflag := 0;
      LBlocknumber := 4;
    end
    else if LIntScalefacComp < 255 then
    begin
      LNewSlen[0] := (LIntScalefacComp - 244) div 3;
      LNewSlen[1] := (LIntScalefacComp - 244) mod 3;
      LNewSlen[2] := 0;
      LNewSlen[3] := 0;
      FSI.ch[ACh].gr[AGr].preflag := 0;
      LBlocknumber := 5;
    end;
  end;

  for LX := 0 to 44 do  // why 45, not 54?
    FScaleFacBuffer[LX] := 0;

  LM := 0;
  for LI := 0 to 3 do
    for LJ := 0 to NrOfSFBBlock[LBlocknumber, LBlocktypenumber, LI] do
    begin
      if LNewSlen[LI] = 0 then
        FScaleFacBuffer[LM] := 0
      else
        FScaleFacBuffer[LM] := FBR.hgetbits(LNewSlen[LI]);

      inc(LM);
    end;
end;

//==============================================================================
//
// TLayerIII_Decoder.GetLSFScaleFactors
//
//==============================================================================
procedure TLayerIII_Decoder.GetLSFScaleFactors(ACh, AGr: Cardinal);
var
  LM: Cardinal;
  LSfb, LWindow: Cardinal;
  LGrInfo: PGRInfo;
begin
  LM := 0;
  LGrInfo := @FSI.ch[ACh].gr[AGr];
  GetLSFScaleData(ACh, AGr);

  if (LGrInfo.window_switching_flag <> 0) and (LGrInfo.block_type = 2) then
  begin
    if LGrInfo.mixed_block_flag <> 0 then
    begin  // MIXED
      for LSfb := 0 to 7 do
      begin
        FScaleFac[ACh].l[LSfb] := FScaleFacBuffer[LM];
        inc(LM);
      end;

      for LSfb := 3 to 11 do
        for LWindow := 0 to 2 do
        begin
          FScaleFac[ACh].s[LWindow][LSfb] := FScaleFacBuffer[LM];
          inc(LM);
        end;

      for LWindow := 0 to 2 do
        FScaleFac[ACh].s[LWindow, 12] := 0;
    end
    else
    begin  // SHORT
      for LSfb := 0 to 11 do
        for LWindow := 0 to 2 do
        begin
          FScaleFac[ACh].s[LWindow, LSfb] := FScaleFacBuffer[LM];
          inc(LM);
        end;

      for LWindow := 0 to 2 do
        FScaleFac[ACh].s[LWindow, 12] := 0;
    end;
  end
  else
  begin  // LONG types 0,1,3
    for LSfb := 0 to 20 do
    begin
      FScaleFac[ACh].l[LSfb] := FScaleFacBuffer[LM];
      inc(LM);
    end;

    FScaleFac[ACh].l[21] := 0; // Jeff
    FScaleFac[ACh].l[22] := 0;
  end;
end;

//==============================================================================
//
// TLayerIII_Decoder.GetScaleFactors
//
//==============================================================================
procedure TLayerIII_Decoder.GetScaleFactors(ACh, AGr: Cardinal);
var
  LSfb, LWindow: Integer;
  LGrInfo: PGRInfo;
  LScaleComp, LLength0, LLength1: Integer;
begin
  LGrInfo := @FSI.ch[ACh].gr[AGr];
  LScaleComp := LGrInfo.scalefac_compress;
  LLength0 := slen[0, LScaleComp];
  LLength1 := slen[1, LScaleComp];

  if (LGrInfo.window_switching_flag <> 0) and (LGrInfo.block_type = 2) then
  begin
    if LGrInfo.mixed_block_flag <> 0 then
    begin  // MIXED
      for LSfb := 0 to 7 do
        FScaleFac[ACh].l[LSfb] := FBR.hgetbits(slen[0, LGrInfo.scalefac_compress]);
      for LSfb := 3 to 5 do
        for LWindow := 0 to 2 do
          FScaleFac[ACh].s[LWindow, LSfb] := FBR.hgetbits(slen[0, LGrInfo.scalefac_compress]);
      for LSfb := 6 to 11 do
        for LWindow := 0 to 2 do
          FScaleFac[ACh].s[LWindow, LSfb] := FBR.hgetbits(slen[1, LGrInfo.scalefac_compress]);
      LSfb := 12;
      for LWindow := 0 to 2 do
        FScaleFac[ACh].s[LWindow, LSfb] := 0;
    end
    else
    begin  // SHORT
      FScaleFac[ACh].s[0, 0]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].s[1, 0]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].s[2, 0]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].s[0, 1]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].s[1, 1]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].s[2, 1]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].s[0, 2]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].s[1, 2]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].s[2, 2]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].s[0, 3]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].s[1, 3]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].s[2, 3]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].s[0, 4]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].s[1, 4]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].s[2, 4]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].s[0, 5]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].s[1, 5]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].s[2, 5]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].s[0, 6]  := FBR.hgetbits(LLength1);
      FScaleFac[ACh].s[1, 6]  := FBR.hgetbits(LLength1);
      FScaleFac[ACh].s[2, 6]  := FBR.hgetbits(LLength1);
      FScaleFac[ACh].s[0, 7]  := FBR.hgetbits(LLength1);
      FScaleFac[ACh].s[1, 7]  := FBR.hgetbits(LLength1);
      FScaleFac[ACh].s[2, 7]  := FBR.hgetbits(LLength1);
      FScaleFac[ACh].s[0, 8]  := FBR.hgetbits(LLength1);
      FScaleFac[ACh].s[1, 8]  := FBR.hgetbits(LLength1);
      FScaleFac[ACh].s[2, 8]  := FBR.hgetbits(LLength1);
      FScaleFac[ACh].s[0, 9]  := FBR.hgetbits(LLength1);
      FScaleFac[ACh].s[1, 9]  := FBR.hgetbits(LLength1);
      FScaleFac[ACh].s[2, 9]  := FBR.hgetbits(LLength1);
      FScaleFac[ACh].s[0, 10] := FBR.hgetbits(LLength1);
      FScaleFac[ACh].s[1, 10] := FBR.hgetbits(LLength1);
      FScaleFac[ACh].s[2, 10] := FBR.hgetbits(LLength1);
      FScaleFac[ACh].s[0, 11] := FBR.hgetbits(LLength1);
      FScaleFac[ACh].s[1, 11] := FBR.hgetbits(LLength1);
      FScaleFac[ACh].s[2, 11] := FBR.hgetbits(LLength1);
      FScaleFac[ACh].s[0, 12] := 0;
      FScaleFac[ACh].s[1, 12] := 0;
      FScaleFac[ACh].s[2, 12] := 0;
    end;
  end
  else
  begin  // LONG types 0,1,3
    if (FSI.ch[ACh].scfsi[0] = 0) or (AGr = 0) then
    begin
      FScaleFac[ACh].l[0]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].l[1]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].l[2]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].l[3]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].l[4]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].l[5]  := FBR.hgetbits(LLength0);
    end;

    if (FSI.ch[ACh].scfsi[1] = 0) or (AGr = 0) then
    begin
      FScaleFac[ACh].l[6]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].l[7]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].l[8]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].l[9]  := FBR.hgetbits(LLength0);
      FScaleFac[ACh].l[10] := FBR.hgetbits(LLength0);
    end;

    if (FSI.ch[ACh].scfsi[2] = 0) or (AGr = 0) then
    begin
      FScaleFac[ACh].l[11] := FBR.hgetbits(LLength1);
      FScaleFac[ACh].l[12] := FBR.hgetbits(LLength1);
      FScaleFac[ACh].l[13] := FBR.hgetbits(LLength1);
      FScaleFac[ACh].l[14] := FBR.hgetbits(LLength1);
      FScaleFac[ACh].l[15] := FBR.hgetbits(LLength1);
    end;

    if (FSI.ch[ACh].scfsi[3] = 0) or (AGr = 0) then
    begin
      FScaleFac[ACh].l[16] := FBR.hgetbits(LLength1);
      FScaleFac[ACh].l[17] := FBR.hgetbits(LLength1);
      FScaleFac[ACh].l[18] := FBR.hgetbits(LLength1);
      FScaleFac[ACh].l[19] := FBR.hgetbits(LLength1);
      FScaleFac[ACh].l[20] := FBR.hgetbits(LLength1);
    end;

    FScaleFac[ACh].l[21] := 0;
    FScaleFac[ACh].l[22] := 0;
  end;
end;

//==============================================================================
// TLayerIII_Decoder.GetSideInfo
//
// Reads the side info from the stream, assuming the entire
// frame has been read already.
// Mono   : 136 bits (= 17 bytes)
// Stereo : 256 bits (= 32 bytes)
//
//==============================================================================
function TLayerIII_Decoder.GetSideInfo: Boolean;
var
  LCh, LGr: Cardinal;
begin
  if FHeader.Version = MPEG1 then
  begin
    FSI.main_data_begin := FStream.GetBits(9);
    if FChannels = 1 then
      FSI.private_bits := FStream.GetBits(5)
    else
      FSI.private_bits := FStream.GetBits(3);

    for LCh := 0 to FChannels - 1 do
    begin
      FSI.ch[LCh].scfsi[0] := FStream.GetBits(1);
      FSI.ch[LCh].scfsi[1] := FStream.GetBits(1);
      FSI.ch[LCh].scfsi[2] := FStream.GetBits(1);
      FSI.ch[LCh].scfsi[3] := FStream.GetBits(1);
    end;

    for LGr := 0 to 1 do
    begin
      for LCh := 0 to FChannels - 1 do
      begin
        FSI.ch[LCh].gr[LGr].part2_3_length := FStream.GetBits(12);
        FSI.ch[LCh].gr[LGr].big_values := FStream.GetBits(9);
        FSI.ch[LCh].gr[LGr].global_gain := FStream.GetBits(8);
        FSI.ch[LCh].gr[LGr].scalefac_compress := FStream.GetBits(4);
        FSI.ch[LCh].gr[LGr].window_switching_flag := FStream.GetBits(1);
        if FSI.ch[LCh].gr[LGr].window_switching_flag <> 0 then
        begin
          FSI.ch[LCh].gr[LGr].block_type := FStream.GetBits(2);
          FSI.ch[LCh].gr[LGr].mixed_block_flag := FStream.GetBits(1);

          FSI.ch[LCh].gr[LGr].table_select[0] := FStream.GetBits(5);
          FSI.ch[LCh].gr[LGr].table_select[1] := FStream.GetBits(5);

          FSI.ch[LCh].gr[LGr].subblock_gain[0] := FStream.GetBits(3);
          FSI.ch[LCh].gr[LGr].subblock_gain[1] := FStream.GetBits(3);
          FSI.ch[LCh].gr[LGr].subblock_gain[2] := FStream.GetBits(3);

          // Set region_count parameters since they are implicit in this case.
          if FSI.ch[LCh].gr[LGr].block_type = 0 then
          begin
            // Side info bad: block_type == 0 in split block
            result := False;
            exit;
          end
          else if (FSI.ch[LCh].gr[LGr].block_type = 2) and (FSI.ch[LCh].gr[LGr].mixed_block_flag = 0) then
            FSI.ch[LCh].gr[LGr].region0_count := 8
          else
            FSI.ch[LCh].gr[LGr].region0_count := 7;

          FSI.ch[LCh].gr[LGr].region1_count := 20 - FSI.ch[LCh].gr[LGr].region0_count;
        end
        else
        begin
          FSI.ch[LCh].gr[LGr].table_select[0] := FStream.GetBits(5);
          FSI.ch[LCh].gr[LGr].table_select[1] := FStream.GetBits(5);
          FSI.ch[LCh].gr[LGr].table_select[2] := FStream.GetBits(5);
          FSI.ch[LCh].gr[LGr].region0_count := FStream.GetBits(4);
          FSI.ch[LCh].gr[LGr].region1_count := FStream.GetBits(3);
          FSI.ch[LCh].gr[LGr].block_type := 0;
        end;
        FSI.ch[LCh].gr[LGr].preflag := FStream.GetBits(1);
        FSI.ch[LCh].gr[LGr].scalefac_scale := FStream.GetBits(1);
        FSI.ch[LCh].gr[LGr].count1table_select := FStream.GetBits(1);
      end;
    end;
  end
  else
  begin  // MPEG-2 LSF
    FSI.main_data_begin := FStream.GetBits(8);
    if FChannels = 1 then
      FSI.private_bits := FStream.GetBits(1)
    else
      FSI.private_bits := FStream.GetBits(2);

    for LCh := 0 to FChannels - 1 do
    begin
      FSI.ch[LCh].gr[0].part2_3_length := FStream.GetBits(12);
      FSI.ch[LCh].gr[0].big_values := FStream.GetBits(9);
      FSI.ch[LCh].gr[0].global_gain := FStream.GetBits(8);
      FSI.ch[LCh].gr[0].scalefac_compress := FStream.GetBits(9);
      FSI.ch[LCh].gr[0].window_switching_flag := FStream.GetBits(1);

      if FSI.ch[LCh].gr[0].window_switching_flag <> 0 then
      begin
        FSI.ch[LCh].gr[0].block_type := FStream.GetBits(2);
        FSI.ch[LCh].gr[0].mixed_block_flag := FStream.GetBits(1);
        FSI.ch[LCh].gr[0].table_select[0] := FStream.GetBits(5);
        FSI.ch[LCh].gr[0].table_select[1] := FStream.GetBits(5);

        FSI.ch[LCh].gr[0].subblock_gain[0] := FStream.GetBits(3);
        FSI.ch[LCh].gr[0].subblock_gain[1] := FStream.GetBits(3);
        FSI.ch[LCh].gr[0].subblock_gain[2] := FStream.GetBits(3);

        // Set region_count parameters since they are implicit in this case.
        if (FSI.ch[LCh].gr[0].block_type = 0) then
        begin
          // Side info bad: block_type = 0 in split block
          result := False;
          exit;
        end
        else if (FSI.ch[LCh].gr[0].block_type = 2) and (FSI.ch[LCh].gr[0].mixed_block_flag = 0) then
          FSI.ch[LCh].gr[0].region0_count := 8
        else
        begin
          FSI.ch[LCh].gr[0].region0_count := 7;
          FSI.ch[LCh].gr[0].region1_count := 20 - FSI.ch[LCh].gr[0].region0_count;
        end;
      end
      else
      begin
        FSI.ch[LCh].gr[0].table_select[0] := FStream.GetBits(5);
        FSI.ch[LCh].gr[0].table_select[1] := FStream.GetBits(5);
        FSI.ch[LCh].gr[0].table_select[2] := FStream.GetBits(5);
        FSI.ch[LCh].gr[0].region0_count := FStream.GetBits(4);
        FSI.ch[LCh].gr[0].region1_count := FStream.GetBits(3);
        FSI.ch[LCh].gr[0].block_type := 0;
      end;

      FSI.ch[LCh].gr[0].scalefac_scale := FStream.GetBits(1);
      FSI.ch[LCh].gr[0].count1table_select := FStream.GetBits(1);
    end;
  end;

  result := true;
end;

//==============================================================================
//
// TLayerIII_Decoder.HuffmanDecode
//
//==============================================================================
procedure TLayerIII_Decoder.HuffmanDecode(ACh, AGr: Cardinal);
var
  LI: Cardinal;
  LX, LY, LV, LW: Integer;
  LPart23End: Integer;
  LNumBits: Integer;
  LRegion1Start: Cardinal;
  LRegion2Start: Cardinal;
  LIndex: Integer;
  LH: PHuffCodeTab;
begin
  LPart23End := FPart2Start + FSI.ch[ACh].gr[AGr].part2_3_length;

  // Find region boundary for short block case
  if (FSI.ch[ACh].gr[AGr].window_switching_flag <> 0) and (FSI.ch[ACh].gr[AGr].block_type = 2) then
  begin
    // Region2.
    LRegion1Start := 36;   // sfb[9/3]*3=36
    LRegion2Start := 576;  // No Region2 for short block case
  end
  else
  begin  // Find region boundary for long block case
    LRegion1Start := sfBandIndex[FSFreq].l[FSI.ch[ACh].gr[AGr].region0_count + 1];
    LRegion2Start := sfBandIndex[FSFreq].l[FSI.ch[ACh].gr[AGr].region0_count + FSI.ch[ACh].gr[AGr].region1_count + 2];  // MI
  end;

  LIndex := 0;
  // Read bigvalues area
  LI := 0;
  while LI < (FSI.ch[ACh].gr[AGr].big_values shl 1) do
  begin
    if LI < LRegion1Start then
      LH := @THuffmanTables.Headers[FSI.ch[ACh].gr[AGr].table_select[0]]
    else if LI < LRegion2Start then
      LH := @THuffmanTables.Headers[FSI.ch[ACh].gr[AGr].table_select[1]]
    else
      LH := @THuffmanTables.Headers[FSI.ch[ACh].gr[AGr].table_select[2]];

    HuffmanDecoder(LH, LX, LY, LV, LW, FBR);

    FIS_1D[LIndex] := LX;
    FIS_1D[LIndex + 1] := LY;

    inc(LIndex, 2);
    inc(LI, 2);
  end;

  // Read count1 area
  LH := @THuffmanTables.Headers[FSI.ch[ACh].gr[AGr].count1table_select + 32];
  LNumBits := FBR.hsstell;

  while (LNumBits < LPart23End) and (LIndex < 576) do
  begin
    HuffmanDecoder(LH, LX, LY, LV, LW, FBR);

    FIS_1D[LIndex] := LV;
    FIS_1D[LIndex + 1] := LW;
    FIS_1D[LIndex + 2] := LX;
    FIS_1D[LIndex + 3] := LY;

    inc(LIndex, 4);
    LNumBits := FBR.hsstell;
  end;

  if LNumBits > LPart23End then
  begin
    FBR.rewindNbits(LNumBits - LPart23End);
    dec(LIndex, 4);
  end;

  LNumBits := FBR.hsstell;

  // Dismiss stuffing bits
  if LNumBits < LPart23End then
    FBR.hgetbits(LPart23End - LNumBits);

  // Zero out rest
  if LIndex < 576 then
    FNonZero[ACh] := LIndex
  else
    FNonZero[ACh] := 576;

  // may not be necessary
  while LIndex < 576 do
  begin
    FIS_1D[LIndex] := 0;
    inc(LIndex);
  end;
end;

//==============================================================================
//
// TLayerIII_Decoder.Hybrid
//
//==============================================================================
procedure TLayerIII_Decoder.Hybrid(ACh, AGr: Cardinal);
var
  LRawout: array[0..35] of Single;
  LBt: Cardinal;
  LGrInfo: PGRInfo;
  LTsOut: PSingleArray;
  LPrvblk: PSingleArray;
  LSb18: Cardinal;
begin
  LGrInfo := @FSI.ch[ACh].gr[AGr];

  LSb18 := 0;
  while LSb18 < 576 do
  begin
    if (LGrInfo.window_switching_flag <> 0) and (LGrInfo.mixed_block_flag <> 0) and (LSb18 < 36) then
      LBt := 0
    else
      LBt := LGrInfo.block_type;

    LTsOut := @FOut_1D[LSb18];
    InvMDCT(LTsOut, @LRawout, LBt);

    // overlap addition
    LPrvblk := @FPrevblock[ACh, LSb18];

    LTsOut[0]   := LRawout[0]  + LPrvblk[0];
    LPrvblk[0]  := LRawout[18];
    LTsOut[1]   := LRawout[1]  + LPrvblk[1];
    LPrvblk[1]  := LRawout[19];
    LTsOut[2]   := LRawout[2]  + LPrvblk[2];
    LPrvblk[2]  := LRawout[20];
    LTsOut[3]   := LRawout[3]  + LPrvblk[3];
    LPrvblk[3]  := LRawout[21];
    LTsOut[4]   := LRawout[4]  + LPrvblk[4];
    LPrvblk[4]  := LRawout[22];
    LTsOut[5]   := LRawout[5]  + LPrvblk[5];
    LPrvblk[5]  := LRawout[23];
    LTsOut[6]   := LRawout[6]  + LPrvblk[6];
    LPrvblk[6]  := LRawout[24];
    LTsOut[7]   := LRawout[7]  + LPrvblk[7];
    LPrvblk[7]  := LRawout[25];
    LTsOut[8]   := LRawout[8]  + LPrvblk[8];
    LPrvblk[8]  := LRawout[26];
    LTsOut[9]   := LRawout[9]  + LPrvblk[9];
    LPrvblk[9]  := LRawout[27];
    LTsOut[10]  := LRawout[10] + LPrvblk[10];
    LPrvblk[10] := LRawout[28];
    LTsOut[11]  := LRawout[11] + LPrvblk[11];
    LPrvblk[11] := LRawout[29];
    LTsOut[12]  := LRawout[12] + LPrvblk[12];
    LPrvblk[12] := LRawout[30];
    LTsOut[13]  := LRawout[13] + LPrvblk[13];
    LPrvblk[13] := LRawout[31];
    LTsOut[14]  := LRawout[14] + LPrvblk[14];
    LPrvblk[14] := LRawout[32];
    LTsOut[15]  := LRawout[15] + LPrvblk[15];
    LPrvblk[15] := LRawout[33];
    LTsOut[16]  := LRawout[16] + LPrvblk[16];
    LPrvblk[16] := LRawout[34];
    LTsOut[17]  := LRawout[17] + LPrvblk[17];
    LPrvblk[17] := LRawout[35];

    inc(LSb18, 18);
  end;
end;

//==============================================================================
//
// TLayerIII_Decoder.IStereoKValues
//
//==============================================================================
procedure TLayerIII_Decoder.IStereoKValues(AIsPos, AIOType, AI: Cardinal);
begin
  if AIsPos = 0 then
  begin
    FK[0, AI] := 1.0;
    FK[1, AI] := 1.0;
  end
  else if AIsPos and 1 <> 0 then
  begin
    FK[0, AI] := io[AIOType, (AIsPos + 1) shr 1];
    FK[1, AI] := 1.0;
  end
  else
  begin
    FK[0, AI] := 1.0;
    FK[1, AI] := io[AIOType, AIsPos shr 1];
  end;
end;

//==============================================================================
//
// TLayerIII_Decoder.Reorder
//
//==============================================================================
procedure TLayerIII_Decoder.Reorder(AXr: PSArray; ACh, AGr: Cardinal);
var
  LGrInfo: PGRInfo;
  LFreq, LFreq3: Cardinal;
  LSfb, LSfbStart, LSfbStart3, LSfbLines: Cardinal;
  LSrcLine, LDesLine: Integer;
  LXr1d: PSingleArray;
  LIndex: Cardinal;
begin
  LXr1d := @AXr[0, 0];
  LGrInfo := @FSI.ch[ACh].gr[AGr];
  if (LGrInfo.window_switching_flag <> 0) and (LGrInfo.block_type = 2) then
  begin
    for LIndex := 0 to 576 - 1 do
      FOut_1D[LIndex] := 0.0;

    if LGrInfo.mixed_block_flag <> 0 then
    begin
      // NO REORDER FOR LOW 2 SUBBANDS
      for LIndex := 0 to 36 - 1 do
        FOut_1D[LIndex] := LXr1d[LIndex];

      // REORDERING FOR REST SWITCHED SHORT
      LSfbStart := sfBandIndex[FSFreq].s[3];
      LSfbLines := Cardinal(sfBandIndex[FSFreq].s[4]) - LSfbStart;
      for LSfb := 3 to 12 do
      begin
        LSfbStart3 := (LSfbStart shl 2) - LSfbStart;
        LFreq3 := 0;
        for LFreq := 0 to LSfbLines - 1 do
        begin
          LSrcLine := LSfbStart3 + LFreq;
          LDesLine := LSfbStart3 + LFreq3;
          FOut_1D[LDesLine] := LXr1d[LSrcLine];
          inc(LSrcLine, LSfbLines);
          inc(LDesLine);
          FOut_1D[LDesLine] := LXr1d[LSrcLine];
          inc(LSrcLine, LSfbLines);
          inc(LDesLine);
          FOut_1D[LDesLine] := LXr1d[LSrcLine];
          inc(LFreq3, 3);
        end;
        LSfbStart := sfBandIndex[FSFreq].s[LSfb];
        LSfbLines := Cardinal(sfBandIndex[FSFreq].s[LSfb+1]) - LSfbStart;
      end;
    end
    else
    begin  // pure short
      for LIndex := 0 to 576 - 1 do
        FOut_1D[LIndex] := LXr1d[reorder_table[FSFreq][LIndex]];
    end;
  end
  else
  begin  // long blocks
    for LIndex := 0 to 576 - 1 do
      FOut_1D[LIndex] := LXr1d[LIndex];
  end;
end;

//==============================================================================
//
// TLayerIII_Decoder.SeekNotify
//
//==============================================================================
procedure TLayerIII_Decoder.SeekNotify;
begin
  FFrameStart := 0;

  FillChar(FPrevBlock, Sizeof(FPrevBlock), 0);

  FreeAndNil(FBR);
  CreateBitReserve;
end;

//==============================================================================
//
// TLayerIII_Decoder.Stereo
//
//==============================================================================
procedure TLayerIII_Decoder.Stereo(AGr: Cardinal);
var
  LSb, LSs: Integer;
  LIsPos: array[0..575] of Cardinal;
  LIsRatio: array[0..575] of Single;
  LGrInfo: PGRInfo;
  LModeExt: Cardinal;
  LI, LJ, LLines, LTemp, LTemp2: Integer;
  LMsStereo, LIStereo, LLsf: Boolean;
  LIoType: Cardinal;
  LMaxSfb, LSfbcnt, LSfb: Integer;
begin
  if FChannels = 1 then
  begin  // mono , bypass xr[0][][] to lr[0][][]
    for LSb := 0 to SBLIMIT - 1 do
    begin
      LSs := 0;
      while LSs < SSLIMIT do
      begin
        FLR[0][LSb][LSs]   := FRO[0][LSb][LSs];
        FLR[0][LSb][LSs+1] := FRO[0][LSb][LSs+1];
        FLR[0][LSb][LSs+2] := FRO[0][LSb][LSs+2];
        inc(LSs, 3);
      end;
    end;
  end
  else
  begin
    LGrInfo := @FSI.ch[0].gr[AGr];
    LModeExt := FHeader.ModeExtension;
    LMsStereo := (FHeader.Mode = JointStereo) and (LModeExt and $2 <> 0);
    LIStereo := (FHeader.Mode = JointStereo) and (LModeExt and $1 <> 0);
    LLsf := (FHeader.Version = MPEG2_LSF);
    LIoType := (LGrInfo.scalefac_compress and 1);

    // initialization
    for LI := 0 to 576 - 1 do
      LIsPos[LI] := 7;

    if LIStereo then
    begin
      if (LGrInfo.window_switching_flag <> 0) and (LGrInfo.block_type = 2) then
      begin
        if LGrInfo.mixed_block_flag <> 0 then
        begin
          LMaxSfb := 0;

          for LJ := 0 to 2 do
          begin
            LSfbcnt := 2;
            LSfb := 12;
            while LSfb >= 3 do
            begin
              LI := sfBandIndex[FSFreq].s[LSfb];
              LLines := sfBandIndex[FSFreq].s[LSfb+1] - LI;
              LI := (LI shl 2) - LI + (LJ+1) * LLines - 1;

              while LLines > 0 do
              begin
                if FRO[1][ss_div[LI]][ss_mod[LI]] <> 0.0 then
                begin
                  LSfbcnt := LSfb;
                  LSfb := -10;
                  LLines := -10;
                end;

                dec(LLines);
                dec(LI);
              end;

              dec(LSfb);
            end;
            LSfb := LSfbcnt + 1;

            if LSfb > LMaxSfb then
              LMaxSfb := LSfb;

            while LSfb < 12 do
            begin
              LTemp := sfBandIndex[FSFreq].s[LSfb];
              LSb := sfBandIndex[FSFreq].s[LSfb+1] - LTemp;
              LI := (LTemp shl 2) - LTemp + LJ * LSb;

              while LSb > 0 do
              begin
                LIsPos[LI] := FScaleFac[1].s[LJ][LSfb];
                if LIsPos[LI] <> 7 then
                  if (LLsf) then
                    IStereoKValues(LIsPos[LI], LIoType, LI)
                  else
                    LIsRatio[LI] := TAN12[LIsPos[LI]];

                inc(LI);
                dec(LSb);
              end;
              inc(LSfb);
            end;

            LSfb := sfBandIndex[FSFreq].s[10];
            LSb := sfBandIndex[FSFreq].s[11] - LSfb;
            LSfb := (LSfb shl 2) - LSfb + LJ * LSb;
            LTemp := sfBandIndex[FSFreq].s[11];
            LSb := sfBandIndex[FSFreq].s[12] - LTemp;
            LI := (LTemp shl 2) - LTemp + LJ * LSb;

            while LSb > 0 do
            begin
              LIsPos[LI] := LIsPos[LSfb];

              if (LLsf) then
              begin
                FK[0][LI] := FK[0][LSfb];
                FK[1][LI] := FK[1][LSfb];
              end
              else
                LIsRatio[LI] := LIsRatio[LSfb];

              inc(LI);
              dec(LSb);
            end;
          end;

          if LMaxSfb <= 3 then
          begin
            LI := 2;
            LSs := 17;
            LSb := -1;
            while LI >= 0 do
            begin
              if FRO[1][LI][LSs] <> 0.0 then
              begin
                LSb := (LI shl 4) + (LI shl 1) + LSs;
                LI := -1;
              end
              else
              begin
                dec(LSs);
                if LSs < 0 then
                begin
                  dec(LI);
                  LSs := 17;
                end;
              end;
            end;

            LI := 0;
            while sfBandIndex[FSFreq].l[LI] <= LSb do
              inc(LI);

            LSfb := LI;
            LI := sfBandIndex[FSFreq].l[LI];
            while LSfb < 8 do
            begin
              LSb := sfBandIndex[FSFreq].l[LSfb+1] - sfBandIndex[FSFreq].l[LSfb];
              while LSb > 0 do
              begin
                LIsPos[LI] := FScaleFac[1].l[LSfb];
                if LIsPos[LI] <> 7 then
                  if LLsf then
                    IStereoKValues(LIsPos[LI], LIoType, LI)
                  else
                    LIsRatio[LI] := TAN12[LIsPos[LI]];

                inc(LI);
                inc(LSb);
              end;
              inc(LSfb);
            end;
          end;
        end
        else
        begin  // if (gr_info->mixed_block_flag)
          for LJ := 0 to 2 do
          begin
            LSfbcnt := -1;
            LSfb := 12;
            while LSfb >= 0 do
            begin
              LTemp := sfBandIndex[FSFreq].s[LSfb];
              LLines := sfBandIndex[FSFreq].s[LSfb+1] - LTemp;
              LI := (LTemp shl 2) - LTemp + (LJ+1) * LLines - 1;

              while LLines > 0 do
              begin
                if FRO[1][ss_div[LI]][ss_mod[LI]] <> 0.0 then
                begin
                  LSfbcnt := LSfb;
                  LSfb := -10;
                  LLines := -10;
                end;

                dec(LLines);
                dec(LI);
              end;
              dec(LSfb);
            end;

            LSfb := LSfbcnt + 1;
            while LSfb < 12 do
            begin
              LTemp := sfBandIndex[FSFreq].s[LSfb];
              LSb := sfBandIndex[FSFreq].s[LSfb+1] - LTemp;
              LI := (LTemp shl 2) - LTemp + LJ * LSb;
              while LSb > 0 do
              begin
                // dec(sb);
                LIsPos[LI] := FScaleFac[1].s[LJ][LSfb];
                if LIsPos[LI] <> 7 then
                  if LLsf then
                    IStereoKValues(LIsPos[LI], LIoType, LI)
                  else
                    LIsRatio[LI] := TAN12[LIsPos[LI]];

                inc(LI);
                dec(LSb);
              end;

              inc(LSfb);
            end;

            LTemp := sfBandIndex[FSFreq].s[10];
            LTemp2 := sfBandIndex[FSFreq].s[11];
            LSb   := LTemp2 - LTemp;
            LSfb  := (LTemp shl 2) - LTemp + LJ * LSb;
            LSb   := sfBandIndex[FSFreq].s[12] - LTemp2;
            LI    := (LTemp2 shl 2) - LTemp2 + LJ * LSb;

            while LSb > 0 do
            begin
              LIsPos[LI] := LIsPos[LSfb];

              if LLsf then
              begin
                FK[0][LI] := FK[0][LSfb];
                FK[1][LI] := FK[1][LSfb];
              end
              else
                LIsRatio[LI] := LIsRatio[LSfb];

              inc(LI);
              dec(LSb);
            end;
          end;
        end;
      end
      else
      begin  // if (gr_info->window_switching_flag ...
        LI := 31;
        LSs := 17;
        LSb := 0;
        while LI >= 0 do
        begin
          if FRO[1][LI][LSs] <> 0.0 then
          begin
            LSb := (LI shl 4) + (LI shl 1) + LSs;
            LI := -1;
          end
          else
          begin
            dec(LSs);
            if LSs < 0 then
            begin
              dec(LI);
              LSs := 17;
            end;
          end;
        end;

        LI := 0;
        while (sfBandIndex[FSFreq].l[LI] <= LSb) do
          inc(LI);

        LSfb := LI;
        LI := sfBandIndex[FSFreq].l[LI];
        while LSfb < 21 do
        begin
          LSb := sfBandIndex[FSFreq].l[LSfb+1] - sfBandIndex[FSFreq].l[LSfb];
          while LSb > 0 do
          begin
            LIsPos[LI] := FScaleFac[1].l[LSfb];
            if LIsPos[LI] <> 7 then
              if (LLsf) then
                IStereoKValues(LIsPos[LI], LIoType, LI)
              else
                LIsRatio[LI] := TAN12[LIsPos[LI]];

            inc(LI);
            dec(LSb);
          end;
          inc(LSfb);
        end;

        LSfb := sfBandIndex[FSFreq].l[20];
        LSb := 576 - sfBandIndex[FSFreq].l[21];
        while (LSb > 0) and (LI < 576) do
        begin
          LIsPos[LI] := LIsPos[LSfb]; // error here : i >=576
          if LLsf then
          begin
            FK[0][LI] := FK[0][LSfb];
            FK[1][LI] := FK[1][LSfb];
          end
          else
            LIsRatio[LI] := LIsRatio[LSfb];

          inc(LI);
          dec(LSb);
        end;
      end;
    end;

    LI := 0;
    for LSb := 0 to SBLIMIT - 1 do
      for LSs := 0 to SSLIMIT - 1 do
      begin
        if LIsPos[LI] = 7 then
        begin
          if LMsStereo then
          begin
            FLR[0][LSb][LSs] := (FRO[0][LSb][LSs] + FRO[1][LSb][LSs]) * 0.707106781;
            FLR[1][LSb][LSs] := (FRO[0][LSb][LSs] - FRO[1][LSb][LSs]) * 0.707106781;
          end
          else
          begin
            FLR[0][LSb][LSs] := FRO[0][LSb][LSs];
            FLR[1][LSb][LSs] := FRO[1][LSb][LSs];
          end;
        end
        else if (LIStereo) then
        begin
          if LLsf then
          begin
            FLR[0][LSb][LSs] := FRO[0][LSb][LSs] * FK[0][LI];
            FLR[1][LSb][LSs] := FRO[0][LSb][LSs] * FK[1][LI];
          end
          else
          begin
            FLR[1][LSb][LSs] := FRO[0][LSb][LSs] / (1 + LIsRatio[LI]);
            FLR[0][LSb][LSs] := FLR[1][LSb][LSs] * LIsRatio[LI];
          end;
        end;

        inc(LI);
      end;
  end;
end;

end.

