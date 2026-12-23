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
//  Speed Haste: the screens after the race (speed_intermission of the fork):
//  the result of the race with the times of the laps, the ten best laps of
//  the track and the ten best races of the same number of laps. WI_ConfigureReplacement
//  (wi_stuff) puts these three procedures in the place of the intermission of
//  Doom (SPEEDH.JCL has none of its pictures). The key of use or of fire goes
//  to the next screen, and after the last one back to the title.
//
//------------------------------------------------------------------------------

unit speed_intermission;

{$I Doom32.inc}

interface

uses
  d_player,
  DelphiDoom.Racing.Types;

//==============================================================================
// SH_Intermission_Start
//
// Setup for the screens of the result.
//
//==============================================================================
procedure SH_Intermission_Start(AStartStruct: Pwbstartstruct_t);

type
  /// <summary>
  ///   The routines of this unit as static methods (issue #266): same unit, no virtual call and no interface.
  ///   The old names stay in the interface as one line delegates
  /// </summary>
  TSpeedIntermissionRoutines = class sealed
  strict private
    class function SH_IsChampionship: boolean; static;
    class function SH_LastStage: integer; static;
    class function SH_ChampionshipGoesOn: boolean; static;
    class function SH_MapNameOf(const AEpisode, AMap: integer): string; static;
    class procedure SH_Intermission_Next; static;
    class procedure SH_DrawCourse(const AY: integer); static;
    class procedure SH_DrawResult; static;
    class procedure SH_DrawTable(const AItems: PRacingScoreItems); static;
    class procedure SH_DrawRecords(const ACourse: boolean); static;
    class procedure SH_DrawChampionship; static;
    class procedure SH_DrawClassification; static;
  public
    /// <summary>Sets up the screens of the result</summary>
    class procedure SH_Intermission_Start(AStartStruct: Pwbstartstruct_t); static;
    /// <summary>Called by the main loop at every tic</summary>
    class procedure SH_Intermission_Ticker; static;
    /// <summary>Draws the current screen in the screen buffer</summary>
    class procedure SH_Intermission_Drawer; static;
  end;

implementation

uses
  SysUtils,
  d_delphi,
  doomdef,
  d_main,
  d_event,
  z_zone,
  g_game,
  v_data,
  v_video,
  w_wad,
  speed_race,
  speed_text,
  DelphiDoom.Racing.Intf,
  DelphiDoom.Racing.RaceState.Intf,
  DelphiDoom.Racing.RaceController,
  DelphiDoom.Racing.CarData,
  DelphiDoom.Racing.TextFormat,
  DelphiDoom.Speed.MapInfoReader;

const
  STAGE_RESULT = 0;
  STAGE_CLASSIFICATION = 1;
  STAGE_LAP_RECORDS = 2;
  STAGE_COURSE_RECORDS = 3;
  STAGE_CHAMPIONSHIP = 4;
  // the key that ended the level is still down in the first tics
  INPUT_DELAY_TICS = TICRATE div 2;
  MAPDATA_LUMP = 'MAPDATA';
  MAP_LUMP_SPAN = 13;
  LABEL_FONT = SPEED_FONT_A;
  VALUE_FONT = SPEED_FONT_B;

type
  TChampionshipCourse = record
    done: boolean;
    position: integer;
    time: integer;
  end;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TSpeedIntermissionData = class sealed
  public
    class var
      in_tic: integer;
      in_stage: integer;
      in_stage_tic: integer;
      in_score: TRacingScore;
      in_hasscore: boolean;
      in_struct: Pwbstartstruct_t;
      // what the player did in the courses of the championship so far
      champion: array[1..RACING_MAX_MAPS] of TChampionshipCourse;
  end;

procedure SH_Intermission_Start(AStartStruct: Pwbstartstruct_t);
begin
  TSpeedIntermissionRoutines.SH_Intermission_Start(AStartStruct);
end;

//==============================================================================
//
// SH_IsChampionship
//
//==============================================================================
class function TSpeedIntermissionRoutines.SH_IsChampionship: boolean;
var
  LSettings: IRacingRaceState;
begin
  LSettings := TSpeedRaceRoutines.SH_RaceSettings;
  Result := Assigned(LSettings) and (LSettings.GameType = TRacingGameType.Championship);
end;

//==============================================================================
//
// SH_LastStage
// The screens: the result, the classification, the lap records and the course records, and for a
// championship its table
//
//==============================================================================
class function TSpeedIntermissionRoutines.SH_LastStage: integer;
begin
  if SH_IsChampionship then
    Result := STAGE_CHAMPIONSHIP
  else
    Result := STAGE_COURSE_RECORDS;
