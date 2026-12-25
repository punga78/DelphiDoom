//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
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
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_hires;

{$I Doom32.inc}

// Description
// Hi resolution support

interface

uses
  d_delphi,
  m_fixed;

type
  videomode_t = (
    vm8bit,
    vm32bit
  );

const
  DL_LOWEST = 0;
  DL_LOW = 1;
  DL_MEDIUM = 2;
  DL_NORMAL = 3;
  DL_HIRES = 4;
  DL_ULTRARES = 5;
  DL_NUMRESOLUTIONS = 6;

const
  detailStrings: array[0..DL_NUMRESOLUTIONS - 1] of string = ('LOWEST', 'LOW', 'MEDIUM', 'NORMAL', 'HIGH', 'ULTRA');
  flatfilteringstrings: array[boolean] of string = ('NORMAL', 'EXTREME');

//==============================================================================
//
// R_ColorLightAverage
//
//==============================================================================

//==============================================================================
//
// R_InverseLightAverage
//
//==============================================================================

//==============================================================================
//
// R_InverseLight
//
//==============================================================================

//==============================================================================
//
// R_ColorLightAdd
//
//==============================================================================

const
  DC_HIRESBITS = 3;
  DC_HIRESFACTOR = 1 shl DC_HIRESBITS;

type
  hirestable_t = array[0..DC_HIRESFACTOR - 1, 0..255, 0..255] of Cardinal;
  hiresmodtable_t = array[0..255, 0..255] of Cardinal;
  Phiresmodtable_t = ^hiresmodtable_t;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererHires = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // issue #277: the former unit variables first, in their order
      allowlowdetails: boolean = true;
      allowhidetails: boolean = true;
      optimizedcolumnrendering: Boolean = true;
      setdetail: integer = -1;
      recalctables32needed: boolean = true;
    class var
      // issue #277: the former unit variables first, in their order (same addresses)
      detailLevel: integer;
      extremeflatfiltering: boolean;
      usetransparentsprites: boolean;
      useexternaltextures: boolean;
      dc_32bittexturepaletteeffects: boolean;
      videomode: videomode_t;
      hirestable: hirestable_t;
      pal_color: Cardinal;
{$IFNDEF OPENGL}
      cur_pal_index: integer;
{$ENDIF}
  public
    //==============================================================================
    //
    // R_CmdLowestRes
    //
    //==============================================================================
    /// <summary>Console command "lowestres"</summary>
    class procedure R_CmdLowestRes(const AParm: string = ''); static;
    //==============================================================================
    //
    // R_CmdLowRes
    //
    //==============================================================================
    /// <summary>Console command "lowres"</summary>
    class procedure R_CmdLowRes(const AParm: string = ''); static;
    //==============================================================================
    //
    // R_CmdMediumRes
    //
    //==============================================================================
    /// <summary>Console command "mediumres"</summary>
    class procedure R_CmdMediumRes(const AParm: string = ''); static;
    //==============================================================================
    //
    // R_CmdNormalRes
    //
    //==============================================================================
    /// <summary>Console command "normalres"</summary>
    class procedure R_CmdNormalRes(const AParm: string = ''); static;
    //==============================================================================
    //
    // R_CmdHiRes
    //
    //==============================================================================
    /// <summary>Console command "hires"</summary>
    class procedure R_CmdHiRes(const AParm: string = ''); static;
    //==============================================================================
    //
    // R_CmdUltraRes
    //
    //==============================================================================
    /// <summary>Console command "ultrares"</summary>
    class procedure R_CmdUltraRes(const AParm: string = ''); static;
    //==============================================================================
    //
    // R_CmdDetailLevel
    //
    //==============================================================================
    /// <summary>Console command "detaillevel"</summary>
    class procedure R_CmdDetailLevel(const AParm: string = ''); static;
    //==============================================================================
    //
    // R_CmdExtremeflatfiltering
    //
    //==============================================================================
    /// <summary>Console command "extremeflatfiltering"</summary>
    class procedure R_CmdExtremeflatfiltering(const AParm: string = ''); static;
    //==============================================================================
    //
    // R_CmdFullScreen
    //
    //==============================================================================
    /// <summary>Console command "fullscreen"</summary>
    class procedure R_CmdFullScreen(const AParm: string = ''); static;
    //==============================================================================
    //
    // R_Cmd32bittexturepaletteeffects
    //
    //==============================================================================
    /// <summary>Console command "32bittexturepaletteeffects"</summary>
    class procedure R_Cmd32bittexturepaletteeffects(const AParm: string = ''); static;
    //==============================================================================
    //
    // R_CmdUseExternalTextures
    //
    //==============================================================================
    /// <summary>Console command "useexternaltextures"</summary>
    class procedure R_CmdUseExternalTextures(const AParm: string = ''); static;
    //==============================================================================
    //
    // R_ColorAdd
    //
    //==============================================================================
    /// <summary>Sum of two colours, every component stops at 255</summary>
    class function R_ColorAdd(const AColor1, AColor2: Cardinal): Cardinal; register; static;
    //==============================================================================
    //
    // R_ColorSubtract
    //
    //==============================================================================
    /// <summary>AColor1 minus AColor2, every component stops at 0</summary>
    class function R_ColorSubtract(const AColor1, AColor2: Cardinal): Cardinal; register; static;
    //==============================================================================
    //
    // R_ColorAverage
    //
    //==============================================================================
    /// <summary>Weighted average: AFactor 0 gives AColor1, FRACUNIT gives AColor2</summary>
    class function R_ColorAverage(const AColor1, AColor2: Cardinal; const AFactor: fixed_t): Cardinal; register; static;
    //==============================================================================
    //
    // R_ColorMean
    //
    //==============================================================================
    /// <summary>Half and half of two colours</summary>
    class function R_ColorMean(const AColor1, AColor2: Cardinal): Cardinal; register; static;
    //==============================================================================
    //
    // R_ColorMidAverage
    //
    //==============================================================================
    /// <summary>As R_ColorMean, without the register convention</summary>
    class function R_ColorMidAverage(const AColor1, AColor2: Cardinal): Cardinal; static;
    //==============================================================================
    //
    // R_ColorLight
    //
    //==============================================================================
    /// <summary>The colour AColor at the light ALight (FRACUNIT is full light)</summary>
    class function R_ColorLight(const AColor: Cardinal; const ALight: fixed_t): Cardinal; static;
{$IFNDEF OPENGL}
    //==============================================================================
    //
    // R_CalcHiResTables_SingleThread
    //
    //==============================================================================
    /// <summary>Rebuilds the 32 bit colour tables when the palette has changed</summary>
    class procedure R_CalcHiResTables_SingleThread; static;
    //==============================================================================
    //
    // R_CalcHiResTables_MultiThread
    //
    //==============================================================================
    /// <summary>As R_CalcHiResTables_SingleThread on the worker threads</summary>
    class procedure R_CalcHiResTables_MultiThread; static;
{$ENDIF}
    //==============================================================================
    //
    // R_InitHiRes
    //
    //==============================================================================
    /// <summary>Creates the light boost tables and the light textures</summary>
    class procedure R_InitHiRes; static;
    //==============================================================================
    //
    // R_SetPalette
    //
    //==============================================================================
    /// <summary>Sets the tint of the screen for the palette APalette</summary>
    class procedure R_SetPalette(APalette: integer); static;
  end;

