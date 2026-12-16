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
 *  File:     $RCSfile: InvMDT.pas,v $
 *  Revision: $Revision: 1.1.1.1 $
 *  Version : $Id: InvMDT.pas,v 1.1.1.1 2002/04/21 12:57:17 fobmagog Exp $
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
unit mp3_InvMDT;

{$I Mp3Codegen.inc}

interface
uses
  mp3_Shared;

//==============================================================================
//
// InvMDCT
//
//==============================================================================
procedure InvMDCT(AInput: PSingleArray; AOutput: PSingleArray; ABlock_type: Integer);

implementation

const
  PI12     =  0.261799387;
  PI36     =  0.087266462;
  COSPI3   =  0.500000000;
  COSPI6   =  0.866025403;
  DCTODD1  =  0.984807753;
  DCTODD2  = -0.342020143;
  DCTODD3  = -0.642787609;
  DCTEVEN1 =  0.939692620;
  DCTEVEN2 = -0.173648177;
  DCTEVEN3 = -0.766044443;

(*
This uses Byeong Gi Lee's Fast Cosine Transform algorithm to
decompose the 36 point and 12 point IDCT's into 9 point and 3
point IDCT's, respectively. Then the 9 point IDCT is computed
by a modified version of Mikko Tommila's IDCT algorithm, based on
the WFTA. See his comments before the first 9 point IDCT. The 3
point IDCT is already efficient to implement. -- Jeff Tsay. *)

const
  Win: array[0..3, 0..35] of Single = (
    (-1.6141214951E-02, -5.3603178919E-02, -1.0070713296E-01, -1.6280817573E-01,
     -4.9999999679E-01, -3.8388735032E-01, -6.2061144372E-01, -1.1659756083E+00,
     -3.8720752656E+00, -4.2256286556E+00, -1.5195289984E+00, -9.7416483388E-01,
     -7.3744074053E-01, -1.2071067773E+00, -5.1636156596E-01, -4.5426052317E-01,
     -4.0715656898E-01, -3.6969460527E-01, -3.3876269197E-01, -3.1242222492E-01,
     -2.8939587111E-01, -2.6880081906E-01, -5.0000000266E-01, -2.3251417468E-01,
     -2.1596714708E-01, -2.0004979098E-01, -1.8449493497E-01, -1.6905846094E-01,
     -1.5350360518E-01, -1.3758624925E-01, -1.2103922149E-01, -2.0710679058E-01,
     -8.4752577594E-02, -6.4157525656E-02, -4.1131172614E-02, -1.4790705759E-02),

    (-1.6141214951E-02, -5.3603178919E-02, -1.0070713296E-01, -1.6280817573E-01,
     -4.9999999679E-01, -3.8388735032E-01, -6.2061144372E-01, -1.1659756083E+00,
     -3.8720752656E+00, -4.2256286556E+00, -1.5195289984E+00, -9.7416483388E-01,
     -7.3744074053E-01, -1.2071067773E+00, -5.1636156596E-01, -4.5426052317E-01,
     -4.0715656898E-01, -3.6969460527E-01, -3.3908542600E-01, -3.1511810350E-01,
     -2.9642226150E-01, -2.8184548650E-01, -5.4119610000E-01, -2.6213228100E-01,
     -2.5387916537E-01, -2.3296291359E-01, -1.9852728987E-01, -1.5233534808E-01,
     -9.6496400054E-02, -3.3423828516E-02,  0.0000000000E+00,  0.0000000000E+00,
      0.0000000000E+00,  0.0000000000E+00,  0.0000000000E+00,  0.0000000000E+00),

    (-4.8300800645E-02, -1.5715656932E-01, -2.8325045177E-01, -4.2953747763E-01,
     -1.2071067795E+00, -8.2426483178E-01, -1.1451749106E+00, -1.7695290101E+00,
     -4.5470225061E+00, -3.4890531002E+00, -7.3296292804E-01, -1.5076514758E-01,
      0.0000000000E+00,  0.0000000000E+00,  0.0000000000E+00,  0.0000000000E+00,
      0.0000000000E+00,  0.0000000000E+00,  0.0000000000E+00,  0.0000000000E+00,
      0.0000000000E+00,  0.0000000000E+00,  0.0000000000E+00,  0.0000000000E+00,
      0.0000000000E+00,  0.0000000000E+00,  0.0000000000E+00,  0.0000000000E+00,
      0.0000000000E+00,  0.0000000000E+00,  0.0000000000E+00,  0.0000000000E+00,
      0.0000000000E+00,  0.0000000000E+00,  0.0000000000E+00,  0.0000000000E+00),

    ( 0.0000000000E+00,  0.0000000000E+00,  0.0000000000E+00,  0.0000000000E+00,
      0.0000000000E+00,  0.0000000000E+00, -1.5076513660E-01, -7.3296291107E-01,
     -3.4890530566E+00, -4.5470224727E+00, -1.7695290031E+00, -1.1451749092E+00,
     -8.3137738100E-01, -1.3065629650E+00, -5.4142014250E-01, -4.6528974900E-01,
     -4.1066990750E-01, -3.7004680800E-01, -3.3876269197E-01, -3.1242222492E-01,
     -2.8939587111E-01, -2.6880081906E-01, -5.0000000266E-01, -2.3251417468E-01,
     -2.1596714708E-01, -2.0004979098E-01, -1.8449493497E-01, -1.6905846094E-01,
     -1.5350360518E-01, -1.3758624925E-01, -1.2103922149E-01, -2.0710679058E-01,
     -8.4752577594E-02, -6.4157525656E-02, -4.1131172614E-02, -1.4790705759E-02));