end;

//==============================================================================
//
// SH_ChampionshipGoesOn
// A championship goes on to the next course when the data have it
//
//==============================================================================
class function TSpeedIntermissionRoutines.SH_ChampionshipGoesOn: boolean;
begin
  Result := SH_IsChampionship and
    (TWadRoutines.W_CheckNumForName(Format('E%dM%d', [TSpeedIntermissionData.in_score.Episode, TSpeedIntermissionData.in_score.Map + 1])) >= 0);
end;

//==============================================================================
//
// SH_MapNameOf
// The name of the course in the lump MAPDATA of the level of the result
//
//==============================================================================
class function TSpeedIntermissionRoutines.SH_MapNameOf(const AEpisode, AMap: integer): string;
var
  LLump, LIndex: integer;
  LData: PAnsiChar;
  LText: AnsiString;
  LMapName: string;
begin
  LMapName := Format('E%dM%d', [AEpisode, AMap]);
  Result := LMapName;
  LLump := TWadRoutines.W_CheckNumForName(LMapName);
  if LLump < 0 then
    exit;
  for LIndex := LLump + 1 to LLump + MAP_LUMP_SPAN - 1 do
    if LIndex < TWadRoutines.W_NumLumps then
      if SameText(TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(LIndex)), MAPDATA_LUMP) then
      begin
        SetLength(LText, TWadRoutines.W_LumpLength(LIndex));
        if Length(LText) > 0 then
        begin
          LData := TWadRoutines.W_CacheLumpNum(LIndex, PU_STATIC);
          Move(LData^, LText[1], Length(LText));
          TZoneRoutines.Z_Free(LData);
          Result := TSpeedMapInfoReader.Parse(string(LText)).Name;
        end;
        exit;
      end;
end;

//==============================================================================
//
// SH_Intermission_Start
//
//==============================================================================
class procedure TSpeedIntermissionRoutines.SH_Intermission_Start(AStartStruct: Pwbstartstruct_t);
var
  LRace: TRacingRaceController;
begin
  TSpeedIntermissionData.in_tic := 0;
  TSpeedIntermissionData.in_stage := STAGE_RESULT;
  TSpeedIntermissionData.in_stage_tic := 0;
  TSpeedIntermissionData.in_hasscore := false;
  LRace := TSpeedRaceRoutines.SH_Race;
  if Assigned(LRace) then
    if LRace.HasFinalScore then
    begin
      TSpeedIntermissionData.in_score := LRace.FinalScore;
      TSpeedIntermissionData.in_hasscore := true;
    end;
  TSpeedIntermissionData.in_struct := AStartStruct;
  if TSpeedIntermissionData.in_hasscore and SH_IsChampionship and (TSpeedIntermissionData.in_score.Map >= 1) and (TSpeedIntermissionData.in_score.Map <= RACING_MAX_MAPS) then
  begin
    // a championship begins at its first course: the table of before is forgotten
    if TSpeedIntermissionData.in_score.Map = 1 then
      TDelphiRoutines.ZeroMemory(@TSpeedIntermissionData.champion, SizeOf(TSpeedIntermissionData.champion));
    TSpeedIntermissionData.champion[TSpeedIntermissionData.in_score.Map].done := true;
    TSpeedIntermissionData.champion[TSpeedIntermissionData.in_score.Map].position := TSpeedIntermissionData.in_score.RacePosition;
    TSpeedIntermissionData.champion[TSpeedIntermissionData.in_score.Map].time := TSpeedIntermissionData.in_score.TotalTime;
  end;
  // the table has already taken the result when the race ended
  TSpeedRaceRoutines.SH_SaveRecords;
end;

