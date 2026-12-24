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
 *  File:     $RCSfile: SynthFilter.pas,v $
 *  Revision: $Revision: 1.1.1.1 $
 *  Version : $Id: SynthFilter.pas,v 1.1.1.1 2002/04/21 12:57:23 fobmagog Exp $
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
unit mp3_SynthFilter;

{$I Mp3Codegen.inc}

interface

uses
  mp3_Shared, mp3_OBuffer;

type
  // A class for the synthesis filter bank:
  // This class does a fast downsampling from 32, 44.1 or 48 kHz to 8 kHz, if ULAW is defined.
  // Frequencies above 4 kHz are removed by ignoring higher subbands.
  TSynthesisFilter = class
  strict private
    // 1 / (2 * cos(n * PI / m)): the factors of the fast cosine transform, FCos<n>_<m>
    class var
      FCos1_64, FCos3_64, FCos5_64, FCos7_64, FCos9_64, FCos11_64, FCos13_64, FCos15_64,
      FCos17_64, FCos19_64, FCos21_64, FCos23_64, FCos25_64, FCos27_64, FCos29_64, FCos31_64,
      FCos1_32, FCos3_32, FCos5_32, FCos7_32, FCos9_32, FCos11_32, FCos13_32, FCos15_32,
      FCos1_16, FCos3_16, FCos5_16, FCos7_16, FCos1_8, FCos3_8, FCos1_4: Single;
    class constructor Create;
  private
    FV1: array[0..511] of Single;
    FV2: array[0..511] of Single;
    FActualV: PSingleArray;     // v1 or v2
    FActualWritePos: Cardinal;  // 0-15
    FSamples: array[0..31] of Single;  // 32 new subband samples
    FChannel: Cardinal;
    FScaleFactor: Single;
    procedure ComputeNewV;
    procedure ComputePCMSample(ABuffer: TOBuffer);

    // Clips the pcm sample so it will fit in 16 bits
    function Clip(ASample: Single): SmallInt;

  public
    /// <summary>
    ///   Creates the filter of one channel; AScaleFactor scales the float samples to 16 bit values
    ///   (raw samples are in [-1.0, 1.0] if no violation occurs)
    /// </summary>
    constructor Create(AChannelNumber: Cardinal; AScaleFactor: Single = 32768.0);

    /// <summary>
    ///   Stores one subband sample
    /// </summary>
    procedure InputSample(ASample: Single; ASubBandNumber: Cardinal);

    /// <summary>
    ///   Computes 32 PCM samples and puts them into the output buffer
    /// </summary>
    procedure CalculatePCMSamples(ABuffer: TOBuffer);

    /// <summary>
    ///   Resets the synthesis filter
    /// </summary>
    procedure Reset;
  end;

implementation

const
  MY_PI    = 3.14159265358979323846;