implementation

uses
  DelphiDoom.Console.Numbers,
  c_cmds,
  doomdef,
  m_misc,
{$IFDEF OPENGL}
  gl_main,
  gl_tex,
  r_data,
{$ELSE}
  mt_utils,
  i_system,
  i_video,
  DelphiDoom.Video.Types,
  v_video,
{$ENDIF}
  r_main,
{$IFNDEF OPENGL}
  r_cache_flats,
  r_cache_main,
  r_defs,
  r_data,
{$ENDIF}
  r_lights;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererHiresLocal = class sealed
  public
{$IFNDEF OPENGL}
    class var
      // the palette the tables are made of: set before the threads start, they only read it
      hires_palette: PLongWordArray;
  public
    class procedure R_SelectHiResPalette; static;
    class function R_CalcHiResTables_thr1x8(AParameter: pointer): integer; stdcall; static;
    class function R_CalcHiResTables_thr2x8(AParameter: pointer): integer; stdcall; static;
    class function R_CalcHiResTables_thr1x4(AParameter: pointer): integer; stdcall; static;
    class function R_CalcHiResTables_thr2x4(AParameter: pointer): integer; stdcall; static;
    class function R_CalcHiResTables_thr3x4(AParameter: pointer): integer; stdcall; static;
    class function R_CalcHiResTables_thr4x4(AParameter: pointer): integer; stdcall; static;
{$ENDIF}
  end;

{$IFNDEF OPENGL}

//==============================================================================
//
// R_SelectHiResPalette
//
//==============================================================================
class procedure TRendererHiresLocal.R_SelectHiResPalette;
begin
  if TRendererData.R_RendererProfile.HiResFromCorrectedPalette then
    hires_palette := @TVideoRoutines.cvideopal
  else
    hires_palette := @videopal;
end;

{$ENDIF}

