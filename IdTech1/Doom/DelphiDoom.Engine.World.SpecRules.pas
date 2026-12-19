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
//  Implements special effects:
//  Texture animation, height or lighting changes
//   according to adjacent sectors, respective
//   utility functions, etc.
//  Line Tag handling. Line and Sector triggers.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit DelphiDoom.Engine.World.SpecRules;

interface

uses
  doomdef,
  m_fixed,
  d_player,
  p_local,
  p_mobj_h,
  r_defs,
  p_spec_h;

type
  /// <summary>
  ///   What Doom does differently in the sector utilities of IdTech1\Base\p_spec.pas (issue #185, step 2g)
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface
  /// </remarks>
  TSpecGameRules = class sealed
  public
    /// <summary>The line is two-sided when ML_TWOSIDED is set (otherwise when it has a second side)</summary>
    class function TwoSidedByFlag: boolean; static;
    /// <summary>getNextSector works as in the original game: no neighbour through a one-sided line</summary>
    class function NextSectorCompatible: boolean; static;
    /// <summary>The height where P_FindHighestFloorSurrounding starts from</summary>
    class function HighestFloorStart: fixed_t; static;
    /// <summary>The height where P_FindLowestCeilingSurrounding starts from</summary>
    class function LowestCeilingStart: fixed_t; static;
    /// <summary>The height where P_FindHighestCeilingSurrounding starts from</summary>
    class function HighestCeilingStart: fixed_t; static;
    /// <summary>How many adjoining sectors P_FindNextHighestFloor accepts</summary>
    class function AdjoiningSectorsLimit: integer; static;
    /// <summary>The tag of the sectors that the line refers to (Hexen: the first argument of the special)</summary>
    class function LineSectorTag(line: Pline_t): integer; static;
    /// <summary>The special that a sector keeps once a light thinker has been spawned on it</summary>
    class function SectorSpecialAfterLight(special: integer): integer; static;
    /// <summary>A light thinker is already running on the sector</summary>
    class function LightingBusy(sec: Psector_t): boolean; static;
    /// <summary>The platform in stasis that a trigger of the toggle type wakes up (Heretic has no toggle platforms)</summary>
    class function PlatIsToggle(_type: plattype_e): boolean; static;
    /// <summary>The next sector of the tag of the line, from secnum (-1 to start); false when there are no more</summary>
    class function PlatNextSector(line: Pline_t; var secnum: integer): boolean; static;
    /// <summary>A floor thinker is already running on the sector</summary>
    class function PlatSectorBusy(sec: Psector_t): boolean; static;
    /// <summary>The platform becomes the thinker of the floor of the sector</summary>
    class procedure PlatAttach(sec: Psector_t; plat: Pplat_t); static;
    /// <summary>The sector has no platform any more</summary>
    class procedure PlatDetach(sec: Psector_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TSpecRoutines = class sealed
  public
    //==============================================================================
    // P_InitPicAnims
    //
    // at game start
    //
    //==============================================================================
    /// <summary>
    ///   Builds the table of animated flats and textures from the ANIMATED lump (or the built-in default list when
    ///   absent), keeping only the animations whose textures exist.
    /// </summary>
    class procedure P_InitPicAnims; static;

    //==============================================================================
    // P_SpawnSpecials
    //
    // at map load
    //
    //==============================================================================
    /// <summary>
    ///   Level start pass over the sectors and lines: spawns the sector specials (light effects, damaging floors, doors
    ///   that open or close on a timer, secrets counted) and the line specials that act from the start (scrollers,
    ///   level timer from -avg in deathmatch).
    /// </summary>
    class procedure P_SpawnSpecials; static;

    //==============================================================================
    // P_UpdateSpecials
    //
    // every tic
    //
    //==============================================================================
    /// <summary>
    ///   Per-tic update of the specials: counts the level timer down (exiting the level at zero), animates the flats
    ///   and textures and runs the switch buttons.
    /// </summary>
    class procedure P_UpdateSpecials; static;

    //==============================================================================
    // P_ShootSpecialLine
    //
    // when needed
    //
    //==============================================================================
    /// <summary>
    ///   Called when a hitscan attack hits a line with a gun-triggered special: runs the matching action (generalized
    ///   types included) when the shooter is allowed to trigger it, and changes the switch texture.
    /// </summary>
    class procedure P_ShootSpecialLine(thing: Pmobj_t; line: Pline_t); static;

    //==============================================================================
    //
    // P_CrossSpecialLine
    //
    //==============================================================================
    /// <summary>
    ///   Called when a thing crosses a line by its index: forwards to P_CrossSpecialLinePtr with the line looked up in
    ///   the map.
    /// </summary>
    class procedure P_CrossSpecialLine(linenum: integer; side: integer; thing: Pmobj_t; const bossaction: boolean = false); static;

    //==============================================================================
    //
    // P_CrossSpecialLinePtr
    //
    //==============================================================================
    /// <summary>
    ///   Called when a thing crosses a line with a walk-over special: checks that the thing is allowed to trigger it
    ///   (monsters, missiles and boss actions are restricted) and runs the action: doors, floors, ceilings, lifts,
    ///   lights, teleports, exits.
    /// </summary>
    class procedure P_CrossSpecialLinePtr(line: Pline_t; side: integer; thing: Pmobj_t; const bossaction: boolean = false); static;

    //==============================================================================
    //
    // P_PlayerInSpecialSector
    //
    //==============================================================================
    /// <summary>
    ///   Applies the special of the sector to a player standing on its floor: periodic damage (reduced by the radiation
    ///   suit), secret discovery counting and the exit level sector.
    /// </summary>
    class procedure P_PlayerInSpecialSector(player: Pplayer_t; const sector: Psector_t; const height: fixed_t); static;

    //==============================================================================
    //
    // P_MobjInSpecialSector
    //
    //==============================================================================
    /// <summary>
    ///   Applies the damaging floor special of a sector to a non-player shootable monster standing on the floor.
    /// </summary>
    class procedure P_MobjInSpecialSector(mo: Pmobj_t); static;

    //==============================================================================
    //
    // P_CanUnlockGenDoor
    //
    //==============================================================================
    /// <summary>
    ///   Checks whether the player holds the key (card, skull or either, or all six keys) that a generalized locked
    ///   door line requires, showing the message when not.
    /// </summary>
    class function P_CanUnlockGenDoor(line: Pline_t; player: Pplayer_t): boolean; static;

    //==============================================================================
    //
    // P_CheckTag
    //
    //==============================================================================
    /// <summary>
    ///   Tells whether a line special may be triggered with the tag of the line: allowed in old engine versions,
    ///   otherwise tag zero is accepted only by the specials that do not need a tag.
    /// </summary>
    class function P_CheckTag(line: Pline_t): boolean; static;
  end;


implementation

uses
  p_spec,
  DelphiDoom.Engine.World.FrictionPushers,
  DelphiDoom.Engine.World.SectorSearch,
  d_delphi,
  doomdata,
  d_englsh,
  i_system,
  z_zone,
  m_argv,
  m_rnd,
  DelphiDoom.MathCore.Types,
  w_wad,
  r_data,
  r_main,
  r_plane,
  r_ripple,
  info_h,
  tables,
  g_game,
  p_setup,
  p_inter,
  DelphiDoom.Engine.World.SwitchRules,
  p_switch,
  p_ceilng,
  p_plats,
  p_lights,
  p_sight,
  p_doors,
  p_floor,
  p_telept,
  DelphiDoom.Engine.World.SilentTeleport,
  p_genlin,
  p_map,
  p_maputl,
  p_scroll,
  p_common,
  p_tick,
  p_udmf,
  udmf_ceilng,
  udmf_plats,
  udmf_lights,
  udmf_spec,
  s_sound,
// Data.
  sounddata;

//
// Animating textures and planes
// There is another anim_t used in wi_stuff, unrelated.
//
type
  anim_t = record
    istexture: boolean;
    picnum: integer;
    basepic: integer;
    numpics: integer;
    speed: integer;
  end;
  Panim_t = ^anim_t;
  anim_tArray = array[0..$FFFF] of anim_t;
  Panim_tArray = ^anim_tArray;

//
//      source animation definition
//
  animdef_t = record
    istexture: boolean; // if false, it is a flat
    endname: string[8];
    startname: string[8];
    speed: integer;
  end;
  Panimdef_t = ^animdef_t;
  animdef_tArray = array[0..$FFFF] of animdef_t;
  Panimdef_tArray = ^animdef_tArray;

  // for ANIMATED lump (BOOM compatibility)
  wad_animdef_t = packed record
    istexture: byte; // if 0, it is a flat
    endname: array[0..8] of AnsiChar;
    startname: array[0..8] of AnsiChar;
    speed: integer;
  end;
  wad_animdef_tArray = array[0..$FFFF] of wad_animdef_t;
  Pwad_animdef_tArray = ^wad_animdef_tArray;

const
  MAXANIMS = 32;
  NUMFIXEDANIMDEFS = 22;

//
// P_InitPicAnims
//

// Floor/ceiling animation sequences,
//  defined by first and last frame,
//  i.e. the flat (64x64 tile) name to
//  be used.
// The full animation sequence is given
//  using all the flats between the start
//  and end entry, in the order found in
//  the WAD file.
//
  fixedanimdefs: array[0..NUMFIXEDANIMDEFS] of animdef_t = (
    (istexture: false; endname: 'NUKAGE3';  startname: 'NUKAGE1';  speed: 8),
    (istexture: false; endname: 'FWATER4';  startname: 'FWATER1';  speed: 8),
    (istexture: false; endname: 'SWATER4';  startname: 'SWATER1';  speed: 8),
    (istexture: false; endname: 'LAVA4';    startname: 'LAVA1';    speed: 8),
    (istexture: false; endname: 'BLOOD3';   startname: 'BLOOD1';   speed: 8),

    // DOOM II flat animations.
    (istexture: false; endname: 'RROCK08';  startname: 'RROCK05';  speed: 8),
    (istexture: false; endname: 'SLIME04';  startname: 'SLIME01';  speed: 8),
    (istexture: false; endname: 'SLIME08';  startname: 'SLIME05';  speed: 8),
    (istexture: false; endname: 'SLIME12';  startname: 'SLIME09';  speed: 8),

    (istexture: true;  endname: 'BLODGR4';  startname: 'BLODGR1';  speed: 8),
    (istexture: true;  endname: 'SLADRIP3'; startname: 'SLADRIP1'; speed: 8),

    (istexture: true;  endname: 'BLODRIP4'; startname: 'BLODRIP1'; speed: 8),
    (istexture: true;  endname: 'FIREWALL'; startname: 'FIREWALA'; speed: 8),
    (istexture: true;  endname: 'GSTFONT3'; startname: 'GSTFONT1'; speed: 8),
    (istexture: true;  endname: 'FIRELAVA'; startname: 'FIRELAV3'; speed: 8),
    (istexture: true;  endname: 'FIREMAG3'; startname: 'FIREMAG1'; speed: 8),
    (istexture: true;  endname: 'FIREBLU2'; startname: 'FIREBLU1'; speed: 8),
    (istexture: true;  endname: 'ROCKRED3'; startname: 'ROCKRED1'; speed: 8),

    (istexture: true;  endname: 'BFALL4';   startname: 'BFALL1';   speed: 8),
    (istexture: true;  endname: 'SFALL4';   startname: 'SFALL1';   speed: 8),
    (istexture: true;  endname: 'WFALL4';   startname: 'WFALL1';   speed: 8),
    (istexture: true;  endname: 'DBRAIN4';  startname: 'DBRAIN1';  speed: 8),

    (istexture: false; endname: '';         startname: '';         speed: 0)
  );

const
//
//      Animating line specials
//
  MAXLINEANIMS = 1024; // JVAL Originally was 64

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TSpecRulesData = class sealed
  public
    class var
      animdefs: Panimdef_tArray;
      anims: Panim_tArray;
      lastanim: integer;
      numlinespecials: smallint;
      linespeciallist: array[0..MAXLINEANIMS - 1] of Pline_t;
      levelTimer: boolean;
      levelTimeCount: integer;
  end;

//==============================================================================
//
// P_InitPicAnims
//
//==============================================================================
class procedure TSpecRoutines.P_InitPicAnims;
var
  i: integer;
  lump: integer;
  len: integer;
  wadanims: Pwad_animdef_tArray;
  lanim: Panim_t;
  ianimdef: Panimdef_t;
begin
// JVAL
// Check for 'ANIMATED' lump
  TSpecRulesData.animdefs := nil;
  lump := TWadRoutines.W_CheckNumForName('ANIMATED');
  if lump >= 0 then
  begin
    len := TWadRoutines.W_LumpLength(lump);
    len := len div SizeOf(wad_animdef_t);
    wadanims := TWadRoutines.W_CacheLumpNum(lump, PU_STATIC);
    TSpecRulesData.animdefs := TZoneRoutines.Z_Malloc((len + 1) * SizeOf(animdef_t), PU_STATIC, nil);
    TSpecRulesData.anims := TZoneRoutines.Z_Malloc((len + 1) * SizeOf(anim_t), PU_STATIC, nil);
    ianimdef := @TSpecRulesData.animdefs[0];
    for i := 0 to len - 1 do
    begin
      ianimdef.istexture := wadanims[i].istexture <> 0;
      ianimdef.endname := wadanims[i].endname;
      ianimdef.startname := wadanims[i].startname;
      ianimdef.speed := wadanims[i].speed;
      inc(ianimdef);
    end;
    TZoneRoutines.Z_Free(wadanims);
    ianimdef.istexture := false;
    ianimdef.endname := '';
    ianimdef.startname := '';
    ianimdef.speed := 0;
  end;
  if TSpecRulesData.animdefs = nil then
  begin
    TSpecRulesData.animdefs := TZoneRoutines.Z_Malloc(SizeOf(fixedanimdefs), PU_STATIC, nil);
    TSpecRulesData.anims := TZoneRoutines.Z_Malloc((NUMFIXEDANIMDEFS + 1) * SizeOf(anim_t), PU_STATIC, nil);
    TDelphiRoutines.memcpy(TSpecRulesData.animdefs, @fixedanimdefs, SizeOf(fixedanimdefs));
  end;

  //  Init animation
  TSpecRulesData.lastanim := 0;

  ianimdef := @TSpecRulesData.animdefs[0];
  while ianimdef.speed <> 0 do
  begin
    lanim := @TSpecRulesData.anims[TSpecRulesData.lastanim];

    if ianimdef.istexture then
    begin
      // different episode ?
      if TRendererData.R_CheckTextureNumForName(string(ianimdef.startname)) = -1 then
      begin
        inc(ianimdef);
        continue;
      end;

      lanim.picnum := TRendererData.R_TextureNumForName(string(ianimdef.endname));
      lanim.basepic := TRendererData.R_TextureNumForName(string(ianimdef.startname));
      lanim.istexture := true;
      lanim.numpics := lanim.picnum - lanim.basepic + 1;
    end
    else
    begin
      if TWadRoutines.W_CheckNumForName(string(ianimdef.startname)) = -1 then
      begin
        inc(ianimdef);
        continue;
      end;

      lanim.picnum := TRendererData.R_FlatNumForName(string(ianimdef.endname));
      lanim.basepic := TRendererData.R_FlatNumForName(string(ianimdef.startname));
      lanim.istexture := false;
      lanim.numpics := TRendererData.flats[lanim.picnum].lump - TRendererData.flats[lanim.basepic].lump + 1;
      // JVAL
      // Create new flats as nessesary
      for i := TRendererData.flats[lanim.basepic].lump to TRendererData.flats[lanim.picnum].lump do
        TRendererData.R_NewFlatNumForLump(i);
    end;

    if lanim.numpics < 2 then
      I_Error('P_InitPicAnims(): bad cycle from %s to %s',
        [ianimdef.startname, ianimdef.endname]);

    lanim.speed := ianimdef.speed;
    inc(TSpecRulesData.lastanim);
    inc(ianimdef);
  end;

  TZoneRoutines.Z_Free(TSpecRulesData.animdefs);
end;

//==============================================================================
//
// P_CanUnlockGenDoor
//
// Passed a generalized locked door linedef and a player, returns whether
// the player has the keys necessary to unlock that door.
//
// Note: The linedef passed MUST be a generalized locked door type
//       or results are undefined.
//
// jff 02/05/98 routine added to test for unlockability of
//  generalized locked doors
//
//==============================================================================
class function TSpecRoutines.P_CanUnlockGenDoor(line: Pline_t; player: Pplayer_t): boolean;
var
  skulliscard: boolean;
begin
  // does this line special distinguish between skulls and keys?
  skulliscard := (line.special and LockedNKeys) shr LockedNKeysShift <> 0;

  // determine for each of lock type if player's keys are adequate
  case (line.special and LockedKey) shr LockedKeyShift of

    Ord(AnyKey):
      begin
        if not player.cards[Ord(it_redcard)] and
           not player.cards[Ord(it_redskull)] and
           not player.cards[Ord(it_bluecard)] and
           not player.cards[Ord(it_blueskull)] and
           not player.cards[Ord(it_yellowcard)] and
           not player.cards[Ord(it_yellowskull)] then
        begin
          player._message := ShortString(TDoomTexts.PD_ANY); // Ty 03/27/98 - externalized
          TSoundRoutines.S_StartSound(player.mo, Ord(sfx_oof));             // killough 3/20/98
          result := false;
          exit;
        end;
      end;

    Ord(RCard):
      begin
        if not player.cards[Ord(it_redcard)] and
          (not skulliscard or not player.cards[Ord(it_redskull)]) then
        begin
          if skulliscard then
            player._message := TDoomTexts.PD_REDK
          else
            player._message := ShortString(TDoomTexts.PD_REDC); // Ty 03/27/98 - externalized
          TSoundRoutines.S_StartSound(player.mo, Ord(sfx_oof));             // killough 3/20/98
          result := false;
          exit;
        end;
      end;

    Ord(BCard):
      begin
        if not player.cards[Ord(it_bluecard)] and
          (not skulliscard or not player.cards[Ord(it_blueskull)]) then
        begin
          if skulliscard then
            player._message := TDoomTexts.PD_BLUEK
          else
            player._message := ShortString(TDoomTexts.PD_BLUEC); // Ty 03/27/98 - externalized
          TSoundRoutines.S_StartSound(player.mo, Ord(sfx_oof));             // killough 3/20/98
          result := false;
          exit;
        end;
      end;

    Ord(YCard):
      begin
        if not player.cards[Ord(it_yellowcard)] and
          (not skulliscard or not player.cards[Ord(it_yellowskull)]) then
        begin
          if skulliscard then
            player._message := TDoomTexts.PD_YELLOWK
          else
            player._message := ShortString(TDoomTexts.PD_YELLOWC); // Ty 03/27/98 - externalized
          TSoundRoutines.S_StartSound(player.mo, Ord(sfx_oof));             // killough 3/20/98
          result := false;
          exit;
        end;
      end;

    Ord(RSkull):
      begin
        if not player.cards[Ord(it_redskull)] and
          (not skulliscard or not player.cards[Ord(it_redcard)]) then
        begin
          if skulliscard then
            player._message := TDoomTexts.PD_REDK
          else
            player._message := ShortString(TDoomTexts.PD_REDS); // Ty 03/27/98 - externalized
          TSoundRoutines.S_StartSound(player.mo, Ord(sfx_oof));             // killough 3/20/98
          result := false;
          exit;
        end;
      end;

    Ord(BSkull):
      begin
        if not player.cards[Ord(it_blueskull)] and
          (not skulliscard or not player.cards[Ord(it_bluecard)]) then
        begin
          if skulliscard then
            player._message := TDoomTexts.PD_BLUEK
          else
            player._message := ShortString(TDoomTexts.PD_BLUES); // Ty 03/27/98 - externalized
          TSoundRoutines.S_StartSound(player.mo, Ord(sfx_oof));             // killough 3/20/98
          result := false;
          exit;
        end;
      end;

    Ord(YSkull):
      begin
        if not player.cards[Ord(it_yellowskull)] and
          (not skulliscard or not player.cards[Ord(it_yellowcard)]) then
        begin
          if skulliscard then
            player._message := TDoomTexts.PD_YELLOWK
          else
            player._message := ShortString(TDoomTexts.PD_YELLOWS); // Ty 03/27/98 - externalized
          TSoundRoutines.S_StartSound(player.mo, Ord(sfx_oof));             // killough 3/20/98
          result := false;
          exit;
        end;
      end;

    Ord(AllKeys):
      begin
        if not skulliscard and
          (not player.cards[Ord(it_redcard)] or
           not player.cards[Ord(it_redskull)] or
           not player.cards[Ord(it_bluecard)] or
           not player.cards[Ord(it_blueskull)] or
           not player.cards[Ord(it_yellowcard)] or
           not player.cards[Ord(it_yellowskull)]) then
        begin
          player._message := ShortString(TDoomTexts.PD_ALL6); // Ty 03/27/98 - externalized
          TSoundRoutines.S_StartSound(player.mo, Ord(sfx_oof));             // killough 3/20/98
          result := false;
          exit;
        end;
        if skulliscard and
         ((not player.cards[Ord(it_redcard)] and
           not player.cards[Ord(it_redskull)]) or
          (not player.cards[Ord(it_bluecard)] and
           not player.cards[Ord(it_blueskull)]) or
          (not player.cards[Ord(it_yellowcard)] and
           not player.cards[Ord(it_yellowskull)])) then
        begin
          player._message := ShortString(TDoomTexts.PD_ALL3); // Ty 03/27/98 - externalized
          TSoundRoutines.S_StartSound(player.mo, Ord(sfx_oof));             // killough 3/20/98
          result := false;
          exit;
        end;
      end;
  end;

  result := true;
end;

//==============================================================================
//
// P_CheckTag
//
// Passed a line, returns true if the tag is non-zero or the line special
// allows no tag without harm. If compatibility, all linedef specials are
// allowed to have zero tag.
//
// Note: Only line specials activated by walkover, pushing, or shooting are
//       checked by this routine.
//
// jff 2/27/98 Added to check for zero tag allowed for regular special types
//
//==============================================================================
class function TSpecRoutines.P_CheckTag(line: Pline_t): boolean;
begin
  // allow zero tags in compatibility mode
  if TGameRoutines.G_PlayingEngineVersion <= VERSION115 then
  begin
    result := true;
    exit;
  end;

  if line.tag <> 0 then // tag not zero, allowed
  begin
    result := true;
    exit;
  end;

  case line.special of
    1,                 // Manual door specials
    26,
    27,
    28,
    31,
    32,
    33,
    34,
    117,
    118,

    139,               // Lighting specials
    170,
    79,
    35,
    138,
    171,
    81,
    13,
    192,
    169,
    80,
    12,
    194,
    173,
    157,
    104,
    193,
    172,
    156,
    17,

    195,               // Thing teleporters
    174,
    97,
    39,
    126,
    125,
    210,
    209,
    208,
    207,

    11,                // Exits
    52,
    197,
    51,
    124,
    198,

    48,                // Scrolling walls
    85:
      begin
        result := true;   // zero tag allowed
        exit;
      end;

  end;
  result := false;       // zero tag not allowed
end;

//==============================================================================
//
// EVENTS
// Events are operations triggered by using, crossing,
// or shooting special lines, or by timed thinkers.
//
// P_CrossSpecialLine - TRIGGER
// Called every time a thing origin is about
//  to cross a line with a non 0 special.
//
//==============================================================================
class procedure TSpecRoutines.P_CrossSpecialLine(linenum: integer; side: integer; thing: Pmobj_t; const bossaction: boolean = false);
begin
  P_CrossSpecialLinePtr(@TSetupBaseRoutines.lines[linenum], side, thing, bossaction);
end;

//==============================================================================
//
// P_CrossSpecialLinePtr
//
//==============================================================================
class procedure TSpecRoutines.P_CrossSpecialLinePtr(line: Pline_t; side: integer; thing: Pmobj_t; const bossaction: boolean = false);
var
  linefunc: linefunc_t;
  oldcompatibility: boolean;
begin
  //  Triggers that other things can activate
  if (thing.player = nil) and not bossaction then
  begin
    // Things that should NOT trigger specials...
    case thing._type of
      Ord(MT_ROCKET),
      Ord(MT_PLASMA),
      Ord(MT_BFG),
      Ord(MT_TROOPSHOT),
      Ord(MT_HEADSHOT),
      Ord(MT_BRUISERSHOT):
        exit;
    end;

  end;

  oldcompatibility := true;
  // generalized types not recognized if demo older than VERSION116
  if TGameRoutines.G_PlayingEngineVersion > VERSION115 then
  begin
    oldcompatibility := false;
    // pointer to line function is nil by default, set non-null if
    // line special is walkover generalized linedef type
    linefunc := nil;

    // check each range of generalized linedefs
    if word(line.special) >= CGENFLOORBASE then
    begin
      if (thing.player = nil) and not bossaction then
        if (line.special and gen_FloorChange <> 0) or (line.special and gen_FloorModel = 0) then
          exit;     // FloorModel is 'Allow Monsters' if FloorChange is 0
      if line.tag = 0 then //jff 2/27/98 all walk generalized types require tag
        exit;
      linefunc := @TGenLineRoutines.EV_DoGenFloor;
    end
    else if word(line.special) >= CGENCEILINGBASE then
    begin
      if (thing.player = nil) and bossaction then
        if (line.special and CeilingChange <> 0) or (line.special and CeilingModel = 0) then
          exit;     // CeilingModel is 'Allow Monsters' if CeilingChange is 0
      if line.tag = 0 then //jff 2/27/98 all walk generalized types require tag
        exit;
      linefunc := @TGenLineRoutines.EV_DoGenCeiling;
    end
    else if word(line.special) >= CGENDOORBASE then
    begin
      if (thing.player = nil) and not bossaction then
      begin
        if line.special and DoorMonster = 0 then
          exit;                    // monsters disallowed from this door
        if line.flags and ML_SECRET <> 0 then // they can't open secret doors either
          exit;
      end;
      if line.tag = 0 then //3/2/98 move outside the monster check
        exit;
      linefunc := @TGenLineRoutines.EV_DoGenDoor;
    end
    else if word(line.special) >= CGENLOCKEDBASE then
    begin
      if (thing.player = nil) or bossaction then
        exit;                     // monsters disallowed from unlocking doors
      if (line.special and TriggerType = Ord(WalkOnce)) or (line.special and TriggerType = Ord(WalkMany)) then
      begin //jff 4/1/98 check for being a walk type before reporting door type
        if not P_CanUnlockGenDoor(line, thing.player) then
          exit;
      end
      else
        exit;
      linefunc := @TGenLineRoutines.EV_DoGenLockedDoor;
    end
    else if word(line.special) >= CGENLIFTBASE then
    begin
      if (thing.player = nil) and not bossaction then
        if line.special and LiftMonster = 0 then
          exit; // monsters disallowed
      if line.tag = 0 then //jff 2/27/98 all walk generalized types require tag
        exit;
      linefunc := @TGenLineRoutines.EV_DoGenLift;
    end
    else if word(line.special) >= CGENSTAIRSBASE then
    begin
      if (thing.player = nil) and not bossaction then
        if line.special and StairMonster = 0 then
          exit; // monsters disallowed
      if line.tag = 0 then //jff 2/27/98 all walk generalized types require tag
        exit;
      linefunc := @TGenLineRoutines.EV_DoGenStairs;
    end
    else if (TGameRoutines.G_PlayingEngineVersion > VERSION207) and (word(line.special) >= CGENCRUSHERBASE) then
    begin
      // haleyjd 06/09/09: This was completely forgotten in BOOM, disabling
      // all generalized walk-over crusher types!
      if (thing.player = nil) and not bossaction then
        if line.special and StairMonster = 0 then
          exit; // monsters disallowed
      if line.tag = 0 then //jff 2/27/98 all walk generalized types require tag
        exit;
      linefunc := @TGenLineRoutines.EV_DoGenCrusher;
    end;

    if Assigned(linefunc) then // if it was a valid generalized type
    begin
      case (line.special and TriggerType) shr TriggerTypeShift of
        Ord(WalkOnce):
          begin
            if linefunc(line) <> 0 then
              line.special := 0;    // clear special if a walk once type
          end;
        Ord(WalkMany):
          begin
            linefunc(line);
          end;
      end;
      exit;
    end;
  end;

  if (thing.player = nil) or bossaction then
  begin
    case line.special of
      39, // TELEPORT TRIGGER
      97, // TELEPORT RETRIGGER
     125, // TELEPORT MONSTERONLY TRIGGER
     126, // TELEPORT MONSTERONLY RETRIGGER
     //jff 3/5/98 add ability of monsters etc. to use teleporters
     208, //silent thing teleporters
     207,
     243, //silent line-line teleporter
     244, //jff 3/6/98 make fit within DCK's 256 linedef types
     262, //jff 4/14/98 add monster only
     263, //jff 4/14/98 silent thing,line,line rev types
     264, //jff 4/14/98 plus player/monster silent line
     265, //            reversed types
     266,
     267,
     268,
     269:
        if bossaction then
          exit;
       4, // RAISE DOOR
      10, // PLAT DOWN-WAIT-UP-STAY TRIGGER
      88: // PLAT DOWN-WAIT-UP-STAY RETRIGGER
        ;
      else
        exit;
    end;
  end;

  if not P_CheckTag(line) then  //jff 2/27/98 disallow zero tag on some types
    exit;

  // Note: could use some const's here.
  case line.special of
  // TRIGGERS.
  // All from here to RETRIGGERS.
     2:
      begin
        // Open Door
        if (TDoorRoutines.EV_DoDoor(line, open) <> 0) or oldcompatibility then
          line.special := 0;
      end;

     3:
      begin
        // Close Door
        if (TDoorRoutines.EV_DoDoor(line, close) <> 0) or oldcompatibility then
          line.special := 0;
      end;

     4:
      begin
        // Raise Door
        if (TDoorRoutines.EV_DoDoor(line, normal) <> 0) or oldcompatibility then
          line.special := 0;
      end;

     5:
      begin
        // Raise Floor
        if (TFloorRoutines.EV_DoFloor(line, raiseFloor) <> 0) or oldcompatibility then
          line.special := 0;
      end;

     6:
      begin
        // Fast Ceiling Crush & Raise
        if (TCeilingRoutines.EV_DoCeiling(line, fastCrushAndRaise) <> 0) or oldcompatibility then
          line.special := 0;
      end;

     8:
      begin
        // Build Stairs
        if (TFloorRoutines.EV_BuildStairs(line, build8) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    10:
      begin
        // PlatDownWaitUp
        if (TPlatRoutines.EV_DoPlat(line, downWaitUpStay, 0) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    12:
      begin
        // Light Turn On - brightest near
        if (TLightRoutines.EV_LightTurnOn(line, 0) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    13:
      begin
        // Light Turn On 255
        if (TLightRoutines.EV_LightTurnOn(line, 255) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    16:
      begin
        // Close Door 30
        if (TDoorRoutines.EV_DoDoor(line, close30ThenOpen) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    17:
      begin
        // Start Light Strobing
        if (TLightRoutines.EV_StartLightStrobing(line) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    19:
      begin
        // Lower Floor
        if (TFloorRoutines.EV_DoFloor(line, lowerFloor) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    22:
      begin
        // Raise floor to nearest height and change texture
        if (TPlatRoutines.EV_DoPlat(line, raiseToNearestAndChange, 0) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    25:
      begin
        // Ceiling Crush and Raise
        if (TCeilingRoutines.EV_DoCeiling(line, crushAndRaise) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    30:
      begin
        // Raise floor to shortest texture height
        //  on either side of lines.
        if (TFloorRoutines.EV_DoFloor(line, raiseToTexture) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    35:
      begin
        // Lights Very Dark
        if (TLightRoutines.EV_LightTurnOn(line, 35) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    36:
      begin
        // Lower Floor (TURBO)
        if (TFloorRoutines.EV_DoFloor(line, turboLower) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    37:
      begin
        // LowerAndChange
        if (TFloorRoutines.EV_DoFloor(line, lowerAndChange) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    38:
      begin
        // Lower Floor To Lowest
        if (TFloorRoutines.EV_DoFloor(line, lowerFloorToLowest) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    39:
      begin
        // TELEPORT!
        if (TTeleportRoutines.EV_Teleport(line, side, thing ) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    40:
      begin
        // RaiseCeilingLowerFloor
        if oldcompatibility then
        begin
          TCeilingRoutines.EV_DoCeiling(line, raiseToHighest);
          TFloorRoutines.EV_DoFloor(line, lowerFloorToLowest);
          line.special := 0;
        end
        else if TCeilingRoutines.EV_DoCeiling(line, raiseToHighest) <> 0 then
          line.special := 0;
      end;

    44:
      begin
        // Ceiling Crush
        if (TCeilingRoutines.EV_DoCeiling(line, lowerAndCrush) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    52:
      begin
        // EXIT!
        TGameRoutines.G_ExitLevel;
      end;

    53:
      begin
        // Perpetual Platform Raise
        if (TPlatRoutines.EV_DoPlat(line, perpetualRaise, 0) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    54:
      begin
        // Platform Stop
        if (TPlatRoutines.EV_StopPlat(line) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    56:
      begin
        // Raise Floor Crush
        if (TFloorRoutines.EV_DoFloor(line, raiseFloorCrush) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    57:
      begin
        // Ceiling Crush Stop
        if (TCeilingRoutines.EV_CeilingCrushStop(line) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    58:
      begin
        // Raise Floor 24
        if (TFloorRoutines.EV_DoFloor(line, raiseFloor24) <> 0) or oldcompatibility then
          line.special := 0;
      end;

    59:
      begin
        // Raise Floor 24 And Change
        if (TFloorRoutines.EV_DoFloor(line, raiseFloor24AndChange) <> 0) or oldcompatibility then
          line.special := 0;
      end;

   104:
      begin
        // Turn lights off in sector(tag)
        if (TLightRoutines.EV_TurnTagLightsOff(line) <> 0) or oldcompatibility then
          line.special := 0;
      end;

   108:
      begin
        // Blazing Door Raise (faster than TURBO!)
        if (TDoorRoutines.EV_DoDoor(line, blazeRaise) <> 0) or oldcompatibility then
          line.special := 0;
      end;

   109:
      begin
        // Blazing Door Open (faster than TURBO!)
        if (TDoorRoutines.EV_DoDoor(line, blazeOpen) <> 0) or oldcompatibility then
          line.special := 0;
      end;

   100:
      begin
        // Build Stairs Turbo 16
        if (TFloorRoutines.EV_BuildStairs(line, turbo16) <> 0) or oldcompatibility then
          line.special := 0;
      end;

   110:
      begin
        // Blazing Door Close (faster than TURBO!)
        if (TDoorRoutines.EV_DoDoor(line, blazeClose) <> 0) or oldcompatibility then
          line.special := 0;
      end;

   119:
      begin
        // Raise floor to nearest surr. floor
        if (TFloorRoutines.EV_DoFloor(line, raiseFloorToNearest) <> 0) or oldcompatibility then
          line.special := 0;
      end;

   121:
      begin
        // Blazing PlatDownWaitUpStay
        if (TPlatRoutines.EV_DoPlat(line, blazeDWUS, 0) <> 0) or oldcompatibility then
          line.special := 0;
      end;

   124:
      begin
        // Secret EXIT
        TGameRoutines.G_SecretExitLevel;
      end;

   125:
      begin
        // TELEPORT MonsterONLY
        if thing.player = nil then
        begin
          if (TTeleportRoutines.EV_Teleport(line, side, thing) <> 0) or oldcompatibility then
            line.special := 0;
        end;
      end;

   130:
      begin
        // Raise Floor Turbo
        if (TFloorRoutines.EV_DoFloor(line, raiseFloorTurbo) <> 0) or oldcompatibility then
          line.special := 0;
      end;

   141:
      begin
        // Silent Ceiling Crush & Raise
        if (TCeilingRoutines.EV_DoCeiling(line, silentCrushAndRaise) <> 0) or oldcompatibility then
          line.special := 0;
      end;

  // RETRIGGERS.  All from here till end.
    72:
      begin
        // Ceiling Crush
        TCeilingRoutines.EV_DoCeiling(line, lowerAndCrush);
      end;

    73:
      begin
        // Ceiling Crush and Raise
        TCeilingRoutines.EV_DoCeiling(line, crushAndRaise);
      end;

    74:
      begin
        // Ceiling Crush Stop
        TCeilingRoutines.EV_CeilingCrushStop(line);
      end;

    75:
      begin
        // Close Door
        TDoorRoutines.EV_DoDoor(line, close);
      end;

    76:
      begin
        // Close Door 30
        TDoorRoutines.EV_DoDoor(line, close30ThenOpen);
      end;

    77:
      begin
        // Fast Ceiling Crush & Raise
        TCeilingRoutines.EV_DoCeiling(line, fastCrushAndRaise);
      end;

    79:
      begin
        // Lights Very Dark
        TLightRoutines.EV_LightTurnOn(line, 35);
      end;

    80:
      begin
        // Light Turn On - brightest near
        TLightRoutines.EV_LightTurnOn(line, 0);
      end;

    81:
      begin
        // Light Turn On 255
        TLightRoutines.EV_LightTurnOn(line, 255);
      end;

    82:
      begin
        // Lower Floor To Lowest
        TFloorRoutines.EV_DoFloor(line, lowerFloorToLowest);
      end;

    83:
      begin
        // Lower Floor
        TFloorRoutines.EV_DoFloor(line, lowerFloor);
      end;

    84:
      begin
        // LowerAndChange
        TFloorRoutines.EV_DoFloor(line, lowerAndChange);
      end;

    86:
      begin
        // Open Door
        TDoorRoutines.EV_DoDoor(line, open);
      end;

    87:
      begin
        // Perpetual Platform Raise
        TPlatRoutines.EV_DoPlat(line, perpetualRaise, 0);
      end;

    88:
      begin
        // PlatDownWaitUp
        TPlatRoutines.EV_DoPlat(line, downWaitUpStay, 0);
      end;

    89:
      begin
        // Platform Stop
        TPlatRoutines.EV_StopPlat(line);
      end;

    90:
      begin
        // Raise Door
        TDoorRoutines.EV_DoDoor(line, normal);
      end;

    91:
      begin
        // Raise Floor
        TFloorRoutines.EV_DoFloor(line, raiseFloor);
      end;

    92:
      begin
        // Raise Floor 24
        TFloorRoutines.EV_DoFloor(line, raiseFloor24);
      end;

    93:
      begin
        // Raise Floor 24 And Change
        TFloorRoutines.EV_DoFloor(line, raiseFloor24AndChange);
      end;

    94:
      begin
        // Raise Floor Crush
        TFloorRoutines.EV_DoFloor(line, raiseFloorCrush);
      end;

    95:
      begin
        // Raise floor to nearest height
        // and change texture.
        TPlatRoutines.EV_DoPlat(line, raiseToNearestAndChange, 0);
      end;

    96:
      begin
        // Raise floor to shortest texture height
        // on either side of lines.
        TFloorRoutines.EV_DoFloor(line, raiseToTexture);
      end;

    97:
      begin
        // TELEPORT!
        TTeleportRoutines.EV_Teleport(line, side, thing);
      end;

    98:
      begin
        // Lower Floor (TURBO)
        TFloorRoutines.EV_DoFloor(line, turboLower);
      end;

   105:
      begin
        // Blazing Door Raise (faster than TURBO!)
        TDoorRoutines.EV_DoDoor(line, blazeRaise);
      end;

   106:
      begin
        // Blazing Door Open (faster than TURBO!)
        TDoorRoutines.EV_DoDoor(line, blazeOpen);
      end;

   107:
      begin
        // Blazing Door Close (faster than TURBO!)
        TDoorRoutines.EV_DoDoor(line, blazeClose);
      end;

   120:
      begin
        // Blazing PlatDownWaitUpStay.
        TPlatRoutines.EV_DoPlat(line, blazeDWUS, 0);
      end;

   126:
      begin
        // TELEPORT MonsterONLY.
        if thing.player = nil then
          TTeleportRoutines.EV_Teleport(line, side, thing);
      end;

   128:
      begin
        // Raise To Nearest Floor
        TFloorRoutines.EV_DoFloor(line, raiseFloorToNearest);
      end;

   129:
      begin
        // Raise Floor Turbo
        TFloorRoutines.EV_DoFloor(line, raiseFloorTurbo);
      end;
  else
    begin
      if not oldcompatibility then
        case line.special of
          // Extended walk once triggers

          142:
            begin
              // Raise Floor 512
              // 142 W1  EV_DoFloor(raiseFloor512)
              if TFloorRoutines.EV_DoFloor(line,raiseFloor512) <> 0 then
                line.special := 0;
            end;

          143:
            begin
              // Raise Floor 24 and change
              // 143 W1  EV_DoPlat(raiseAndChange,24)
              if TPlatRoutines.EV_DoPlat(line,raiseAndChange, 24) <> 0 then
                line.special := 0;
            end;

          144:
            begin
              // Raise Floor 32 and change
              // 144 W1  EV_DoPlat(raiseAndChange,32)
              if TPlatRoutines.EV_DoPlat(line,raiseAndChange, 32) <> 0 then
                line.special := 0;
            end;

          145:
            begin
              // Lower Ceiling to Floor
              // 145 W1  EV_DoCeiling(lowerToFloor)
              if TCeilingRoutines.EV_DoCeiling( line, lowerToFloor ) <> 0 then
                line.special := 0;
            end;

          146:
            begin
              // Lower Pillar, Raise Donut
              // 146 W1  EV_DoDonut
              if TFloorRoutines.EV_DoDonut(line) <> 0 then
                line.special := 0;
            end;

          199:
            begin
              // Lower ceiling to lowest surrounding ceiling
              // 199 W1 EV_DoCeiling(lowerToLowest)
              if TCeilingRoutines.EV_DoCeiling(line, lowerToLowest) <> 0 then
                line.special := 0;
            end;

          200:
            begin
              // Lower ceiling to highest surrounding floor
              // 200 W1 EV_DoCeiling(lowerToMaxFloor)
              if TCeilingRoutines.EV_DoCeiling(line, lowerToMaxFloor) <> 0 then
                line.special := 0;
            end;

          207:
            begin
              // killough 2/16/98: W1 silent teleporter (normal kind)
              if TSilentTeleportRoutines.EV_SilentTeleport(line, side, thing) <> 0 then
                line.special := 0;
            end;

            //jff 3/16/98 renumber 215.153
          153:
            begin
              //jff 3/15/98 create texture change no motion type
              // Texture/Type Change Only (Trig)
              // 153 W1 Change Texture/Type Only
              if TFloorRoutines.EV_DoChange(line, trigChangeOnly) <> 0 then
                line.special := 0;
            end;

          239:
            begin
              //jff 3/15/98 create texture change no motion type
              // Texture/Type Change Only (Numeric)
              // 239 W1 Change Texture/Type Only
              if TFloorRoutines.EV_DoChange(line, numChangeOnly) <> 0 then
                line.special := 0;
            end;

          219:
            begin
              // Lower floor to next lower neighbor
              // 219 W1 Lower Floor Next Lower Neighbor
              if TFloorRoutines.EV_DoFloor(line, lowerFloorToNearest) <> 0 then
                line.special := 0;
            end;

          227:
            begin
              // Raise elevator next floor
              // 227 W1 Raise Elevator next floor
              if TFloorRoutines.EV_DoElevator(line, elevateUp) <> 0 then
                line.special := 0;
            end;

          231:
            begin
              // Lower elevator next floor
              // 231 W1 Lower Elevator next floor
              if TFloorRoutines.EV_DoElevator(line, elevateDown) <> 0 then
                line.special := 0;
            end;

          235:
            begin
              // Elevator to current floor
              // 235 W1 Elevator to current floor
              if TFloorRoutines.EV_DoElevator(line, elevateCurrent) <> 0 then
                line.special := 0;
            end;

          243:
            begin
              //jff 3/6/98 make fit within DCK's 256 linedef types
              // killough 2/16/98: W1 silent teleporter (linedef-linedef kind)
              if TSilentTeleportRoutines.EV_SilentLineTeleport(line, side, thing, false) <> 0 then
                line.special := 0;
            end;

          262:
            begin
              //jff 4/14/98 add silent line-line reversed
              if TSilentTeleportRoutines.EV_SilentLineTeleport(line, side, thing, true) <> 0 then
                line.special := 0;
            end;

          264:
            begin
            //jff 4/14/98 add monster-only silent line-line reversed
              if thing.player = nil then
                if TSilentTeleportRoutines.EV_SilentLineTeleport(line, side, thing, true) <> 0 then
                  line.special := 0;
            end;

          266:
            begin
              //jff 4/14/98 add monster-only silent line-line
              if thing.player = nil then
                if TSilentTeleportRoutines.EV_SilentLineTeleport(line, side, thing, false) <> 0 then
                  line.special := 0;
            end;

          268: //jff 4/14/98 add monster-only silent
            begin
              if thing.player = nil then
                if TSilentTeleportRoutines.EV_SilentTeleport(line, side, thing) <> 0 then
                  line.special := 0;
            end;

          //jff 1/29/98 end of added W1 linedef types

          // Extended walk many retriggerable

          //jff 1/29/98 added new linedef types to fill all functions
          //out so that all have varieties SR, S1, WR, W1

          147:
            begin
              // Raise Floor 512
              // 147 WR  EV_DoFloor(raiseFloor512)
              TFloorRoutines.EV_DoFloor(line, raiseFloor512);
            end;

          148:
            begin
              // Raise Floor 24 and Change
              // 148 WR  EV_DoPlat(raiseAndChange,24)
              TPlatRoutines.EV_DoPlat(line, raiseAndChange, 24);
            end;

          149:
            begin
              // Raise Floor 32 and Change
              // 149 WR  EV_DoPlat(raiseAndChange,32)
              TPlatRoutines.EV_DoPlat(line, raiseAndChange, 32);
            end;

          150:
            begin
              // Start slow silent crusher
              // 150 WR  EV_DoCeiling(silentCrushAndRaise)
              TCeilingRoutines.EV_DoCeiling(line, silentCrushAndRaise);
            end;

          151:
            begin
              // RaiseCeilingLowerFloor
              // 151 WR  EV_DoCeiling(raiseToHighest),
              //         EV_DoFloor(lowerFloortoLowest)
              TCeilingRoutines.EV_DoCeiling(line, raiseToHighest);
              TFloorRoutines.EV_DoFloor(line, lowerFloorToLowest);
            end;

          152:
            begin
              // Lower Ceiling to Floor
              // 152 WR  EV_DoCeiling(lowerToFloor)
              TCeilingRoutines.EV_DoCeiling(line, lowerToFloor);
            end;

            //jff 3/16/98 renumber 153.256
          256:
            begin
              // Build stairs, step 8
              // 256 WR EV_BuildStairs(build8)
              TFloorRoutines.EV_BuildStairs(line, build8);
            end;

            //jff 3/16/98 renumber 154.257
          257:
            begin
              // Build stairs, step 16
              // 257 WR EV_BuildStairs(turbo16)
              TFloorRoutines.EV_BuildStairs(line, turbo16);
            end;

          155:
            begin
              // Lower Pillar, Raise Donut
              // 155 WR  EV_DoDonut
              TFloorRoutines.EV_DoDonut(line);
            end;

          156:
            begin
              // Start lights strobing
              // 156 WR Lights EV_StartLightStrobing
              TLightRoutines.EV_StartLightStrobing(line);
            end;

          157:
            begin
              // Lights to dimmest near
              // 157 WR Lights EV_TurnTagLightsOff
              TLightRoutines.EV_TurnTagLightsOff(line);
            end;

          201:
            begin
              // Lower ceiling to lowest surrounding ceiling
              // 201 WR EV_DoCeiling(lowerToLowest)
              TCeilingRoutines.EV_DoCeiling(line,lowerToLowest);
            end;

          202:
            begin
              // Lower ceiling to highest surrounding floor
              // 202 WR EV_DoCeiling(lowerToMaxFloor)
              TCeilingRoutines.EV_DoCeiling(line,lowerToMaxFloor);
            end;

          208:
            begin
              // killough 2/16/98: WR silent teleporter (normal kind)
              TSilentTeleportRoutines.EV_SilentTeleport(line, side, thing);
            end;

          212:
            begin
              //jff 3/14/98 create instant toggle floor type
              // Toggle floor between C and F instantly
              // 212 WR Instant Toggle Floor
              TPlatRoutines.EV_DoPlat(line, toggleUpDn, 0);
            end;

          //jff 3/16/98 renumber 216.154
          154:
            begin
              //jff 3/15/98 create texture change no motion type
              // Texture/Type Change Only (Trigger)
              // 154 WR Change Texture/Type Only
              TFloorRoutines.EV_DoChange(line, trigChangeOnly);
            end;

          240:
            begin
              //jff 3/15/98 create texture change no motion type
              // Texture/Type Change Only (Numeric)
              // 240 WR Change Texture/Type Only
              TFloorRoutines.EV_DoChange(line, numChangeOnly);
            end;

          220:
            begin
              // Lower floor to next lower neighbor
              // 220 WR Lower Floor Next Lower Neighbor
              TFloorRoutines.EV_DoFloor(line, lowerFloorToNearest);
            end;

          228:
            begin
              // Raise elevator next floor
              // 228 WR Raise Elevator next floor
              TFloorRoutines.EV_DoElevator(line, elevateUp);
            end;

          232:
            begin
              // Lower elevator next floor
              // 232 WR Lower Elevator next floor
              TFloorRoutines.EV_DoElevator(line, elevateDown);
            end;

          236:
            begin
              // Elevator to current floor
              // 236 WR Elevator to current floor
              TFloorRoutines.EV_DoElevator(line,elevateCurrent);
            end;

          244:
            begin
              //jff 3/6/98 make fit within DCK's 256 linedef types
              // killough 2/16/98: WR silent teleporter (linedef-linedef kind)
              TSilentTeleportRoutines.EV_SilentLineTeleport(line, side, thing, false);
            end;

          263:
            begin
              //jff 4/14/98 add silent line-line reversed
              TSilentTeleportRoutines.EV_SilentLineTeleport(line, side, thing, true);
            end;

          265:
            begin
              //jff 4/14/98 add monster-only silent line-line reversed
              if thing.player = nil then
                TSilentTeleportRoutines.EV_SilentLineTeleport(line, side, thing, true);
            end;

          267:
            begin
              //jff 4/14/98 add monster-only silent line-line
              if thing.player = nil then
                TSilentTeleportRoutines.EV_SilentLineTeleport(line, side, thing, false);
            end;

          269:
            begin
              //jff 4/14/98 add monster-only silent
              if thing.player = nil then
                TSilentTeleportRoutines.EV_SilentTeleport(line, side, thing);
            end;

            //jff 1/29/98 end of added WR linedef types

      end;
    end;
  end;
end;

//==============================================================================
//
// P_ShootSpecialLine - IMPACT SPECIALS
// Called when a thing shoots a special line.
//
// jff 02/12/98 all G1 lines were fixed to check the result from the EV_
// function before clearing the special. This avoids losing the function
// of the line, should the sector already be in motion when the line is
// impacted. Change is qualified by demo_compatibility.
//
// JVAL: Changed for BOOM compatibility
///
class procedure TSpecRoutines.P_ShootSpecialLine(thing: Pmobj_t; line: Pline_t);
var
  linefunc: linefunc_t;
  oldcompatibility: boolean;
begin
  oldcompatibility := true;
  // generalized types not recognized if demo older than VERSION116
  if TGameRoutines.G_PlayingEngineVersion > VERSION115 then
  begin
    oldcompatibility := false;
    // pointer to line function is nil by default, set non-null if
    // line special is walkover generalized linedef type
    linefunc := nil;

    // check each range of generalized linedefs
    if word(line.special) >= CGENFLOORBASE then
    begin
      if thing.player = nil then
        if (line.special and gen_FloorChange <> 0) or (line.special and gen_FloorModel = 0) then
          exit;   // FloorModel is 'Allow Monsters' if FloorChange is 0
      if line.tag = 0 then //jff 2/27/98 all gun generalized types require tag
        exit;

      linefunc := @TGenLineRoutines.EV_DoGenFloor;
    end
    else if word(line.special) >= CGENCEILINGBASE then
    begin
      if thing.player = nil then
        if (line.special and CeilingChange <> 0) or (line.special and CeilingModel = 0) then
          exit;   // CeilingModel is 'Allow Monsters' if CeilingChange is 0
      if line.tag = 0 then //jff 2/27/98 all gun generalized types require tag
        exit;
      linefunc := @TGenLineRoutines.EV_DoGenCeiling;
    end
    else if word(line.special) >= CGENDOORBASE then
    begin
      if thing.player = nil then
      begin
        if line.special and DoorMonster = 0 then
          exit;   // monsters disallowed from this door
        if line.flags and ML_SECRET = 0 then // they can't open secret doors either
          exit;
      end;
      if line.tag = 0 then //jff 3/2/98 all gun generalized types require tag
        exit;
      linefunc := @TGenLineRoutines.EV_DoGenDoor;
    end
    else if word(line.special) >= CGENLOCKEDBASE then
    begin
      if thing.player = nil then
        exit;   // monsters disallowed from unlocking doors
      if (line.special and TriggerType = Ord(GunOnce)) or (line.special and TriggerType = Ord(GunMany)) then
      begin //jff 4/1/98 check for being a gun type before reporting door type
        if not P_CanUnlockGenDoor(line, thing.player) then
          exit;
      end
      else
        exit;
      if line.tag = 0 then //jff 2/27/98 all gun generalized types require tag
        exit;

      linefunc := @TGenLineRoutines.EV_DoGenLockedDoor;
    end
    else if word(line.special) >= CGENLIFTBASE then
    begin
      if thing.player = nil then
        if line.special and LiftMonster = 0 then
          exit; // monsters disallowed
      linefunc := @TGenLineRoutines.EV_DoGenLift;
    end
    else if word(line.special) >= CGENSTAIRSBASE then
    begin
      if thing.player = nil then
        if line.special and StairMonster = 0 then
          exit; // monsters disallowed
      if line.tag = 0 then //jff 2/27/98 all gun generalized types require tag
        exit;
      linefunc := @TGenLineRoutines.EV_DoGenStairs;
    end
    else if word(line.special) >= CGENCRUSHERBASE then
    begin
      if thing.player = nil then
        if line.special and StairMonster = 0 then
          exit; // monsters disallowed
      if line.tag = 0 then //jff 2/27/98 all gun generalized types require tag
        exit;
      linefunc := @TGenLineRoutines.EV_DoGenCrusher;
    end;

    if Assigned(linefunc) then
    begin
      case (line.special and TriggerType) shr TriggerTypeShift of
        Ord(GunOnce):
          begin
            if linefunc(line) <> 0 then
              TSwitchRoutines.P_ChangeSwitchTexture(line, false);
          end;
        Ord(GunMany):
          begin
            if linefunc(line) <> 0 then
              TSwitchRoutines.P_ChangeSwitchTexture(line, true);
          end;
      end;
      exit; // if not a gun type, do nothing here
    end;

  end;

  //  Impacts that other things can activate.
  if thing.player = nil then
    case line.special of
      46: ; // OPEN DOOR IMPACT
    else
      exit;
    end;

  if not P_CheckTag(line) then  //jff 2/27/98 disallow zero tag on some types
    exit;

  case line.special of
    24:
      begin
        // RAISE FLOOR
        if (TFloorRoutines.EV_DoFloor(line, raiseFloor) <> 0) or oldcompatibility then
          TSwitchRoutines.P_ChangeSwitchTexture(line, false);
      end;

    46:
      begin
        // OPEN DOOR
        TDoorRoutines.EV_DoDoor(line, open);
        TSwitchRoutines.P_ChangeSwitchTexture(line, true);
      end;

    47:
      begin
        // RAISE FLOOR NEAR AND CHANGE
        if (TPlatRoutines.EV_DoPlat(line, raiseToNearestAndChange, 0) <> 0) or oldcompatibility then
          TSwitchRoutines.P_ChangeSwitchTexture(line, false);
      end;
  else
    begin
      if not oldcompatibility then
        case line.special of
         197:
          begin
            // Exit to next level
            TSwitchRoutines.P_ChangeSwitchTexture(line, false);
            TGameRoutines.G_ExitLevel;
          end;

         198:
          begin
            // Exit to secret level
            TSwitchRoutines.P_ChangeSwitchTexture(line, false);
            TGameRoutines.G_SecretExitLevel;
          end;
        end;
    end;
  end;
end;

//==============================================================================
//
// P_PlayerInSpecialSector
// Called every tic frame
//  that the player origin is in a special sector
//
//==============================================================================
class procedure TSpecRoutines.P_PlayerInSpecialSector(player: Pplayer_t; const sector: Psector_t; const height: fixed_t);  // JVAL: 3d Floors
var
  i: integer;
begin
  // Falling, not all the way down yet?
  if player.mo.z <> height then
    exit;

  // Has hitten ground.
  case sector.special of
     5:
      begin
        // HELLSLIME DAMAGE
        if player.powers[Ord(pw_ironfeet)] = 0 then
          if TTickState.LevelTime and $1f = 0 then
            TInteractionRoutines.P_DamageMobj(player.mo, nil, nil, 10);
      end;

     7:
      begin
        // NUKAGE DAMAGE
        if player.powers[Ord(pw_ironfeet)] = 0 then
          if TTickState.LevelTime and $1f = 0 then
            TInteractionRoutines.P_DamageMobj(player.mo, nil, nil, 5);
      end;

    16, // SUPER HELLSLIME DAMAGE
     4: // STROBE HURT
      begin
        if (player.powers[Ord(pw_ironfeet)] = 0) or
           (TEngineRandomRoutines.P_Random < 5) then
          if TTickState.LevelTime and $1f = 0 then
            TInteractionRoutines.P_DamageMobj(player.mo, nil, nil, 20);
      end;

     9:
      begin
        // SECRET SECTOR
        inc(player.secretcount);
        player._message := ShortString(TDoomTexts.MSGSECRETSECTOR);
        sector.special := 0;
      end;

    11:
      begin
        // EXIT SUPER DAMAGE! (for E1M8 finale)
        player.cheats := player.cheats and not CF_GODMODE;

        if TTickState.LevelTime and $1f = 0 then
          TInteractionRoutines.P_DamageMobj(player.mo, nil, nil, 20);

        if player.health <= 10 then
          TGameRoutines.G_ExitLevel;
      end;

    18:
      begin
      // JVAL : Don't draw floor (bridge)
      end;
  end;

  if sector.special >= 32 then  // BOOM sector specials
  begin
    if sector.special and DEATH_MASK <> 0 then
    begin
      case (sector.special and DAMAGE_MASK) shr DAMAGE_SHIFT of
        0:
          begin
            if (player.powers[Ord(pw_invulnerability)] = 0) and (player.powers[Ord(pw_ironfeet)] = 0) then
              TInteractionRoutines.P_DamageMobj(player.mo, nil, nil, 10000);
          end;

        1:
          begin
            TInteractionRoutines.P_DamageMobj(player.mo, nil, nil, 10000);
          end;

        2:
          begin
            for i := 0 to MAXPLAYERS - 1 do
              if TGameSession.PlayerInGame[i] then
                TInteractionRoutines.P_DamageMobj(TGameSession.Players[i].mo, nil, nil, 10000);
            TGameRoutines.G_ExitLevel;
          end;

        3:
          begin
            for i := 0 to MAXPLAYERS - 1 do
              if TGameSession.PlayerInGame[i] then
                TInteractionRoutines.P_DamageMobj(TGameSession.Players[i].mo, nil, nil, 10000);
            TGameRoutines.G_SecretExitLevel;
          end;
      end
    end
    else
    begin
      case (sector.special and DAMAGE_MASK) shr DAMAGE_SHIFT of
        0: // no damage
          begin
          end;

        1: // 2/5 damage per 31 ticks
          begin
            if player.powers[Ord(pw_ironfeet)] = 0 then
              if TTickState.LevelTime and $1f = 0 then
                TInteractionRoutines.P_DamageMobj(player.mo, nil, nil, 5);
          end;

        2: // 5/10 damage per 31 ticks
          begin
            if player.powers[Ord(pw_ironfeet)] = 0 then
              if TTickState.LevelTime and $1f = 0 then
                TInteractionRoutines.P_DamageMobj(player.mo, nil, nil, 10);
          end;

        3: // 10/20 damage per 31 ticks
          begin
            if (player.powers[Ord(pw_ironfeet)] = 0) or
               (TEngineRandomRoutines.N_Random < 5) then  // take damage even with suit
            begin
              if TTickState.LevelTime and $1f = 0 then
                TInteractionRoutines.P_DamageMobj(player.mo, nil, nil, 20);
            end;
          end;
      end;
    end;

    if sector.special and SECRET_MASK <> 0 then
    begin
      inc(player.secretcount);
      player._message := ShortString(TDoomTexts.MSGSECRETSECTOR);
      sector.special := sector.special and not SECRET_MASK;
      if sector.special < 32 then // if all extended bits clear,
        sector.special := 0;    // sector is not special anymore
    end;

    // phares 3/19/98:
    //
    // If FRICTION_MASK or PUSH_MASK is set, we don't care at this
    // point, since the code to deal with those situations is
    // handled by Thinkers.
  end;
end;

//==============================================================================
//
// P_MobjInSpecialSector
//
//==============================================================================
class procedure TSpecRoutines.P_MobjInSpecialSector(mo: Pmobj_t);
var
  sec: Psector_t;
begin
  if mo.player <> nil then
    exit;

  if mo.z <> mo.floorz then
    exit;

  if mo.flags and MF_SHOOTABLE = 0 then
    exit;

  if mo.flags and MF_FLOAT <> 0 then
    exit;

  sec := Psubsector_t(mo.subsector).sector;
  if sec.midsec >= 0 then
    if mo.floorz = sec.ceilingheight then
      sec := @TSetupBaseRoutines.sectors[sec.midsec]; // JVAL: 3d Floors

  if sec.special and KILL_MONSTERS_MASK <> 0 then
    TInteractionRoutines.P_DamageMobj(mo, nil, nil, 10000);
end;

//
// P_UpdateSpecials
// Animate planes, scroll walls, etc.
//

//==============================================================================
//
// P_UpdateSpecials
//
//==============================================================================
class procedure TSpecRoutines.P_UpdateSpecials;
var
  anim: Panim_t;
  pic: integer;
  i: integer;
  j: integer;
  line: Pline_t;
  button: Pbutton_t;
begin
  // LEVEL TIMER
  if TSpecRulesData.levelTimer then
  begin
    dec(TSpecRulesData.levelTimeCount);
    if TSpecRulesData.levelTimeCount = 0 then
      TGameRoutines.G_ExitLevel;
  end;

  // ANIMATE FLATS AND TEXTURES GLOBALLY
  for j := 0 to TSpecRulesData.lastanim - 1 do
  begin
    anim := @TSpecRulesData.anims[j];
    for i := anim.basepic to anim.basepic + anim.numpics - 1 do
    begin
      pic := anim.basepic + ((TTickState.LevelTime div anim.speed + i) mod anim.numpics);
      if anim.istexture then
        TRendererData.texturetranslation[i] := pic
      else
        TRendererData.flats[i].translation := pic;
    end;
  end;

  TRendererRipple.curripple := @TRendererRipple.r_defripple[TTickState.LevelTime and 31];

  // ANIMATE LINE SPECIALS
  for i := 0 to TSpecRulesData.numlinespecials - 1 do
  begin
    line := TSpecRulesData.linespeciallist[i];
    case line.special of
      48: inc(TSetupBaseRoutines.sides[line.sidenum[0]].textureoffset, FRACUNIT);
    // JVAL
    // Added new line specials for scrolling
      85: dec(TSetupBaseRoutines.sides[line.sidenum[0]].textureoffset, FRACUNIT);
     273: inc(TSetupBaseRoutines.sides[line.sidenum[0]].rowoffset, FRACUNIT);  // Scroll Texture Up
     274: dec(TSetupBaseRoutines.sides[line.sidenum[0]].rowoffset, FRACUNIT);  // Scroll Texture Down
     275: inc(TSetupBaseRoutines.sides[line.sidenum[0]].textureoffset, 2 * FRACUNIT);
     276: dec(TSetupBaseRoutines.sides[line.sidenum[0]].textureoffset, 2 * FRACUNIT);
     277: inc(TSetupBaseRoutines.sides[line.sidenum[0]].rowoffset, 2 * FRACUNIT);  // Scroll Texture Up (Fast)
     278: dec(TSetupBaseRoutines.sides[line.sidenum[0]].rowoffset, 2 * FRACUNIT);  // Scroll Texture Down Fast)

     UDMF_SPECIAL_START + 100: // Scroll_Texture_Left
        TSetupBaseRoutines.sides[line.sidenum[0]].textureoffset := TSetupBaseRoutines.sides[line.sidenum[0]].textureoffset + TDelphiRoutines._SHL(line.arg1, 10);

     UDMF_SPECIAL_START + 101: // Scroll_Texture_Right
        TSetupBaseRoutines.sides[line.sidenum[0]].textureoffset := TSetupBaseRoutines.sides[line.sidenum[0]].textureoffset - TDelphiRoutines._SHL(line.arg1, 10);

     UDMF_SPECIAL_START + 102: // Scroll_Texture_Up
        TSetupBaseRoutines.sides[line.sidenum[0]].rowoffset := TSetupBaseRoutines.sides[line.sidenum[0]].rowoffset + TDelphiRoutines._SHL(line.arg1, 10);

     UDMF_SPECIAL_START + 103: // Scroll_Texture_Down
        TSetupBaseRoutines.sides[line.sidenum[0]].rowoffset := TSetupBaseRoutines.sides[line.sidenum[0]].rowoffset - TDelphiRoutines._SHL(line.arg1, 10);
    end;
  end;

  // HANDLE LIGHTNING
  if TUdmfSpecRoutines.LevelHasLightning then
  begin
    if (TUdmfSpecRoutines.NextLightningFlash = 0) or (TUdmfSpecRoutines.LightningFlash <> 0) then
      TUdmfSpecRoutines.P_LightningFlash
    else
      dec(TUdmfSpecRoutines.NextLightningFlash);
  end;

  // DO BUTTONS
  button := @TButtonRoutines.buttonlist[0];
  for i := 0 to MAXBUTTONS - 1 do
  begin
    if button.btimer <> 0 then
    begin
      button.btimer := TButtonRoutines.buttonlist[i].btimer - 1;

      if button.btimer = 0 then
      begin
        case button.where of
          top:
            TSetupBaseRoutines.sides[button.line.sidenum[0]].toptexture := button.btexture;

          middle:
            TSetupBaseRoutines.sides[button.line.sidenum[0]].midtexture := button.btexture;

          bottom:
            TSetupBaseRoutines.sides[button.line.sidenum[0]].bottomtexture := button.btexture;
        end;
        TSoundRoutines.S_StartSound(@button.soundorg, Ord(sfx_swtchn));
        TDelphiRoutines.ZeroMemory(button, SizeOf(button_t));
      end;

    end;
    inc(button);
  end;
end;

//==============================================================================
//
// SPECIAL SPAWNING
//
// P_SpawnSpecials
// After the map has been loaded, scan for specials
//  that spawn thinkers
//
// Parses command line parameters.
//
//==============================================================================
class procedure TSpecRoutines.P_SpawnSpecials;
var
  sector: Psector_t;
  i: integer;
  time: integer;
  s, sec: integer;
  ang: angle_t;
begin
  if TWadRoutines.W_CheckNumForName('texture2') < 0 then
    TGameSession.GameEpisode := 1; // ???

  // See if -TIMER needs to be used.
  TSpecRulesData.levelTimer := false;

  // JVAL: Reformated
  if TGameSession.DeathMatch <> 0 then
  begin
    // Austin Virtual Gaming 20 min timer on DM play
    i := TArgvRoutines.M_CheckParm('-avg');
    if i <> 0 then
    begin
      TSpecRulesData.levelTimer := true;
      TSpecRulesData.levelTimeCount := 20 * 60 * TICRATE;
    end;

    i := TArgvRoutines.M_CheckParm('-timer');
    if i <> 0 then
    begin
      time := TDelphiRoutines.atoi(TArgvRoutines.myargv[i + 1]) * 60 * TICRATE;
      TSpecRulesData.levelTimer := true;
      TSpecRulesData.levelTimeCount := time;
    end;
  end;

  //  Init special SECTORs.
  sector := @TSetupBaseRoutines.sectors[0];
  dec(sector);
  for i := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    inc(sector);
    if sector.special = 0 then
      continue;

    if sector.special and SECRET_MASK <> 0 then //jff 3/15/98 count extended
      TTickRoutines.P_World.Totals.CountSecret;                         // secret sectors too

    case sector.special and 31 of
     1:
      begin
        // FLICKERING LIGHTS
        TLightRoutines.P_SpawnLightFlash(sector);
      end;

     2:
      begin
        // STROBE FAST
        TLightRoutines.P_SpawnStrobeFlash(sector, FASTDARK, 0);
      end;

     3:
      begin
        // STROBE SLOW
        TLightRoutines.P_SpawnStrobeFlash(sector, SLOWDARK, 0);
      end;

     4:
      begin
        // STROBE FAST/DEATH SLIME
        TLightRoutines.P_SpawnStrobeFlash(sector, FASTDARK, 0);
        sector.special := sector.special or (3 shl DAMAGE_SHIFT); //jff 3/14/98 put damage bits in
      end;

     8:
      begin
        // GLOWING LIGHT
        TLightRoutines.P_SpawnGlowingLight(sector);
      end;

     9:
      begin
        // SECRET SECTOR
        if sector.special < 32 then //jff 3/14/98 bits don't count unless not
          TTickRoutines.P_World.Totals.CountSecret;         // a generalized sector type
      end;

    10:
      begin
        // DOOR CLOSE IN 30 SECONDS
        TDoorRoutines.P_SpawnDoorCloseIn30(sector);
      end;

    12:
      begin
        // SYNC STROBE SLOW
        TLightRoutines.P_SpawnStrobeFlash(sector, SLOWDARK, 1);
      end;

    13:
      begin
        // SYNC STROBE FAST
        TLightRoutines.P_SpawnStrobeFlash(sector, FASTDARK, 1);
      end;

    14:
      begin
        // DOOR RAISE IN 5 MINUTES
        TDoorRoutines.P_SpawnDoorRaiseIn5Mins(sector, i);
      end;

    17:
      begin
        // fire flickering
        TLightRoutines.P_SpawnFireFlicker(sector);
      end;

    LIGHT_SEQUENCE_START:
      begin
        // Phased light sequence start
        TUdmfLightRoutines.P_SpawnLightSequence(sector, 1);
      end;
    end;
  end;

    //  Init line EFFECTs
  TSpecRulesData.numlinespecials := 0;
  for i := 0 to TSetupBaseRoutines.numlines - 1 do
  begin
    case TSetupBaseRoutines.lines[i].special of
      48, 85, 273, 274, 275, 276, 277, 278,
      UDMF_SPECIAL_START + 100,
      UDMF_SPECIAL_START + 101,
      UDMF_SPECIAL_START + 102,
      UDMF_SPECIAL_START + 103: // JVAL: Scrolling specials
        begin
          // EFFECT FIRSTCOL SCROLL+
          if TSpecRulesData.numlinespecials < MAXLINEANIMS then
          begin
            TSpecRulesData.linespeciallist[TSpecRulesData.numlinespecials] := @TSetupBaseRoutines.lines[i];
            inc(TSpecRulesData.numlinespecials);
          end;
        end;
    end;
  end;

  //  Init other misc stuff
  TTickRoutines.P_World.ActiveCeilings.Clear;
  TTickRoutines.P_World.UdmfCeilings.Clear;
  TTickRoutines.P_World.ActivePlats.Clear;
  TTickRoutines.P_World.UdmfPlats.Clear;

  for i := 0 to MAXBUTTONS - 1 do
    TDelphiRoutines.ZeroMemory(@TButtonRoutines.buttonlist[i], SizeOf(button_t));

  TScrollRoutines.P_SpawnScrollers;

  TFrictionPusherRoutines.P_SpawnFriction;  // phares 3/12/98: New friction model using linedefs

  TFrictionPusherRoutines.P_SpawnPushers;   // phares 3/20/98: New pusher model using linedefs

  for i := 0 to TSetupBaseRoutines.numlines - 1 do
    case TSetupBaseRoutines.lines[i].special of
      // killough 3/7/98:
      // support for drawn heights coming from different sector
      242:
        begin
          sec := TDelphiRoutines.pDiff(TSetupBaseRoutines.sides[TSetupBaseRoutines.lines[i].sidenum[0]].sector, TSetupBaseRoutines.sectors, SizeOf(sector_t));
          s := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[i], s) >= 0 do
            TSetupBaseRoutines.sectors[s].heightsec := sec;
        end;

      // killough 3/16/98: Add support for setting
      // floor lighting independently (e.g. lava)
      213:
        begin
          sec := TDelphiRoutines.pDiff(TSetupBaseRoutines.sides[TSetupBaseRoutines.lines[i].sidenum[0]].sector, TSetupBaseRoutines.sectors, SizeOf(sector_t));
          s := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[i], s) >= 0 do
            TSetupBaseRoutines.sectors[s].floorlightsec := sec;
        end;

      // killough 4/11/98: Add support for setting
      // ceiling lighting independently
      261:
        begin
          sec := TDelphiRoutines.pDiff(TSetupBaseRoutines.sides[TSetupBaseRoutines.lines[i].sidenum[0]].sector, TSetupBaseRoutines.sectors, SizeOf(sector_t));
          s := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[i], s) >= 0 do
            TSetupBaseRoutines.sectors[s].ceilinglightsec := sec;
        end;

      271,  // Regular sky
      272:  // Same, only flipped
        begin
          s := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[i], s) >= 0 do
            TSetupBaseRoutines.sectors[s].sky := i or PL_SKYFLAT;
        end;
      // JVAL: ripple effect to tagged sectors floor
      279:
        begin
          s := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[i], s) >= 0 do
            TSetupBaseRoutines.sectors[s].renderflags := TSetupBaseRoutines.sectors[s].renderflags or SRF_RIPPLE_FLOOR;
        end;
      // JVAL: ripple effect to tagged sectors ceiling
      280:
        begin
          s := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[i], s) >= 0 do
            TSetupBaseRoutines.sectors[s].renderflags := TSetupBaseRoutines.sectors[s].renderflags or SRF_RIPPLE_CEILING;
        end;
      // JVAL: ladder to tagged sectors (when sliding)
      282:
        begin
          s := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[i], s) >= 0 do
            TSetupBaseRoutines.sectors[s].flags := TSetupBaseRoutines.sectors[s].flags or SF_LADDER;
        end;
      // JVAL: Slip while descenting a sloped sector
      283:
        begin
          s := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[i], s) >= 0 do
            TSetupBaseRoutines.sectors[s].flags := TSetupBaseRoutines.sectors[s].flags or SF_SLIPSLOPEDESCENT;
        end;
      // JVAL: 20200517 - Rotate sector floor
      284:
        begin
          ang := TRendererMain.R_PointToAngle2(TSetupBaseRoutines.lines[i].v1.x, TSetupBaseRoutines.lines[i].v1.y, TSetupBaseRoutines.lines[i].v2.x, TSetupBaseRoutines.lines[i].v2.y);
          s := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[i], s) >= 0 do
          begin
            TSetupBaseRoutines.sectors[s].floorangle := ang;
            TSetupBaseRoutines.sectors[s].flooranglex := TSetupBaseRoutines.lines[i].v1.x;
            TSetupBaseRoutines.sectors[s].floorangley := TSetupBaseRoutines.lines[i].v1.y;
          end;
        end;
      // JVAL: 20200517 - Rotate sector ceiling
      285:
        begin
          ang := TRendererMain.R_PointToAngle2(TSetupBaseRoutines.lines[i].v1.x, TSetupBaseRoutines.lines[i].v1.y, TSetupBaseRoutines.lines[i].v2.x, TSetupBaseRoutines.lines[i].v2.y);
          s := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[i], s) >= 0 do
          begin
            TSetupBaseRoutines.sectors[s].ceilingangle := ang;
            TSetupBaseRoutines.sectors[s].ceilinganglex := TSetupBaseRoutines.lines[i].v1.x;
            TSetupBaseRoutines.sectors[s].ceilingangley := TSetupBaseRoutines.lines[i].v1.y;
          end;
        end;
      291:  // JVAL: 20200521 - Offset floor texture to vector
        begin
          s := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[i], s) >= 0 do
          begin
            TSetupBaseRoutines.sectors[s].floor_xoffs := TSetupBaseRoutines.lines[i].dx;
            TSetupBaseRoutines.sectors[s].floor_yoffs := TSetupBaseRoutines.lines[i].dy;
          end;
        end;
      292:  // JVAL: 20200521 - Offset ceiling texture to vector
        begin
          s := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[i], s) >= 0 do
          begin
            TSetupBaseRoutines.sectors[s].ceiling_xoffs := TSetupBaseRoutines.lines[i].dx;
            TSetupBaseRoutines.sectors[s].ceiling_yoffs := TSetupBaseRoutines.lines[i].dy;
          end;
        end;
    end;
end;

// killough 3/7/98 -- end generalized scroll effects


//==============================================================================
//
// TSpecGameRules.TwoSidedByFlag
//
//==============================================================================
class function TSpecGameRules.TwoSidedByFlag: boolean;
begin
  result := TGameRoutines.G_PlayingEngineVersion <= VERSION115;
end;

//==============================================================================
//
// TSpecGameRules.NextSectorCompatible
//
//==============================================================================
class function TSpecGameRules.NextSectorCompatible: boolean;
begin
  result := TGameRoutines.G_PlayingEngineVersion <= VERSION115;
end;

//==============================================================================
//
// TSpecGameRules.HighestFloorStart
//
//==============================================================================
class function TSpecGameRules.HighestFloorStart: fixed_t;
begin
  if TGameRoutines.G_PlayingEngineVersion > VERSION115 then
    result := -32000 * FRACUNIT
  else
    result := -500 * FRACUNIT;
end;

//==============================================================================
//
// TSpecGameRules.LowestCeilingStart
//
//==============================================================================
class function TSpecGameRules.LowestCeilingStart: fixed_t;
begin
  if TGameRoutines.G_PlayingEngineVersion > VERSION115 then
    result := 32000 * FRACUNIT
  else
    result := MAXINT;
end;

//==============================================================================
//
// TSpecGameRules.HighestCeilingStart
//
//==============================================================================
class function TSpecGameRules.HighestCeilingStart: fixed_t;
begin
  if TGameRoutines.G_PlayingEngineVersion > VERSION115 then
    result := -32000 * FRACUNIT
  else
    result := 0;
end;

//==============================================================================
//
// TSpecGameRules.AdjoiningSectorsLimit
//
//==============================================================================
class function TSpecGameRules.AdjoiningSectorsLimit: integer;
begin
  if TGameRoutines.G_NeedsCompatibilityMode then
    result := 20
  else
    result := MAX_ADJOINING_SECTORS;
end;

//==============================================================================
//
// TSpecGameRules.LineSectorTag
//
//==============================================================================
class function TSpecGameRules.LineSectorTag(line: Pline_t): integer;
begin
  result := line.tag;
end;

//==============================================================================
//
// TSpecGameRules.SectorSpecialAfterLight
//
//==============================================================================
class function TSpecGameRules.SectorSpecialAfterLight(special: integer): integer;
begin
  // clear non-generalized sector type
  result := special and not 31;
end;

//==============================================================================
//
// TSpecGameRules.LightingBusy
//
//==============================================================================
class function TSpecGameRules.LightingBusy(sec: Psector_t): boolean;
begin
  result := TSectorSearchRoutines.P_SectorActive(lighting_special, sec);
end;

//==============================================================================
//
// TSpecGameRules.PlatIsToggle
//
//==============================================================================
class function TSpecGameRules.PlatIsToggle(_type: plattype_e): boolean;
begin
  result := _type = toggleUpDn;
end;

//==============================================================================
//
// TSpecGameRules.PlatNextSector
//
//==============================================================================
class function TSpecGameRules.PlatNextSector(line: Pline_t; var secnum: integer): boolean;
begin
  result := TSpecBaseRoutines.P_FindSectorFromLineTag2(line, secnum) >= 0;
end;

//==============================================================================
//
// TSpecGameRules.PlatSectorBusy
//
//==============================================================================
class function TSpecGameRules.PlatSectorBusy(sec: Psector_t): boolean;
begin
  result := TSectorSearchRoutines.P_SectorActive(floor_special, sec);
end;

//==============================================================================
//
// TSpecGameRules.PlatAttach
//
//==============================================================================
class procedure TSpecGameRules.PlatAttach(sec: Psector_t; plat: Pplat_t);
begin
  sec.floordata := plat;
end;

//==============================================================================
//
// TSpecGameRules.PlatDetach
//
//==============================================================================
class procedure TSpecGameRules.PlatDetach(sec: Psector_t);
begin
  sec.floordata := nil;
end;
end.
