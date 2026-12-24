//------------------------------------------------------------------------------
//
//  DelphiHexen is a source port of the game Hexen and it is
//  based on original Linux Doom as published by "id Software", on
//  Hexen source as published by "Raven" software and DelphiDoom
//  as published by Jim Valavanis.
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
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit f_finale;

{$I Doom32.inc}

interface

uses
  d_event;

{ Called by main loop. }

{ Called by main loop. }

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TFinaleRoutines = class sealed
  public
    //==============================================================================
    // F_Responder
    //
    //-----------------------------------------------------------------------------
    //
    // DESCRIPTION:
    // Game completion, final screen animation.
    //
    //-----------------------------------------------------------------------------
    //
    //==============================================================================
    /// <summary>The finale takes no input: always returns False</summary>
    class function F_Responder(AEv: Pevent_t): boolean; static;

    //==============================================================================
    //
    // F_Ticker
    //
    //==============================================================================
    /// <summary>
    ///   Advances the finale clock and, at the end of each stage, moves to the next stage (text pages, fades and the
    ///   chess screen)
    /// </summary>
    class procedure F_Ticker; static;

    //==============================================================================
    //
    // F_Drawer
    //
    //==============================================================================
    /// <summary>Draws the current finale stage: faded picture, scrolling text, fade out or the chess screen</summary>
    class procedure F_Drawer; static;

    //==============================================================================
    //
    // F_StartFinale
    //
    //==============================================================================
    /// <summary>
    ///   Switches the game to the finale state, hides the level view and starts at the first stage with the first text
    /// </summary>
    class procedure F_StartFinale; static;
  end;


implementation

uses
  d_delphi,
  i_system,
  m_fixed,
  am_map,
  g_game,
  d_player,
  hu_stuff,
  p_inter,
  DelphiDoom.Engine.World.InterRules,
  s_sound,
  sounddata,
  v_data,
  v_video,
  doomdef,
  w_wad,
  z_zone;

type
  /// <summary>Global state of the unit (issue #266, wave 10)</summary>
  TFinaleData = class sealed
  public
    class var
      // Stage of animation:
      //  0 = text, 1 = art screen, 2 = character cast
      FinaleStage: integer;
      FinaleCount: integer;
      FinaleEndCount: integer;
      FinaleLumpNum: integer;
      Palette: Pfixed_tArray;
      PaletteDelta: Pfixed_tArray;
      RealPalette: PByteArray;
      finaletext: string;
  end;

const
  TEXTSPEED = 3;
  TEXTWAIT = 250;

const
  winMsgLumpNames: array[0..2] of string = (
    'win1msg',
    'win2msg',
    'win3msg'
  );

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TFinaleLocalRoutines = class sealed
  public
    class function F_GetFinaleText(ASequence: integer): string; static;
    class procedure F_InitializeFade(AFadeIn: boolean); static;
    class procedure F_DeInitializeFade; static;
    class procedure F_FadePic; static;
    class procedure F_TextWrite; static;
    class procedure F_DrawPic; static;
  end;

//==============================================================================
//
// F_GetFinaleText
//
//==============================================================================
class function TFinaleLocalRoutines.F_GetFinaleText(ASequence: integer): string;
begin
  result := TWadRoutines.W_TextLumpName(winMsgLumpNames[ASequence]);
  if length(result) >= MAX_INTRMSN_MESSAGE_SIZE then
    I_Warning('F_GetFinaleText(): Finale message too long (%s)', [winMsgLumpNames[ASequence]]);
end;

//==============================================================================
//
// F_InitializeFade
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_InitializeFade(AFadeIn: boolean);
var
  LI: integer;
  LPal: PByteArray;
begin
  TFinaleData.Palette := TZoneRoutines.Z_Malloc(768 * SizeOf(fixed_t), PU_STATIC, nil);
  TFinaleData.PaletteDelta := TZoneRoutines.Z_Malloc(768 * SizeOf(fixed_t), PU_STATIC, nil);
  TFinaleData.RealPalette := TZoneRoutines.Z_Malloc(768 * SizeOf(byte), PU_STATIC, nil);

  LPal := TWadRoutines.W_CacheLumpName('playpal', PU_STATIC);

  if AFadeIn then
  begin
    TDelphiRoutines.memset(TFinaleData.RealPalette, 0, 768 * SizeOf(byte));
    for LI := 0 to 767 do
    begin
      TFinaleData.Palette[LI] := 0;
      TFinaleData.PaletteDelta[LI] := TEngineFixedRoutines.FixedDiv(LPal[LI] * FRACUNIT, 70 * FRACUNIT);
    end;
  end
  else
  begin
    for LI := 0 to 767 do
    begin
      TFinaleData.RealPalette[LI] := LPal[LI];
      TFinaleData.Palette[LI] := TFinaleData.RealPalette[LI] * FRACUNIT;
      TFinaleData.PaletteDelta[LI] := TEngineFixedRoutines.FixedDiv(TFinaleData.Palette[LI], -70 * FRACUNIT);
    end;
  end;
  TVideoRoutines.V_SetDisplayPalette(TFinaleData.RealPalette);
  TZoneRoutines.Z_ChangeTag(LPal, PU_CACHE);
