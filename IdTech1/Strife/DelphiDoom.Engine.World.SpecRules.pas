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

unit DelphiDoom.Engine.World.SpecRules;

{$I Doom32.inc}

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
  ///   What Strife does differently in the sector utilities of IdTech1\Base\p_spec.pas (issue #185, step 2g)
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
    class function LineSectorTag(ALine: Pline_t): integer; static;
    /// <summary>The special that a sector keeps once a light thinker has been spawned on it</summary>
    class function SectorSpecialAfterLight(ASpecial: integer): integer; static;
    /// <summary>A light thinker is already running on the sector</summary>
    class function LightingBusy(ASec: Psector_t): boolean; static;
    /// <summary>The platform in stasis that a trigger of the toggle type wakes up (Heretic has no toggle platforms)</summary>
    class function PlatIsToggle(A_type: plattype_e): boolean; static;
    /// <summary>The next sector of the tag of the line, from secnum (-1 to start); false when there are no more</summary>
    class function PlatNextSector(ALine: Pline_t; var ASecnum: integer): boolean; static;
    /// <summary>A floor thinker is already running on the sector</summary>
    class function PlatSectorBusy(ASec: Psector_t): boolean; static;
    /// <summary>The platform becomes the thinker of the floor of the sector</summary>
    class procedure PlatAttach(ASec: Psector_t; APlat: Pplat_t); static;
    /// <summary>The sector has no platform any more</summary>
    class procedure PlatDetach(ASec: Psector_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TSpecRoutines = class sealed // stile-ok: S05 nome storico condiviso con il progetto originale
  public
    //==============================================================================
    // P_InitPicAnims
    //
    // at game start
    //
    //==============================================================================
    /// <summary>
    ///   Builds the table of animated flats and textures at game start from the built-in Strife list and the ANIMATED
    ///   lump.
    /// </summary>
    class procedure P_InitPicAnims; static;

    //==============================================================================
    // P_SpawnSpecials
    //
    // at map load
    //
    //==============================================================================
    /// <summary>
    ///   After level load, scans sectors and lines to spawn Strife special thinkers (lights, scrolls, etc.) and parses
    ///   the -avg and -timer options.
    /// </summary>
    class procedure P_SpawnSpecials; static;

    //==============================================================================
    // P_UpdateSpecials
    //
    // every tic
    //
    //==============================================================================
    /// <summary>
    ///   Per-tic update of level specials: ticks the level timer, animates flats and textures, scrolls walls and
    ///   handles buttons.
    /// </summary>
    class procedure P_UpdateSpecials; static;

    //==============================================================================
    // P_ShootSpecialLine
    //
    // when needed
    //
    //==============================================================================
    /// <summary>
    ///   Handles a line hit by a shot or impact: runs the line's gun-trigger special, including generalized linedefs.
    /// </summary>
    class procedure P_ShootSpecialLine(AThing: Pmobj_t; ALine: Pline_t); static;

    //==============================================================================
    //
    // P_CrossSpecialLine
    //
    //==============================================================================
    /// <summary>
    ///   Handles a thing crossing the line with the given index by forwarding to the line pointer version.
    /// </summary>
    class procedure P_CrossSpecialLine(ALinenum: integer; ASide: integer; AThing: Pmobj_t); static;

    //==============================================================================
    //
    // P_CrossSpecialLinePtr
    //
    //==============================================================================
    /// <summary>
    ///   Handles a thing crossing a special line: checks if it may trigger it and runs the walk-over special, including
    ///   generalized linedefs.
    /// </summary>
    class procedure P_CrossSpecialLinePtr(ALine: Pline_t; ASide: integer; AThing: Pmobj_t); static;

    //==============================================================================
    //
    // P_PlayerInSpecialSector
    //
    //==============================================================================
    /// <summary>
    ///   Per-tic effect of a special sector on a player standing on the floor: damage, secret discovery, and Strife
    ///   slime and push sectors.
    /// </summary>
    class procedure P_PlayerInSpecialSector(APlayer: Pplayer_t; const ASector: Psector_t; const AHeight: fixed_t); static;

    //==============================================================================
    //
    // P_CanUnlockGenDoor
    //
    //==============================================================================
    /// <summary>
    ///   Tells whether the player holds the keys needed by a generalized locked door; Strife supports only any-key and
    ///   all-keys.
    /// </summary>
    class function P_CanUnlockGenDoor(ALine: Pline_t; APlayer: Pplayer_t): boolean; static;
  end;


implementation

uses
  p_spec,
  DelphiDoom.Engine.World.FrictionPushers,
  DelphiDoom.Engine.World.SectorSearch,
  d_delphi,
  deh_main,
  doomdata,
  d_englsh,
  i_system,
  hu_stuff,
  z_zone,
  m_argv,
  m_rnd,
  DelphiDoom.MathCore.Types,
  w_wad,
  r_data,
  r_main,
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
  p_dialog,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_mobj,
  p_user,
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
//
type
  anim_t = record // stile-ok: S06 nome storico condiviso con il progetto originale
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
  animdef_t = record // stile-ok: S06 nome storico condiviso con il progetto originale
    istexture: boolean; // if false, it is a flat
    endname: string[8];
    startname: string[8];
    speed: integer;
  end;
  Panimdef_t = ^animdef_t;
  animdef_tArray = array[0..$FFFF] of animdef_t;
  Panimdef_tArray = ^animdef_tArray;

  // for ANIMATED lump (BOOM compatibility)
  wad_animdef_t = packed record // stile-ok: S06 nome storico condiviso con il progetto originale
    istexture: byte; // if 0, it is a flat
    endname: array[0..8] of AnsiChar;
    startname: array[0..8] of AnsiChar;
    speed: integer;
  end;
  wad_animdef_tArray = array[0..$FFFF] of wad_animdef_t;
  Pwad_animdef_tArray = ^wad_animdef_tArray;

const
  MAXANIMS = 50;
  NUMFIXEDANIMDEFS = 33;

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
    (istexture: false; endname: 'F_SCANR8';  startname: 'F_SCANR5';  speed: 4),
    (istexture: false; endname: 'F_WATR03';  startname: 'F_WATR01';  speed: 8),
    (istexture: false; endname: 'F_PWATR3';  startname: 'F_PWATR1';  speed: 11),
    (istexture: false; endname: 'F_SCANR4';  startname: 'F_SCANR1';  speed: 4),
    (istexture: true;  endname: 'SCAN08';    startname: 'SCAN05';    speed: 4),
    (istexture: true;  endname: 'SWTRMG03';  startname: 'SWTRMG01';  speed: 4),
    (istexture: true;  endname: 'SCAN04';    startname: 'SCAN01';    speed: 4),
    (istexture: true;  endname: 'COMP04';    startname: 'COMP01';    speed: 4),
    (istexture: true;  endname: 'COMP08';    startname: 'COMP05';    speed: 6),
    (istexture: true;  endname: 'COMP12';    startname: 'COMP09';    speed: 11),
    (istexture: true;  endname: 'COMP16';    startname: 'COMP13';    speed: 12),
    (istexture: true;  endname: 'COMP20';    startname: 'COMP17';    speed: 12),
    (istexture: true;  endname: 'COMP24';    startname: 'COMP21';    speed: 12),
    (istexture: true;  endname: 'COMP28';    startname: 'COMP25';    speed: 12),
    (istexture: true;  endname: 'COMP32';    startname: 'COMP29';    speed: 12),
    (istexture: true;  endname: 'COMP37';    startname: 'COMP33';    speed: 12),
    (istexture: true;  endname: 'COMP41';    startname: 'COMP38';    speed: 12),
    (istexture: true;  endname: 'COMP49';    startname: 'COMP42';    speed: 10),
    (istexture: true;  endname: 'BRKGRY16';  startname: 'BRKGRY13';  speed: 10),
    (istexture: true;  endname: 'BRNSCN04';  startname: 'BRNSCN01';  speed: 10),
    (istexture: true;  endname: 'CONCRT12';  startname: 'CONCRT09';  speed: 11),
    (istexture: true;  endname: 'CONCRT25';  startname: 'CONCRT22';  speed: 11),
    (istexture: true;  endname: 'WALPMP02';  startname: 'WALPMP01';  speed: 16),
    (istexture: true;  endname: 'WALTEK17';  startname: 'WALTEK16';  speed: 8),
    (istexture: true;  endname: 'FORCE04';   startname: 'FORCE01';   speed: 4),
    (istexture: true;  endname: 'FORCE08';   startname: 'FORCE05';   speed: 4),
    (istexture: true;  endname: 'FAN02';     startname: 'FAN01';     speed: 4),
    (istexture: false; endname: 'F_VWATR3';  startname: 'P_VWATR1';  speed: 4),
    (istexture: false; endname: 'F_HWATR3';  startname: 'F_HWATR1';  speed: 4),
    (istexture: false; endname: 'F_TELE2';   startname: 'F_TELE1';   speed: 4),
    (istexture: false; endname: 'F_FAN2';    startname: 'F_FAN1';    speed: 4),
    (istexture: false; endname: 'F_CONVY2';  startname: 'F_CONVY1';  speed: 4),
    (istexture: false; endname: 'F_RDALN4';  startname: 'F_RDALN1';  speed: 4),
    (istexture: false; endname: '';          startname: '';          speed: 0)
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
      crosslinestr: string;
  end;

//==============================================================================
//
// P_InitPicAnims
//
//==============================================================================
class procedure TSpecRoutines.P_InitPicAnims;
var
  LI: integer;
  LLump: integer;
  LLen: integer;
  LWadanims: Pwad_animdef_tArray;
  LLanim: Panim_t;
  LIanimdef: Panimdef_t;
begin
// JVAL
// Check for 'ANIMATED' lump
  TSpecRulesData.animdefs := nil;
  LLump := TWadRoutines.W_CheckNumForName('ANIMATED');
  if LLump >= 0 then
  begin
    LLen := TWadRoutines.W_LumpLength(LLump);
    LLen := LLen div SizeOf(wad_animdef_t);
    LWadanims := TWadRoutines.W_CacheLumpNum(LLump, PU_STATIC);
    TSpecRulesData.animdefs := TZoneRoutines.Z_Malloc((LLen + 1) * SizeOf(animdef_t), PU_STATIC, nil);
    TSpecRulesData.anims := TZoneRoutines.Z_Malloc((LLen + 1) * SizeOf(anim_t), PU_STATIC, nil);
    LIanimdef := @TSpecRulesData.animdefs[0];
    for LI := 0 to LLen - 1 do
    begin
      LIanimdef.istexture := LWadanims[LI].istexture <> 0;
      LIanimdef.endname := LWadanims[LI].endname;
      LIanimdef.startname := LWadanims[LI].startname;
      LIanimdef.speed := LWadanims[LI].speed;
      inc(LIanimdef);
    end;
    TZoneRoutines.Z_Free(LWadanims);
    LIanimdef.istexture := false;
    LIanimdef.endname := '';
    LIanimdef.startname := '';
    LIanimdef.speed := 0;
  end;
  if not Assigned(TSpecRulesData.animdefs) then
  begin
    TSpecRulesData.animdefs := TZoneRoutines.Z_Malloc(SizeOf(fixedanimdefs), PU_STATIC, nil);
    TSpecRulesData.anims := TZoneRoutines.Z_Malloc((NUMFIXEDANIMDEFS + 1) * SizeOf(anim_t), PU_STATIC, nil);
    TDelphiRoutines.memcpy(TSpecRulesData.animdefs, @fixedanimdefs, SizeOf(fixedanimdefs));
  end;

  //  Init animation
  TSpecRulesData.lastanim := 0;

  LIanimdef := @TSpecRulesData.animdefs[0];
  while LIanimdef.speed <> 0 do
  begin
    LLanim := @TSpecRulesData.anims[TSpecRulesData.lastanim];

    if LIanimdef.istexture then
    begin
      // different episode ?
      if TRendererData.R_CheckTextureNumForName(string(LIanimdef.startname)) = -1 then
      begin
        inc(LIanimdef);
        continue;
      end;

      LLanim.picnum := TRendererData.R_TextureNumForName(string(LIanimdef.endname));
      LLanim.basepic := TRendererData.R_TextureNumForName(string(LIanimdef.startname));
      LLanim.istexture := true;
      LLanim.numpics := LLanim.picnum - LLanim.basepic + 1;
    end
    else
    begin
      if TWadRoutines.W_CheckNumForName(string(LIanimdef.startname)) = -1 then
      begin
        inc(LIanimdef);
        continue;
      end;

      LLanim.picnum := TRendererData.R_FlatNumForName(string(LIanimdef.endname));
      LLanim.basepic := TRendererData.R_FlatNumForName(string(LIanimdef.startname));
      LLanim.istexture := false;
      LLanim.numpics := TRendererData.flats[LLanim.picnum].lump - TRendererData.flats[LLanim.basepic].lump + 1;
      // JVAL
      // Create new flats as nessesary
      for LI := TRendererData.flats[LLanim.basepic].lump to TRendererData.flats[LLanim.picnum].lump do
        TRendererData.R_NewFlatNumForLump(LI);
    end;

    if LLanim.numpics < 2 then
      I_Error('P_InitPicAnims(): bad cycle from %s to %s',
        [LIanimdef.startname, LIanimdef.endname]);

    LLanim.speed := LIanimdef.speed;
    inc(TSpecRulesData.lastanim);
    inc(LIanimdef);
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
// JVAL: Only AnyKey or AllKeys in Strife :(
//
//==============================================================================
class function TSpecRoutines.P_CanUnlockGenDoor(ALine: Pline_t; APlayer: Pplayer_t): boolean;
begin

  // determine for each of lock type if player's keys are adequate
  case (ALine.special and LockedKey) shr LockedKeyShift of

    Ord(AnyKey):
      begin
        if not APlayer.cards[Ord(key_BaseKey)] and
           not APlayer.cards[Ord(key_BlueCrystalKey)] and
           not APlayer.cards[Ord(key_BrassKey)] and
           not APlayer.cards[Ord(key_CatacombKey)] and
           not APlayer.cards[Ord(key_ChapelKey)] and
           not APlayer.cards[Ord(key_CoreKey)] and
           not APlayer.cards[Ord(key_FactoryKey)] and
           not APlayer.cards[Ord(key_GoldKey)] and
           not APlayer.cards[Ord(key_GovsKey)] and
           not APlayer.cards[Ord(key_IDBadge)] and
           not APlayer.cards[Ord(key_IDCard)] and
           not APlayer.cards[Ord(key_MaulerKey)] and
           not APlayer.cards[Ord(key_MilitaryID)] and
           not APlayer.cards[Ord(key_MineKey)] and
           not APlayer.cards[Ord(key_NewKey5)] and
           not APlayer.cards[Ord(key_OracleKey)] and
           not APlayer.cards[Ord(key_OrderKey)] and
           not APlayer.cards[Ord(key_Passcard)] and
           not APlayer.cards[Ord(key_Power1Key)] and
           not APlayer.cards[Ord(key_Power2Key)] and
           not APlayer.cards[Ord(key_Power3Key)] and
           not APlayer.cards[Ord(key_PrisonKey)] and
           not APlayer.cards[Ord(key_RedCrystalKey)] and
           not APlayer.cards[Ord(key_SecurityKey)] and
           not APlayer.cards[Ord(key_SeveredHand)] and
           not APlayer.cards[Ord(key_SilverKey)] and
           not APlayer.cards[Ord(key_WarehouseKey)] then
        begin
          APlayer._message := ShortString(TStrifeTexts.PD_ANY); // Ty 03/27/98 - externalized
          TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_oof));             // killough 3/20/98
          result := false;
          exit;
        end;
      end;

    Ord(AllKeys):
      begin
        if not APlayer.cards[Ord(key_BaseKey)] or
           not APlayer.cards[Ord(key_BlueCrystalKey)] or
           not APlayer.cards[Ord(key_BrassKey)] or
           not APlayer.cards[Ord(key_CatacombKey)] or
           not APlayer.cards[Ord(key_ChapelKey)] or
           not APlayer.cards[Ord(key_CoreKey)] or
           not APlayer.cards[Ord(key_FactoryKey)] or
           not APlayer.cards[Ord(key_GoldKey)] or
           not APlayer.cards[Ord(key_GovsKey)] or
           not APlayer.cards[Ord(key_IDBadge)] or
           not APlayer.cards[Ord(key_IDCard)] or
           not APlayer.cards[Ord(key_MaulerKey)] or
           not APlayer.cards[Ord(key_MilitaryID)] or
           not APlayer.cards[Ord(key_MineKey)] or
           not APlayer.cards[Ord(key_NewKey5)] or
           not APlayer.cards[Ord(key_OracleKey)] or
           not APlayer.cards[Ord(key_OrderKey)] or
           not APlayer.cards[Ord(key_Passcard)] or
           not APlayer.cards[Ord(key_Power1Key)] or
           not APlayer.cards[Ord(key_Power2Key)] or
           not APlayer.cards[Ord(key_Power3Key)] or
           not APlayer.cards[Ord(key_PrisonKey)] or
           not APlayer.cards[Ord(key_RedCrystalKey)] or
           not APlayer.cards[Ord(key_SecurityKey)] or
           not APlayer.cards[Ord(key_SeveredHand)] or
           not APlayer.cards[Ord(key_SilverKey)] or
           not APlayer.cards[Ord(key_WarehouseKey)] then
        begin
          APlayer._message := ShortString(TStrifeTexts.PD_ALL6); // Ty 03/27/98 - externalized
          TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_oof));             // killough 3/20/98
          result := false;
          exit;
        end;
      end;
  end;

  result := true;
