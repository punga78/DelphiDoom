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
// DESCRIPTION:
//  Radix: the debriefing, the screen between two levels (radix_intermission.pas
//  of Rad-X). RADIX.DAT has none of the pictures of the intermission of Doom:
//  WI_ConfigureReplacement (wi_stuff) puts these three procedures in its place.
//  The same game state (GS_INTERMISSION) shows the mission briefing of the level
//  that follows (radix_briefing): while it is on, the ticker and the drawer are
//  its own.
//
//------------------------------------------------------------------------------

unit radix_intermission;

{$I Doom32.inc}

interface

uses
  d_player;

//==============================================================================
// RX_Intermission_Start
//
// Setup for an intermission screen.
//
//==============================================================================
procedure RX_Intermission_Start(AWbstartstruct: Pwbstartstruct_t);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixIntermissionRoutines = class sealed
  strict private
    class procedure RX_CheckForInput; static;

  public
    /// <summary>Setup for an intermission screen.</summary>
    class procedure RX_Intermission_Start(AWbstartstruct: Pwbstartstruct_t); static;

    /// <summary>Called by main loop</summary>
    class procedure RX_Intermission_Ticker; static;

    /// <summary>
    ///   Called by main loop,
    ///   draws the intermission directly into the screen buffer.
    /// </summary>
    class procedure RX_Intermission_Drawer; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  d_event,
  g_game,
  mn_font,
  s_sound,
  sounddata,
  v_data,
  v_video,
  w_wad,
  radix_briefing,
  radix_logic,
  radix_physics,
  radix_pilot,
  radix_score,
  DelphiDoom.Radix.Debriefing,
  DelphiDoom.Radix.Score.Table;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TRadixIntermissionData = class sealed
  public
    class var
      in_tic: integer;
      in_struct: Pwbstartstruct_t;
      in_input: TRadixDebriefingInput;
      in_score: TRadixDebriefingScore;
      // the place in the top ten that the pilot would take flying the whole episode as this level
      in_skillplace: integer;
  end;

procedure RX_Intermission_Start(AWbstartstruct: Pwbstartstruct_t);
begin
  TRadixIntermissionRoutines.RX_Intermission_Start(AWbstartstruct);
end;

//==============================================================================
//
// RX_Intermission_Start
//
//==============================================================================
class procedure TRadixIntermissionRoutines.RX_Intermission_Start(AWbstartstruct: Pwbstartstruct_t);
var
  LPl: ^wbplayerstruct_t;
begin
  TRadixIntermissionData.in_struct := AWbstartstruct;
  TRadixIntermissionData.in_tic := 0;
  // the level that the end of this one named (G_DoWorldDone goes to wminfo.next + 1)
  if TRadixLogicRoutines.radixnamedlevel > 0 then
    TRadixIntermissionData.in_struct.next := TRadixLogicRoutines.radixnamedlevel - 1;
  LPl := @TRadixIntermissionData.in_struct.plyr[TGameSession.ConsolePlayer];

  TRadixIntermissionData.in_input.HasSecondaryObjective := TRadixLogicRoutines.levelhassecondaryobjective;
  TRadixIntermissionData.in_input.SecondaryObjectiveDone := TRadixLogicRoutines.radixlevelplayers[TGameSession.ConsolePlayer].secondaryobjective;
  TRadixIntermissionData.in_input.Kills := LPl.skills;
  TRadixIntermissionData.in_input.MaxKills := TRadixIntermissionData.in_struct.maxkills;
  TRadixIntermissionData.in_input.Secrets := LPl.ssecret;
  TRadixIntermissionData.in_input.MaxSecrets := TRadixIntermissionData.in_struct.maxsecret;
  TRadixIntermissionData.in_input.Tics := LPl.stime;
  TRadixIntermissionData.in_input.ParTics := TRadixIntermissionData.in_struct.partime;
  TRadixIntermissionData.in_input.WallHitTics := TRadixPilotRoutines.radixwallhits[TGameSession.ConsolePlayer];
  TRadixIntermissionData.in_score := TRadixDebriefing.Score(TRadixIntermissionData.in_input);
  TDelphiRoutines.printf('RX_Intermission_Start(): %d tics of hits (%d from floors, ceilings and landings), par %d tics'#13#10,
    [TRadixIntermissionData.in_input.WallHitTics, TRadixPhysicsRoutines.radiximpacttics[TGameSession.ConsolePlayer], TRadixIntermissionData.in_input.ParTics]);

  // RX_StorePlayerScore of Rad-X: the place is asked before the level enters the table
  TRadixIntermissionData.in_skillplace := TRadixScoreRoutines.RX_ScoreTable.PositionOf(TRadixScoreTable.ProjectedRating(TRadixIntermissionData.in_score));
  TRadixScoreRoutines.RX_StoreLevelScore(TRadixIntermissionData.in_score, TGameSession.GameEpisode, TRadixIntermissionData.in_struct.last + 1, Ord(TGameSession.GameSkill), not TGameSession.NetGame and not TGameSession.DemoPlayback);