end;

//==============================================================================
//
// F_DeInitializeFade
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_DeInitializeFade;
begin
  TZoneRoutines.Z_Free(TFinaleData.Palette);
  TZoneRoutines.Z_Free(TFinaleData.PaletteDelta);
  TZoneRoutines.Z_Free(TFinaleData.RealPalette);
end;

//==============================================================================
//
// F_StartFinale
//
//==============================================================================
class procedure TFinaleRoutines.F_StartFinale;
begin
  TGameSession.GameAction := ga_nothing;
  TGameSession.GameState := GS_FINALE;
  TGameSession.viewactive := false;
  TAutomapRoutines.amstate := am_inactive;
  TInterRoutines.P_ClearMessage(@TGameSession.Players[TGameSession.ConsolePlayer]);

  TFinaleData.FinaleStage := 0;
  TFinaleData.FinaleCount := 0;
  TFinaleData.finaletext := TFinaleLocalRoutines.F_GetFinaleText(0);
  TFinaleData.FinaleEndCount := 70;
  TFinaleData.FinaleLumpNum := TWadRoutines.W_GetNumForName('FINALE1');
  TFinaleLocalRoutines.F_InitializeFade(true);

  TSoundRoutines.S_ChangeMusic(Ord(mus_hall), false); // don't loop the song
end;

//==============================================================================
//
// F_Responder
//
//==============================================================================
class function TFinaleRoutines.F_Responder(AEv: Pevent_t): boolean;
begin
  result := false;
end;

//==============================================================================
// F_FadePic
//
// FadePic
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_FadePic;
var
  LI: integer;
begin
  for LI := 0 to 767 do
  begin
    TFinaleData.Palette[LI] := TFinaleData.Palette[LI] + TFinaleData.PaletteDelta[LI];
    TFinaleData.RealPalette[LI] := TEngineFixedRoutines.FixedInt(TFinaleData.Palette[LI]);
  end;
  TVideoRoutines.V_SetDisplayPalette(TFinaleData.RealPalette);
end;

//==============================================================================
//
// F_Ticker
//
//==============================================================================
class procedure TFinaleRoutines.F_Ticker;
begin
  inc(TFinaleData.FinaleCount);
  if (TFinaleData.FinaleStage < 5) and (TFinaleData.FinaleCount >= TFinaleData.FinaleEndCount) then
  begin
    TFinaleData.FinaleCount := 0;
    inc(TFinaleData.FinaleStage);
    case TFinaleData.FinaleStage of
      1: // Text 1
        begin
          TFinaleData.FinaleEndCount := Length(TFinaleData.finaletext) * TEXTSPEED + TEXTWAIT;
        end;
      2: // Pic 2, Text 2
        begin
          TFinaleData.finaletext := TFinaleLocalRoutines.F_GetFinaleText(1);
          TFinaleData.FinaleEndCount := Length(TFinaleData.finaletext) * TEXTSPEED + TEXTWAIT;
          TFinaleData.FinaleLumpNum := TWadRoutines.W_GetNumForName('FINALE2');
          TSoundRoutines.S_ChangeMusic(Ord(mus_orb), false);
        end;
      3: // Pic 2 -- Fade out
        begin
          TFinaleData.FinaleEndCount := 70;
          TFinaleLocalRoutines.F_DeInitializeFade;
          TFinaleLocalRoutines.F_InitializeFade(false);
        end;
      4: // Pic 3 -- Fade in
        begin
          TFinaleData.FinaleLumpNum := TWadRoutines.W_GetNumForName('FINALE3');
          TFinaleData.FinaleEndCount := 71;
          TFinaleLocalRoutines.F_DeInitializeFade;
          TFinaleLocalRoutines.F_InitializeFade(true);
          TSoundRoutines.S_ChangeMusic(Ord(mus_chess), true);
        end;
      5: // Pic 3 , Text 3
        begin
          TFinaleData.finaletext := TFinaleLocalRoutines.F_GetFinaleText(2);
          TFinaleLocalRoutines.F_DeInitializeFade;
        end;
    end;
    exit;
  end;

  if (TFinaleData.FinaleStage = 0) or (TFinaleData.FinaleStage = 3) or (TFinaleData.FinaleStage = 4) then
    TFinaleLocalRoutines.F_FadePic;