end;

//
// EVENTS
// Events are operations triggered by using, crossing,
// or shooting special lines, or by timed thinkers.
//

//==============================================================================
//
// P_CrossSpecialLine - TRIGGER
// Called every time a thing origin is about
//  to cross a line with a non 0 special.
//
//==============================================================================
class procedure TSpecRoutines.P_CrossSpecialLine(ALinenum: integer; ASide: integer; AThing: Pmobj_t);
begin
  P_CrossSpecialLinePtr(@TSetupBaseRoutines.lines[ALinenum], ASide, AThing);
end;

//==============================================================================
//
// P_CrossSpecialLinePtr
//
//==============================================================================
class procedure TSpecRoutines.P_CrossSpecialLinePtr(ALine: Pline_t; ASide: integer; AThing: Pmobj_t);
var
  LLinefunc: linefunc_t;
  LOk: boolean;
  LMap, LSpot: integer;
  LSidedef: Pside_t;
  LFlag: Cardinal;
begin
  // haleyjd 09/21/10: corpses and missiles cannot activate any cross-over
  // line types, *except* 182 (which is for the sake of missiles).
  if (AThing.flags and (MF_MISSILE or MF_CORPSE) <> 0) and (ALine.special <> 182) then
    exit;

  //  Triggers that other things can activate
  if not Assigned(AThing.player) then
  begin
    LOk := false;

    // [STRIFE] Added several line types. Removed none.
    case ALine.special of
      97,        // TELEPORT RETRIGGER
      185,       // haleyjd: [STRIFE] Silent Teleport (used for Converter)
      195,       // haleyjd: [STRIFE] Silent Teleport and Change Zombie
      231,       // haleyjd: [STRIFE] WR Teleport (Silent at Source)
      125,       // TELEPORT MONSTERONLY TRIGGER
      126,       // TELEPORT MONSTERONLY RETRIGGER
      182,       // haleyjd: [STRIFE] Break glass - it's a W1 type too!
      10,        // PLAT DOWN-WAIT-UP-STAY TRIGGER
      39,        // TELEPORT TRIGGER
      88,        // PLAT DOWN-WAIT-UP-STAY RETRIGGER
      4:         // RAISE DOOR
         LOk := true;
    end;
    if not LOk then
      exit;
  end;

  // pointer to line function is nil by default, set non-null if
  // line special is walkover generalized linedef type
  LLinefunc := nil;

  // check each range of generalized linedefs
  if word(ALine.special) >= CGENFLOORBASE then
  begin
    if not Assigned(AThing.player) then
      if (ALine.special and gen_FloorChange <> 0) or (ALine.special and gen_FloorModel = 0) then
        exit;     // FloorModel is 'Allow Monsters' if FloorChange is 0
    if ALine.tag = 0 then //jff 2/27/98 all walk generalized types require tag
      exit;
    LLinefunc := @TGenLineRoutines.EV_DoGenFloor;
  end
  else if word(ALine.special) >= CGENCEILINGBASE then
  begin
    if not Assigned(AThing.player) then
      if (ALine.special and CeilingChange <> 0) or (ALine.special and CeilingModel = 0) then
        exit;     // CeilingModel is 'Allow Monsters' if CeilingChange is 0
    if ALine.tag = 0 then //jff 2/27/98 all walk generalized types require tag
      exit;
    LLinefunc := @TGenLineRoutines.EV_DoGenCeiling;
  end
  else if word(ALine.special) >= CGENDOORBASE then
  begin
    if not Assigned(AThing.player) then
    begin
      if ALine.special and DoorMonster = 0 then
        exit;                    // monsters disallowed from this door
      if ALine.flags and ML_SECRET <> 0 then // they can't open secret doors either
        exit;
    end;
    if ALine.tag = 0 then //3/2/98 move outside the monster check
      exit;
    LLinefunc := @TGenLineRoutines.EV_DoGenDoor;
  end
  else if word(ALine.special) >= CGENLOCKEDBASE then
  begin
    if not Assigned(AThing.player) then
      exit;                     // monsters disallowed from unlocking doors
    if (ALine.special and TriggerType = Ord(WalkOnce)) or (ALine.special and TriggerType = Ord(WalkMany)) then
    begin //jff 4/1/98 check for being a walk type before reporting door type
      if not P_CanUnlockGenDoor(ALine, AThing.player) then
        exit;
    end
    else
      exit;
    LLinefunc := @TGenLineRoutines.EV_DoGenLockedDoor;
  end
  else if word(ALine.special) >= CGENLIFTBASE then
  begin
    if not Assigned(AThing.player) then
      if ALine.special and LiftMonster = 0 then
        exit; // monsters disallowed
    if ALine.tag = 0 then //jff 2/27/98 all walk generalized types require tag
      exit;
    LLinefunc := @TGenLineRoutines.EV_DoGenLift;
  end
  else if word(ALine.special) >= CGENSTAIRSBASE then
  begin
    if not Assigned(AThing.player) then
      if ALine.special and StairMonster = 0 then
        exit; // monsters disallowed
    if ALine.tag = 0 then //jff 2/27/98 all walk generalized types require tag
      exit;
    LLinefunc := @TGenLineRoutines.EV_DoGenStairs;
  end;

  if Assigned(LLinefunc) then // if it was a valid generalized type
  begin
    case (ALine.special and TriggerType) shr TriggerTypeShift of
      Ord(WalkOnce):
        begin
          if LLinefunc(ALine) <> 0 then
            ALine.special := 0;    // clear special if a walk once type
        end;
      Ord(WalkMany):
        begin
          LLinefunc(ALine);
        end;
    end;
    exit;
  end;

  // Note: could use some const's here.
  case ALine.special of
    //
    // TRIGGERS.
    // All from here to RETRIGGERS.
    //
    230:
      begin
        // haleyjd 09/21/10: [STRIFE] W1 Open Door if Quest
        LSidedef := @TSetupBaseRoutines.sides[ALine.sidenum[0]];
        LFlag := (LSidedef.rowoffset div FRACUNIT) - 1;

        if Pplayer_t(AThing.player).questflags and TDelphiRoutines._SHLW(1, LFlag) <> 0 then
        begin
          TDoorRoutines.EV_DoDoor(ALine, vld_open);
          ALine.special := 0;
        end;
      end;

    // fall-through:
    2:
      begin
        // Open Door - [STRIFE] Verified unmodified.
        TDoorRoutines.EV_DoDoor(ALine, vld_open);
        ALine.special := 0;
      end;

    227:
      begin
        // haleyjd 09/21/10: [STRIFE] W1 Close Door if Quest
        LSidedef := @TSetupBaseRoutines.sides[ALine.sidenum[0]];
        LFlag := (LSidedef.rowoffset div FRACUNIT) - 1;

        if Pplayer_t(AThing.player).questflags and TDelphiRoutines._SHLW(1, LFlag) <> 0 then
        begin
          TDoorRoutines.EV_DoDoor(ALine, vld_close);
          ALine.special := 0;
        end;
      end;

    // fall-through:
    3:
      begin
        // Close Door - [STRIFE] Verified unmodified.
        TDoorRoutines.EV_DoDoor(ALine, vld_close);
        ALine.special := 0;
      end;

    4:
      begin
        // Raise Door - [STRIFE] Verified unmodified.
        TDoorRoutines.EV_DoDoor(ALine, vld_normal);
        ALine.special := 0;
      end;

    5:
      begin
        // Raise Floor - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_DoFloor(ALine, raiseFloor);
        ALine.special := 0;
      end;

    6:
      begin
        // Fast Ceiling Crush & Raise - [STRIFE] Verified unmodified.
        TCeilingRoutines.EV_DoCeiling(ALine, fastCrushAndRaise);
        ALine.special := 0;
      end;

    8:
      begin
        // Build Stairs - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_BuildStairs(ALine, build8);
        ALine.special := 0;
      end;

    10:
      begin
        // PlatDownWaitUp - [STRIFE] Verified unmodified.
        TPlatRoutines.EV_DoPlat(ALine, downWaitUpStay, 0);
        ALine.special := 0;
      end;

    12:
      begin
        // Light Turn On - brightest near - [STRIFE] Verified unmodified.
        TLightRoutines.EV_LightTurnOn(ALine, 0);
        ALine.special := 0;
      end;

    13:
      begin
        // Light Turn On 255 - [STRIFE] Verified unmodified.
        TLightRoutines.EV_LightTurnOn(ALine, 255);
        ALine.special := 0;
      end;

    16:
      begin
        // Close Door 30 - [STRIFE] Verified unmodified.
        TDoorRoutines.EV_DoDoor(ALine, vld_close30ThenOpen);
        ALine.special := 0;
      end;

    17:
      begin
        // Start Light Strobing - [STRIFE] Verified unmodified.
        TLightRoutines.EV_StartLightStrobing(ALine);
        ALine.special := 0;
      end;

    19:
      begin
        // Lower Floor - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_DoFloor(ALine, lowerFloor);
        ALine.special := 0;
      end;

    22:
      begin
        // villsa [STRIFE] Verified unmodified.
        // Raise floor to nearest height and change texture
        TPlatRoutines.EV_DoPlat(ALine, raiseToNearestAndChange, 0);
        ALine.special := 0;
      end;

    25:
      begin
        // Ceiling Crush and Raise - [STRIFE] Verified unmodified.
        TCeilingRoutines.EV_DoCeiling(ALine, crushAndRaise);
        ALine.special := 0;
      end;

    30:
      begin
        // Raise floor to shortest texture height - [STRIFE] Verified unmodified.
        //  on either side of lines.
        TFloorRoutines.EV_DoFloor(ALine, raiseToTexture);
        ALine.special := 0;
      end;

    35:
      begin
        // Lights Very Dark - [STRIFE] Verified unmodified.
        TLightRoutines.EV_LightTurnOn(ALine, 35);
        ALine.special := 0;
      end;

    36:
      begin
        // Lower Floor (TURBO) - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_DoFloor(ALine, turboLower);
        ALine.special := 0;
      end;

    37:
      begin
        // LowerAndChange - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_DoFloor(ALine, lowerAndChange);
        ALine.special := 0;
      end;

    193:
      begin
        // haleyjd 09/21/10: [STRIFE] W1 Floor Lower to Lowest if Quest
        LSidedef := @TSetupBaseRoutines.sides[ALine.sidenum[0]];
        LFlag := (LSidedef.rowoffset div FRACUNIT) - 1; // note is fixed_t

        // must have the questflag indicated in the line's y offset
        if Pplayer_t(AThing.player).questflags and TDelphiRoutines._SHLW(1, LFlag) <> 0 then
        begin
          TFloorRoutines.EV_DoFloor(ALine, lowerFloorToLowest);
          ALine.special := 0;
        end;
      end;

    // fall-through:
    38:
      begin
        // Lower Floor To Lowest - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_DoFloor(ALine, lowerFloorToLowest);
        ALine.special := 0;
      end;

    39:
      begin
        // TELEPORT! - [STRIFE] Verified unmodified (except for 0 flags param)
        TTeleportRoutines.EV_Teleport(ALine, ASide, AThing, TF_NORMAL);
        ALine.special := 0;
      end;

    44:
      begin
        // Ceiling Crush - [STRIFE] Verified unmodified.
        TCeilingRoutines.EV_DoCeiling(ALine, lowerAndCrush);
        ALine.special := 0;
      end;

    52:
      begin
        // EXIT! - haleyjd 09/21/10: [STRIFE] Exit to level tag/100
        TGameRoutines.G_ExitLevel(ALine.tag div 100);
      end;

    53:
      begin
        // Perpetual Platform Raise - [STRIFE] Verified unmodified.
        TPlatRoutines.EV_DoPlat(ALine, perpetualRaise, 0);
        ALine.special := 0;
      end;

    54:
      begin
        // Platform Stop - [STRIFE] Verified unmodified.
        TPlatRoutines.EV_StopPlat(ALine);
        ALine.special := 0;
      end;

    56:
      begin
        // Raise Floor Crush - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_DoFloor(ALine, raiseFloorCrush);
        ALine.special := 0;
      end;

    57:
      begin
        // Ceiling Crush Stop - [STRIFE] Verified unmodified.
        TCeilingRoutines.EV_CeilingCrushStop(ALine);
        ALine.special := 0;
      end;

    58:
      begin
        // [STRIFE] raiseFloor24 was modified into raiseFloor64
        // Raise Floor 64
        TFloorRoutines.EV_DoFloor(ALine, raiseFloor64);
        ALine.special := 0;
      end;

    59:
      begin
        // Raise Floor 24 And Change - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_DoFloor(ALine, raiseFloor24AndChange);
        ALine.special := 0;
      end;

    104:
      begin
        // Turn lights off in sector(tag) - [STRIFE] Verified unmodified.
        TLightRoutines.EV_TurnTagLightsOff(ALine);
        ALine.special := 0;
      end;

    108:
      begin
        // Blazing Door Raise (faster than TURBO!) - [STRIFE] Verified unmodified.
        TDoorRoutines.EV_DoDoor(ALine, vld_blazeRaise);
        ALine.special := 0;
      end;

    109:
      begin
        // Blazing Door Open (faster than TURBO!) - [STRIFE] Verified unmodified.
        TDoorRoutines.EV_DoDoor(ALine, vld_blazeOpen);
        ALine.special := 0;
      end;

    100:
      begin
        // Build Stairs Turbo 16 - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_BuildStairs(ALine, turbo16);
        ALine.special := 0;
      end;

    197:
      begin
        // haleyjd 09/21/10: [STRIFE] Blazing Door Close if Has Sigil B
        if Pplayer_t(AThing.player).sigiltype > 0 then
        begin
          TDoorRoutines.EV_DoDoor(ALine, vld_blazeClose);
          ALine.special := 0;
        end;
      end;

    // fall-through:
    110:
      begin
        // Blazing Door Close (faster than TURBO!) - [STRIFE] Verified unmodified.
        TDoorRoutines.EV_DoDoor(ALine, vld_blazeClose);
        ALine.special := 0;
      end;

    119:
      begin
        // Raise floor to nearest surr. floor - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_DoFloor(ALine, raiseFloorToNearest);
        ALine.special := 0;
      end;

    121:
      begin
        // villsa [STRIFE] Verified unmodified.
        // Blazing PlatDownWaitUpStay
        TPlatRoutines.EV_DoPlat(ALine, blazeDWUS, 0);
        ALine.special := 0;
      end;

    124:
      begin
        // haleyjd 09/21/10: [STRIFE] W1 Start Finale
        // Altered from G_SecretExitLevel.
        TGameRoutines.G_StartFinale();
      end;

    125:
      begin
        // TELEPORT MonsterONLY - [STRIFE] Verified unmodified
        //    (except for 0 flags parameter)
        if not Assigned(AThing.player) then
        begin
          TTeleportRoutines.EV_Teleport(ALine, ASide, AThing, TF_NORMAL);
          ALine.special := 0;
        end;
      end;

    130:
      begin
        // Raise Floor Turbo - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_DoFloor(ALine, raiseFloorTurbo);
        ALine.special := 0;
      end;

    141:
      begin
        // Silent Ceiling Crush & Raise - [STRIFE] Verified unmodified.
        TCeilingRoutines.EV_DoCeiling(ALine, silentCrushAndRaise);
        ALine.special := 0;
      end;

    174:
      begin
        // villsa [STRIFE] Split Open
        TDoorRoutines.EV_DoDoor(ALine, vld_splitOpen);
        ALine.special := 0;
      end;

    183:
      begin
        // villsa [STRIFE] Split Raise Nearest
        TDoorRoutines.EV_DoDoor(ALine, vld_splitRaiseNearest);
        ALine.special := 0;
      end;

    178:
      begin
        // haleyjd 09/24/10: [STRIFE] W1 Build Stairs Down 16
        TFloorRoutines.EV_BuildStairs(ALine, buildDown16);
        ALine.special := 0;
      end;

    179:
      begin
        // haleyjd 09/25/10: [STRIFE] W1 Ceiling Lower to Floor
        TCeilingRoutines.EV_DoCeiling(ALine, lowerToFloor);
        ALine.special := 0;
      end;

    182:
      begin
        // haleyjd 09/21/10: [STRIFE] Break Glass
        // 182 is a unique linetype in that it is both a G1 and a W1 linetype,
        // but only missiles may activate it as a W1 type.
        if AThing.flags and MF_MISSILE <> 0 then
          TSwitchRoutines.P_ChangeSwitchTexture(ALine, true); // why 1? it will be cleared anyway.
      end;

    187:
      begin
        // haleyjd 09/21/10: [STRIFE] W1 Clear Force Fields if Quest
        LSidedef := @TSetupBaseRoutines.sides[ALine.sidenum[0]];
        LFlag := (LSidedef.rowoffset div FRACUNIT) - 1; // note is fixed_t

        // must have the questflag indicated in the line's y offset
        if Pplayer_t(AThing.player).questflags and TDelphiRoutines._SHLW(1, LFlag) <> 0 then
        begin
          // Do it!
          TDoorRoutines.EV_ClearForceFields(ALine);
          ALine.special := 0;
        end;
      end;

    188:
      begin
        // haleyjd 09/21/10: [STRIFE] W1 Open Door if Quest 16 (Gate Mechanism
        // Destroyed)
        if Pplayer_t(AThing.player).questflags and QF_QUEST16 <> 0 then
        begin
          TDoorRoutines.EV_DoDoor(ALine, vld_open);
          ALine.special := 0;
        end;
      end;

    196:
      begin
        // haleyjd 09/26/10: [STRIFE] W1 Floor Lower to Lowest if Sigil Type > 0
        if Pplayer_t(AThing.player).sigiltype > 0 then
        begin
            TFloorRoutines.EV_DoFloor(ALine, lowerFloorToLowest);
            ALine.special := 0;
        end;
      end;

    200:
      begin
        // haleyjd 09/21/10: [STRIFE] W1 Open Door if Sigil Owned
        if Pplayer_t(AThing.player).weaponowned[Ord(wp_sigil)] then
        begin
          TDoorRoutines.EV_DoDoor(ALine, vld_open);
          ALine.special := 0;
        end;
      end;

    201,
    202:
      begin
        // haleyjd 09/21/10: [STRIFE] W1 Voiced Objective (First Side Only)
        if (ASide <> 1) or (ALine.special = 202) then
          // haleyjd 09/21/10: [STRIFE] W1 Voiced Objective (Tag = VOC/LOG #)
          // must be consoleplayer
          if AThing.player = @TGameSession.Players[TGameSession.ConsolePlayer] then
            // must have comm unit
            if Pplayer_t(AThing.player).powers[Ord(pw_communicator)] <> 0 then
            begin
              // load voice
              TSoundRoutines.S_StartVoice('VOC' + TDelphiRoutines.itoa(ALine.tag));

              // load objective
              TDialogRoutines.P_GiveObjective('LOG' + TDelphiRoutines.itoa(ALine.tag), 0);

              // Put up a message
              Pplayer_t(AThing.player)._message := TDehMainRoutines.DEH_GetString('Incoming Message...');

              ALine.special := 0;
            end;
      end;

    210:
      begin
        // haleyjd 09/21/10: [STRIFE] W1 Voiced Objective if Flamethrower????
        // I don't think this is actually used anywhere o_O
        // must be player 1...
        if AThing.player = @TGameSession.Players[0] then
          // must have comm unit
          if Pplayer_t(AThing.player).powers[Ord(pw_communicator)] <> 0 then
            // must have... the flamethrower?!
            if Pplayer_t(AThing.player).weaponowned[Ord(wp_flame)] then
            begin
              // load voice
              TSoundRoutines.S_StartVoice('VOC' + TDelphiRoutines.itoa(ALine.tag));

              // load objective
              TDialogRoutines.P_GiveObjective('LOG' + TDelphiRoutines.itoa(ALine.tag), 0);

              // Put up a message
              Pplayer_t(AThing.player)._message := TDehMainRoutines.DEH_GetString('Incoming Message from BlackBird...');
              ALine.special := 0;
            end;
      end;

    212:
      begin
        // haleyjd 09/25/10: [STRIFE] W1 Floor Lower to Lowest if Have Flamethrower
        if Pplayer_t(AThing.player).weaponowned[Ord(wp_flame)] then
        begin
            TFloorRoutines.EV_DoFloor(ALine, lowerFloorToLowest);
            ALine.special := 0;
        end;
      end;

    215:
      begin
        // haleyjd 09/21/10: [STRIFE] W1 Voiced Objective if Quest (Tag/100, Tag%100)
        // must be player 1...
        if AThing.player = @TGameSession.Players[0] then
          // must have comm unit
          if Pplayer_t(AThing.player).powers[Ord(pw_communicator)] <> 0 then
            if (ALine.tag = 0) or
               (Pplayer_t(AThing.player).questflags and TDelphiRoutines._SHLW(1, ALine.tag mod 100 - 1) <> 0) then // test for questflag
            begin
              // start voice
              TSoundRoutines.S_StartVoice('VOC' + TDelphiRoutines.itoa(ALine.tag div 100));

              // give objective
              TDialogRoutines.P_GiveObjective('LOG' + TDelphiRoutines.itoa(ALine.tag div 100), 0);

              // Put up a message
              Pplayer_t(AThing.player)._message := TDehMainRoutines.DEH_GetString('Incoming Message from BlackBird...');
              ALine.special := 0;
            end;
      end;

    204:
      begin
        // haleyjd 09/21/10: [STRIFE] W1 Change Music (unused!)
        if AThing.player = @TGameSession.Players[0] then
        begin
          TSoundRoutines.S_ChangeMusic(ALine.tag, true);
          ALine.special := 0;
        end;
      end;

    228:
      begin
        // haleyjd 09/21/10: [STRIFE] W1 Entity Voice?
        if Pplayer_t(AThing.player).questflags and QF_QUEST24 <> 0 then // Not killed Macil??? // STRIFE-TODO: verify...
        begin
          if Pplayer_t(AThing.player).questflags and QF_QUEST28 = 0 then // ????? STRIFE-TODO
            TSoundRoutines.S_StartVoice('VOC128')
          else
            TSoundRoutines.S_StartVoice('VOC130');

          ALine.special := 0;
        end;
      end;

      //
      // RETRIGGERS.  All from here till end.
      //
    72:
      begin
        // Ceiling Crush - [STRIFE] Verified unmodified.
        TCeilingRoutines.EV_DoCeiling(ALine, lowerAndCrush);
      end;

    73:
      begin
        // Ceiling Crush and Raise - [STRIFE] Verified unmodified.
        TCeilingRoutines.EV_DoCeiling(ALine, crushAndRaise);
      end;

    74:
      begin
        // Ceiling Crush Stop - [STRIFE] Verified unmodified.
        TCeilingRoutines.EV_CeilingCrushStop(ALine);
      end;

    75:
      begin
        // Close Door - [STRIFE] Verified unmodified.
        TDoorRoutines.EV_DoDoor(ALine, vld_close);
      end;

    76:
      begin
        // Close Door 30 - [STRIFE] Verified unmodified.
        TDoorRoutines.EV_DoDoor(ALine, vld_close30ThenOpen);
      end;

    77:
      begin
        // Fast Ceiling Crush & Raise - [STRIFE] Verified unmodified.
        TCeilingRoutines.EV_DoCeiling(ALine, fastCrushAndRaise);
      end;

    79:
      begin
        // Lights Very Dark - [STRIFE] Verified unmodified.
        TLightRoutines.EV_LightTurnOn(ALine, 35);
      end;

    80:
      begin
        // Light Turn On - brightest near - [STRIFE] Verified unmodified.
        TLightRoutines.EV_LightTurnOn(ALine, 0);
      end;

    81:
      begin
        // Light Turn On 255 - [STRIFE] Verified unmodified.
        TLightRoutines.EV_LightTurnOn(ALine, 255);
      end;

    82:
      begin
        // Lower Floor To Lowest - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_DoFloor(ALine, lowerFloorToLowest);
      end;

    83:
      begin
        // Lower Floor - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_DoFloor(ALine, lowerFloor);
      end;

    84:
      begin
        // LowerAndChange - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_DoFloor(ALine, lowerAndChange);
      end;

    86:
      begin
        // Open Door - [STRIFE] Verified unmodified.
        TDoorRoutines.EV_DoDoor(ALine, vld_open);
      end;

    87:
      begin
        // Perpetual Platform Raise - [STRIFE] Verified unmodified.
        TPlatRoutines.EV_DoPlat(ALine, perpetualRaise, 0);
      end;

    88:
      begin
        // PlatDownWaitUp - [STRIFE] Verified unmodified.
        TPlatRoutines.EV_DoPlat(ALine, downWaitUpStay, 0);
      end;

    89:
      begin
        // Platform Stop - [STRIFE] Verified unmodified.
        TPlatRoutines.EV_StopPlat(ALine);
      end;

    216:
      begin
        // haleyjd 09/21/10: [STRIFE] WR Raise Door if Quest
        LSidedef := @TSetupBaseRoutines.sides[ALine.sidenum[0]];
        LFlag := (LSidedef.rowoffset div FRACUNIT) - 1; // note is fixed_t.

        if Pplayer_t(AThing.player).questflags and TDelphiRoutines._SHLW(1, LFlag) <> 0 then
          TDoorRoutines.EV_DoDoor(ALine, vld_normal);
      end;

    90:
      begin
        // Raise Door - [STRIFE] Verified unmodified.
        TDoorRoutines.EV_DoDoor(ALine, vld_normal);
      end;

    91:
      begin
        // Raise Floor - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_DoFloor(ALine, raiseFloor);
      end;

    92:
      begin
        // [STRIFE] raiseFloor24 changed to raiseFloor64
        // Raise Floor 64
        TFloorRoutines.EV_DoFloor(ALine, raiseFloor64);
      end;

    93:
      begin
        // Raise Floor 24 And Change - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_DoFloor(ALine, raiseFloor24AndChange);
      end;

    94:
      begin
        // Raise Floor Crush - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_DoFloor(ALine, raiseFloorCrush);
      end;

    95:
      begin
        // villsa [STRIFE] Verified unmodified.
        // Raise floor to nearest height
        // and change texture.
        TPlatRoutines.EV_DoPlat(ALine, raiseToNearestAndChange, 0);
      end;

    96:
      begin
        // Raise floor to shortest texture height - [STRIFE] Verified unmodified.
        // on either side of lines.
        TFloorRoutines.EV_DoFloor(ALine, raiseToTexture);
      end;

    97:
      begin
        // TELEPORT! - [STRIFE] Verified unmodified (except for 0 flags param)
        TTeleportRoutines.EV_Teleport(ALine, ASide, AThing, TF_NORMAL);
      end;

    98:
      begin
        // Lower Floor (TURBO) - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_DoFloor(ALine, turboLower);
      end;

    105:
      begin
        // Blazing Door Raise (faster than TURBO!) - [STRIFE] Verified unmodified.
        TDoorRoutines.EV_DoDoor(ALine, vld_blazeRaise);
      end;

    106:
      begin
        // Blazing Door Open (faster than TURBO!) - [STRIFE] Verified unmodified.
        TDoorRoutines.EV_DoDoor(ALine, vld_blazeOpen);
      end;

    107:
      begin
        // Blazing Door Close (faster than TURBO!) - [STRIFE] Verified unmodified.
        TDoorRoutines.EV_DoDoor(ALine, vld_blazeClose);
      end;

    120:
      begin
        // villsa [STRIFE] Verified unmodified.
        // Blazing PlatDownWaitUpStay.
        TPlatRoutines.EV_DoPlat(ALine, blazeDWUS, 0);
      end;

    126:
      begin
        // TELEPORT MonsterONLY. - [STRIFE] Verified unmodified (except for 0 flags param)
        if not Assigned(AThing.player) then
            TTeleportRoutines.EV_Teleport(ALine, ASide, AThing, TF_NORMAL);
      end;

    128:
      begin
        // Raise To Nearest Floor - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_DoFloor(ALine, raiseFloorToNearest);
      end;

    129:
      begin
        // Raise Floor Turbo - [STRIFE] Verified unmodified.
        TFloorRoutines.EV_DoFloor(ALine, raiseFloorTurbo);
      end;

    186,
    145:
      begin
        // haleyjd [STRIFE] Exit Level to Spot, First Side Only
        if (ASide = 0) or (ALine.special = 145) then
        begin
          // haleyjd [STRIFE] Exit Level to Spot
          AThing.momx := 0;
          AThing.momy := 0;
          AThing.momz := 0;

          LMap := ALine.tag div 100;
          LSpot := ALine.tag mod 100;

          if Pplayer_t(AThing.player).weaponowned[Ord(wp_sigil)] then
          begin
            if LMap = 3 then
              LMap := 30
            else if LMap = 7 then
              LMap := 10;
          end;

          Pplayer_t(AThing.player)._message := 'Entering' + Copy(THudRoutines.mapnames[LMap - 1], 9, length(THudRoutines.mapnames[LMap - 1]) - 8);

          if TGameSession.NetGame and (TGameSession.DeathMatch <> 0) then
          begin
            if TSpecHeaderState.levelTimer and (TSpecHeaderState.levelTimeCount <> 0) then
            begin
              TSpecRulesData.crosslinestr := TDelphiRoutines.itoa((TSpecHeaderState.levelTimeCount div TICRATE) div 60) + ' min left';
              exit;
            end;

            // raise switch from floor
            TFloorRoutines.EV_DoFloor(ALine, raiseFloor64);
          end
          else
          begin
            // normal single-player exit

            // BUG: Here is the opening for a flaming player to cross past
            // the exit line and hit a deathmatch switch ;) It's not so much
            // that this is incorrect, as that they forgot to add such a
            // check to the other kind of exit lines too ;)
            if Pplayer_t(AThing.player).health <= 0 then
              exit;

            TGameRoutines.G_RiftExitLevel(LMap, LSpot, AThing.angle);
          end;
        end;
      end;

    175:
      begin
        // haleyjd 09/21/10: [STRIFE] WR Raise Alarm if < 16 Above Floor
        if AThing.z < AThing.floorz + 16 * FRACUNIT then
          TEnemyBaseRoutines.P_NoiseAlert(Pplayer_t(AThing.player).mo, Pplayer_t(AThing.player).mo);
      end;

    198,
    150:
      begin
        // haleyjd 09/21/10: [STRIFE] WR Raise Alarm if No Guard Uniform
        if (TDialogRoutines.P_PlayerHasItem(AThing.player, MT_QUEST_GUARD_UNIFORM) = 0) or (ALine.special = 150) then
        begin
          // haleyjd 09/21/10: [STRIFE] WR Raise Alarm
          TEnemyBaseRoutines.P_NoiseAlert(Pplayer_t(AThing.player).mo, Pplayer_t(AThing.player).mo);
        end;
      end;

    208:
      begin
        // haleyjd 09/21/10: [STRIFE] WR Raise Alarm if Have Flamethrower
        // O_o - this is definitely unused. Was an entire flamethrower quest
        // cut out of the game before release?
        if Pplayer_t(AThing.player).weaponowned[Ord(wp_flame)] then
          TEnemyBaseRoutines.P_NoiseAlert(Pplayer_t(AThing.player).mo, Pplayer_t(AThing.player).mo);
      end;

    206:
      begin
        // haleyjd 09/21/10: [STRIFE] WR Raise Alarm if Have Chalice
        // This *is* used, inside the Tavern in Tarnhill. Oddly there is also
        // one just randomly placed outside the entrance to the Power Station.
        if TDialogRoutines.P_PlayerHasItem(AThing.player, MT_INV_CHALICE) <> 0 then
          TEnemyBaseRoutines.P_NoiseAlert(Pplayer_t(AThing.player).mo, Pplayer_t(AThing.player).mo);
      end;

    184:
      begin
        // villsa [STRIFE] plat up wait down stay
        if TPlatRoutines.EV_DoPlat(ALine, upWaitDownStay, 0) <> 0 then
          TSwitchRoutines.P_ChangeSwitchTexture(ALine, true); // In P_CrossSpecialLine? Copypasta error? // JVAL: SOS
      end;

    185:
      begin
        // haleyjd 09/21/10: [STRIFE] Silent Teleport (used for Converter)
        TTeleportRoutines.EV_Teleport(ALine, ASide, AThing, TF_FULLSILENCE);
      end;

    195:
      begin
        // haleyjd 09/21/10: [STRIFE] Silent Teleport and Change Zombie
        TTeleportRoutines.EV_Teleport(ALine, ASide, AThing, TF_FULLSILENCE);
        TMobjBaseRoutines.P_SetMobjState(AThing, S_AGRD_00); // 419
      end;

    203:
      begin
        // haleyjd 09/21/10: [STRIFE] WR Change Music
        if AThing.player = @TGameSession.Players[0] then
          TSoundRoutines.S_ChangeMusic(ALine.tag, true);
      end;

    231:
      begin
        // haleyjd 09/21/10: [STRIFE] WR Teleport (Silent at Source)
        TTeleportRoutines.EV_Teleport(ALine, ASide, AThing, TF_SRCSILENCE);
      end;

        // haleyjd 09/21/10: Moved one-time-use lines up above with the others.
  else
    begin
    // JVAL: Obviously some of the following do not work :(
    //  (OR EVEN WORSE CAUSE BIG PROBLEMS)
      if not TGameRoutines.G_NeedsCompatibilityMode then
        IF FALSE THEN
        case ALine.special of
          // Extended walk once triggers

          142:
            begin
              // Raise Floor 512
              // 142 W1  EV_DoFloor(raiseFloor512)
              if TFloorRoutines.EV_DoFloor(ALine,raiseFloor512) <> 0 then
                ALine.special := 0;
            end;