const
  d: array[0..511] of Single = (
    // Note: These values are not in the same order
    // as in Annex 3-B.3 of the ISO/IEC DIS 11172-3
     0.000000000, -0.000442505,  0.003250122, -0.007003784,
     0.031082153, -0.078628540,  0.100311279, -0.572036743,
     1.144989014,  0.572036743,  0.100311279,  0.078628540,
     0.031082153,  0.007003784,  0.003250122,  0.000442505,
    -0.000015259, -0.000473022,  0.003326416, -0.007919312,
     0.030517578, -0.084182739,  0.090927124, -0.600219727,
     1.144287109,  0.543823242,  0.108856201,  0.073059082,
     0.031478882,  0.006118774,  0.003173828,  0.000396729,
    -0.000015259, -0.000534058,  0.003387451, -0.008865356,
     0.029785156, -0.089706421,  0.080688477, -0.628295898,
     1.142211914,  0.515609741,  0.116577148,  0.067520142,
     0.031738281,  0.005294800,  0.003082275,  0.000366211,
    -0.000015259, -0.000579834,  0.003433228, -0.009841919,
     0.028884888, -0.095169067,  0.069595337, -0.656219482,
     1.138763428,  0.487472534,  0.123474121,  0.061996460,
     0.031845093,  0.004486084,  0.002990723,  0.000320435,
    -0.000015259, -0.000625610,  0.003463745, -0.010848999,
     0.027801514, -0.100540161,  0.057617188, -0.683914185,
     1.133926392,  0.459472656,  0.129577637,  0.056533813,
     0.031814575,  0.003723145,  0.002899170,  0.000289917,
    -0.000015259, -0.000686646,  0.003479004, -0.011886597,
     0.026535034, -0.105819702,  0.044784546, -0.711318970,
     1.127746582,  0.431655884,  0.134887695,  0.051132202,
     0.031661987,  0.003005981,  0.002792358,  0.000259399,
    -0.000015259, -0.000747681,  0.003479004, -0.012939453,
     0.025085449, -0.110946655,  0.031082153, -0.738372803,
     1.120223999,  0.404083252,  0.139450073,  0.045837402,
     0.031387329,  0.002334595,  0.002685547,  0.000244141,
    -0.000030518, -0.000808716,  0.003463745, -0.014022827,
     0.023422241, -0.115921021,  0.016510010, -0.765029907,
     1.111373901,  0.376800537,  0.143264771,  0.040634155,
     0.031005859,  0.001693726,  0.002578735,  0.000213623,
    -0.000030518, -0.000885010,  0.003417969, -0.015121460,
     0.021575928, -0.120697021,  0.001068115, -0.791213989,
     1.101211548,  0.349868774,  0.146362305,  0.035552979,
     0.030532837,  0.001098633,  0.002456665,  0.000198364,
    -0.000030518, -0.000961304,  0.003372192, -0.016235352,
     0.019531250, -0.125259399, -0.015228271, -0.816864014,
     1.089782715,  0.323318481,  0.148773193,  0.030609131,
     0.029937744,  0.000549316,  0.002349854,  0.000167847,
    -0.000030518, -0.001037598,  0.003280640, -0.017349243,
     0.017257690, -0.129562378, -0.032379150, -0.841949463,
     1.077117920,  0.297210693,  0.150497437,  0.025817871,
     0.029281616,  0.000030518,  0.002243042,  0.000152588,
    -0.000045776, -0.001113892,  0.003173828, -0.018463135,
     0.014801025, -0.133590698, -0.050354004, -0.866363525,
     1.063217163,  0.271591187,  0.151596069,  0.021179199,
     0.028533936, -0.000442505,  0.002120972,  0.000137329,
    -0.000045776, -0.001205444,  0.003051758, -0.019577026,
     0.012115479, -0.137298584, -0.069168091, -0.890090942,
     1.048156738,  0.246505737,  0.152069092,  0.016708374,
     0.027725220, -0.000869751,  0.002014160,  0.000122070,
    -0.000061035, -0.001296997,  0.002883911, -0.020690918,
     0.009231567, -0.140670776, -0.088775635, -0.913055420,
     1.031936646,  0.221984863,  0.151962280,  0.012420654,
     0.026840210, -0.001266479,  0.001907349,  0.000106812,
    -0.000061035, -0.001388550,  0.002700806, -0.021789551,
     0.006134033, -0.143676758, -0.109161377, -0.935195923,
     1.014617920,  0.198059082,  0.151306152,  0.008316040,
     0.025909424, -0.001617432,  0.001785278,  0.000106812,
    -0.000076294, -0.001480103,  0.002487183, -0.022857666,
     0.002822876, -0.146255493, -0.130310059, -0.956481934,
     0.996246338,  0.174789429,  0.150115967,  0.004394531,
     0.024932861, -0.001937866,  0.001693726,  0.000091553,
    -0.000076294, -0.001586914,  0.002227783, -0.023910522,
    -0.000686646, -0.148422241, -0.152206421, -0.976852417,
     0.976852417,  0.152206421,  0.148422241,  0.000686646,
     0.023910522, -0.002227783,  0.001586914,  0.000076294,
    -0.000091553, -0.001693726,  0.001937866, -0.024932861,
    -0.004394531, -0.150115967, -0.174789429, -0.996246338,
     0.956481934,  0.130310059,  0.146255493, -0.002822876,
     0.022857666, -0.002487183,  0.001480103,  0.000076294,
    -0.000106812, -0.001785278,  0.001617432, -0.025909424,
    -0.008316040, -0.151306152, -0.198059082, -1.014617920,
     0.935195923,  0.109161377,  0.143676758, -0.006134033,
     0.021789551, -0.002700806,  0.001388550,  0.000061035,
    -0.000106812, -0.001907349,  0.001266479, -0.026840210,
    -0.012420654, -0.151962280, -0.221984863, -1.031936646,
     0.913055420,  0.088775635,  0.140670776, -0.009231567,
     0.020690918, -0.002883911,  0.001296997,  0.000061035,
    -0.000122070, -0.002014160,  0.000869751, -0.027725220,
    -0.016708374, -0.152069092, -0.246505737, -1.048156738,
     0.890090942,  0.069168091,  0.137298584, -0.012115479,
     0.019577026, -0.003051758,  0.001205444,  0.000045776,
    -0.000137329, -0.002120972,  0.000442505, -0.028533936,
    -0.021179199, -0.151596069, -0.271591187, -1.063217163,
     0.866363525,  0.050354004,  0.133590698, -0.014801025,
     0.018463135, -0.003173828,  0.001113892,  0.000045776,
    -0.000152588, -0.002243042, -0.000030518, -0.029281616,
    -0.025817871, -0.150497437, -0.297210693, -1.077117920,
     0.841949463,  0.032379150,  0.129562378, -0.017257690,
     0.017349243, -0.003280640,  0.001037598,  0.000030518,
    -0.000167847, -0.002349854, -0.000549316, -0.029937744,
    -0.030609131, -0.148773193, -0.323318481, -1.089782715,
     0.816864014,  0.015228271,  0.125259399, -0.019531250,
     0.016235352, -0.003372192,  0.000961304,  0.000030518,
    -0.000198364, -0.002456665, -0.001098633, -0.030532837,
    -0.035552979, -0.146362305, -0.349868774, -1.101211548,
     0.791213989, -0.001068115,  0.120697021, -0.021575928,
     0.015121460, -0.003417969,  0.000885010,  0.000030518,
    -0.000213623, -0.002578735, -0.001693726, -0.031005859,
    -0.040634155, -0.143264771, -0.376800537, -1.111373901,
     0.765029907, -0.016510010,  0.115921021, -0.023422241,
     0.014022827, -0.003463745,  0.000808716,  0.000030518,
    -0.000244141, -0.002685547, -0.002334595, -0.031387329,
    -0.045837402, -0.139450073, -0.404083252, -1.120223999,
     0.738372803, -0.031082153,  0.110946655, -0.025085449,
     0.012939453, -0.003479004,  0.000747681,  0.000015259,
    -0.000259399, -0.002792358, -0.003005981, -0.031661987,
    -0.051132202, -0.134887695, -0.431655884, -1.127746582,
     0.711318970, -0.044784546,  0.105819702, -0.026535034,
     0.011886597, -0.003479004,  0.000686646,  0.000015259,
    -0.000289917, -0.002899170, -0.003723145, -0.031814575,
    -0.056533813, -0.129577637, -0.459472656, -1.133926392,
     0.683914185, -0.057617188,  0.100540161, -0.027801514,
     0.010848999, -0.003463745,  0.000625610,  0.000015259,
    -0.000320435, -0.002990723, -0.004486084, -0.031845093,
    -0.061996460, -0.123474121, -0.487472534, -1.138763428,
     0.656219482, -0.069595337,  0.095169067, -0.028884888,
     0.009841919, -0.003433228,  0.000579834,  0.000015259,
    -0.000366211, -0.003082275, -0.005294800, -0.031738281,
    -0.067520142, -0.116577148, -0.515609741, -1.142211914,
     0.628295898, -0.080688477,  0.089706421, -0.029785156,
     0.008865356, -0.003387451,  0.000534058,  0.000015259,
    -0.000396729, -0.003173828, -0.006118774, -0.031478882,
    -0.073059082, -0.108856201, -0.543823242, -1.144287109,
     0.600219727, -0.090927124,  0.084182739, -0.030517578,
     0.007919312, -0.003326416,  0.000473022,  0.000015259);

{ TSynthesisFilter }