//==============================================================================
//
// InvMDCT
//
//==============================================================================
procedure InvMDCT(AInput: PSingleArray; AOutput: PSingleArray; ABlock_type: Integer);
var LTmp: array[0..17] of Single;
    LWin_bt: PSingleArray;
    LI, LP: integer;
    LSix_i: Integer;
    LPp1, LPp2, LSum, LSave: Single;
    LTmp0, LTmp1, LTmp2, LTmp3, LTmp4, LTmp0_, LTmp1_, LTmp2_, LTmp3_: Single;
    LTmp0o, LTmp1o, LTmp2o, LTmp3o, LTmp4o, LTmp0_o, LTmp1_o, LTmp2_o, LTmp3_o: Single;
    LI0, LI0p12, LI6_, LEven, LOdd: Single;
begin
  if (ABlock_type = 2) then
  begin
    LP := 0;
    while (LP < 36) do
    begin
      AOutput[LP]   := 0.0;
      AOutput[LP+1] := 0.0;
      AOutput[LP+2] := 0.0;
      AOutput[LP+3] := 0.0;
      AOutput[LP+4] := 0.0;
      AOutput[LP+5] := 0.0;
      AOutput[LP+6] := 0.0;
      AOutput[LP+7] := 0.0;
      AOutput[LP+8] := 0.0;
      inc(LP, 9);
    end;

    LSix_i := 0;
    for LI := 0 to 2 do
    begin
      // 12 point IMDCT
      // Begin 12 point IDCT
      // Input aliasing for 12 pt IDCT
      AInput[15+LI] := AInput[15+LI] + AInput[12+LI];
      AInput[12+LI] := AInput[12+LI] + AInput[9+LI];
      AInput[9+LI]  := AInput[9+LI]  + AInput[6+LI];
      AInput[6+LI]  := AInput[6+LI]  + AInput[3+LI];
      AInput[3+LI]  := AInput[3+LI]  + AInput[0+LI];

      // Input aliasing on odd indices (for 6 point IDCT)
      AInput[15+LI] := AInput[15+LI] + AInput[9+LI];
      AInput[9+LI]  := AInput[9+LI]  + AInput[3+LI];

      // 3 point IDCT on even indices
      LPp2 := AInput[12+LI] * 0.500000000;
      LPp1 := AInput[ 6+LI] * 0.866025403;
      LSum := AInput[0+LI] + LPp2;
      LTmp[1] := AInput[0+LI] - AInput[12+LI];
      LTmp[0] := LSum + LPp1;
      LTmp[2] := LSum - LPp1;
      // End 3 point IDCT on even indices

      // 3 point IDCT on odd indices (for 6 point IDCT)
      LPp2 := AInput[15+LI] * 0.500000000;
      LPp1 := AInput[ 9+LI] * 0.866025403;
      LSum := AInput[ 3+LI] + LPp2;
      LTmp[4] := AInput[3+LI] - AInput[15+LI];
      LTmp[5] := LSum + LPp1;
      LTmp[3] := LSum - LPp1;
      // End 3 point IDCT on odd indices

      // Twiddle factors on odd indices (for 6 point IDCT)
      LTmp[3] := LTmp[3] * 1.931851653;
      LTmp[4] := LTmp[4] * 0.707106781;
      LTmp[5] := LTmp[5] * 0.517638090;

      // Output butterflies on 2 3 point IDCT's (for 6 point IDCT)
      LSave := LTmp[0];
      LTmp[0] := LTmp[0] + LTmp[5];
      LTmp[5] := LSave - LTmp[5];
      LSave := LTmp[1];
      LTmp[1] := LTmp[1] + LTmp[4];
      LTmp[4] := LSave - LTmp[4];
      LSave := LTmp[2];
      LTmp[2] := LTmp[2] + LTmp[3];
      LTmp[3] := LSave - LTmp[3];
      // End 6 point IDCT

      // Twiddle factors on indices (for 12 point IDCT)
      LTmp[0] := LTmp[0] * 0.504314480;
      LTmp[1] := LTmp[1] * 0.541196100;
      LTmp[2] := LTmp[2] * 0.630236207;
      LTmp[3] := LTmp[3] * 0.821339815;
      LTmp[4] := LTmp[4] * 1.306562965;
      LTmp[5] := LTmp[5] * 3.830648788;
      // End 12 point IDCT

      // Shift to 12 point modified IDCT, multiply by window type 2
      LTmp[8]  := -LTmp[0] * 0.793353340;
      LTmp[9]  := -LTmp[0] * 0.608761429;
      LTmp[7]  := -LTmp[1] * 0.923879532;
      LTmp[10] := -LTmp[1] * 0.382683432;
      LTmp[6]  := -LTmp[2] * 0.991444861;
      LTmp[11] := -LTmp[2] * 0.130526192;

      LTmp[0]  :=  LTmp[3];
      LTmp[1]  :=  LTmp[4] * 0.382683432;
      LTmp[2]  :=  LTmp[5] * 0.608761429;

      LTmp[3]  := -LTmp[5] * 0.793353340;
      LTmp[4]  := -LTmp[4] * 0.923879532;
      LTmp[5]  := -LTmp[0] * 0.991444861;

      LTmp[0]  :=  LTmp[0] * 0.130526192;

      AOutput[LSix_i + 6]  := AOutput[LSix_i + 6]  + LTmp[0];
      AOutput[LSix_i + 7]  := AOutput[LSix_i + 7]  + LTmp[1];
      AOutput[LSix_i + 8]  := AOutput[LSix_i + 8]  + LTmp[2];
      AOutput[LSix_i + 9]  := AOutput[LSix_i + 9]  + LTmp[3];
      AOutput[LSix_i + 10] := AOutput[LSix_i + 10] + LTmp[4];
      AOutput[LSix_i + 11] := AOutput[LSix_i + 11] + LTmp[5];
      AOutput[LSix_i + 12] := AOutput[LSix_i + 12] + LTmp[6];
      AOutput[LSix_i + 13] := AOutput[LSix_i + 13] + LTmp[7];
      AOutput[LSix_i + 14] := AOutput[LSix_i + 14] + LTmp[8];
      AOutput[LSix_i + 15] := AOutput[LSix_i + 15] + LTmp[9];
      AOutput[LSix_i + 16] := AOutput[LSix_i + 16] + LTmp[10];
      AOutput[LSix_i + 17] := AOutput[LSix_i + 17] + LTmp[11];

      inc(LSix_i, 6);
    end;
  end
  else
  begin
    // 36 point IDCT
    // input aliasing for 36 point IDCT
    AInput[17] := AInput[17] + AInput[16];
    AInput[16] := AInput[16] + AInput[15];
    AInput[15] := AInput[15] + AInput[14];
    AInput[14] := AInput[14] + AInput[13];
    AInput[13] := AInput[13] + AInput[12];
    AInput[12] := AInput[12] + AInput[11];
    AInput[11] := AInput[11] + AInput[10];
    AInput[10] := AInput[10] + AInput[9];
    AInput[9]  := AInput[9]  + AInput[8];
    AInput[8]  := AInput[8]  + AInput[7];
    AInput[7]  := AInput[7]  + AInput[6];
    AInput[6]  := AInput[6]  + AInput[5];
    AInput[5]  := AInput[5]  + AInput[4];
    AInput[4]  := AInput[4]  + AInput[3];
    AInput[3]  := AInput[3]  + AInput[2];
    AInput[2]  := AInput[2]  + AInput[1];
    AInput[1]  := AInput[1]  + AInput[0];
    // 18 point IDCT for odd indices

    // input aliasing for 18 point IDCT
    AInput[17] := AInput[17] + AInput[15];
    AInput[15] := AInput[15] + AInput[13];
    AInput[13] := AInput[13] + AInput[11];
    AInput[11] := AInput[11] + AInput[9];
    AInput[9]  := AInput[9]  + AInput[7];
    AInput[7]  := AInput[7]  + AInput[5];
    AInput[5]  := AInput[5]  + AInput[3];
    AInput[3]  := AInput[3]  + AInput[1];