{          143:
            begin
              // Raise Floor 24 and change
              // 143 W1  EV_DoPlat(raiseAndChange,24)
              if TPlatRoutines.EV_DoPlat(line,raiseAndChange, 24) <> 0 then
                line.special := 0;
            end;                  }

          144:
            begin
              // Raise Floor 32 and change
              // 144 W1  EV_DoPlat(raiseAndChange,32)
              if TPlatRoutines.EV_DoPlat(ALine,raiseAndChange, 32) <> 0 then
                ALine.special := 0;
            end;

          145:
            begin
              // Lower Ceiling to Floor
              // 145 W1  EV_DoCeiling(lowerToFloor)
              if TCeilingRoutines.EV_DoCeiling( ALine, lowerToFloor ) <> 0 then
                ALine.special := 0;
            end;

          146:
            begin
              // Lower Pillar, Raise Donut
              // 146 W1  EV_DoDonut
              if TFloorRoutines.EV_DoDonut(ALine) <> 0 then
                ALine.special := 0;
            end;

          199:
            begin
              // Lower ceiling to lowest surrounding ceiling
              // 199 W1 EV_DoCeiling(lowerToLowest)
              if TCeilingRoutines.EV_DoCeiling(ALine, lowerToLowest) <> 0 then
                ALine.special := 0;
            end;

          200:
            begin
              // Lower ceiling to highest surrounding floor
              // 200 W1 EV_DoCeiling(lowerToMaxFloor)
              if TCeilingRoutines.EV_DoCeiling(ALine, lowerToMaxFloor) <> 0 then
                ALine.special := 0;
            end;

          207:
            begin
              // killough 2/16/98: W1 silent teleporter (normal kind)
              if TSilentTeleportRoutines.EV_SilentTeleport(ALine, ASide, AThing) <> 0 then
                ALine.special := 0;
            end;

            //jff 3/16/98 renumber 215.153
          153:
            begin
              //jff 3/15/98 create texture change no motion type
              // Texture/Type Change Only (Trig)
              // 153 W1 Change Texture/Type Only
              if TFloorRoutines.EV_DoChange(ALine, trigChangeOnly) <> 0 then
                ALine.special := 0;
            end;

          239:
            begin
              //jff 3/15/98 create texture change no motion type
              // Texture/Type Change Only (Numeric)
              // 239 W1 Change Texture/Type Only
              if TFloorRoutines.EV_DoChange(ALine, numChangeOnly) <> 0 then
                ALine.special := 0;
            end;

          219:
            begin
              // Lower floor to next lower neighbor
              // 219 W1 Lower Floor Next Lower Neighbor
              if TFloorRoutines.EV_DoFloor(ALine, lowerFloorToNearest) <> 0 then
                ALine.special := 0;
            end;

          227:
            begin
              // Raise elevator next floor
              // 227 W1 Raise Elevator next floor
              if TFloorRoutines.EV_DoElevator(ALine, elevateUp) <> 0 then
                ALine.special := 0;
            end;

          231:
            begin
              // Lower elevator next floor
              // 231 W1 Lower Elevator next floor
              if TFloorRoutines.EV_DoElevator(ALine, elevateDown) <> 0 then
                ALine.special := 0;
            end;

          235:
            begin
              // Elevator to current floor
              // 235 W1 Elevator to current floor
              if TFloorRoutines.EV_DoElevator(ALine, elevateCurrent) <> 0 then
                ALine.special := 0;
            end;

          243:
            begin
              //jff 3/6/98 make fit within DCK's 256 linedef types
              // killough 2/16/98: W1 silent teleporter (linedef-linedef kind)
              if TSilentTeleportRoutines.EV_SilentLineTeleport(ALine, ASide, AThing, false) <> 0 then
                ALine.special := 0;
            end;

          262:
            begin
              //jff 4/14/98 add silent line-line reversed
              if TSilentTeleportRoutines.EV_SilentLineTeleport(ALine, ASide, AThing, true) <> 0 then
                ALine.special := 0;
            end;

          264:
            begin
            //jff 4/14/98 add monster-only silent line-line reversed
              if not Assigned(AThing.player) then
                if TSilentTeleportRoutines.EV_SilentLineTeleport(ALine, ASide, AThing, true) <> 0 then
                  ALine.special := 0;
            end;

          266:
            begin
              //jff 4/14/98 add monster-only silent line-line
              if not Assigned(AThing.player) then
                if TSilentTeleportRoutines.EV_SilentLineTeleport(ALine, ASide, AThing, false) <> 0 then
                  ALine.special := 0;
            end;

          268: //jff 4/14/98 add monster-only silent
            begin
              if not Assigned(AThing.player) then
                if TSilentTeleportRoutines.EV_SilentTeleport(ALine, ASide, AThing) <> 0 then
                  ALine.special := 0;
            end;

          //jff 1/29/98 end of added W1 linedef types

          // Extended walk many retriggerable

          //jff 1/29/98 added new linedef types to fill all functions
          //out so that all have varieties SR, S1, WR, W1

          147:
            begin
              // Raise Floor 512
              // 147 WR  EV_DoFloor(raiseFloor512)
              TFloorRoutines.EV_DoFloor(ALine, raiseFloor512);
            end;

          148:
            begin
              // Raise Floor 24 and Change
              // 148 WR  EV_DoPlat(raiseAndChange,24)
              TPlatRoutines.EV_DoPlat(ALine, raiseAndChange, 24);
            end;

          149:
            begin
              // Raise Floor 32 and Change
              // 149 WR  EV_DoPlat(raiseAndChange,32)
              TPlatRoutines.EV_DoPlat(ALine, raiseAndChange, 32);
            end;

          150:
            begin
              // Start slow silent crusher
              // 150 WR  EV_DoCeiling(silentCrushAndRaise)
              TCeilingRoutines.EV_DoCeiling(ALine, silentCrushAndRaise);
            end;

          151:
            begin
              // RaiseCeilingLowerFloor
              // 151 WR  EV_DoCeiling(raiseToHighest),
              //         EV_DoFloor(lowerFloortoLowest)
              TCeilingRoutines.EV_DoCeiling(ALine, raiseToHighest);
              TFloorRoutines.EV_DoFloor(ALine, lowerFloorToLowest);
            end;

          152:
            begin
              // Lower Ceiling to Floor
              // 152 WR  EV_DoCeiling(lowerToFloor)
              TCeilingRoutines.EV_DoCeiling(ALine, lowerToFloor);
            end;

            //jff 3/16/98 renumber 153.256
          256:
            begin
              // Build stairs, step 8
              // 256 WR EV_BuildStairs(build8)
              TFloorRoutines.EV_BuildStairs(ALine, build8);
            end;

            //jff 3/16/98 renumber 154.257
          257:
            begin
              // Build stairs, step 16
              // 257 WR EV_BuildStairs(turbo16)
              TFloorRoutines.EV_BuildStairs(ALine, turbo16);
            end;

          155:
            begin
              // Lower Pillar, Raise Donut
              // 155 WR  EV_DoDonut
              TFloorRoutines.EV_DoDonut(ALine);
            end;

          156:
            begin
              // Start lights strobing
              // 156 WR Lights EV_StartLightStrobing
              TLightRoutines.EV_StartLightStrobing(ALine);
            end;

          157:
            begin
              // Lights to dimmest near
              // 157 WR Lights EV_TurnTagLightsOff
              TLightRoutines.EV_TurnTagLightsOff(ALine);
            end;

          201:
            begin
              // Lower ceiling to lowest surrounding ceiling
              // 201 WR EV_DoCeiling(lowerToLowest)
              TCeilingRoutines.EV_DoCeiling(ALine,lowerToLowest);
            end;

          202:
            begin
              // Lower ceiling to highest surrounding floor
              // 202 WR EV_DoCeiling(lowerToMaxFloor)
              TCeilingRoutines.EV_DoCeiling(ALine,lowerToMaxFloor);
            end;

          208:
            begin
              // killough 2/16/98: WR silent teleporter (normal kind)
              TSilentTeleportRoutines.EV_SilentTeleport(ALine, ASide, AThing);
            end;

          212:
            begin
              //jff 3/14/98 create instant toggle floor type
              // Toggle floor between C and F instantly
              // 212 WR Instant Toggle Floor
              TPlatRoutines.EV_DoPlat(ALine, toggleUpDn, 0);
            end;

          //jff 3/16/98 renumber 216.154
          154:
            begin
              //jff 3/15/98 create texture change no motion type
              // Texture/Type Change Only (Trigger)
              // 154 WR Change Texture/Type Only
              TFloorRoutines.EV_DoChange(ALine, trigChangeOnly);
            end;

          240:
            begin
              //jff 3/15/98 create texture change no motion type
              // Texture/Type Change Only (Numeric)
              // 240 WR Change Texture/Type Only
              TFloorRoutines.EV_DoChange(ALine, numChangeOnly);
            end;

          220:
            begin
              // Lower floor to next lower neighbor
              // 220 WR Lower Floor Next Lower Neighbor
              TFloorRoutines.EV_DoFloor(ALine, lowerFloorToNearest);
            end;

          228:
            begin
              // Raise elevator next floor
              // 228 WR Raise Elevator next floor
              TFloorRoutines.EV_DoElevator(ALine, elevateUp);
            end;

          232:
            begin
              // Lower elevator next floor
              // 232 WR Lower Elevator next floor
              TFloorRoutines.EV_DoElevator(ALine, elevateDown);
            end;

          236:
            begin
              // Elevator to current floor
              // 236 WR Elevator to current floor
              TFloorRoutines.EV_DoElevator(ALine,elevateCurrent);
            end;

          244:
            begin
              //jff 3/6/98 make fit within DCK's 256 linedef types
              // killough 2/16/98: WR silent teleporter (linedef-linedef kind)
              TSilentTeleportRoutines.EV_SilentLineTeleport(ALine, ASide, AThing, false);
            end;

          263:
            begin
              //jff 4/14/98 add silent line-line reversed
              TSilentTeleportRoutines.EV_SilentLineTeleport(ALine, ASide, AThing, true);
            end;

          265:
            begin
              //jff 4/14/98 add monster-only silent line-line reversed
              if not Assigned(AThing.player) then
                TSilentTeleportRoutines.EV_SilentLineTeleport(ALine, ASide, AThing, true);
            end;

          267:
            begin
              //jff 4/14/98 add monster-only silent line-line
              if not Assigned(AThing.player) then
                TSilentTeleportRoutines.EV_SilentLineTeleport(ALine, ASide, AThing, false);
            end;

          269:
            begin
              //jff 4/14/98 add monster-only silent
              if not Assigned(AThing.player) then
                TSilentTeleportRoutines.EV_SilentTeleport(ALine, ASide, AThing);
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
class procedure TSpecRoutines.P_ShootSpecialLine(AThing: Pmobj_t; ALine: Pline_t);
var
  LLinefunc: linefunc_t;