end;

//==============================================================================
//
// F_TextWrite
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_TextWrite;
var
  LW: integer;
  LCount: integer;
  LCh: string;
  LC: char;
  LC1: integer;
  LI: integer;
  LLen: integer;
  LCx: integer;
  LCy: integer;
begin
  // erase the entire screen to a tiled background

  TDelphiRoutines.memcpy(@TVideoDataRoutines.screens[SCN_TMP][0], TWadRoutines.W_CacheLumpNum(TFinaleData.FinaleLumpNum, PU_CACHE), 320 * 200);

  if TFinaleData.FinaleStage = 5 then
  begin // Chess pic, draw the correct character graphic
    if TGameSession.NetGame then
    begin
      TVideoRoutines.V_DrawPatch(20, 0, SCN_TMP, 'chessall', false);
    end
    else if Ord(TGameSession.PlayerClass[TGameSession.ConsolePlayer]) <> 0 then
    begin
      TVideoRoutines.V_DrawPatch(60, 0, SCN_TMP, TWadRoutines.W_CacheLumpNum(TWadRoutines.W_GetNumForName('chessc') + Ord(TGameSession.PlayerClass[TGameSession.ConsolePlayer]) - 1, PU_CACHE), false);
    end;
  end;
  // Draw the actual text
  if TFinaleData.FinaleStage = 5 then
  begin
    LCy := 135;
  end
  else
  begin
    LCy := 5;
  end;

  // draw some of the text onto the screen
  LCx := 20;

  LCh := TFinaleData.finaletext;
  LLen := Length(LCh);

  LCount := (TFinaleData.finalecount - 10) div TEXTSPEED;
  if LCount < 0 then
    LCount := 0;

  LI := 1;
  while LCount > 0 do
  begin

    if LI > LLen then
      break;

    LC := LCh[LI];
    inc(LI);
    if LC = #13 then
    begin
      LCy := LCy + 9;
      continue;
    end;
    if LC = #10 then
    begin
      LCx := 10;
      continue;
    end;

    LC1 := Ord(TDelphiRoutines.toupper(LC)) - Ord(HU_FONTSTART);
    if (LC1 < 0) or (LC1 > HU_FONTSIZE) then
    begin
      LCx := LCx + 5;
      continue;
    end;

    LW := THudRoutines.hu_font[LC1].width;
    if LCx + LW > 320 then
      break;
    TVideoRoutines.V_DrawPatch(LCx, LCy, SCN_TMP, THudRoutines.hu_font[LC1], false);
    LCx := LCx + LW;
    dec(LCount);
  end;
  TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);

  TVideoRoutines.V_FullScreenStretch;
end;

//==============================================================================
//
// F_DrawPic
//
//==============================================================================
class procedure TFinaleLocalRoutines.F_DrawPic;
begin
  TDelphiRoutines.memcpy(@TVideoDataRoutines.screens[SCN_TMP][0], TWadRoutines.W_CacheLumpNum(TFinaleData.FinaleLumpNum, PU_CACHE), 320 * 200);

  if (TFinaleData.FinaleStage = 4) or (TFinaleData.FinaleStage = 5) then
  begin // Chess pic, draw the correct character graphic
    if TGameSession.NetGame then
    begin
      TVideoRoutines.V_DrawPatch(20, 0, SCN_TMP, TWadRoutines.W_CacheLumpName('chessall', PU_CACHE), false);
    end
    else if Ord(TGameSession.PlayerClass[TGameSession.ConsolePlayer]) <> 0 then
    begin
      TVideoRoutines.V_DrawPatch(60, 0, SCN_TMP, TWadRoutines.W_CacheLumpNum(TWadRoutines.W_GetNumForName('chessc') + Ord(TGameSession.PlayerClass[TGameSession.ConsolePlayer]) - 1, PU_CACHE), false);
    end;
  end;
end;

//==============================================================================
//
// F_Drawer
//
//==============================================================================
class procedure TFinaleRoutines.F_Drawer;
begin
  case TFinaleData.FinaleStage of
    0: // Fade in initial finale screen
      TFinaleLocalRoutines.F_DrawPic;
    1,
    2:
      TFinaleLocalRoutines.F_TextWrite;
    3: // Fade screen out
      TFinaleLocalRoutines.F_DrawPic;
    4: // Fade in chess screen
      TFinaleLocalRoutines.F_DrawPic;
    5:
      TFinaleLocalRoutines.F_TextWrite;
  end;
end;

end.