////////////////////////////////////////////////////////////////////////////////
//
// Commands
//
// R_CmdLowestRes
//
//==============================================================================
class procedure TRendererHires.R_CmdLowestRes(const AParm: string = '');
var
  LNewRes: boolean;
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Current setting: lowestres = %s.'#13#10, [TMiscState.truefalseStrings[TRendererHires.detailLevel = DL_LOWEST]]);
    exit;
  end;

  LNewRes := TConsoleNumbers.EvaluateBoolean(AParm, TRendererHires.detailLevel = DL_LOWEST);
  if LNewRes <> (TRendererHires.detailLevel = DL_LOWEST) then
  begin
    if LNewRes then
      TRendererHires.detailLevel := DL_LOWEST
    else
      TRendererHires.detailLevel := DL_MEDIUM;
    TRendererMain.R_SetViewSize;
  end;
  R_CmdLowestRes;
end;

//==============================================================================
//
// R_CmdLowRes
//
//==============================================================================
class procedure TRendererHires.R_CmdLowRes(const AParm: string = '');
var
  LNewRes: boolean;
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Current setting: lowres = %s.'#13#10, [TMiscState.truefalseStrings[TRendererHires.detailLevel = DL_LOW]]);
    exit;
  end;

  LNewRes := TConsoleNumbers.EvaluateBoolean(AParm, TRendererHires.detailLevel = DL_LOW);
  if LNewRes <> (TRendererHires.detailLevel = DL_LOW) then
  begin
    if LNewRes then
      TRendererHires.detailLevel := DL_LOW
    else
      TRendererHires.detailLevel := DL_MEDIUM;
    TRendererMain.R_SetViewSize;
  end;
  R_CmdLowRes;
end;

//==============================================================================
//
// R_CmdMediumRes
//
//==============================================================================
class procedure TRendererHires.R_CmdMediumRes(const AParm: string = '');
var
  LNewRes: boolean;
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Current setting: mediumres = %s.'#13#10, [TMiscState.truefalseStrings[TRendererHires.detailLevel = DL_MEDIUM]]);
    exit;
  end;

  LNewRes := TConsoleNumbers.EvaluateBoolean(AParm, TRendererHires.detailLevel = DL_MEDIUM);
  if LNewRes <> (TRendererHires.detailLevel = DL_MEDIUM) then
  begin
    if LNewRes then
      TRendererHires.detailLevel := DL_MEDIUM
    else
      TRendererHires.detailLevel := DL_NORMAL;
    TRendererMain.R_SetViewSize;
  end;
  R_CmdNormalRes;
end;

//==============================================================================
//
// R_CmdNormalRes
//
//==============================================================================
class procedure TRendererHires.R_CmdNormalRes(const AParm: string = '');
var
  LNewRes: boolean;
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Current setting: normalres = %s.'#13#10, [TMiscState.truefalseStrings[TRendererHires.detailLevel = DL_NORMAL]]);
    exit;
  end;

  LNewRes := TConsoleNumbers.EvaluateBoolean(AParm, TRendererHires.detailLevel = DL_NORMAL);
  if LNewRes <> (TRendererHires.detailLevel = DL_NORMAL) then
  begin
    if LNewRes then
      TRendererHires.detailLevel := DL_NORMAL
    else
      TRendererHires.detailLevel := DL_MEDIUM;
    TRendererMain.R_SetViewSize;
  end;
  R_CmdNormalRes;
end;

//==============================================================================
//
// R_CmdHiRes
//
//==============================================================================
class procedure TRendererHires.R_CmdHiRes(const AParm: string = '');
var
  LNewRes: boolean;
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Current setting: hires = %s.'#13#10, [TMiscState.truefalseStrings[TRendererHires.detailLevel = DL_HIRES]]);
    exit;
  end;

  LNewRes := TConsoleNumbers.EvaluateBoolean(AParm, TRendererHires.detailLevel = DL_HIRES);
  if LNewRes <> (TRendererHires.detailLevel = DL_HIRES) then
  begin
    if LNewRes then
      TRendererHires.detailLevel := DL_HIRES
    else
      TRendererHires.detailLevel := DL_NORMAL;
    TRendererMain.R_SetViewSize;
  end;
  R_CmdHiRes;
end;