begin
  // generalized types
  if not TGameRoutines.G_NeedsCompatibilityMode then
  begin
    // pointer to line function is nil by default, set non-null if
    // line special is walkover generalized linedef type
    LLinefunc := nil;

    // check each range of generalized linedefs
    if word(ALine.special) >= CGENFLOORBASE then
    begin
      if not Assigned(AThing.player) then
        if (ALine.special and gen_FloorChange <> 0) or (ALine.special and gen_FloorModel = 0) then
          exit;   // FloorModel is 'Allow Monsters' if FloorChange is 0
      if ALine.tag = 0 then //jff 2/27/98 all gun generalized types require tag
        exit;

      LLinefunc := @TGenLineRoutines.EV_DoGenFloor;
    end
    else if word(ALine.special) >= CGENCEILINGBASE then
    begin
      if not Assigned(AThing.player) then
        if (ALine.special and CeilingChange <> 0) or (ALine.special and CeilingModel = 0) then
          exit;   // CeilingModel is 'Allow Monsters' if CeilingChange is 0
      if ALine.tag = 0 then //jff 2/27/98 all gun generalized types require tag
        exit;
      LLinefunc := @TGenLineRoutines.EV_DoGenCeiling;
    end
    else if word(ALine.special) >= CGENDOORBASE then
    begin
      if not Assigned(AThing.player) then
      begin
        if ALine.special and DoorMonster = 0 then
          exit;   // monsters disallowed from this door
        if ALine.flags and ML_SECRET = 0 then // they can't open secret doors either
          exit;
      end;
      if ALine.tag = 0 then //jff 3/2/98 all gun generalized types require tag
        exit;
      LLinefunc := @TGenLineRoutines.EV_DoGenDoor;
    end
    else if word(ALine.special) >= CGENLOCKEDBASE then
    begin
      if not Assigned(AThing.player) then
        exit;   // monsters disallowed from unlocking doors
      if (ALine.special and TriggerType = Ord(GunOnce)) or (ALine.special and TriggerType = Ord(GunMany)) then
      begin //jff 4/1/98 check for being a gun type before reporting door type
        if not P_CanUnlockGenDoor(ALine, AThing.player) then
          exit;
      end
      else
        exit;
      if ALine.tag = 0 then //jff 2/27/98 all gun generalized types require tag
        exit;

      LLinefunc := @TGenLineRoutines.EV_DoGenLockedDoor;
    end
    else if word(ALine.special) >= CGENLIFTBASE then
    begin
      if not Assigned(AThing.player) then
        if ALine.special and LiftMonster = 0 then
          exit; // monsters disallowed
      LLinefunc := @TGenLineRoutines.EV_DoGenLift;
    end
    else if word(ALine.special) >= CGENSTAIRSBASE then
    begin
      if not Assigned(AThing.player) then
        if ALine.special and StairMonster = 0 then
          exit; // monsters disallowed
      if ALine.tag = 0 then //jff 2/27/98 all gun generalized types require tag
        exit;
      LLinefunc := @TGenLineRoutines.EV_DoGenStairs;
    end
    else if word(ALine.special) >= CGENCRUSHERBASE then
    begin
      if not Assigned(AThing.player) then
        if ALine.special and StairMonster = 0 then
          exit; // monsters disallowed
      if ALine.tag = 0 then //jff 2/27/98 all gun generalized types require tag
        exit;
      LLinefunc := @TGenLineRoutines.EV_DoGenCrusher;
    end;

    if Assigned(LLinefunc) then
    begin
      case (ALine.special and TriggerType) shr TriggerTypeShift of
        Ord(GunOnce):
          begin
            if LLinefunc(ALine) <> 0 then
              TSwitchRoutines.P_ChangeSwitchTexture(ALine, false);
          end;
        Ord(GunMany):
          begin
            if LLinefunc(ALine) <> 0 then
              TSwitchRoutines.P_ChangeSwitchTexture(ALine, true);
          end;
      end;
      exit; // if not a gun type, do nothing here
    end;

  end;

  //  Impacts that other things can activate.
  if not Assigned(AThing.player) then
    case ALine.special of
      46: ; // OPEN DOOR IMPACT
     182: ; // villsa [STRIFE] for windows
    else
      exit;
    end;

  case ALine.special of
    24:
      begin
        // RAISE FLOOR
        if (TFloorRoutines.EV_DoFloor(ALine, raiseFloor) <> 0) or TGameRoutines.G_NeedsCompatibilityMode then
          TSwitchRoutines.P_ChangeSwitchTexture(ALine, false);
      end;

    46:
      begin
        // OPEN DOOR
        TDoorRoutines.EV_DoDoor(ALine, vld_open);
        TSwitchRoutines.P_ChangeSwitchTexture(ALine, true);
      end;

    47:
      begin
        // RAISE FLOOR NEAR AND CHANGE
        if (TPlatRoutines.EV_DoPlat(ALine, raiseToNearestAndChange, 0) <> 0) or TGameRoutines.G_NeedsCompatibilityMode then
          TSwitchRoutines.P_ChangeSwitchTexture(ALine, false);
      end;

    180:
      begin
        // haleyjd 09/22/10: [STRIFE] G1 Raise Floor 512 & Change
        TFloorRoutines.EV_DoFloor(ALine, raiseFloor512AndChange);
        TSwitchRoutines.P_ChangeSwitchTexture(ALine, false);
      end;

    182:
      begin
        // villsa [STRIFE] G1 Break Glass
        //   haleyjd: note that 182 is also a W1 type in P_CrossSpecialLine, but
        //   can only be activated in that manner by an MF_MISSILE object.
        TSwitchRoutines.P_ChangeSwitchTexture(ALine, false);
      end;

  else
    begin
      if not TGameRoutines.G_NeedsCompatibilityMode then
        IF FALSE THEN
        case ALine.special of
         197:
          begin
            // Exit to next level
            TSwitchRoutines.P_ChangeSwitchTexture(ALine, false);
            TGameRoutines.G_ExitLevel(0);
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
// [STRIFE] Modified for new sector types and changes to old ones.
//
//==============================================================================
class procedure TSpecRoutines.P_PlayerInSpecialSector(APlayer: Pplayer_t; const ASector: Psector_t; const AHeight: fixed_t);  // JVAL: 3d Floors
var
  LTagval: integer;
  LForce: fixed_t;
  LAngle: angle_t;