// Fast 9 Point Inverse Discrete Cosine Transform
//
// By  Francois-Raymond Boyer
//         mailto:boyerf@iro.umontreal.ca
//         http://www.iro.umontreal.ca/~boyerf
//
// The code has been optimized for Intel processors
//  (takes a lot of time to convert float to and from iternal FPU representation)
//
// It is a simple "factorization" of the IDCT matrix.

    // 9 point IDCT on even indices
    // 5 points on odd indices (not realy an IDCT)
    LI0 := AInput[0] + AInput[0];
    LI0p12 := LI0 + AInput[12];

    LTmp0 := LI0p12 + AInput[4] * 1.8793852415718  + AInput[8] * 1.532088886238 + AInput[16] * 0.34729635533386;
    LTmp1 := LI0    + AInput[4]                    - AInput[8] - AInput[12] - AInput[12] - AInput[16];
    LTmp2 := LI0p12 - AInput[4] * 0.34729635533386 - AInput[8] * 1.8793852415718  + AInput[16] * 1.532088886238;
    LTmp3 := LI0p12 - AInput[4] * 1.532088886238   + AInput[8] * 0.34729635533386 - AInput[16] * 1.8793852415718;
    LTmp4 := AInput[0] - AInput[4]                 + AInput[8] - AInput[12]          + AInput[16];

    // 4 points on even indices
    LI6_ := AInput[6] * 1.732050808;    // Sqrt[3]

    LTmp0_ := AInput[2] * 1.9696155060244  + LI6_ + AInput[10] * 1.2855752193731  + AInput[14] * 0.68404028665134;
    LTmp1_ := (AInput[2]                        - AInput[10]                   - AInput[14]) * 1.732050808;
    LTmp2_ := AInput[2] * 1.2855752193731  - LI6_ - AInput[10] * 0.68404028665134 + AInput[14] * 1.9696155060244;
    LTmp3_ := AInput[2] * 0.68404028665134 - LI6_ + AInput[10] * 1.9696155060244  - AInput[14] * 1.2855752193731;

    // 9 point IDCT on odd indices
    // 5 points on odd indices (not realy an IDCT)
    LI0 := AInput[0+1] + AInput[0+1];
    LI0p12 := LI0 + AInput[12+1];

    LTmp0o := LI0p12   + AInput[4+1] * 1.8793852415718  + AInput[8+1]*1.532088886238 + AInput[16+1] * 0.34729635533386;
    LTmp1o := LI0      + AInput[4+1]                   - AInput[8+1] - AInput[12+1] - AInput[12+1] - AInput[16+1];
    LTmp2o := LI0p12   - AInput[4+1] * 0.34729635533386 - AInput[8+1] * 1.8793852415718 + AInput[16+1] * 1.532088886238;
    LTmp3o := LI0p12   - AInput[4+1] * 1.532088886238   + AInput[8+1] * 0.34729635533386 - AInput[16+1] * 1.8793852415718;
    LTmp4o := (AInput[0+1] - AInput[4+1] + AInput[8+1] - AInput[12+1] + AInput[16+1]) * 0.707106781;  // Twiddled

    // 4 points on even indices
    LI6_ := AInput[6+1] * 1.732050808;  // Sqrt[3]

    LTmp0_o := AInput[2+1] * 1.9696155060244 + LI6_ + AInput[10+1] * 1.2855752193731  + AInput[14+1] * 0.68404028665134;
    LTmp1_o := (AInput[2+1]                        - AInput[10+1]                   - AInput[14+1]) * 1.732050808;
    LTmp2_o := AInput[2+1] * 1.2855752193731 - LI6_ - AInput[10+1] * 0.68404028665134 + AInput[14+1] * 1.9696155060244;
    LTmp3_o := AInput[2+1] * 0.68404028665134 - LI6_ + AInput[10+1] * 1.9696155060244  - AInput[14+1] * 1.2855752193731;

    // Twiddle factors on odd indices
    // and
    // Butterflies on 9 point IDCT's
    // and
    // twiddle factors for 36 point IDCT

    LEven := LTmp0 + LTmp0_;
    LOdd := (LTmp0o + LTmp0_o) * 0.501909918;
    LTmp[0] := LEven + LOdd;
    LTmp[17] := LEven - LOdd;
    LEven := LTmp1 + LTmp1_;
    LOdd := (LTmp1o + LTmp1_o) * 0.517638090;
    LTmp[1] := LEven + LOdd;
    LTmp[16] := LEven - LOdd;
    LEven := LTmp2 + LTmp2_;
    LOdd := (LTmp2o + LTmp2_o) * 0.551688959;
    LTmp[2] := LEven + LOdd;
    LTmp[15] := LEven - LOdd;
    LEven := LTmp3 + LTmp3_;
    LOdd := (LTmp3o + LTmp3_o) * 0.610387294;
    LTmp[3] := LEven + LOdd;
    LTmp[14] := LEven - LOdd;
    LTmp[4] := LTmp4 + LTmp4o;
    LTmp[13] := LTmp4 - LTmp4o;
    LEven := LTmp3 - LTmp3_;
    LOdd := (LTmp3o - LTmp3_o) * 0.871723397;
    LTmp[5] := LEven + LOdd;
    LTmp[12] := LEven - LOdd;
    LEven := LTmp2 - LTmp2_;
    LOdd := (LTmp2o - LTmp2_o) * 1.183100792;
    LTmp[6] := LEven + LOdd;
    LTmp[11] := LEven - LOdd;
    LEven := LTmp1 - LTmp1_;
    LOdd := (LTmp1o - LTmp1_o) * 1.931851653;
    LTmp[7] := LEven + LOdd;
    LTmp[10] := LEven - LOdd;
    LEven := LTmp0 - LTmp0_;
    LOdd := (LTmp0o - LTmp0_o) * 5.736856623;
    LTmp[8] := LEven + LOdd;
    LTmp[9] := LEven - LOdd;

    // end 36 point IDCT */

    // shift to modified IDCT
    LWin_bt := @win[ABlock_type];

    AOutput[0]  := -LTmp[9]  * LWin_bt[0];
    AOutput[1]  := -LTmp[10] * LWin_bt[1];
    AOutput[2]  := -LTmp[11] * LWin_bt[2];
    AOutput[3]  := -LTmp[12] * LWin_bt[3];
    AOutput[4]  := -LTmp[13] * LWin_bt[4];
    AOutput[5]  := -LTmp[14] * LWin_bt[5];
    AOutput[6]  := -LTmp[15] * LWin_bt[6];
    AOutput[7]  := -LTmp[16] * LWin_bt[7];
    AOutput[8]  := -LTmp[17] * LWin_bt[8];

    AOutput[9]  :=  LTmp[17] * LWin_bt[9];
    AOutput[10] :=  LTmp[16] * LWin_bt[10];
    AOutput[11] :=  LTmp[15] * LWin_bt[11];
    AOutput[12] :=  LTmp[14] * LWin_bt[12];
    AOutput[13] :=  LTmp[13] * LWin_bt[13];
    AOutput[14] :=  LTmp[12] * LWin_bt[14];
    AOutput[15] :=  LTmp[11] * LWin_bt[15];
    AOutput[16] :=  LTmp[10] * LWin_bt[16];
    AOutput[17] :=  LTmp[9]  * LWin_bt[17];
    AOutput[18] :=  LTmp[8]  * LWin_bt[18];
    AOutput[19] :=  LTmp[7]  * LWin_bt[19];
    AOutput[20] :=  LTmp[6]  * LWin_bt[20];
    AOutput[21] :=  LTmp[5]  * LWin_bt[21];
    AOutput[22] :=  LTmp[4]  * LWin_bt[22];
    AOutput[23] :=  LTmp[3]  * LWin_bt[23];
    AOutput[24] :=  LTmp[2]  * LWin_bt[24];
    AOutput[25] :=  LTmp[1]  * LWin_bt[25];
    AOutput[26] :=  LTmp[0]  * LWin_bt[26];

    AOutput[27] :=  LTmp[0]  * LWin_bt[27];
    AOutput[28] :=  LTmp[1]  * LWin_bt[28];
    AOutput[29] :=  LTmp[2]  * LWin_bt[29];
    AOutput[30] :=  LTmp[3]  * LWin_bt[30];
    AOutput[31] :=  LTmp[4]  * LWin_bt[31];
    AOutput[32] :=  LTmp[5]  * LWin_bt[32];
    AOutput[33] :=  LTmp[6]  * LWin_bt[33];
    AOutput[34] :=  LTmp[7]  * LWin_bt[34];
    AOutput[35] :=  LTmp[8]  * LWin_bt[35];
  end;
end;

end.