class constructor TSynthesisFilter.Create;
begin
  FCos1_64  := 1.0 / (2.0 * cos(MY_PI        / 64.0));
  FCos3_64  := 1.0 / (2.0 * cos(MY_PI * 3.0  / 64.0));
  FCos5_64  := 1.0 / (2.0 * cos(MY_PI * 5.0  / 64.0));
  FCos7_64  := 1.0 / (2.0 * cos(MY_PI * 7.0  / 64.0));
  FCos9_64  := 1.0 / (2.0 * cos(MY_PI * 9.0  / 64.0));
  FCos11_64 := 1.0 / (2.0 * cos(MY_PI * 11.0 / 64.0));
  FCos13_64 := 1.0 / (2.0 * cos(MY_PI * 13.0 / 64.0));
  FCos15_64 := 1.0 / (2.0 * cos(MY_PI * 15.0 / 64.0));
  FCos17_64 := 1.0 / (2.0 * cos(MY_PI * 17.0 / 64.0));
  FCos19_64 := 1.0 / (2.0 * cos(MY_PI * 19.0 / 64.0));
  FCos21_64 := 1.0 / (2.0 * cos(MY_PI * 21.0 / 64.0));
  FCos23_64 := 1.0 / (2.0 * cos(MY_PI * 23.0 / 64.0));
  FCos25_64 := 1.0 / (2.0 * cos(MY_PI * 25.0 / 64.0));
  FCos27_64 := 1.0 / (2.0 * cos(MY_PI * 27.0 / 64.0));
  FCos29_64 := 1.0 / (2.0 * cos(MY_PI * 29.0 / 64.0));
  FCos31_64 := 1.0 / (2.0 * cos(MY_PI * 31.0 / 64.0));
  FCos1_32  := 1.0 / (2.0 * cos(MY_PI        / 32.0));
  FCos3_32  := 1.0 / (2.0 * cos(MY_PI * 3.0  / 32.0));
  FCos5_32  := 1.0 / (2.0 * cos(MY_PI * 5.0  / 32.0));
  FCos7_32  := 1.0 / (2.0 * cos(MY_PI * 7.0  / 32.0));
  FCos9_32  := 1.0 / (2.0 * cos(MY_PI * 9.0  / 32.0));
  FCos11_32 := 1.0 / (2.0 * cos(MY_PI * 11.0 / 32.0));
  FCos13_32 := 1.0 / (2.0 * cos(MY_PI * 13.0 / 32.0));
  FCos15_32 := 1.0 / (2.0 * cos(MY_PI * 15.0 / 32.0));
  FCos1_16  := 1.0 / (2.0 * cos(MY_PI        / 16.0));
  FCos3_16  := 1.0 / (2.0 * cos(MY_PI * 3.0  / 16.0));
  FCos5_16  := 1.0 / (2.0 * cos(MY_PI * 5.0  / 16.0));
  FCos7_16  := 1.0 / (2.0 * cos(MY_PI * 7.0  / 16.0));
  FCos1_8   := 1.0 / (2.0 * cos(MY_PI        / 8.0));
  FCos3_8   := 1.0 / (2.0 * cos(MY_PI * 3.0  / 8.0));
  FCos1_4   := 1.0 / (2.0 * cos(MY_PI / 4.0));
end;

//==============================================================================
//
// TSynthesisFilter.CalculatePCMSamples
//
//==============================================================================
procedure TSynthesisFilter.CalculatePCMSamples(ABuffer: TOBuffer);
begin
  ComputeNewV;
  ComputePCMSample(ABuffer);

  FActualWritePos := (FActualWritePos + 1) and $f;
  if (FActualV = @FV1) then
    FActualV := @FV2
  else
    FActualV := @FV1;

  FillChar(FSamples, Sizeof(FSamples), 0);
end;

//==============================================================================
//
// TSynthesisFilter.Clip
//
//==============================================================================
function TSynthesisFilter.Clip(ASample: Single): SmallInt;
var
  LSamp: Integer;
begin
  LSamp := Round(ASample);
  if LSamp > 32767 then
    result := 32767
  else if LSamp < -32768 then
    result := -32768
  else
    result := LSamp;
end;

//==============================================================================
//
// TSynthesisFilter.ComputeNewV
//
//==============================================================================
procedure TSynthesisFilter.ComputeNewV;
var
  LNewV: array[0..31] of Single;  // new V[0-15] and V[33-48] of Figure 3-A.2 in ISO DIS 11172-3
  LP: array[0..15] of Single;
  LPp: array[0..15] of Single;
  LX1, LX2: PSingleArray;
  LTmp1, LTmp2: Single;