begin
  // Falling, not all the way down yet?
  if APlayer.mo.z <> AHeight then
    exit;

  // Has hitten ground.
  case ASector.special of
     5:
      begin
        // HELLSLIME DAMAGE
        if APlayer.powers[Ord(pw_ironfeet)] = 0 then
          // [STRIFE] +2 to nukagecount
          inc(APlayer.nukagecount, 2);
      end;

    16:
      begin
        // HELLSLIME DAMAGE
        if APlayer.powers[Ord(pw_ironfeet)] = 0 then
          // [STRIFE] +2 to nukagecount
          inc(APlayer.nukagecount, 4);
      end;

     4,
     7:
      begin
        // NUKAGE DAMAGE
        // [STRIFE] Immediate 5 damage every 31 tics
        if APlayer.powers[Ord(pw_ironfeet)] = 0 then
          if TTickState.LevelTime and $1f = 0 then
            TInteractionRoutines.P_DamageMobj(APlayer.mo, nil, nil, 5);
      end;

     9:
      begin
        // SECRET SECTOR
        APlayer._message := ShortString(TStrifeTexts.MSGSECRETSECTOR);
        if APlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
          TSoundRoutines.S_StartSound(nil, Ord(sfx_yeah));
        ASector.special := 0;
      end;

    11:
      begin
        // EXIT SUPER DAMAGE! (for E1M8 finale)
        APlayer.cheats := APlayer.cheats and not CF_GODMODE;

        if TTickState.LevelTime and $1f = 0 then
          TInteractionRoutines.P_DamageMobj(APlayer.mo, nil, nil, 20);

        if APlayer.health <= 10 then
          TGameRoutines.G_ExitLevel(0);
      end;

    15:
      begin
        // haleyjd 08/30/10: [STRIFE] "Instant" Death sector
        TInteractionRoutines.P_DamageMobj(APlayer.mo, nil, nil, 999);
      end;

    18:
      begin
        // haleyjd 08/30/10: [STRIFE] Water current
        LTagval := ASector.tag - 100;

        if APlayer.cheats and CF_NOCLIP <> 0 then
          exit;

        LForce := (LTagval mod 10) * 4096;
        LAngle := (LTagval div 10) * $20000000;

        TPlayerThinkRoutines.P_Thrust(APlayer, LAngle, LForce);
      end;
  end;

  if ASector.special >= 32 then  // BOOM sector specials
  begin
    case (ASector.special and DAMAGE_MASK) shr DAMAGE_SHIFT of
      0: // no damage
        begin
        end;

      1: // 2/5 damage per 31 ticks
        begin
          if APlayer.powers[Ord(pw_ironfeet)] = 0 then
            if TTickState.LevelTime and $1f = 0 then
              TInteractionRoutines.P_DamageMobj(APlayer.mo, nil, nil, 5);
        end;

      2: // 5/10 damage per 31 ticks
        begin
          if APlayer.powers[Ord(pw_ironfeet)] = 0 then
            if TTickState.LevelTime and $1f = 0 then
              TInteractionRoutines.P_DamageMobj(APlayer.mo, nil, nil, 10);
        end;

      3: // 10/20 damage per 31 ticks
        begin
          if (APlayer.powers[Ord(pw_ironfeet)] = 0) or
             (TEngineRandomRoutines.N_Random < 5) then  // take damage even with suit
          begin
            if TTickState.LevelTime and $1f = 0 then
              TInteractionRoutines.P_DamageMobj(APlayer.mo, nil, nil, 20);
          end;
        end;
    end;

    if ASector.special and SECRET_MASK <> 0 then
    begin
      APlayer._message := ShortString(TStrifeTexts.MSGSECRETSECTOR);
      ASector.special := ASector.special and not SECRET_MASK;
      if ASector.special < 32 then // if all extended bits clear,
        ASector.special := 0;    // sector is not special anymore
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
// P_UpdateSpecials
// Animate planes, scroll walls, etc.
//
// [STRIFE] Modifications to support multiple scrolling line types.
//
//==============================================================================
class procedure TSpecRoutines.P_UpdateSpecials;
var
  LAnim: Panim_t;
  LPic: integer;
  LI: integer;
  LJ: integer;
  LLine: Pline_t;
  LButton: Pbutton_t;