end;

//==============================================================================
//
// RX_CheckForInput
//
//==============================================================================
class procedure TRadixIntermissionRoutines.RX_CheckForInput;
var
  LIndex: integer;
  LPlayer: Pplayer_t;
begin
  // check for button presses to skip delays
  for LIndex := 0 to MAXPLAYERS - 1 do
  begin
    LPlayer := @TGameSession.Players[LIndex];

    if TGameSession.PlayerInGame[LIndex] then
      if (LPlayer.cmd.buttons and BT_ATTACK <> 0) or (LPlayer.cmd.buttons and BT_USE <> 0) then
        TGameRoutines.G_WorldDone;
  end;
end;

//==============================================================================
//
// RX_Intermission_Ticker
//
//==============================================================================
class procedure TRadixIntermissionRoutines.RX_Intermission_Ticker;
begin
  if TRadixBriefingRoutines.RB_Active then
  begin
    TRadixBriefingRoutines.RB_Ticker;
    exit;
  end;

  inc(TRadixIntermissionData.in_tic);

  if TRadixIntermissionData.in_tic = 1 then
    // intermission music
    TSoundRoutines.S_ChangeMusic(Ord(mus_intro), true);

  // the key that ended the level is still down in the first tics
  if TRadixIntermissionData.in_tic > TICRATE div 2 then
    RX_CheckForInput;
end;

//==============================================================================
//
// RX_Intermission_Drawer
//
//==============================================================================
class procedure TRadixIntermissionRoutines.RX_Intermission_Drawer;
var
  LBackscreen: string;
begin
  if TRadixBriefingRoutines.RB_Active then
  begin
    TRadixBriefingRoutines.RB_Drawer;
    exit;
  end;

  if not Assigned(TRadixIntermissionData.in_struct) then
    exit;

  TDelphiRoutines.sprintf(LBackscreen, 'DebriefScreen%d', [TGameSession.GameEpisode]);
  if TWadRoutines.W_CheckNumForName(LBackscreen) >= 0 then
    TVideoRoutines.V_DrawPatchFullScreenTMP320x200(LBackscreen);

  TRadixMenuFontRoutines.M_WriteSmallTextCenter(30, 'MISSION ' + TDelphiRoutines.itoa(TRadixIntermissionData.in_struct.last + 1) + ' COMPLETED', SCN_TMP);

  TRadixMenuFontRoutines.M_WriteSmallTextCenter(52, 'AT YOUR CURRENT SKILL RATING', SCN_TMP);
  if TDelphiRoutines.IsIntegerInRange(TRadixIntermissionData.in_skillplace, 1, RADIX_SCORE_COUNT) then
    TRadixMenuFontRoutines.M_WriteSmallTextCenter(60, 'YOU WILL ACHIEVE ' + SCOREPOSITIONTEXT[TRadixIntermissionData.in_skillplace] + ' PLACE IN THE TOP TEN', SCN_TMP)
  else
    TRadixMenuFontRoutines.M_WriteSmallTextCenter(60, 'YOU WILL NOT ACHIEVE A PLACE IN THE TOP TEN', SCN_TMP);

  TRadixMenuFontRoutines.M_WriteSmallText(121, 71, TRadixDebriefing.PercentText(TRadixIntermissionData.in_score.Mean), SCN_TMP);
  TRadixMenuFontRoutines.M_WriteSmallText(157, 81, TRadixDebriefing.SecondaryText(TRadixIntermissionData.in_input), SCN_TMP);

  TRadixMenuFontRoutines.M_WriteSmallText(108, 91, TRadixDebriefing.CountText(TRadixIntermissionData.in_input.Kills), SCN_TMP);
  TRadixMenuFontRoutines.M_WriteSmallText(130, 91, TDelphiRoutines.itoa(TRadixIntermissionData.in_input.MaxKills), SCN_TMP);

  TRadixMenuFontRoutines.M_WriteSmallText(144, 101, TRadixDebriefing.PercentText(TRadixIntermissionData.in_score.ProficientFlying), SCN_TMP);
  TRadixMenuFontRoutines.M_WriteSmallText(114, 111, TRadixDebriefing.TimeText(TRadixIntermissionData.in_input.Tics div TICRATE), SCN_TMP);
  TRadixMenuFontRoutines.M_WriteSmallText(101, 121, TRadixDebriefing.TimeText(TRadixIntermissionData.in_input.ParTics div TICRATE), SCN_TMP);

  TRadixMenuFontRoutines.M_WriteSmallTextCenter(131, 'YOU HAVE FOUND ' + TDelphiRoutines.itoa(TRadixIntermissionData.in_input.Secrets) + ' OF ' + TDelphiRoutines.itoa(TRadixIntermissionData.in_input.MaxSecrets) +
    ' SECRET AREAS', SCN_TMP);

  TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);

  TVideoRoutines.V_FullScreenStretch;
end;

end.