//==============================================================================
//
// R_CmdUltraRes
//
//==============================================================================
class procedure TRendererHires.R_CmdUltraRes(const AParm: string = '');
var
  LNewRes: boolean;
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Current setting: ultrares = %s.'#13#10, [TMiscState.truefalseStrings[TRendererHires.detailLevel = DL_ULTRARES]]);
    if TRendererHires.detailLevel = DL_ULTRARES then
      TConsolePrinter.Printf('true.'#13#10)
    else
      TConsolePrinter.Printf('false.'#13#10);
    exit;
  end;

  LNewRes := TConsoleNumbers.EvaluateBoolean(AParm, TRendererHires.detailLevel = DL_ULTRARES);
  if LNewRes <> (TRendererHires.detailLevel = DL_ULTRARES) then
  begin
    if LNewRes then
      TRendererHires.detailLevel := DL_ULTRARES
    else
      TRendererHires.detailLevel := DL_HIRES;
    TRendererMain.R_SetViewSize;
  end;
  R_CmdUltraRes;
end;

//==============================================================================
//
// R_CmdDetailLevel
//
//==============================================================================
class procedure TRendererHires.R_CmdDetailLevel(const AParm: string = '');
var
  LIndex, LDetail: integer;
  LText: string;
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Current setting: detailLevel = %s.'#13#10, [detailStrings[TRendererHires.detailLevel]]);
    exit;
  end;

  LText := TDelphiRoutines.strupper(AParm);
  LDetail := -1;
  for LIndex := 0 to DL_NUMRESOLUTIONS - 1 do
    if LText = detailStrings[LIndex] then
    begin
      LDetail := LIndex;
      break;
    end;

  if LDetail = -1 then
    LDetail := TDelphiRoutines.atoi(AParm, TRendererHires.detailLevel);
  if LDetail <> TRendererHires.detailLevel then
  begin
    TRendererHires.detailLevel := LDetail;
    TRendererMain.R_SetViewSize;
  end;

  R_CmdDetailLevel;
end;

//==============================================================================
//
// R_CmdFullScreen
//
//==============================================================================
class procedure TRendererHires.R_CmdFullScreen(const AParm: string = '');
{$IFDEF OPENGL}
var
  LFullScreen: boolean;
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Current setting: fullscreen = ');
    if TGameDefState.gl_fullscreen then
      TConsolePrinter.Printf('true.'#13#10)
    else
      TConsolePrinter.Printf('false.'#13#10);
    exit;
  end;

  LFullScreen := TConsoleNumbers.EvaluateBoolean(AParm, TGameDefState.gl_fullscreen);

  if LFullScreen <> TGameDefState.gl_fullscreen then
    TGlMainRoutines.GL_ChangeFullScreen(LFullScreen);
  R_CmdFullScreen;
end;
{$ELSE}
var
  LFullScreen: integer;
  LText: string;
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Current setting: fullscreen = ');
    if TGameDefState.soft_fullscreen = FULLSCREEN_OFF then
      TConsolePrinter.Printf('false.'#13#10)
    else
      TConsolePrinter.Printf('true(' + TDelphiRoutines.decide(TGameDefState.soft_fullscreen = FULLSCREEN_SHARED, 'shared', 'exclusive') + ').'#13#10);
    exit;
  end;

  LText := TDelphiRoutines.strupper(AParm);
  if (LText = 'EXCLUSIVE') or (LText = 'FULLSCREEN_EXCLUSIVE') or (LText = '1') then
    LFullScreen := FULLSCREEN_EXCLUSIVE
  else if (LText = 'SHARED') or (LText = 'FULLSCREEN_SHARED') or (LText = '0') or (LText = 'YES') or (LText = 'TRUE') then
    LFullScreen := FULLSCREEN_SHARED
  else
    LFullScreen := FULLSCREEN_OFF;

  if LFullScreen <> TGameDefState.soft_fullscreen then
    TVideoOutputRoutines.I_ChangeFullScreen(LFullScreen);
  TRendererHires.R_CmdFullScreen;
end;
{$ENDIF}

//==============================================================================
//
// R_CmdExtremeflatfiltering
//
//==============================================================================
class procedure TRendererHires.R_CmdExtremeflatfiltering(const AParm: string = '');
var
  LFiltering: boolean;
  LText: string;
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Current setting: extremeflatfiltering = %s.'#13#10, [flatfilteringstrings[TRendererHires.extremeflatfiltering]]);
    exit;
  end;

  LText := TDelphiRoutines.strupper(AParm);
  if LText = flatfilteringstrings[true] then
    LFiltering := true
  else if LText = flatfilteringstrings[false] then
    LFiltering := false
  else
    LFiltering := TConsoleNumbers.EvaluateBoolean(AParm, TRendererHires.extremeflatfiltering);

  if TRendererHires.extremeflatfiltering <> LFiltering then
  begin
    TRendererHires.extremeflatfiltering := LFiltering;
{$IFNDEF OPENGL}
    TRendererCacheFlats.R_ResetDS32Cache;
{$ENDIF}
  end;
  R_CmdExtremeflatfiltering;
end;

//==============================================================================
//
// R_Cmd32bittexturepaletteeffects
//
//==============================================================================
class procedure TRendererHires.R_Cmd32bittexturepaletteeffects(const AParm: string = '');
var
  LEffects: boolean;
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Current setting: 32bittexturepaletteeffects = %s.'#13#10, [TMiscState.truefalseStrings[TRendererHires.dc_32bittexturepaletteeffects]]);
    exit;
  end;

 LEffects := TConsoleNumbers.EvaluateBoolean(AParm, TRendererHires.dc_32bittexturepaletteeffects);

  if TRendererHires.dc_32bittexturepaletteeffects <> LEffects then
  begin
    TRendererHires.dc_32bittexturepaletteeffects := LEffects;
{$IFNDEF OPENGL}
    TRendererCacheMain.R_Reset32Cache;
{$ENDIF}
  end;
  R_Cmd32bittexturepaletteeffects;
end;

//==============================================================================
//
// R_CmdUseExternalTextures
//
//==============================================================================
class procedure TRendererHires.R_CmdUseExternalTextures(const AParm: string = '');
var
  LExternal: boolean;
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Current setting: useexternaltextures = %s.'#13#10, [TMiscState.truefalseStrings[TRendererHires.useexternaltextures]]);
    exit;
  end;

  LExternal := TConsoleNumbers.EvaluateBoolean(AParm, TRendererHires.useexternaltextures);

  if TRendererHires.useexternaltextures <> LExternal then
  begin
    TRendererHires.useexternaltextures := LExternal;
{$IFDEF OPENGL}
    TGlTextureRoutines.gld_ClearTextureMemory;
{$ELSE}
    TRendererCacheMain.R_Clear32Cache;
{$ENDIF}
  end;
  R_CmdUseExternalTextures;
end;

//==============================================================================
// R_ColorAdd
//
////////////////////////////////////////////////////////////////////////////////
//
//==============================================================================
class function TRendererHires.R_ColorAdd(const AColor1, AColor2: Cardinal): Cardinal; register;
var
  LRed1, LGreen1, LBlue1: byte;
  LRed2, LGreen2, LBlue2: byte;
  LRed, LGreen, LBlue: Cardinal;
begin
  LRed1 := AColor1;
  LGreen1 := AColor1 shr 8;
  LBlue1 := AColor1 shr 16;
  LRed2 := AColor2;
  LGreen2 := AColor2 shr 8;
  LBlue2 := AColor2 shr 16;

  LRed := LRed1 + LRed2;
  if LRed > 255 then
    LRed := 255;
  LGreen := LGreen1 + LGreen2;
  if LGreen > 255 then
    LGreen := 255;
  LBlue := LBlue1 + LBlue2;
  if LBlue > 255 then
    LBlue := 255;
  result := LRed + LGreen shl 8 + LBlue shl 16;
end;

//==============================================================================
//
// R_ColorSubtract
//
//==============================================================================
class function TRendererHires.R_ColorSubtract(const AColor1, AColor2: Cardinal): Cardinal; register;
var
  LRed1, LGreen1, LBlue1: byte;
  LRed2, LGreen2, LBlue2: byte;
  LRed, LGreen, LBlue: Cardinal;
begin
  LRed1 := AColor1;
  LGreen1 := AColor1 shr 8;
  LBlue1 := AColor1 shr 16;
  LRed2 := AColor2;
  LGreen2 := AColor2 shr 8;
  LBlue2 := AColor2 shr 16;

  if LRed2 >= LRed1 then
    LRed := 0
  else
    LRed := LRed1 - LRed2;
  if LGreen2 >= LGreen1 then
    LGreen := 0
  else
    LGreen := LGreen1 - LGreen2;
  if LBlue2 >= LBlue1 then
    LBlue := 0
  else
    LBlue := LBlue1 - LBlue2;
  result := LRed + LGreen shl 8 + LBlue shl 16;
end;

//==============================================================================
//
// R_ColorMean
//
//==============================================================================
class function TRendererHires.R_ColorMean(const AColor1, AColor2: Cardinal): Cardinal; register;
var
  LRed1, LGreen1, LBlue1: byte;
  LRed2, LGreen2, LBlue2: byte;
  LRed, LGreen, LBlue: Cardinal;
begin
  LRed1 := AColor1;
  LGreen1 := AColor1 shr 8;
  LBlue1 := AColor1 shr 16;
  LRed2 := AColor2;
  LGreen2 := AColor2 shr 8;
  LBlue2 := AColor2 shr 16;

  LRed := (LRed1 + LRed2) shr 1;
  LGreen := (LGreen1 + LGreen2) shr 1;
  LBlue := (LBlue1 + LBlue2) shr 1;
  result := LRed + LGreen shl 8 + LBlue shl 16;
end;

//==============================================================================
//
// R_ColorAverage
//
// Returns the average of 2 colors, c1 and c2 depending on factor
// If factor = 0 then returns c1
// If factor = FRACUNIT returns c2.
//
//==============================================================================
class function TRendererHires.R_ColorAverage(const AColor1, AColor2: Cardinal; const AFactor: fixed_t): Cardinal;
var
  LRed1, LGreen1, LBlue1: byte;
  LRed2, LGreen2, LBlue2: byte;
  LRed, LGreen, LBlue: Cardinal;
  LFactor1: fixed_t;
begin
  LRed1 := AColor1;
  LGreen1 := AColor1 shr 8;
  LBlue1 := AColor1 shr 16;
  LRed2 := AColor2;
  LGreen2 := AColor2 shr 8;
  LBlue2 := AColor2 shr 16;

  LFactor1 := FRACUNIT - 1 - AFactor;
  LRed := ((LRed2 * AFactor) + (LRed1 * LFactor1)) shr FRACBITS;
  LGreen := ((LGreen2 * AFactor) + (LGreen1 * LFactor1)) shr FRACBITS;
  LBlue := ((LBlue2 * AFactor) + (LBlue1 * LFactor1)) and $FF0000;
  result := LRed + LGreen shl 8 + LBlue;
end;

//==============================================================================
//
// R_ColorMidAverage
//
//==============================================================================
class function TRendererHires.R_ColorMidAverage(const AColor1, AColor2: Cardinal): Cardinal;
var
  LRed1, LGreen1, LBlue1: byte;
  LRed2, LGreen2, LBlue2: byte;
  LRed, LGreen, LBlue: Cardinal;
begin
  LRed1 := AColor1;
  LGreen1 := AColor1 shr 8;
  LBlue1 := AColor1 shr 16;
  LRed2 := AColor2;
  LGreen2 := AColor2 shr 8;
  LBlue2 := AColor2 shr 16;
  LRed := (LRed1 + LRed2) shr 1;
  LGreen := (LGreen1 + LGreen2) shr 1;
  LBlue := (LBlue1 + LBlue2) shr 1;
  result := LRed + LGreen shl 8 + LBlue shl 16;
end;

//==============================================================================
//
// R_ColorLight
//
// Returns a dynamic color value of c depending on light factor lfactor.
// If lfactor is zero returns black.
// If lfactor is equal to FRACUNIT - 1 returns the input color c.
//
//==============================================================================
class function TRendererHires.R_ColorLight(const AColor: Cardinal; const ALight: fixed_t): Cardinal;
var
  LRed1, LGreen1, LBlue1: byte;
  LRed, LGreen, LBlue: Cardinal;
begin
  LRed1 := AColor;
  LGreen1 := AColor shr 8;
  LBlue1 := AColor shr 16;
  LRed := (LRed1 * ALight) shr FRACBITS;
  LGreen := (LGreen1 * ALight) shr FRACBITS;
  LBlue := (LBlue1 * ALight) shr FRACBITS;
  result := LRed + LGreen shl 8 + LBlue shl 16;
end;

{$IFNDEF OPENGL}

//==============================================================================
//
// R_CalcHiResTables_SingleThread
//
//==============================================================================
class procedure TRendererHires.R_CalcHiResTables_SingleThread;
var
  LIndex, LColumn, LShade: integer;
  LSource, LTarget: PLongWord;
  LTable: PLongWord;

  LColor1, LColor2: Cardinal;
  LRed1, LGreen1, LBlue1,
  LRed2, LGreen2, LBlue2: byte;
  LRed, LGreen, LBlue: Cardinal;
  LRedBase, LGreenBase, LBlueBase: fixed_t;
  LFactor1, LFactor2: fixed_t;
  LColor: Cardinal;
  LScaled: array[0..255] of integer;
begin
  if not recalctables32needed then
    exit;

  if videomode = vm8bit then
    exit;

  TRendererHiresLocal.R_SelectHiResPalette;

  TRendererCacheMain.R_Reset32Cache;

  for LIndex := 0 to NUMCOLORMAPS * 256 - 1 do
  begin
    TRendererData.colormaps32[LIndex] := TVideoRoutines.curpal[TRendererData.colormaps[LIndex]];
    TRendererData.fog_colormaps32[LIndex] := TVideoRoutines.curpal[TRendererData.fog_colormaps[LIndex]]; // JVAL: Mars fog sectors
  end;

  LTable := @hirestable[0, 0, 0];

  LSource := PLongWord(TRendererHiresLocal.hires_palette);
  for LIndex := 0 to 255 do
  begin
    LColor := LSource^;
    {$UNDEF LASTLOOP}
{$IFDEF NO_INLINE_LOOPS}
    for LColumn := 0 to 255 do
    begin
      {$I R_CalcHiResTables_Loop1.inc}
    end;
{$ELSE}
    for LColumn := 0 to 3 do
    begin
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
    end;
{$ENDIF}
    inc(LSource);
  end;

  for LShade := 1 to DC_HIRESFACTOR - 1 do
  begin
    LSource := PLongWord(TRendererHiresLocal.hires_palette);
    LFactor2 := LShade shl (FRACBITS - DC_HIRESBITS);
    LFactor1 := (FRACUNIT - 1) - LFactor2;
    for LIndex := 0 to 255 do
      LScaled[LIndex] := LIndex * LFactor2;
    for LIndex := 0 to 255 do
    begin
      LColor1 := LSource^;
      LRed1 := LColor1;
      LGreen1 := LColor1 shr 8;
      LBlue1 := LColor1 shr 16;
      LRedBase := LRed1 * LFactor1;
      LGreenBase := LGreen1 * LFactor1;
      LBlueBase := LBlue1 * LFactor1;

      LTarget := PLongWord(TRendererHiresLocal.hires_palette);
      {$UNDEF LASTLOOP}
{$IFDEF NO_INLINE_LOOPS}
      for LColumn := 0 to 255 do
      begin
        {$I R_CalcHiResTables_Loop1.inc}
      end;
{$ELSE}
      for LColumn := 0 to 3 do
      begin
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
        {$I R_CalcHiResTables_Loop2.inc}
      end;
{$ENDIF}
      inc(LSource);
    end;
  end;

  recalctables32needed := false;
end;

//==============================================================================
//
// R_CalcHiResTables_thr1x8
//
//==============================================================================
class function TRendererHiresLocal.R_CalcHiResTables_thr1x8(AParameter: pointer): integer; stdcall;
var
  LIndex, LColumn: integer;
  LSource: PLongWord;
  LTable: PLongWord;
  LColor: Cardinal;
begin
  TRendererCacheMain.R_Reset32Cache;

  for LIndex := 0 to NUMCOLORMAPS * 256 - 1 do
  begin
    TRendererData.colormaps32[LIndex] := TVideoRoutines.curpal[TRendererData.colormaps[LIndex]];
    TRendererData.fog_colormaps32[LIndex] := TVideoRoutines.curpal[TRendererData.fog_colormaps[LIndex]]; // JVAL: Mars fog sectors
  end;

  LTable := @TRendererHires.hirestable[0, 0, 0];

  LSource := PLongWord(hires_palette);
  for LIndex := 0 to 255 do
  begin
    LColor := LSource^;
    {$UNDEF LASTLOOP}
{$IFDEF NO_INLINE_LOOPS}
    for LColumn := 0 to 255 do
    begin
      {$I R_CalcHiResTables_Loop1.inc}
    end;
{$ELSE}
    for LColumn := 0 to 3 do
    begin
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
      {$I R_CalcHiResTables_Loop1.inc}
    end;
{$ENDIF}
    inc(LSource);
  end;
  result := 0;
end;

//==============================================================================
//
// R_CalcHiResTables_thr2x8
//
//==============================================================================
class function TRendererHiresLocal.R_CalcHiResTables_thr2x8(AParameter: pointer): integer; stdcall;
var
  LIndex, LColumn, LShade: integer;
  LSource, LTarget: PLongWord;
  LTable: PLongWord;

  LColor1, LColor2: Cardinal;
  LRed1, LGreen1, LBlue1,
  LRed2, LGreen2, LBlue2: byte;
  LRed, LGreen, LBlue: Cardinal;
  LRedBase, LGreenBase, LBlueBase: fixed_t;
  LFactor1, LFactor2: fixed_t;
  LScaled: array[0..255] of integer;
begin
  LShade := PInteger(AParameter)^;
  LTable := @TRendererHires.hirestable[LShade, 0, 0];
  LSource := PLongWord(hires_palette);
  LFactor2 := LShade shl (FRACBITS - DC_HIRESBITS);
  LFactor1 := (FRACUNIT - 1) - LFactor2;
  for LIndex := 0 to 255 do
    LScaled[LIndex] := LIndex * LFactor2;
  for LIndex := 0 to 255 do
  begin
    LColor1 := LSource^;
    LRed1 := LColor1;
    LGreen1 := LColor1 shr 8;
    LBlue1 := LColor1 shr 16;
    LRedBase := LRed1 * LFactor1;
    LGreenBase := LGreen1 * LFactor1;
    LBlueBase := LBlue1 * LFactor1;

    LTarget := PLongWord(hires_palette);
    {$UNDEF LASTLOOP}
{$IFDEF NO_INLINE_LOOPS}
    for LColumn := 0 to 255 do
    begin
      {$I R_CalcHiResTables_Loop2.inc}
    end;
{$ELSE}
    for LColumn := 0 to 3 do
    begin
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
      {$I R_CalcHiResTables_Loop2.inc}
    end;
{$ENDIF}
    inc(LSource);
  end;
  result := 0;
end;

//==============================================================================
//
// R_CalcHiResTables_thr1x4
//
//==============================================================================
class function TRendererHiresLocal.R_CalcHiResTables_thr1x4(AParameter: pointer): integer; stdcall;
var
  LShade: integer;
begin
  R_CalcHiResTables_thr1x8(nil);
  LShade := 1;
  R_CalcHiResTables_thr2x8(@LShade);
  result := 0;
end;

//==============================================================================
//
// R_CalcHiResTables_thr2x4
//
//==============================================================================
class function TRendererHiresLocal.R_CalcHiResTables_thr2x4(AParameter: pointer): integer; stdcall;
var
  LShade: integer;
begin
  LShade := 2;
  R_CalcHiResTables_thr2x8(@LShade);
  LShade := 3;
  R_CalcHiResTables_thr2x8(@LShade);
  result := 0;
end;

//==============================================================================
//
// R_CalcHiResTables_thr3x4
//
//==============================================================================
class function TRendererHiresLocal.R_CalcHiResTables_thr3x4(AParameter: pointer): integer; stdcall;
var
  LShade: integer;
begin
  LShade := 4;
  R_CalcHiResTables_thr2x8(@LShade);
  LShade := 5;
  R_CalcHiResTables_thr2x8(@LShade);
  result := 0;
end;

//==============================================================================
//
// R_CalcHiResTables_thr4x4
//
//==============================================================================
class function TRendererHiresLocal.R_CalcHiResTables_thr4x4(AParameter: pointer): integer; stdcall;
var
  LShade: integer;
begin
  LShade := 6;
  R_CalcHiResTables_thr2x8(@LShade);
  LShade := 7;
  R_CalcHiResTables_thr2x8(@LShade);
  result := 0;
end;

//==============================================================================
//
// R_CalcHiResTables_MultiThread
//
//==============================================================================
class procedure TRendererHires.R_CalcHiResTables_MultiThread;
var
  LShade: integer;
  LShades: array[1..DC_HIRESFACTOR - 1] of integer;
begin
  if not recalctables32needed then
    exit;

  if videomode = vm8bit then
    exit;

  TRendererHiresLocal.R_SelectHiResPalette;

  if TSystemRoutines.I_GetNumCPUs >= 8 then
  begin
    for LShade := 1 to DC_HIRESFACTOR - 1 do
      LShades[LShade] := LShade;
    TWorkerRoutines.MT_Execute8(
      @TRendererHiresLocal.R_CalcHiResTables_thr1x8, nil,
      @TRendererHiresLocal.R_CalcHiResTables_thr2x8, @LShades[1],
      @TRendererHiresLocal.R_CalcHiResTables_thr2x8, @LShades[2],
      @TRendererHiresLocal.R_CalcHiResTables_thr2x8, @LShades[3],
      @TRendererHiresLocal.R_CalcHiResTables_thr2x8, @LShades[4],
      @TRendererHiresLocal.R_CalcHiResTables_thr2x8, @LShades[5],
      @TRendererHiresLocal.R_CalcHiResTables_thr2x8, @LShades[6],
      @TRendererHiresLocal.R_CalcHiResTables_thr2x8, @LShades[7]
    );
  end
  else
    TWorkerRoutines.MT_Execute4(
      @TRendererHiresLocal.R_CalcHiResTables_thr1x4, nil,
      @TRendererHiresLocal.R_CalcHiResTables_thr2x4, nil,
      @TRendererHiresLocal.R_CalcHiResTables_thr3x4, nil,
      @TRendererHiresLocal.R_CalcHiResTables_thr4x4, nil
    );

  recalctables32needed := false;
end;
{$ENDIF}

//==============================================================================
//
// R_InitHiRes
//
//==============================================================================
class procedure TRendererHires.R_InitHiRes;
begin
  TRendererLights.R_InitLightBoost;
  // the light texture of the dynamic lights in software, nothing in OpenGL
  TRendererLights.R_RendererLights.InitLightTexture;
end;

//==============================================================================
//
// R_SetPalette
//
//==============================================================================
class procedure TRendererHires.R_SetPalette(APalette: integer);
var
  LExtraRed: Cardinal;
  LExtraGreen: Cardinal;
  LExtraBlue: Cardinal;
begin
{$IFNDEF OPENGL}
  cur_pal_index := APalette;
{$ENDIF}
  if APalette > 0 then
  begin
    if APalette <= 8 then
    begin
      LExtraRed := APalette * 24;
      LExtraGreen := 0;
      LExtraBlue := 0;
    end
    else if APalette <= 12 then
    begin
      APalette := APalette - 8;
      LExtraRed := APalette * 32;
      LExtraGreen := APalette * 25;
      LExtraBlue := APalette * 8;
    end
    else if (APalette = 13) or not TRendererData.R_RendererProfile.HasPoisonAndIcePalettes then
    begin
      LExtraRed := 32;
      LExtraGreen := 80;
      LExtraBlue := 0;
    end
    else if APalette < 21 then
    begin
      APalette := APalette - 13;
      LExtraRed := 0;
      LExtraGreen := APalette * 24;
      LExtraBlue := 0;
    end
    else if APalette = 21 then
    begin
      LExtraRed := 0;
      LExtraGreen := 0;
      LExtraBlue := 128;
    end
    else
    begin
      LExtraRed := 0;
      LExtraGreen := 0;
      LExtraBlue := 0;
    end;
    pal_color := LExtraRed shl 16 + LExtraGreen shl 8 + LExtraBlue;
  end
  else
    pal_color := 0;
end;

end.