begin
  // LEVEL TIMER
  if TSpecHeaderState.levelTimer then
  begin
    if TSpecHeaderState.levelTimeCount > 0 then  // [STRIFE] Does not allow to go negative
      dec(TSpecHeaderState.levelTimeCount);

  end;

  // ANIMATE FLATS AND TEXTURES GLOBALLY
  for LJ := 0 to TSpecRulesData.lastanim - 1 do
  begin
    LAnim := @TSpecRulesData.anims[LJ];
    for LI := LAnim.basepic to LAnim.basepic + LAnim.numpics - 1 do
    begin
      LPic := LAnim.basepic + ((TTickState.LevelTime div LAnim.speed + LI) mod LAnim.numpics);
      if LAnim.istexture then
        TRendererData.texturetranslation[LI] := LPic
      else
        TRendererData.flats[LI].translation := LPic;
    end;
  end;

  TRendererRipple.curripple := @TRendererRipple.r_defripple[TTickState.LevelTime and 31];

  // ANIMATE LINE SPECIALS
  for LI := 0 to TSpecRulesData.numlinespecials - 1 do
  begin
    LLine := TSpecRulesData.linespeciallist[LI];
    case LLine.special of
      48: inc(TSetupBaseRoutines.sides[LLine.sidenum[0]].textureoffset, FRACUNIT);
     142: // haleyjd 09/25/10 [STRIFE] Scroll Up Slow
          inc(TSetupBaseRoutines.sides[LLine.sidenum[0]].rowoffset, FRACUNIT);
     143: // haleyjd 09/25/10 [STRIFE] Scroll Down Fast (3 Units/Tic)
          dec(TSetupBaseRoutines.sides[LLine.sidenum[0]].rowoffset, 3 * FRACUNIT);
     149: // haleyjd 09/25/10 [STRIFE] Scroll Down Slow
          dec(TSetupBaseRoutines.sides[LLine.sidenum[0]].rowoffset, FRACUNIT);

     UDMF_SPECIAL_START + 100: // Scroll_Texture_Left
        TSetupBaseRoutines.sides[LLine.sidenum[0]].textureoffset := TSetupBaseRoutines.sides[LLine.sidenum[0]].textureoffset + TDelphiRoutines._SHL(LLine.arg1, 10);

     UDMF_SPECIAL_START + 101: // Scroll_Texture_Right
        TSetupBaseRoutines.sides[LLine.sidenum[0]].textureoffset := TSetupBaseRoutines.sides[LLine.sidenum[0]].textureoffset - TDelphiRoutines._SHL(LLine.arg1, 10);

     UDMF_SPECIAL_START + 102: // Scroll_Texture_Up
        TSetupBaseRoutines.sides[LLine.sidenum[0]].rowoffset := TSetupBaseRoutines.sides[LLine.sidenum[0]].rowoffset + TDelphiRoutines._SHL(LLine.arg1, 10);

     UDMF_SPECIAL_START + 103: // Scroll_Texture_Down
        TSetupBaseRoutines.sides[LLine.sidenum[0]].rowoffset := TSetupBaseRoutines.sides[LLine.sidenum[0]].rowoffset - TDelphiRoutines._SHL(LLine.arg1, 10);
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
  LButton := @TButtonRoutines.buttonlist[0];
  for LI := 0 to MAXBUTTONS - 1 do
  begin
    if LButton.btimer <> 0 then
    begin
      LButton.btimer := TButtonRoutines.buttonlist[LI].btimer - 1;

      if LButton.btimer = 0 then
      begin
        case LButton.where of
          top:
            TSetupBaseRoutines.sides[LButton.line.sidenum[0]].toptexture := LButton.btexture;

          middle:
            TSetupBaseRoutines.sides[LButton.line.sidenum[0]].midtexture := LButton.btexture;

          bottom:
            TSetupBaseRoutines.sides[LButton.line.sidenum[0]].bottomtexture := LButton.btexture;
        end;
        TSoundRoutines.S_StartSound(@LButton.soundorg, Ord(sfx_swtchn));
        TDelphiRoutines.ZeroMemory(LButton, SizeOf(button_t));
      end;

    end;
    inc(LButton);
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
  LSector: Psector_t;
  LI: integer;
  LTime: integer;
  LS, LSec: integer;
  LAng: angle_t;
