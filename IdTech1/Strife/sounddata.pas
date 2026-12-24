//------------------------------------------------------------------------------
//
//  DelphiStrife is a source port of the game Strife.
//
//  Based on:
//    - Linux Doom by "id Software"
//    - Chocolate Strife by "Simon Howard"
//    - DelphiDoom by "Jim Valavanis"
//
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2005 Simon Howard
//  Copyright (C) 2010 James Haley, Samuel Villarreal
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
//  DESCRIPTION:
//   Created by the sound utility written by Dave Taylor.
//   Kept as a sample, DOOM2  sounds. Frozen.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit sounddata;

{$I Doom32.inc}

interface

uses
  d_delphi;

//
// SoundFX struct.
//

type
  Psfxinfo_t = ^sfxinfo_t;

  // stile-ok: S06 historic name of the engine (sfxinfo_t), used by all the code of the sounds
  sfxinfo_t = record
    // up to 6-character name
    name: string;

    // Sfx singularity (only one at a time)
    singularity: boolean;

    // Sfx priority
    priority: integer;

    // referenced sound if a link
    link: Psfxinfo_t;

    // pitch if a link
    pitch: integer;

    // volume if a link
    volume: integer;

    // sound data
    data: pointer;

    // this is checked every second to see if sound
    // can be thrown out (if 0, then decrement, if -1,
    // then throw out, if > 0, then it is in use)
    usefulness: integer;

    // lump number of sfx
    lumpnum: integer;

    // JVAL: Random list
    randomsoundlist: TDNumberList;
  end;

//
// MusicInfo struct.
//
  // stile-ok: S05, S06 historic records of the engine beside the state of the unit (musicinfo_t, sfxinfo_t)
  musicinfo_t = record
    // up to 6-character name
    name: string;
    mapname: string;
    alias: string;

    // lump number of music
    lumpnum: integer;

    // music data
    data: pointer;

    // music handle once registered
    handle: integer;
    // is an mp3?
    mp3stream: TDStream;
  end;
  Pmusicinfo_t = ^musicinfo_t;

//
// Identifiers for all music in game.
//

  musicenum_t = (
    mus_None,
    mus_logo,
    mus_action,
    mus_tavern,
    mus_danger,
    mus_fast,
    mus_intro,
    mus_darker,
    mus_strike,
    mus_slide,
    mus_tribal,
    mus_march,
    mus_danger2,
    mus_mood,
    mus_castle,
    mus_darker2,
    mus_action2,
    mus_fight,
    mus_spense,
    mus_slide2,
    mus_strike2,
    mus_dark,
    mus_tech,
    mus_slide3,
    mus_drone,
    mus_panthr,
    mus_sad,
    mus_instry,
    mus_tech2,
    mus_action3,
    mus_instry2,
    mus_drone2,
    mus_fight2,
    mus_happy,
    mus_end,

    DO_NUMMUSIC
  );

