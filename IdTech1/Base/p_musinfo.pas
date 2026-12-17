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
//  Support MUSINFO lump (dynamic music changing)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_musinfo;

{$I Doom32.inc}

interface

uses
  p_mobj_h,
  DelphiDoom.MusInfo.Intf;

const
  S_MUSINFO_PARAM = 'MUSINFOPARAM';

const
  MUSICCHANGER_LO = 14100;
  MUSICCHANGER_HI = 14164;
  MUSICCHANGER = 14165;

//==============================================================================
//
// P_ConfigureMusInfo
//
//==============================================================================
procedure P_ConfigureMusInfo(const ACatalog: IMusInfoCatalog);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TMusInfoRoutines = class sealed
  strict private
    class function P_FindMusinfoMusic(const AId: integer; const AMapname: string): integer; static;
  public
    /// <summary>Action: changes the music of the level (MUSINFO)</summary>
    class procedure A_MusicChanger(AActor: Pmobj_t); static;
  end;

implementation

uses
  d_delphi,
  i_system,
  g_game,
  r_defs,
  p_params,
  p_setup,
  p_levelinfo,
  sounddata,
  s_sound,
  w_wad;

const
  S_MC_COUNTDOWN = 'COUNTDOWN';
  S_MC_PLAYERONSECTOR = 'PLAYERONSECTOR';

const
  MUSINFOTICS = 30;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TMusInfoData = class sealed
  public
    class var
      musinfo_catalog: IMusInfoCatalog;
  end;

//==============================================================================
//
// P_FindMusinfoMusic
//
//==============================================================================
class function TMusInfoRoutines.P_FindMusinfoMusic(const AId: integer; const AMapname: string): integer;
begin
  if not Assigned(TMusInfoData.musinfo_catalog) then
    I_Error('P_FindMusinfoMusic(): MUSINFO is not configured (ComposeEngine was not called)');
  result := TMusInfoData.musinfo_catalog.Find(AId, AMapname);
end;

//==============================================================================
//
// A_MusicChanger
//
//==============================================================================
class procedure TMusInfoRoutines.A_MusicChanger(AActor: Pmobj_t);
var
  LCountdown: integer;
  LOldplayeronsector: integer;
  LPlayeronsector: integer;
  LSec: Psector_t;
  LMo: Pmobj_t;
  LMusid, LMusnumber: integer;
  LLevelname: string;
  LLevelinfo: Plevelinfo_t;
begin
  LCountdown := TMobjParamRoutines.P_GetMobjCustomParamValue(AActor, S_MC_COUNTDOWN, -1);

  LOldplayeronsector := TMobjParamRoutines.P_GetMobjCustomParamValue(AActor, S_MC_PLAYERONSECTOR, 0);
  LPlayeronsector := 0;

  LSec := Psubsector_t(AActor.subsector).sector;
  LMo := LSec.thinglist;
  while Assigned(LMo) do
  begin
    if Assigned(LMo.player) then
      if LMo.player = @TGameSession.Players[TGameSession.ConsolePlayer] then
      begin
        LPlayeronsector := 1;
        break;
      end;
    LMo := LMo.snext;
  end;

  TMobjParamRoutines.P_SetMobjCustomParam(AActor, S_MC_PLAYERONSECTOR, LPlayeronsector);

  if LPlayeronsector = 0 then
  begin
    TMobjParamRoutines.P_SetMobjCustomParam(AActor, S_MC_COUNTDOWN, -1);
    exit;
  end;

  if LPlayeronsector = 1 then
    if LOldplayeronsector = 0 then
      TMobjParamRoutines.P_SetMobjCustomParam(AActor, S_MC_COUNTDOWN, MUSINFOTICS);

  if LCountdown < 0 then
    exit;

  if LCountdown > 0 then
  begin
    dec(LCountdown);
    TMobjParamRoutines.P_SetMobjCustomParam(AActor, S_MC_COUNTDOWN, LCountdown);
    exit;
  end;

  if LCountdown = 0 then
  begin
    TMobjParamRoutines.P_SetMobjCustomParam(AActor, S_MC_COUNTDOWN, -1);
    LMusid := TMobjParamRoutines.P_GetMobjCustomParamValue(AActor, S_MUSINFO_PARAM, -1);
    if LMusid >= 0 then
    begin
      LLevelname := TSetupBaseRoutines.P_GetMapName(
{$IFDEF DOOM_OR_HERETIC}TGameSession.GameEpisode,
{$ENDIF}TGameSession.GameMap);
      if LMusid = 0 then
        LMusnumber := TSoundRoutines.S_DefaultMusicForMap(
{$IFDEF DOOM_OR_HERETIC}TGameSession.GameEpisode,
{$ENDIF}TGameSession.GameMap)
      else
        LMusnumber := P_FindMusinfoMusic(LMusid, LLevelname);
      if LMusnumber > 0 then
      begin
        TSoundRoutines.S_ChangeMusic(LMusnumber, true);
        LLevelinfo := TLevelInfoRoutines.P_GetLevelInfo(LLevelname);
        LLevelinfo.musname := TWadRoutines.stringtochar8(TDelphiRoutines.strupper(S_music[LMusnumber].name));
      end;
    end;
  end;
end;

//==============================================================================
//
// P_ConfigureMusInfo
//
//==============================================================================
procedure P_ConfigureMusInfo(const ACatalog: IMusInfoCatalog);
begin
  TMusInfoData.musinfo_catalog := ACatalog;
end;

end.