begin
  // See if -TIMER needs to be used.
  TSpecHeaderState.levelTimer := false;

  // JVAL: Reformated
  if TGameSession.DeathMatch <> 0 then
  begin
    // Austin Virtual Gaming 20 min timer on DM play
    LI := TArgvRoutines.M_CheckParm('-avg');
    if LI <> 0 then
    begin
      TSpecHeaderState.levelTimer := true;
      TSpecHeaderState.levelTimeCount := 20 * 60 * TICRATE;
    end;

    LI := TArgvRoutines.M_CheckParm('-timer');
    if LI <> 0 then
    begin
      LTime := TDelphiRoutines.atoi(TArgvRoutines.myargv[LI + 1]) * 60 * TICRATE;
      TSpecHeaderState.levelTimer := true;
      TSpecHeaderState.levelTimeCount := LTime;
    end;
  end;

  //  Init special SECTORs.
  LSector := @TSetupBaseRoutines.sectors[0];
  dec(LSector);
  for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    inc(LSector);
    if LSector.special = 0 then
      continue;

    if LSector.special and SECRET_MASK <> 0 then //jff 3/15/98 count extended
      TTickRoutines.P_World.Totals.CountSecret;                         // secret sectors too

    case LSector.special and 31 of
     1:
      begin
        // FLICKERING LIGHTS
        TLightRoutines.P_SpawnLightFlash(LSector);
      end;

     2:
      begin
        // STROBE FAST
        TLightRoutines.P_SpawnStrobeFlash(LSector, FASTDARK, 0);
      end;

     3:
      begin
        // STROBE SLOW
        TLightRoutines.P_SpawnStrobeFlash(LSector, SLOWDARK, 0);
      end;

     4:
      begin
        // STROBE FAST/DEATH SLIME
        TLightRoutines.P_SpawnStrobeFlash(LSector, FASTDARK, 0);
        LSector.special := LSector.special or (3 shl DAMAGE_SHIFT); //jff 3/14/98 put damage bits in
      end;

     8:
      begin
        // GLOWING LIGHT
        TLightRoutines.P_SpawnGlowingLight(LSector);
      end;

     9:
      begin
        // SECRET SECTOR
        if LSector.special < 32 then //jff 3/14/98 bits don't count unless not
          TTickRoutines.P_World.Totals.CountSecret;         // a generalized sector type
      end;

    10:
      begin
        // DOOR CLOSE IN 30 SECONDS
        TDoorRoutines.P_SpawnDoorCloseIn30(LSector);
      end;

    12:
      begin
        // SYNC STROBE SLOW
        TLightRoutines.P_SpawnStrobeFlash(LSector, SLOWDARK, 1);
      end;

    13:
      begin
        // SYNC STROBE FAST
        TLightRoutines.P_SpawnStrobeFlash(LSector, FASTDARK, 1);
      end;

    14:
      begin
        // DOOR RAISE IN 5 MINUTES
        TDoorRoutines.P_SpawnDoorRaiseIn5Mins(LSector, LI);
      end;

    17:
      begin
        // fire flickering
        TLightRoutines.P_SpawnFireFlicker(LSector);
      end;

    LIGHT_SEQUENCE_START:
      begin
        // Phased light sequence start
        TUdmfLightRoutines.P_SpawnLightSequence(LSector, 1);
      end;
    end;
  end;

    //  Init line EFFECTs
  TSpecRulesData.numlinespecials := 0;
  for LI := 0 to TSetupBaseRoutines.numlines - 1 do
  begin
    case TSetupBaseRoutines.lines[LI].special of
      48, 142, 143, 149,  // JVAL: Strife Scrolling specials
      UDMF_SPECIAL_START + 100,
      UDMF_SPECIAL_START + 101,
      UDMF_SPECIAL_START + 102,
      UDMF_SPECIAL_START + 103: // JVAL: Scrolling specials
        begin
          // EFFECT FIRSTCOL SCROLL+
          if TSpecRulesData.numlinespecials < MAXLINEANIMS then
          begin
            TSpecRulesData.linespeciallist[TSpecRulesData.numlinespecials] := @TSetupBaseRoutines.lines[LI];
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

  for LI := 0 to MAXBUTTONS - 1 do
    TDelphiRoutines.ZeroMemory(@TButtonRoutines.buttonlist[LI], SizeOf(button_t));

  TScrollRoutines.P_SpawnScrollers;

  TFrictionPusherRoutines.P_SpawnFriction;  // phares 3/12/98: New friction model using linedefs

  TFrictionPusherRoutines.P_SpawnPushers;   // phares 3/20/98: New pusher model using linedefs

  for LI := 0 to TSetupBaseRoutines.numlines - 1 do
    case TSetupBaseRoutines.lines[LI].special of
      // killough 3/7/98:
      // support for drawn heights coming from different sector
      242:
        begin
          LSec := TDelphiRoutines.pDiff(TSetupBaseRoutines.sides[TSetupBaseRoutines.lines[LI].sidenum[0]].sector, TSetupBaseRoutines.sectors, SizeOf(sector_t));
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[LI], LS) >= 0 do
            TSetupBaseRoutines.sectors[LS].heightsec := LSec;
        end;

      // killough 3/16/98: Add support for setting
      // floor lighting independently (e.g. lava)
      213:
        begin
          LSec := TDelphiRoutines.pDiff(TSetupBaseRoutines.sides[TSetupBaseRoutines.lines[LI].sidenum[0]].sector, TSetupBaseRoutines.sectors, SizeOf(sector_t));
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[LI], LS) >= 0 do
            TSetupBaseRoutines.sectors[LS].floorlightsec := LSec;
        end;

      // killough 4/11/98: Add support for setting
      // ceiling lighting independently
      261:
        begin
          LSec := TDelphiRoutines.pDiff(TSetupBaseRoutines.sides[TSetupBaseRoutines.lines[LI].sidenum[0]].sector, TSetupBaseRoutines.sectors, SizeOf(sector_t));
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[LI], LS) >= 0 do
            TSetupBaseRoutines.sectors[LS].ceilinglightsec := LSec;
        end;
      // JVAL: ripple effect to tagged sectors floor
      279:
        begin
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[LI], LS) >= 0 do
            TSetupBaseRoutines.sectors[LS].renderflags := TSetupBaseRoutines.sectors[LS].renderflags or SRF_RIPPLE_FLOOR;
        end;
      // JVAL: ripple effect to tagged sectors ceiling
      280:
        begin
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[LI], LS) >= 0 do
            TSetupBaseRoutines.sectors[LS].renderflags := TSetupBaseRoutines.sectors[LS].renderflags or SRF_RIPPLE_CEILING;
        end;
      // JVAL: ladder to tagged sectors (when sliding)
      282:
        begin
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[LI], LS) >= 0 do
            TSetupBaseRoutines.sectors[LS].flags := TSetupBaseRoutines.sectors[LS].flags or SF_LADDER;
        end;
      // JVAL: Slip while descenting a sloped sector
      283:
        begin
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[LI], LS) >= 0 do
            TSetupBaseRoutines.sectors[LS].flags := TSetupBaseRoutines.sectors[LS].flags or SF_SLIPSLOPEDESCENT;
        end;
      // JVAL: 20200517 - Rotate sector floor
      284:
        begin
          LAng := TRendererMain.R_PointToAngle2(TSetupBaseRoutines.lines[LI].v1.x, TSetupBaseRoutines.lines[LI].v1.y, TSetupBaseRoutines.lines[LI].v2.x, TSetupBaseRoutines.lines[LI].v2.y);
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[LI], LS) >= 0 do
          begin
            TSetupBaseRoutines.sectors[LS].floorangle := LAng;
            TSetupBaseRoutines.sectors[LS].flooranglex := TSetupBaseRoutines.lines[LI].v1.x;
            TSetupBaseRoutines.sectors[LS].floorangley := TSetupBaseRoutines.lines[LI].v1.y;
          end;
        end;
      // JVAL: 20200517 - Rotate sector ceiling
      285:
        begin
          LAng := TRendererMain.R_PointToAngle2(TSetupBaseRoutines.lines[LI].v1.x, TSetupBaseRoutines.lines[LI].v1.y, TSetupBaseRoutines.lines[LI].v2.x, TSetupBaseRoutines.lines[LI].v2.y);
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[LI], LS) >= 0 do
          begin
            TSetupBaseRoutines.sectors[LS].ceilingangle := LAng;
            TSetupBaseRoutines.sectors[LS].ceilinganglex := TSetupBaseRoutines.lines[LI].v1.x;
            TSetupBaseRoutines.sectors[LS].ceilingangley := TSetupBaseRoutines.lines[LI].v1.y;
          end;
        end;
      291:  // JVAL: 20200521 - Offset floor texture to vector
        begin
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[LI], LS) >= 0 do
          begin
            TSetupBaseRoutines.sectors[LS].floor_xoffs := TSetupBaseRoutines.lines[LI].dx;
            TSetupBaseRoutines.sectors[LS].floor_yoffs := TSetupBaseRoutines.lines[LI].dy;
          end;
        end;
      292:  // JVAL: 20200521 - Offset ceiling texture to vector
        begin
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[LI], LS) >= 0 do
          begin
            TSetupBaseRoutines.sectors[LS].ceiling_xoffs := TSetupBaseRoutines.lines[LI].dx;
            TSetupBaseRoutines.sectors[LS].ceiling_yoffs := TSetupBaseRoutines.lines[LI].dy;
          end;
        end;
    end;

  // villsa [STRIFE]
  TDoorRoutines.P_InitSlidingDoorFrames;