//==============================================================================
//
// SH_Intermission_Next
//
//==============================================================================
class procedure TSpeedIntermissionRoutines.SH_Intermission_Next;
begin
  if (TSpeedIntermissionData.in_stage < SH_LastStage) and TSpeedIntermissionData.in_hasscore then
  begin
    inc(TSpeedIntermissionData.in_stage);
    TSpeedIntermissionData.in_stage_tic := 0;
  end
  else if TSpeedIntermissionData.in_hasscore and SH_ChampionshipGoesOn and Assigned(TSpeedIntermissionData.in_struct) then
  begin
    // the next course of the championship: the level after this one
    TConsolePrinter.Printf('SH_Intermission_Next: the next course of the championship'#13#10);
    TSpeedIntermissionData.in_struct.next := TSpeedIntermissionData.in_score.Map;
    TGameRoutines.G_WorldDone;
  end
  else
  begin
    TConsolePrinter.Printf('SH_Intermission_Next: back to the title'#13#10);
    TMainRoutines.D_StartTitle;
  end;
end;

//==============================================================================
//
// SH_Intermission_Ticker
//
//==============================================================================
class procedure TSpeedIntermissionRoutines.SH_Intermission_Ticker;
var
  LIndex: integer;
  LPlayer: Pplayer_t;
begin
  inc(TSpeedIntermissionData.in_tic);
  inc(TSpeedIntermissionData.in_stage_tic);
  if TSpeedIntermissionData.in_tic <= INPUT_DELAY_TICS then
    exit;
  for LIndex := 0 to MAXPLAYERS - 1 do
  begin
    LPlayer := @TGameSession.Players[LIndex];
    if TGameSession.PlayerInGame[LIndex] then
      if (LPlayer.cmd.buttons and BT_ATTACK <> 0) or (LPlayer.cmd.buttons and BT_USE <> 0) then
      begin
        // one press, one screen
        if TSpeedIntermissionData.in_stage_tic > INPUT_DELAY_TICS then
          SH_Intermission_Next;
        exit;
      end;
  end;
end;

//==============================================================================
//
// SH_DrawCourse
//
//==============================================================================
class procedure TSpeedIntermissionRoutines.SH_DrawCourse(const AY: integer);
var
  LX: integer;
begin
  LX := TSpeedTextRoutines.SH_DrawText(18, AY, 'Course: ', LABEL_FONT, SCN_TMP);
  LX := TSpeedTextRoutines.SH_DrawText(LX, AY, SH_MapNameOf(TSpeedIntermissionData.in_score.Episode, TSpeedIntermissionData.in_score.Map), VALUE_FONT, SCN_TMP);
  LX := TSpeedTextRoutines.SH_DrawText(LX, AY, ' (', LABEL_FONT, SCN_TMP);
  LX := TSpeedTextRoutines.SH_DrawText(LX, AY, Format('E%dM%d', [TSpeedIntermissionData.in_score.Episode, TSpeedIntermissionData.in_score.Map]), VALUE_FONT, SCN_TMP);
  TSpeedTextRoutines.SH_DrawText(LX, AY, ')', LABEL_FONT, SCN_TMP);
end;

//==============================================================================
//
// SH_DrawResult
//
//==============================================================================
class procedure TSpeedIntermissionRoutines.SH_DrawResult;
var
  LX, LIndex: integer;
begin
  TVideoRoutines.V_DrawPatchFullScreenTMP320x200('MBG_RESU');
  if not TSpeedIntermissionData.in_hasscore then
  begin
    TSpeedTextRoutines.SH_DrawTextCenter(160, 90, 'No race to show', LABEL_FONT, SCN_TMP);
    exit;
  end;
  SH_DrawCourse(55);

  LX := TSpeedTextRoutines.SH_DrawText(18, 65, 'Player: ', LABEL_FONT, SCN_TMP);
  LX := TSpeedTextRoutines.SH_DrawText(LX, 65, 'PILOT', VALUE_FONT, SCN_TMP);
  LX := TSpeedTextRoutines.SH_DrawText(LX, 65, '  Rank: ', LABEL_FONT, SCN_TMP);
  TSpeedTextRoutines.SH_DrawText(LX, 65, TRacingTextFormat.RacePosition(TSpeedIntermissionData.in_score.RacePosition), VALUE_FONT, SCN_TMP);

  LX := TSpeedTextRoutines.SH_DrawText(18, 75, 'Car: ', LABEL_FONT, SCN_TMP);
  TSpeedTextRoutines.SH_DrawText(LX, 75, RACING_CAR_DATA[TSpeedIntermissionData.in_score.CarInfo].Name, VALUE_FONT, SCN_TMP);

  LX := TSpeedTextRoutines.SH_DrawText(18, 85, 'Total time: ', LABEL_FONT, SCN_TMP);
  LX := TSpeedTextRoutines.SH_DrawText(LX, 85, TRacingTextFormat.TicsToTime(TSpeedIntermissionData.in_score.TotalTime), VALUE_FONT, SCN_TMP);
  LX := TSpeedTextRoutines.SH_DrawText(LX, 85, ' (', LABEL_FONT, SCN_TMP);
  LX := TSpeedTextRoutines.SH_DrawText(LX, 85, Format('%d Laps', [TSpeedIntermissionData.in_score.NumLaps]), VALUE_FONT, SCN_TMP);
  TSpeedTextRoutines.SH_DrawText(LX, 85, ')', LABEL_FONT, SCN_TMP);

  for LIndex := 0 to TSpeedIntermissionData.in_score.NumLaps - 1 do
  begin
    LX := TSpeedTextRoutines.SH_DrawText(18, 95 + 10 * LIndex, Format('Lap #%d: ', [LIndex + 1]), LABEL_FONT, SCN_TMP);
    TSpeedTextRoutines.SH_DrawText(LX, 95 + 10 * LIndex, TRacingTextFormat.TicsToTime(TSpeedIntermissionData.in_score.LapTimes[LIndex]), VALUE_FONT, SCN_TMP);
  end;
end;

//==============================================================================
//
// SH_DrawTable
// The ten lines of a table of the best times
//
//==============================================================================
class procedure TSpeedIntermissionRoutines.SH_DrawTable(const AItems: PRacingScoreItems);
var
  LIndex, LY: integer;
begin
  for LIndex := 0 to RACING_SCORES_PER_TABLE - 1 do
  begin
    LY := 80 + 10 * LIndex;
    TSpeedTextRoutines.SH_DrawTextRight(30, LY, IntToStr(LIndex + 1), LABEL_FONT, SCN_TMP);
    if AItems[LIndex].Time > 0 then
    begin
      TSpeedTextRoutines.SH_DrawText(36, LY, string(AItems[LIndex].DriverName), VALUE_FONT, SCN_TMP);
      TSpeedTextRoutines.SH_DrawText(122, LY, RACING_CAR_DATA[AItems[LIndex].CarId].Name, VALUE_FONT, SCN_TMP);
      TSpeedTextRoutines.SH_DrawTextRight(300, LY, TRacingTextFormat.TicsToTime(AItems[LIndex].Time), VALUE_FONT, SCN_TMP);
    end;
  end;
end;

//==============================================================================
//
// SH_DrawRecords
//
//==============================================================================
class procedure TSpeedIntermissionRoutines.SH_DrawRecords(const ACourse: boolean);
var
  LX: integer;
  LCarType: TRacingCarType;
begin
  TVideoRoutines.V_DrawPatchFullScreenTMP320x200('MBG_RECO');
  if not TSpeedIntermissionData.in_hasscore then
    exit;
  SH_DrawCourse(55);
  LCarType := RACING_CAR_DATA[TSpeedIntermissionData.in_score.CarInfo].CarType;
  if LCarType = TRacingCarType.Formula then
    LX := TSpeedTextRoutines.SH_DrawText(18, 65, 'Formula 1: ', LABEL_FONT, SCN_TMP)
  else if LCarType = TRacingCarType.Stock then
    LX := TSpeedTextRoutines.SH_DrawText(18, 65, 'Stock car: ', LABEL_FONT, SCN_TMP)
  else
    exit;
  if not ACourse then
  begin
    TSpeedTextRoutines.SH_DrawText(LX, 65, 'lap records', VALUE_FONT, SCN_TMP);
    SH_DrawTable(@TSpeedRaceRoutines.SH_ScoreTable.Records.LapRecords[TSpeedIntermissionData.in_score.Episode, TSpeedIntermissionData.in_score.Map, LCarType]);
  end
  else
  begin
    LX := TSpeedTextRoutines.SH_DrawText(LX, 65, 'course records ', VALUE_FONT, SCN_TMP);
    TSpeedTextRoutines.SH_DrawText(LX, 65, Format('(%d Laps)', [TSpeedIntermissionData.in_score.NumLaps]), LABEL_FONT, SCN_TMP);
    SH_DrawTable(@TSpeedRaceRoutines.SH_ScoreTable.Records.CourseRecords[TSpeedIntermissionData.in_score.NumLaps][TSpeedIntermissionData.in_score.Episode, TSpeedIntermissionData.in_score.Map, LCarType]);
  end;
end;

//==============================================================================
//
// SH_DrawChampionship
// The courses of the championship that have been raced: the rank and the time of the player
//
//==============================================================================
class procedure TSpeedIntermissionRoutines.SH_DrawChampionship;
var
  LIndex, LY, LTotal: integer;
  LName: string;
begin
  TVideoRoutines.V_DrawPatchFullScreenTMP320x200('MBG_RECO');
  TSpeedTextRoutines.SH_DrawTextCenter(160, 28, 'Championship', LABEL_FONT, SCN_TMP);
  TSpeedTextRoutines.SH_DrawText(18, 55, 'Course', LABEL_FONT, SCN_TMP);
  TSpeedTextRoutines.SH_DrawText(165, 55, 'Rank', LABEL_FONT, SCN_TMP);
  TSpeedTextRoutines.SH_DrawText(232, 55, 'Time', LABEL_FONT, SCN_TMP);
  LTotal := 0;
  LY := 68;
  for LIndex := 1 to RACING_MAX_MAPS do
    if TSpeedIntermissionData.champion[LIndex].done then
    begin
      LName := SH_MapNameOf(TSpeedIntermissionData.in_score.Episode, LIndex);
      if Length(LName) > 20 then
        SetLength(LName, 20);
      TSpeedTextRoutines.SH_DrawText(18, LY, IntToStr(LIndex) + ' ' + LName, VALUE_FONT, SCN_TMP);
      TSpeedTextRoutines.SH_DrawTextRight(215, LY, TRacingTextFormat.RacePosition(TSpeedIntermissionData.champion[LIndex].position), VALUE_FONT, SCN_TMP);
      TSpeedTextRoutines.SH_DrawText(232, LY, TRacingTextFormat.TicsToTime(TSpeedIntermissionData.champion[LIndex].time), VALUE_FONT, SCN_TMP);
      LTotal := LTotal + TSpeedIntermissionData.champion[LIndex].time;
      LY := LY + 10;
    end;
  TSpeedTextRoutines.SH_DrawText(18, LY + 6, 'Total time', LABEL_FONT, SCN_TMP);
  TSpeedTextRoutines.SH_DrawText(232, LY + 6, TRacingTextFormat.TicsToTime(LTotal), LABEL_FONT, SCN_TMP);
end;

//==============================================================================
//
// SH_DrawClassification
// All the cars of the race, first to last, with the time of those that finished
//
//==============================================================================
class procedure TSpeedIntermissionRoutines.SH_DrawClassification;
var
  LIndex, LY, LFont: integer;
  LRace: TRacingRaceController;
  LStandings: TArray<TRacingPositionItem>;
  LCar: PRacingCarState;
  LText: string;
begin
  TVideoRoutines.V_DrawPatchFullScreenTMP320x200('MBG_RECO');
  TSpeedTextRoutines.SH_DrawTextCenter(160, 8, 'Race classification', LABEL_FONT, SCN_TMP);
  LRace := TSpeedRaceRoutines.SH_Race;
  if not Assigned(LRace) then
    exit;
  LStandings := LRace.Standings;
  for LIndex := 0 to High(LStandings) do
  begin
    LCar := LRace.Cars[LStandings[LIndex].Index];
    LY := 26 + LIndex * 8;
    if LCar.IsPlayer then
      LFont := LABEL_FONT
    else
      LFont := VALUE_FONT;
    TSpeedTextRoutines.SH_DrawTextRight(22, LY, IntToStr(LIndex + 1), LFont, SCN_TMP);
    TSpeedTextRoutines.SH_DrawText(28, LY, RACING_CAR_DATA[LCar.CarInfo].Name, LFont, SCN_TMP);
    if LCar.IsPlayer then
      TSpeedTextRoutines.SH_DrawText(130, LY, 'YOU', LABEL_FONT, SCN_TMP);
    if LStandings[LIndex].FinishTime > 0 then
      LText := TRacingTextFormat.TicsToTime(LStandings[LIndex].FinishTime)
    else
      LText := Format('lap %d', [LCar.LapsCompleted + 1]);
    TSpeedTextRoutines.SH_DrawTextRight(300, LY, LText, LFont, SCN_TMP);
  end;
end;

//==============================================================================
//
// SH_Intermission_Drawer
//
//==============================================================================
class procedure TSpeedIntermissionRoutines.SH_Intermission_Drawer;
begin
  case TSpeedIntermissionData.in_stage of
    STAGE_CLASSIFICATION: SH_DrawClassification;
    STAGE_CHAMPIONSHIP: SH_DrawChampionship;
    STAGE_LAP_RECORDS: SH_DrawRecords(false);
    STAGE_COURSE_RECORDS: SH_DrawRecords(true);
  else
    SH_DrawResult;
  end;
  TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);
  TVideoRoutines.V_FullScreenStretch;
end;

end.