begin
  // compute new values via a fast cosine transform:
  LX1 := @FSamples;

  LP[0] := LX1[0] + LX1[31];
  LP[1] := LX1[1] + LX1[30];
  LP[2] := LX1[2] + LX1[29];
  LP[3] := LX1[3] + LX1[28];
  LP[4] := LX1[4] + LX1[27];
  LP[5] := LX1[5] + LX1[26];
  LP[6] := LX1[6] + LX1[25];
  LP[7] := LX1[7] + LX1[24];
  LP[8] := LX1[8] + LX1[23];
  LP[9] := LX1[9] + LX1[22];
  LP[10] := LX1[10] + LX1[21];
  LP[11] := LX1[11] + LX1[20];
  LP[12] := LX1[12] + LX1[19];
  LP[13] := LX1[13] + LX1[18];
  LP[14] := LX1[14] + LX1[17];
  LP[15] := LX1[15] + LX1[16];

  LPp[0] := LP[0] + LP[15];
  LPp[1] := LP[1] + LP[14];
  LPp[2] := LP[2] + LP[13];
  LPp[3] := LP[3] + LP[12];
  LPp[4] := LP[4] + LP[11];
  LPp[5] := LP[5] + LP[10];
  LPp[6] := LP[6] + LP[9];
  LPp[7] := LP[7] + LP[8];
  LPp[8] := (LP[0] - LP[15]) * FCos1_32;
  LPp[9] := (LP[1] - LP[14]) * FCos3_32;
  LPp[10] := (LP[2] - LP[13]) * FCos5_32;
  LPp[11] := (LP[3] - LP[12]) * FCos7_32;
  LPp[12] := (LP[4] - LP[11]) * FCos9_32;
  LPp[13] := (LP[5] - LP[10]) * FCos11_32;
  LPp[14] := (LP[6] - LP[9]) * FCos13_32;
  LPp[15] := (LP[7] - LP[8]) * FCos15_32;

  LP[0] := LPp[0] + LPp[7];
  LP[1] := LPp[1] + LPp[6];
  LP[2] := LPp[2] + LPp[5];
  LP[3] := LPp[3] + LPp[4];
  LP[4] := (LPp[0] - LPp[7]) * FCos1_16;
  LP[5] := (LPp[1] - LPp[6]) * FCos3_16;
  LP[6] := (LPp[2] - LPp[5]) * FCos5_16;
  LP[7] := (LPp[3] - LPp[4]) * FCos7_16;
  LP[8] := LPp[8] + LPp[15];
  LP[9] := LPp[9] + LPp[14];
  LP[10] := LPp[10] + LPp[13];
  LP[11] := LPp[11] + LPp[12];
  LP[12] := (LPp[8] - LPp[15]) * FCos1_16;
  LP[13] := (LPp[9] - LPp[14]) * FCos3_16;
  LP[14] := (LPp[10] - LPp[13]) * FCos5_16;
  LP[15] := (LPp[11] - LPp[12]) * FCos7_16;

  LPp[0] := LP[0] + LP[3];
  LPp[1] := LP[1] + LP[2];
  LPp[2] := (LP[0] - LP[3]) * FCos1_8;
  LPp[3] := (LP[1] - LP[2]) * FCos3_8;
  LPp[4] := LP[4] + LP[7];
  LPp[5] := LP[5] + LP[6];
  LPp[6] := (LP[4] - LP[7]) * FCos1_8;
  LPp[7] := (LP[5] - LP[6]) * FCos3_8;
  LPp[8] := LP[8] + LP[11];
  LPp[9] := LP[9] + LP[10];
  LPp[10] := (LP[8] - LP[11]) * FCos1_8;
  LPp[11] := (LP[9] - LP[10]) * FCos3_8;
  LPp[12] := LP[12] + LP[15];
  LPp[13] := LP[13] + LP[14];
  LPp[14] := (LP[12] - LP[15]) * FCos1_8;
  LPp[15] := (LP[13] - LP[14]) * FCos3_8;

  LP[0] := LPp[0] + LPp[1];
  LP[1] := (LPp[0] - LPp[1]) * FCos1_4;
  LP[2] := LPp[2] + LPp[3];
  LP[3] := (LPp[2] - LPp[3]) * FCos1_4;
  LP[4] := LPp[4] + LPp[5];
  LP[5] := (LPp[4] - LPp[5]) * FCos1_4;
  LP[6] := LPp[6] + LPp[7];
  LP[7] := (LPp[6] - LPp[7]) * FCos1_4;
  LP[8] := LPp[8] + LPp[9];
  LP[9] := (LPp[8] - LPp[9]) * FCos1_4;
  LP[10] := LPp[10] + LPp[11];
  LP[11] := (LPp[10] - LPp[11]) * FCos1_4;
  LP[12] := LPp[12] + LPp[13];
  LP[13] := (LPp[12] - LPp[13]) * FCos1_4;
  LP[14] := LPp[14] + LPp[15];
  LP[15] := (LPp[14] - LPp[15]) * FCos1_4;

  LNewV[12] := LP[7];
  LNewV[4] := LNewV[12] + LP[5];
  LNewV[36-17] := -LNewV[4] - LP[6];
  LNewV[44-17] := -LP[6] - LP[7] - LP[4];
  LNewV[14] := LP[15];
  LNewV[10] := LNewV[14] + LP[11];
  LNewV[6] := LNewV[10] + LP[13];
  LNewV[2] := LP[15] + LP[13] + LP[9];
  LNewV[34-17] := -LNewV[2] - LP[14];
  LTmp1 := -LP[14] - LP[15] - LP[10] - LP[11];
  LNewV[38-17] := LTmp1 - LP[13];
  LNewV[46-17] := -LP[14] - LP[15] - LP[12] - LP[8];
  LNewV[42-17] := LTmp1 - LP[12];
  LNewV[48-17] := -LP[0];
  LNewV[0] := LP[1];
  LNewV[8] := LP[3];
  LNewV[40-17] := -LNewV[8] - LP[2];

  LP[0] := (LX1[0] - LX1[31]) * FCos1_64;
  LP[1] := (LX1[1] - LX1[30]) * FCos3_64;
  LP[2] := (LX1[2] - LX1[29]) * FCos5_64;
  LP[3] := (LX1[3] - LX1[28]) * FCos7_64;
  LP[4] := (LX1[4] - LX1[27]) * FCos9_64;
  LP[5] := (LX1[5] - LX1[26]) * FCos11_64;
  LP[6] := (LX1[6] - LX1[25]) * FCos13_64;
  LP[7] := (LX1[7] - LX1[24]) * FCos15_64;
  LP[8] := (LX1[8] - LX1[23]) * FCos17_64;
  LP[9] := (LX1[9] - LX1[22]) * FCos19_64;
  LP[10] := (LX1[10] - LX1[21]) * FCos21_64;
  LP[11] := (LX1[11] - LX1[20]) * FCos23_64;
  LP[12] := (LX1[12] - LX1[19]) * FCos25_64;
  LP[13] := (LX1[13] - LX1[18]) * FCos27_64;
  LP[14] := (LX1[14] - LX1[17]) * FCos29_64;
  LP[15] := (LX1[15] - LX1[16]) * FCos31_64;

  LPp[0] := LP[0] + LP[15];
  LPp[1] := LP[1] + LP[14];
  LPp[2] := LP[2] + LP[13];
  LPp[3] := LP[3] + LP[12];
  LPp[4] := LP[4] + LP[11];
  LPp[5] := LP[5] + LP[10];
  LPp[6] := LP[6] + LP[9];
  LPp[7] := LP[7] + LP[8];
  LPp[8] := (LP[0] - LP[15]) * FCos1_32;
  LPp[9] := (LP[1] - LP[14]) * FCos3_32;
  LPp[10] := (LP[2] - LP[13]) * FCos5_32;
  LPp[11] := (LP[3] - LP[12]) * FCos7_32;
  LPp[12] := (LP[4] - LP[11]) * FCos9_32;
  LPp[13] := (LP[5] - LP[10]) * FCos11_32;
  LPp[14] := (LP[6] - LP[9]) * FCos13_32;
  LPp[15] := (LP[7] - LP[8]) * FCos15_32;

  LP[0] := LPp[0] + LPp[7];
  LP[1] := LPp[1] + LPp[6];
  LP[2] := LPp[2] + LPp[5];
  LP[3] := LPp[3] + LPp[4];
  LP[4] := (LPp[0] - LPp[7]) * FCos1_16;
  LP[5] := (LPp[1] - LPp[6]) * FCos3_16;
  LP[6] := (LPp[2] - LPp[5]) * FCos5_16;
  LP[7] := (LPp[3] - LPp[4]) * FCos7_16;
  LP[8] := LPp[8] + LPp[15];
  LP[9] := LPp[9] + LPp[14];
  LP[10] := LPp[10] + LPp[13];
  LP[11] := LPp[11] + LPp[12];
  LP[12] := (LPp[8] - LPp[15]) * FCos1_16;
  LP[13] := (LPp[9] - LPp[14]) * FCos3_16;
  LP[14] := (LPp[10] - LPp[13]) * FCos5_16;
  LP[15] := (LPp[11] - LPp[12]) * FCos7_16;

  LPp[0] := LP[0] + LP[3];
  LPp[1] := LP[1] + LP[2];
  LPp[2] := (LP[0] - LP[3]) * FCos1_8;
  LPp[3] := (LP[1] - LP[2]) * FCos3_8;
  LPp[4] := LP[4] + LP[7];
  LPp[5] := LP[5] + LP[6];
  LPp[6] := (LP[4] - LP[7]) * FCos1_8;
  LPp[7] := (LP[5] - LP[6]) * FCos3_8;
  LPp[8] := LP[8] + LP[11];
  LPp[9] := LP[9] + LP[10];
  LPp[10] := (LP[8] - LP[11]) * FCos1_8;
  LPp[11] := (LP[9] - LP[10]) * FCos3_8;
  LPp[12] := LP[12] + LP[15];
  LPp[13] := LP[13] + LP[14];
  LPp[14] := (LP[12] - LP[15]) * FCos1_8;
  LPp[15] := (LP[13] - LP[14]) * FCos3_8;

  LP[0] := LPp[0] + LPp[1];
  LP[1] := (LPp[0] - LPp[1]) * FCos1_4;
  LP[2] := LPp[2] + LPp[3];
  LP[3] := (LPp[2] - LPp[3]) * FCos1_4;
  LP[4] := LPp[4] + LPp[5];
  LP[5] := (LPp[4] - LPp[5]) * FCos1_4;
  LP[6] := LPp[6] + LPp[7];
  LP[7] := (LPp[6] - LPp[7]) * FCos1_4;
  LP[8] := LPp[8] + LPp[9];
  LP[9] := (LPp[8] - LPp[9]) * FCos1_4;
  LP[10] := LPp[10] + LPp[11];
  LP[11] := (LPp[10] - LPp[11]) * FCos1_4;
  LP[12] := LPp[12] + LPp[13];
  LP[13] := (LPp[12] - LPp[13]) * FCos1_4;
  LP[14] := LPp[14] + LPp[15];
  LP[15] := (LPp[14] - LPp[15]) * FCos1_4;

  LNewV[15] := LP[15];
  LNewV[13] := LNewV[15] + LP[7];
  LNewV[11] := LNewV[13] + LP[11];
  LNewV[5] := LNewV[11] + LP[5] + LP[13];
  LNewV[9] := LP[15] + LP[11] + LP[3];
  LNewV[7] := LNewV[9] + LP[13];
  LTmp1 := LP[13] + LP[15] + LP[9];
  LNewV[1] := LTmp1 + LP[1];
  LNewV[33-17] := -LNewV[1]- LP[14];
  LNewV[3] := LTmp1 + LP[5] + LP[7];
  LNewV[35-17] := -LNewV[3] - LP[6] - LP[14];

  LTmp1 := -LP[10] - LP[11] - LP[14] - LP[15];
  LNewV[39-17] := LTmp1 - LP[13] - LP[2] - LP[3];
  LNewV[37-17] := LTmp1 - LP[13] - LP[5] - LP[6] - LP[7];
  LNewV[41-17] := LTmp1 - LP[12] - LP[2] - LP[3];
  LTmp2 := LP[4] + LP[6] + LP[7];
  LNewV[43-17] := LTmp1 - LP[12] - LTmp2;
  LTmp1 := -LP[8] - LP[12] - LP[14] - LP[15];
  LNewV[47-17] := LTmp1 - LP[0];
  LNewV[45-17] := LTmp1 - LTmp2;

  // insert V[0-15] (== new_v[0-15]) into actual v:
  LX1 := @LNewV;
  LX2 := @FActualV[FActualWritePos];
  LX2[0] := LX1[0];
  LX2[16] := LX1[1];
  LX2[32] := LX1[2];
  LX2[48] := LX1[3];
  LX2[64] := LX1[4];
  LX2[80] := LX1[5];
  LX2[96] := LX1[6];
  LX2[112] := LX1[7];
  LX2[128] := LX1[8];
  LX2[144] := LX1[9];
  LX2[160] := LX1[10];
  LX2[176] := LX1[11];
  LX2[192] := LX1[12];
  LX2[208] := LX1[13];
  LX2[224] := LX1[14];
  LX2[240] := LX1[15];

  // V[16] is always 0.0:
  LX2[256] := 0.0;

  // insert V[17-31] (== -new_v[15-1]) into actual v:
  LX2[272] := -LX1[15];
  LX2[288] := -LX1[14];
  LX2[304] := -LX1[13];
  LX2[320] := -LX1[12];
  LX2[336] := -LX1[11];
  LX2[352] := -LX1[10];
  LX2[368] := -LX1[9];
  LX2[384] := -LX1[8];
  LX2[400] := -LX1[7];
  LX2[416] := -LX1[6];
  LX2[432] := -LX1[5];
  LX2[448] := -LX1[4];
  LX2[464] := -LX1[3];
  LX2[480] := -LX1[2];
  LX2[496] := -LX1[1];

  // insert V[32] (== -new_v[0]) into other v:
  if (FActualV = @FV1) then
    LX2 := @FV2[FActualWritePos]
  else
    LX2 := @FV1[FActualWritePos];

  LX2[0] := -LX1[0];

  // insert V[33-48] (== new_v[16-31]) into other v:
  LX2[16] := LX1[16];
  LX2[32] := LX1[17];
  LX2[48] := LX1[18];
  LX2[64] := LX1[19];
  LX2[80] := LX1[20];
  LX2[96] := LX1[21];
  LX2[112] := LX1[22];
  LX2[128] := LX1[23];
  LX2[144] := LX1[24];
  LX2[160] := LX1[25];
  LX2[176] := LX1[26];
  LX2[192] := LX1[27];
  LX2[208] := LX1[28];
  LX2[224] := LX1[29];
  LX2[240] := LX1[30];
  LX2[256] := LX1[31];

  // insert V[49-63] (==new_v[30-16]) into other v:
  LX2[272] := LX1[30];
  LX2[288] := LX1[29];
  LX2[304] := LX1[28];
  LX2[320] := LX1[27];
  LX2[336] := LX1[26];
  LX2[352] := LX1[25];
  LX2[368] := LX1[24];
  LX2[384] := LX1[23];
  LX2[400] := LX1[22];
  LX2[416] := LX1[21];
  LX2[432] := LX1[20];
  LX2[448] := LX1[19];
  LX2[464] := LX1[18];
  LX2[480] := LX1[17];
  LX2[496] := LX1[16];