end;

// killough 3/7/98 -- end generalized scroll effects


//==============================================================================
//
// TSpecGameRules.TwoSidedByFlag
//
//==============================================================================
class function TSpecGameRules.TwoSidedByFlag: boolean;
begin
  result := false;
end;

//==============================================================================
//
// TSpecGameRules.NextSectorCompatible
//
//==============================================================================
class function TSpecGameRules.NextSectorCompatible: boolean;
begin
  result := TGameRoutines.G_NeedsCompatibilityMode;
end;

//==============================================================================
//
// TSpecGameRules.HighestFloorStart
//
//==============================================================================
class function TSpecGameRules.HighestFloorStart: fixed_t;
begin
  result := -32000 * FRACUNIT;
end;

//==============================================================================
//
// TSpecGameRules.LowestCeilingStart
//
//==============================================================================
class function TSpecGameRules.LowestCeilingStart: fixed_t;
begin
  result := 32000 * FRACUNIT;
end;

//==============================================================================
//
// TSpecGameRules.HighestCeilingStart
//
//==============================================================================
class function TSpecGameRules.HighestCeilingStart: fixed_t;
begin
  result := -32000 * FRACUNIT;
end;

//==============================================================================
//
// TSpecGameRules.AdjoiningSectorsLimit
//
//==============================================================================
class function TSpecGameRules.AdjoiningSectorsLimit: integer;
begin
  result := MAX_ADJOINING_SECTORS;
end;

//==============================================================================
//
// TSpecGameRules.LineSectorTag
//
//==============================================================================
class function TSpecGameRules.LineSectorTag(ALine: Pline_t): integer;
begin
  result := ALine.tag;
end;

//==============================================================================
//
// TSpecGameRules.SectorSpecialAfterLight
//
//==============================================================================
class function TSpecGameRules.SectorSpecialAfterLight(ASpecial: integer): integer;
begin
  // clear non-generalized sector type
  result := ASpecial and not 31;
end;

//==============================================================================
//
// TSpecGameRules.LightingBusy
//
//==============================================================================
class function TSpecGameRules.LightingBusy(ASec: Psector_t): boolean;
begin
  result := TSectorSearchRoutines.P_SectorActive(lighting_special, ASec);
end;

//==============================================================================
//
// TSpecGameRules.PlatIsToggle
//
//==============================================================================
class function TSpecGameRules.PlatIsToggle(A_type: plattype_e): boolean;
begin
  result := A_type = toggleUpDn;
end;

//==============================================================================
//
// TSpecGameRules.PlatNextSector
//
//==============================================================================
class function TSpecGameRules.PlatNextSector(ALine: Pline_t; var ASecnum: integer): boolean;
begin
  result := TSpecBaseRoutines.P_FindSectorFromLineTag2(ALine, ASecnum) >= 0;
end;

//==============================================================================
//
// TSpecGameRules.PlatSectorBusy
//
//==============================================================================
class function TSpecGameRules.PlatSectorBusy(ASec: Psector_t): boolean;
begin
  result := TSectorSearchRoutines.P_SectorActive(floor_special, ASec);
end;

//==============================================================================
//
// TSpecGameRules.PlatAttach
//
//==============================================================================
class procedure TSpecGameRules.PlatAttach(ASec: Psector_t; APlat: Pplat_t);
begin
  ASec.floordata := APlat;
end;

//==============================================================================
//
// TSpecGameRules.PlatDetach
//
//==============================================================================
class procedure TSpecGameRules.PlatDetach(ASec: Psector_t);
begin
  ASec.floordata := nil;
end;
end.