//
// Identifiers for all sfx in game.
//

  sfxenum_t = (
    sfx_None,
    sfx_swish,
    sfx_meatht,
    sfx_mtalht,
    sfx_wpnup,
    sfx_rifle,
    sfx_mislht,
    sfx_barexp,
    sfx_flburn,
    sfx_flidl,
    sfx_agrsee,
    sfx_plpain,
    sfx_pcrush,
    sfx_pespna,
    sfx_pespnb,
    sfx_pespnc,
    sfx_pespnd,
    sfx_agrdpn,
    sfx_pldeth,
    sfx_plxdth,
    sfx_slop,
    sfx_rebdth,
    sfx_agrdth,
    sfx_lgfire,
    sfx_smfire,
    sfx_alarm,
    sfx_drlmto,
    sfx_drlmtc,
    sfx_drsmto,
    sfx_drsmtc,
    sfx_drlwud,
    sfx_drswud,
    sfx_drston,
    sfx_bdopn,
    sfx_bdcls,
    sfx_swtchn,
    sfx_swbolt,
    sfx_swscan,
    sfx_yeah,
    sfx_mask,
    sfx_pstart,
    sfx_pstop,
    sfx_itemup,
    sfx_bglass,
    sfx_wriver,
    sfx_wfall,
    sfx_wdrip,
    sfx_wsplsh,
    sfx_rebact,
    sfx_agrac1,
    sfx_agrac2,
    sfx_agrac3,
    sfx_agrac4,
    sfx_ambppl,
    sfx_ambbar,
    sfx_telept,
    sfx_ratact,
    sfx_itmbk,
    sfx_xbow,
    sfx_burnme,
    sfx_oof,
    sfx_wbrldt,
    sfx_psdtha,
    sfx_psdthb,
    sfx_psdthc,
    sfx_rb2pn,
    sfx_rb2dth,
    sfx_rb2see,
    sfx_rb2act,
    sfx_firxpl,
    sfx_stnmov,
    sfx_noway,
    sfx_rlaunc,
    sfx_rflite,
    sfx_radio,
    sfx_pulchn,
    sfx_swknob,
    sfx_keycrd,
    sfx_swston,
    sfx_sntsee,
    sfx_sntdth,
    sfx_sntact,
    sfx_pgrdat,
    sfx_pgrsee,
    sfx_pgrdpn,
    sfx_pgrdth,
    sfx_pgract,
    sfx_proton,
    sfx_protfl,
    sfx_plasma,
    sfx_dsrptr,
    sfx_reavat,
    sfx_revbld,
    sfx_revsee,
    sfx_reavpn,
    sfx_revdth,
    sfx_revact,
    sfx_spisit,
    sfx_spdwlk,
    sfx_spidth,
    sfx_spdatk,
    sfx_chant,
    sfx_static,
    sfx_chain,
    sfx_tend,
    sfx_phoot,
    sfx_explod,
    sfx_sigil,
    sfx_sglhit,
    sfx_siglup,
    sfx_prgpn,
    sfx_progac,
    sfx_lorpn,
    sfx_lorsee,
    sfx_difool,
    sfx_inqdth,
    sfx_inqact,
    sfx_inqsee,
    sfx_inqjmp,
    sfx_amaln1,
    sfx_amaln2,
    sfx_amaln3,
    sfx_amaln4,
    sfx_amaln5,
    sfx_amaln6,
    sfx_mnalse,
    sfx_alnsee,
    sfx_alnpn,
    sfx_alnact,
    sfx_alndth,
    sfx_mnaldt,
    sfx_reactr,
    sfx_airlck,
    sfx_drchno,
    sfx_drchnc,
    sfx_valve,
    // JVAL 9 December 2007, for water terrain
    sfx_gloop,
    // JVAL 9 December 2007, for lava terrain
    sfx_burn,
    // JVAL 20 October 2009, for nukage and sludge terrain
    sfx_sgloop,
    DO_NUMSFX
  );

const
  MAX_MUS = Ord(DO_NUMMUSIC) + 1024; // JVAL 1024 extra music
  MAX_NUMSFX = Ord(DO_NUMSFX) + 2048; // JVAL 2048 extra sounds, voices will register here

// The songs and the sounds of the game are the generated DG_music and DG_sfx of DelphiDoom.Strife.InfoData
// (issue #272, slice 7): the initialization of info copies them with LoadTables. The entries after them are the
// free places that DEHACKED, SNDINFO and the voices fill at run time
var
  S_music: array[0..MAX_MUS - 1] of musicinfo_t;
  S_sfx: array[0..MAX_NUMSFX - 1] of sfxinfo_t;

type
  /// <summary>Global state of the unit (issue #279)</summary>
  TSoundDataState = class sealed
  public
    // Typed constants made writable by the {$J+} of Doom32.inc (issue #279): initialized data as the old
    // variables, with no code at the start
    const
      numsfx: integer = Ord(DO_NUMSFX);
      nummusic: integer = Ord(DO_NUMMUSIC);
  public
    /// <summary>
    ///   Copies the sounds and the songs of the game (the generated tables) to the first places of S_sfx and
    ///   S_music, one record at a time (they have strings); a link to a sound of ASfx becomes a link to the same
    ///   sound of S_sfx
    /// </summary>
    /// <exception cref="ERangeError">ASfx or AMusic has more records than S_sfx or S_music</exception>
    class procedure LoadTables(const ASfx: array of sfxinfo_t; const AMusic: array of musicinfo_t); static;
  end;

implementation

uses
  SysUtils;

const
  SSoundDataTooLong = 'sounddata: %d sounds and %d songs do not fit in %d and %d places';

class procedure TSoundDataState.LoadTables(const ASfx: array of sfxinfo_t; const AMusic: array of musicinfo_t);
var
  LIndex: integer;
begin
  if (Length(ASfx) > Length(S_sfx)) or (Length(AMusic) > Length(S_music)) then
    raise ERangeError.CreateFmt(SSoundDataTooLong, [Length(ASfx), Length(AMusic), Length(S_sfx), Length(S_music)]);
  for LIndex := 0 to High(ASfx) do
  begin
    S_sfx[LIndex] := ASfx[LIndex];
    // the link of a generated sound points to the generated table: the copy points to the same place of S_sfx
    if Assigned(ASfx[LIndex].link) then
      S_sfx[LIndex].link := @S_sfx[(NativeInt(ASfx[LIndex].link) - NativeInt(@ASfx[0])) div SizeOf(sfxinfo_t)];
  end;
  for LIndex := 0 to High(AMusic) do
    S_music[LIndex] := AMusic[LIndex];
end;

end.