end;

//==============================================================================
//
// TSynthesisFilter.ComputePCMSample
//
//==============================================================================
procedure TSynthesisFilter.ComputePCMSample(ABuffer: TOBuffer);
var LVp: PSingleArray;
    LDp: PSingleArray;
    LPcmSample: Single;
begin
  LVp := FActualV;

  // switch depending on the value for actual_write_pos
  case FActualWritePos of
    0:
    begin
      // fat chance of having this loop unroll
      LDp := @d;
      while (NativeUInt(LDp) < NativeUInt(@d) + (32 * 16 * 4)) do
      begin
        LPcmSample := (((LVp[0] * LDp[0]) +
                (LVp[15] * LDp[1]) +
                (LVp[14] * LDp[2]) +
                (LVp[13] * LDp[3]) +
                (LVp[12] * LDp[4]) +
                (LVp[11] * LDp[5]) +
                (LVp[10] * LDp[6]) +
                (LVp[9] * LDp[7]) +
                (LVp[8] * LDp[8]) +
                (LVp[7] * LDp[9]) +
                (LVp[6] * LDp[10]) +
                (LVp[5] * LDp[11]) +
                (LVp[4] * LDp[12]) +
                (LVp[3] * LDp[13]) +
                (LVp[2] * LDp[14]) +
                (LVp[1] * LDp[15])
                ) * FScaleFactor);

        ABuffer.Append(FChannel, Clip(LPcmSample));
        inc(PByte(LDp), 16*4);
        inc(PByte(LVp), 16*4);
      end;
    end;

    1:
    begin
      // fat chance of having this loop unroll
      LDp := @d;
      while (NativeUInt(LDp) < NativeUInt(@d) + (32 * 16 * 4)) do
      begin
        LPcmSample := (((LVp[1] * LDp[0]) +
                (LVp[0] * LDp[1]) +
                (LVp[15] * LDp[2]) +
                (LVp[14] * LDp[3]) +
                (LVp[13] * LDp[4]) +
                (LVp[12] * LDp[5]) +
                (LVp[11] * LDp[6]) +
                (LVp[10] * LDp[7]) +
                (LVp[9] * LDp[8]) +
                (LVp[8] * LDp[9]) +
                (LVp[7] * LDp[10]) +
                (LVp[6] * LDp[11]) +
                (LVp[5] * LDp[12]) +
                (LVp[4] * LDp[13]) +
                (LVp[3] * LDp[14]) +
                (LVp[2] * LDp[15])
                ) * FScaleFactor);

        ABuffer.Append(FChannel, Clip(LPcmSample));
        inc(PByte(LDp), 16*4);
        inc(PByte(LVp), 16*4);
      end;
    end;

    2:
    begin
      // fat chance of having this loop unroll
      LDp := @d;
      while (NativeUInt(LDp) < NativeUInt(@d) + (32 * 16 * 4)) do
      begin
        LPcmSample := (((LVp[2] * LDp[0]) +
                (LVp[1] * LDp[1]) +
                (LVp[0] * LDp[2]) +
                (LVp[15] * LDp[3]) +
                (LVp[14] * LDp[4]) +
                (LVp[13] * LDp[5]) +
                (LVp[12] * LDp[6]) +
                (LVp[11] * LDp[7]) +
                (LVp[10] * LDp[8]) +
                (LVp[9] * LDp[9]) +
                (LVp[8] * LDp[10]) +
                (LVp[7] * LDp[11]) +
                (LVp[6] * LDp[12]) +
                (LVp[5] * LDp[13]) +
                (LVp[4] * LDp[14]) +
                (LVp[3] * LDp[15])
                ) * FScaleFactor);

        ABuffer.Append(FChannel, Clip(LPcmSample));
        inc(PByte(LDp), 16*4);
        inc(PByte(LVp), 16*4);
      end;
    end;

    3:
    begin
      // fat chance of having this loop unroll
      LDp := @d;
      while (NativeUInt(LDp) < NativeUInt(@d) + (32 * 16 * 4)) do
      begin
        LPcmSample := (((LVp[3] * LDp[0]) +
                (LVp[2] * LDp[1]) +
                (LVp[1] * LDp[2]) +
                (LVp[0] * LDp[3]) +
                (LVp[15] * LDp[4]) +
                (LVp[14] * LDp[5]) +
                (LVp[13] * LDp[6]) +
                (LVp[12] * LDp[7]) +
                (LVp[11] * LDp[8]) +
                (LVp[10] * LDp[9]) +
                (LVp[9] * LDp[10]) +
                (LVp[8] * LDp[11]) +
                (LVp[7] * LDp[12]) +
                (LVp[6] * LDp[13]) +
                (LVp[5] * LDp[14]) +
                (LVp[4] * LDp[15])
                ) * FScaleFactor);

        ABuffer.Append(FChannel, Clip(LPcmSample));
        inc(PByte(LDp), 16*4);
        inc(PByte(LVp), 16*4);
      end;
    end;

    4:
    begin
      // fat chance of having this loop unroll
      LDp := @d;
      while (NativeUInt(LDp) < NativeUInt(@d) + (32 * 16 * 4)) do
      begin
        LPcmSample := (((LVp[4] * LDp[0]) +
                (LVp[3] * LDp[1]) +
                (LVp[2] * LDp[2]) +
                (LVp[1] * LDp[3]) +
                (LVp[0] * LDp[4]) +
                (LVp[15] * LDp[5]) +
                (LVp[14] * LDp[6]) +
                (LVp[13] * LDp[7]) +
                (LVp[12] * LDp[8]) +
                (LVp[11] * LDp[9]) +
                (LVp[10] * LDp[10]) +
                (LVp[9] * LDp[11]) +
                (LVp[8] * LDp[12]) +
                (LVp[7] * LDp[13]) +
                (LVp[6] * LDp[14]) +
                (LVp[5] * LDp[15])
                ) * FScaleFactor);

        ABuffer.Append(FChannel, Clip(LPcmSample));
        inc(PByte(LDp), 16*4);
        inc(PByte(LVp), 16*4);
      end;
    end;

    5:
    begin
      // fat chance of having this loop unroll
      LDp := @d;
      while (NativeUInt(LDp) < NativeUInt(@d) + (32 * 16 * 4)) do
      begin
        LPcmSample := (((LVp[5] * LDp[0]) +
                (LVp[4] * LDp[1]) +
                (LVp[3] * LDp[2]) +
                (LVp[2] * LDp[3]) +
                (LVp[1] * LDp[4]) +
                (LVp[0] * LDp[5]) +
                (LVp[15] * LDp[6]) +
                (LVp[14] * LDp[7]) +
                (LVp[13] * LDp[8]) +
                (LVp[12] * LDp[9]) +
                (LVp[11] * LDp[10]) +
                (LVp[10] * LDp[11]) +
                (LVp[9] * LDp[12]) +
                (LVp[8] * LDp[13]) +
                (LVp[7] * LDp[14]) +
                (LVp[6] * LDp[15])
                ) * FScaleFactor);

        ABuffer.Append(FChannel, Clip(LPcmSample));
        inc(PByte(LDp), 16*4);
        inc(PByte(LVp), 16*4);
      end;
    end;

    6:
    begin
      // fat chance of having this loop unroll
      LDp := @d;
      while (NativeUInt(LDp) < NativeUInt(@d) + (32 * 16 * 4)) do
      begin
        LPcmSample := (((LVp[6] * LDp[0]) +
                (LVp[5] * LDp[1]) +
                (LVp[4] * LDp[2]) +
                (LVp[3] * LDp[3]) +
                (LVp[2] * LDp[4]) +
                (LVp[1] * LDp[5]) +
                (LVp[0] * LDp[6]) +
                (LVp[15] * LDp[7]) +
                (LVp[14] * LDp[8]) +
                (LVp[13] * LDp[9]) +
                (LVp[12] * LDp[10]) +
                (LVp[11] * LDp[11]) +
                (LVp[10] * LDp[12]) +
                (LVp[9] * LDp[13]) +
                (LVp[8] * LDp[14]) +
                (LVp[7] * LDp[15])
                ) * FScaleFactor);

        ABuffer.Append(FChannel, Clip(LPcmSample));
        inc(PByte(LDp), 16*4);
        inc(PByte(LVp), 16*4);
      end;
    end;

    7:
    begin
      // fat chance of having this loop unroll
      LDp := @d;
      while (NativeUInt(LDp) < NativeUInt(@d) + (32 * 16 * 4)) do
      begin
        LPcmSample := (((LVp[7] * LDp[0]) +
                (LVp[6] * LDp[1]) +
                (LVp[5] * LDp[2]) +
                (LVp[4] * LDp[3]) +
                (LVp[3] * LDp[4]) +
                (LVp[2] * LDp[5]) +
                (LVp[1] * LDp[6]) +
                (LVp[0] * LDp[7]) +
                (LVp[15] * LDp[8]) +
                (LVp[14] * LDp[9]) +
                (LVp[13] * LDp[10]) +
                (LVp[12] * LDp[11]) +
                (LVp[11] * LDp[12]) +
                (LVp[10] * LDp[13]) +
                (LVp[9] * LDp[14]) +
                (LVp[8] * LDp[15])
                ) * FScaleFactor);

        ABuffer.Append(FChannel, Clip(LPcmSample));
        inc(PByte(LDp), 16*4);
        inc(PByte(LVp), 16*4);
      end;
    end;

    8:
    begin
      // fat chance of having this loop unroll
      LDp := @d;
      while (NativeUInt(LDp) < NativeUInt(@d) + (32 * 16 * 4)) do
      begin
        LPcmSample := (((LVp[8] * LDp[0]) +
                (LVp[7] * LDp[1]) +
                (LVp[6] * LDp[2]) +
                (LVp[5] * LDp[3]) +
                (LVp[4] * LDp[4]) +
                (LVp[3] * LDp[5]) +
                (LVp[2] * LDp[6]) +
                (LVp[1] * LDp[7]) +
                (LVp[0] * LDp[8]) +
                (LVp[15] * LDp[9]) +
                (LVp[14] * LDp[10]) +
                (LVp[13] * LDp[11]) +
                (LVp[12] * LDp[12]) +
                (LVp[11] * LDp[13]) +
                (LVp[10] * LDp[14]) +
                (LVp[9] * LDp[15])
                ) * FScaleFactor);

        ABuffer.Append(FChannel, Clip(LPcmSample));
        inc(PByte(LDp), 16*4);
        inc(PByte(LVp), 16*4);
      end;
    end;

    9:
    begin
      // fat chance of having this loop unroll
      LDp := @d;
      while (NativeUInt(LDp) < NativeUInt(@d) + (32 * 16 * 4)) do
      begin
        LPcmSample := (((LVp[9] * LDp[0]) +
                (LVp[8] * LDp[1]) +
                (LVp[7] * LDp[2]) +
                (LVp[6] * LDp[3]) +
                (LVp[5] * LDp[4]) +
                (LVp[4] * LDp[5]) +
                (LVp[3] * LDp[6]) +
                (LVp[2] * LDp[7]) +
                (LVp[1] * LDp[8]) +
                (LVp[0] * LDp[9]) +
                (LVp[15] * LDp[10]) +
                (LVp[14] * LDp[11]) +
                (LVp[13] * LDp[12]) +
                (LVp[12] * LDp[13]) +
                (LVp[11] * LDp[14]) +
                (LVp[10] * LDp[15])
                ) * FScaleFactor);

        ABuffer.Append(FChannel, Clip(LPcmSample));
        inc(PByte(LDp), 16*4);
        inc(PByte(LVp), 16*4);
      end;
    end;

    10:
    begin
      // fat chance of having this loop unroll
      LDp := @d;
      while (NativeUInt(LDp) < NativeUInt(@d) + (32 * 16 * 4)) do
      begin
        LPcmSample := (((LVp[10] * LDp[0]) +
                (LVp[9] * LDp[1]) +
                (LVp[8] * LDp[2]) +
                (LVp[7] * LDp[3]) +
                (LVp[6] * LDp[4]) +
                (LVp[5] * LDp[5]) +
                (LVp[4] * LDp[6]) +
                (LVp[3] * LDp[7]) +
                (LVp[2] * LDp[8]) +
                (LVp[1] * LDp[9]) +
                (LVp[0] * LDp[10]) +
                (LVp[15] * LDp[11]) +
                (LVp[14] * LDp[12]) +
                (LVp[13] * LDp[13]) +
                (LVp[12] * LDp[14]) +
                (LVp[11] * LDp[15])
                ) * FScaleFactor);

        ABuffer.Append(FChannel, Clip(LPcmSample));
        inc(PByte(LDp), 16*4);
        inc(PByte(LVp), 16*4);
      end;
    end;

    11:
    begin
      // fat chance of having this loop unroll
      LDp := @d;
      while (NativeUInt(LDp) < NativeUInt(@d) + (32 * 16 * 4)) do
      begin
        LPcmSample := (((LVp[11] * LDp[0]) +
                (LVp[10] * LDp[1]) +
                (LVp[9] * LDp[2]) +
                (LVp[8] * LDp[3]) +
                (LVp[7] * LDp[4]) +
                (LVp[6] * LDp[5]) +
                (LVp[5] * LDp[6]) +
                (LVp[4] * LDp[7]) +
                (LVp[3] * LDp[8]) +
                (LVp[2] * LDp[9]) +
                (LVp[1] * LDp[10]) +
                (LVp[0] * LDp[11]) +
                (LVp[15] * LDp[12]) +
                (LVp[14] * LDp[13]) +
                (LVp[13] * LDp[14]) +
                (LVp[12] * LDp[15])
                ) * FScaleFactor);

        ABuffer.Append(FChannel, Clip(LPcmSample));
        inc(PByte(LDp), 16*4);
        inc(PByte(LVp), 16*4);
      end;
    end;

    12:
    begin
      // fat chance of having this loop unroll
      LDp := @d;
      while (NativeUInt(LDp) < NativeUInt(@d) + (32 * 16 * 4)) do
      begin
        LPcmSample := (((LVp[12] * LDp[0]) +
                (LVp[11] * LDp[1]) +
                (LVp[10] * LDp[2]) +
                (LVp[9] * LDp[3]) +
                (LVp[8] * LDp[4]) +
                (LVp[7] * LDp[5]) +
                (LVp[6] * LDp[6]) +
                (LVp[5] * LDp[7]) +
                (LVp[4] * LDp[8]) +
                (LVp[3] * LDp[9]) +
                (LVp[2] * LDp[10]) +
                (LVp[1] * LDp[11]) +
                (LVp[0] * LDp[12]) +
                (LVp[15] * LDp[13]) +
                (LVp[14] * LDp[14]) +
                (LVp[13] * LDp[15])
                ) * FScaleFactor);

        ABuffer.Append(FChannel, Clip(LPcmSample));
        inc(PByte(LDp), 16*4);
        inc(PByte(LVp), 16*4);
      end;
    end;

    13:
    begin
      // fat chance of having this loop unroll
      LDp := @d;
      while (NativeUInt(LDp) < NativeUInt(@d) + (32 * 16 * 4)) do
      begin
        LPcmSample := (((LVp[13] * LDp[0]) +
                (LVp[12] * LDp[1]) +
                (LVp[11] * LDp[2]) +
                (LVp[10] * LDp[3]) +
                (LVp[9] * LDp[4]) +
                (LVp[8] * LDp[5]) +
                (LVp[7] * LDp[6]) +
                (LVp[6] * LDp[7]) +
                (LVp[5] * LDp[8]) +
                (LVp[4] * LDp[9]) +
                (LVp[3] * LDp[10]) +
                (LVp[2] * LDp[11]) +
                (LVp[1] * LDp[12]) +
                (LVp[0] * LDp[13]) +
                (LVp[15] * LDp[14]) +
                (LVp[14] * LDp[15])
                ) * FScaleFactor);

        ABuffer.Append(FChannel, Clip(LPcmSample));
        inc(PByte(LDp), 16*4);
        inc(PByte(LVp), 16*4);
      end;
    end;

    14:
    begin
      // fat chance of having this loop unroll
      LDp := @d;
      while (NativeUInt(LDp) < NativeUInt(@d) + (32 * 16 * 4)) do
      begin
        LPcmSample := (((LVp[14] * LDp[0]) +
                (LVp[13] * LDp[1]) +
                (LVp[12] * LDp[2]) +
                (LVp[11] * LDp[3]) +
                (LVp[10] * LDp[4]) +
                (LVp[9] * LDp[5]) +
                (LVp[8] * LDp[6]) +
                (LVp[7] * LDp[7]) +
                (LVp[6] * LDp[8]) +
                (LVp[5] * LDp[9]) +
                (LVp[4] * LDp[10]) +
                (LVp[3] * LDp[11]) +
                (LVp[2] * LDp[12]) +
                (LVp[1] * LDp[13]) +
                (LVp[0] * LDp[14]) +
                (LVp[15] * LDp[15])
                ) * FScaleFactor);

        ABuffer.Append(FChannel, Clip(LPcmSample));
        inc(PByte(LDp), 16*4);
        inc(PByte(LVp), 16*4);
      end;
    end;

    15:
    begin
      // fat chance of having this loop unroll
      LDp := @d;
      while (NativeUInt(LDp) < NativeUInt(@d) + (32 * 16 * 4)) do
      begin
        LPcmSample := (((LVp[15] * LDp[0]) +
                (LVp[14] * LDp[1]) +
                (LVp[13] * LDp[2]) +
                (LVp[12] * LDp[3]) +
                (LVp[11] * LDp[4]) +
                (LVp[10] * LDp[5]) +
                (LVp[9] * LDp[6]) +
                (LVp[8] * LDp[7]) +
                (LVp[7] * LDp[8]) +
                (LVp[6] * LDp[9]) +
                (LVp[5] * LDp[10]) +
                (LVp[4] * LDp[11]) +
                (LVp[3] * LDp[12]) +
                (LVp[2] * LDp[13]) +
                (LVp[1] * LDp[14]) +
                (LVp[0] * LDp[15])
                ) * FScaleFactor);

        ABuffer.Append(FChannel, Clip(LPcmSample));
        inc(PByte(LDp), 16*4);
        inc(PByte(LVp), 16*4);
      end;
    end;
  end;
end;

//==============================================================================
//
// TSynthesisFilter.Create
//
//==============================================================================
constructor TSynthesisFilter.Create(AChannelNumber: Cardinal;
  AScaleFactor: Single);
begin
  Reset;

  FChannel := AChannelNumber;
  FScalefactor := AScaleFactor;
end;

//==============================================================================
//
// TSynthesisFilter.InputSample
//
//==============================================================================
procedure TSynthesisFilter.InputSample(ASample: Single;
  ASubBandNumber: Cardinal);
begin
  FSamples[ASubBandNumber] := ASample;
end;

//==============================================================================
//
// TSynthesisFilter.Reset
//
//==============================================================================
procedure TSynthesisFilter.Reset;
begin
  FillChar(FV1, sizeof(FV1), 0);
  FillChar(FV2, sizeof(FV2), 0);
  FillChar(FSamples, sizeof(FSamples), 0);

  FActualV := @FV1;
  FActualWritePos := 15;
end;

end.
