//------------------------------------------------------------------------------
//
//  DelphiHeretic is a source port of the game Heretic and it is
//  based on original Linux Doom as published by "id Software", on
//  Heretic source as published by "Raven" software and DelphiDoom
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
//  DESCRIPTION:  none
//   Implements special effects:
//   Texture animation, height or lighting changes
//    according to adjacent sectors, respective
//    utility functions, etc.
//   Line Tag handling. Line and Sector triggers.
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
  p_mobj_h,
  r_defs,
  p_spec_h;

type
  /// <summary>
  ///   What Heretic does differently in the sector utilities of IdTech1\Base\p_spec.pas (issue #185, step 2g)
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
  TSpecRoutines = class sealed
  public
    //==============================================================================
    //
    // getSector
    //
    //==============================================================================
    /// <summary>
    ///   Returns the sector on the given side of the given line of a sector, following the line's side number.
    /// </summary>
    class function getSector(ACurrentSector: integer; ALine: integer; ASide: integer): Psector_t; static;
    //==============================================================================
    // EV_DoDonut
    //
    // SPECIAL
    //
    //==============================================================================
    /// <summary>
    ///   Donut special: for every sector with the line tag, raises the outer ring and lowers the pillar using the
    ///   surrounding sector's floor height; returns non-zero if any was started.
    /// </summary>
    class function EV_DoDonut(ALine: Pline_t): integer; static;
    //==============================================================================
    // P_InitPicAnims
    //
    // at game start
    //
    //==============================================================================
    /// <summary>
    ///   Builds the list of flat and texture animations from the animation definitions, skipping the textures that are
    ///   not in the loaded WADs.
    /// </summary>
    class procedure P_InitPicAnims; static;

    //==============================================================================
    // P_SpawnSpecials
    //
    // at map load
    //
    //==============================================================================
    /// <summary>
    ///   Spawns the thinkers of all sector specials of the level (lights, damage, scrollers, winds, doors) and sets the
    ///   level timer if requested with -avg in deathmatch.
    /// </summary>
    class procedure P_SpawnSpecials; static;

    //==============================================================================
    // P_UpdateSpecials
    //
    // every tic
    //
    //==============================================================================
    /// <summary>
    ///   Per-tic update: counts down the level timer (exiting the level at zero), advances flat and texture animations
    ///   and handles button switch timers.
    /// </summary>
    class procedure P_UpdateSpecials; static;

    //==============================================================================
    //
    // P_InitLava
    //
    //==============================================================================
    /// <summary>
    ///   Prepares the lava inflictor thing used for lava damage: Phoenix flame type with fire damage and no damage
    ///   thrust.
    /// </summary>
    class procedure P_InitLava; static;

    //==============================================================================
    // P_ShootSpecialLine
    //
    // when needed
    //
    //==============================================================================
    /// <summary>
    ///   Called when a thing shoots a line with a special; only players can trigger it, and only for the open door
    ///   impact special.
    /// </summary>
    class procedure P_ShootSpecialLine(AThing: Pmobj_t; ALine: Pline_t); static;

    //==============================================================================
    //
    // P_CrossSpecialLine
    //
    //==============================================================================
    /// <summary>
    ///   Triggers the walk-over special of the line with the given index, as crossed by the thing on the given side.
    /// </summary>
    class procedure P_CrossSpecialLine(ALinenum: integer; ASide: integer; AThing: Pmobj_t); static;

    //==============================================================================
    //
    // P_CrossSpecialLinePtr
    //
    //==============================================================================
    /// <summary>
    ///   Triggers the walk-over special of the line, crossed by the thing on the given side; monsters can only use
    ///   teleport and raise-door triggers.
    /// </summary>
    class procedure P_CrossSpecialLinePtr(ALine: Pline_t; ASide: integer; AThing: Pmobj_t); static;

    //==============================================================================
    //
    // P_PlayerInSpecialSector
    //
    //==============================================================================
    /// <summary>
    ///   Applies the damage, slime, secret or wind effect of the special sector the player stands in, if the player is
    ///   at the sector height.
    /// </summary>
    class procedure P_PlayerInSpecialSector(APlayer: Pplayer_t; const ASector: Psector_t; const AHeight: fixed_t); static;
  end;


implementation

uses
  p_spec,
  d_delphi,
  doomdata,
  h_strings,
  i_system,
  z_zone,
  m_argv,
  w_wad,
  r_data,
  r_main,
  r_ripple,
  info_h,
  g_game,
  p_setup,
  p_inter,
  DelphiDoom.Engine.World.SwitchRules,
  p_switch,
  p_ceilng,
  p_plats,
  p_lights,
  p_doors,
  p_mobj,
  p_user,
  p_floor,
  p_telept,
  p_common,
  p_tick,
  p_udmf,
  udmf_ceilng,
  udmf_plats,
  udmf_lights,
  udmf_spec,
  tables,
  s_sound,
// Data.
  sounddata;

//
// Animating textures and planes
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

const
  MAXANIMS = 32;
  NUMANIMDEFS = 8;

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
  animdefs: array[0..NUMANIMDEFS] of animdef_t = (
    // Heretic animations
    (istexture: false; endname: 'FLTWAWA3'; startname: 'FLTWAWA1'; speed: 8), // Water
    (istexture: false; endname: 'FLTSLUD3'; startname: 'FLTSLUD1'; speed: 8), // Sludge
    (istexture: false; endname: 'FLTTELE4'; startname: 'FLTTELE1'; speed: 6), // Teleport
    (istexture: false; endname: 'FLTFLWW3'; startname: 'FLTFLWW1'; speed: 9), // River - West
    (istexture: false; endname: 'FLTLAVA4'; startname: 'FLTLAVA1'; speed: 8), // Lava
    (istexture: false; endname: 'FLATHUH4'; startname: 'FLATHUH1'; speed: 8), // Super Lava
    (istexture: true;  endname: 'LAVAFL3';  startname: 'LAVAFL1';  speed: 6), // Texture: Lavaflow
    (istexture: true;  endname: 'WATRWAL3'; startname: 'WATRWAL1'; speed: 4), // Texture: Waterfall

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
      anims: array[0..MAXANIMS - 1] of anim_t;
      lastanim: integer;
      LavaInflictor: mobj_t;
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
  LI, LJ: integer;
begin
  //  Init animation
  TSpecRulesData.lastanim := 0;
  LI := 0;
  while animdefs[LI].speed <> 0 do
  begin
    if animdefs[LI].istexture then
    begin
      // different episode ?
      if TRendererData.R_CheckTextureNumForName(string(animdefs[LI].startname)) = -1 then
      begin
        inc(LI);
        continue;
      end;

      TSpecRulesData.anims[TSpecRulesData.lastanim].picnum := TRendererData.R_TextureNumForName(string(animdefs[LI].endname));
      TSpecRulesData.anims[TSpecRulesData.lastanim].basepic := TRendererData.R_TextureNumForName(string(animdefs[LI].startname));
      TSpecRulesData.anims[TSpecRulesData.lastanim].istexture := true;
      TSpecRulesData.anims[TSpecRulesData.lastanim].numpics := TSpecRulesData.anims[TSpecRulesData.lastanim].picnum - TSpecRulesData.anims[TSpecRulesData.lastanim].basepic + 1;
    end
    else
    begin
      if TWadRoutines.W_CheckNumForName(string(animdefs[LI].startname)) = -1 then
      begin
        inc(LI);
        continue;
      end;

      TSpecRulesData.anims[TSpecRulesData.lastanim].picnum := TRendererData.R_FlatNumForName(string(animdefs[LI].endname));
      TSpecRulesData.anims[TSpecRulesData.lastanim].basepic := TRendererData.R_FlatNumForName(string(animdefs[LI].startname));
      TSpecRulesData.anims[TSpecRulesData.lastanim].istexture := false;
      TSpecRulesData.anims[TSpecRulesData.lastanim].numpics := TRendererData.flats[TSpecRulesData.anims[TSpecRulesData.lastanim].picnum].lump - TRendererData.flats[TSpecRulesData.anims[TSpecRulesData.lastanim].basepic].lump + 1;
      // JVAL
      // Create new flats as nessesary
      for LJ := TSpecRulesData.anims[TSpecRulesData.lastanim].basepic to TSpecRulesData.anims[TSpecRulesData.lastanim].basepic + TSpecRulesData.anims[TSpecRulesData.lastanim].numpics - 1 do
        TRendererData.R_FlatNumForName(TWadRoutines.W_GetNameForNum(LJ));
    end;

    if TSpecRulesData.anims[TSpecRulesData.lastanim].numpics < 2 then
      I_Error('P_InitPicAnims(): bad cycle from %s to %s',
        [animdefs[LI].startname, animdefs[LI].endname]);

    TSpecRulesData.anims[TSpecRulesData.lastanim].speed := animdefs[LI].speed;
    inc(TSpecRulesData.lastanim);
    inc(LI);
  end;
end;

//==============================================================================
//
// getSector()
// Will return a sector_t*
//  given the number of the current sector,
//  the line number and the side (0/1) that you want.
//
//==============================================================================
class function TSpecRoutines.getSector(ACurrentSector: integer; ALine: integer; ASide: integer): Psector_t;
begin
  result := TSetupBaseRoutines.sides[(TSetupBaseRoutines.sectors[ACurrentSector].lines[ALine]).sidenum[ASide]].sector;
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TSpecLocalRoutines = class sealed
  public
    class function P_FindShortestTextureAround(ASecnum: integer): fixed_t; static;
  end;

//==============================================================================
//
// P_FindShortestTextureAround()
//
// Passed a sector number, returns the shortest lower texture on a
// linedef bounding the sector.
//
// Note: If no lower texture exists 32000*FRACUNIT is returned.
//       but if compatibility then MAXINT is returned
//
// jff 02/03/98 Add routine to find shortest lower texture
//
// JVAL BOOM compatibility
//
//==============================================================================
class function TSpecLocalRoutines.P_FindShortestTextureAround(ASecnum: integer): fixed_t;
var
  LSide: Pside_t;
  LI: integer;
  LSec: Psector_t;
begin
  LSec := @TSetupBaseRoutines.sectors[ASecnum];

  result := 32000 * FRACUNIT; //jff 3/13/98 prevent overflow in height calcs

  for LI := 0 to LSec.linecount - 1 do
    if TSpecBaseRoutines.twoSided(ASecnum, LI) then
    begin
      LSide := TSpecBaseRoutines.getSide(ASecnum, LI, 0);
      if LSide.bottomtexture > 0 then  //jff 8/14/98 texture 0 is a placeholder
        if TRendererData.textureheight[LSide.bottomtexture] < result then
          result := TRendererData.textureheight[LSide.bottomtexture];
      LSide := TSpecBaseRoutines.getSide(ASecnum, LI, 1);
      if LSide.bottomtexture > 0 then  //jff 8/14/98 texture 0 is a placeholder
        if TRendererData.textureheight[LSide.bottomtexture] < result then
          result := TRendererData.textureheight[LSide.bottomtexture];
    end;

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
begin

  //  Triggers that other things can activate
  if not Assigned(AThing.player) then
  begin

    case ALine.special of
      39, // TELEPORT TRIGGER
      97, // TELEPORT RETRIGGER
       4: // RAISE DOOR
        ;
      else
        exit;
    end;
  end;

  // Note: could use some const's here.
  case ALine.special of
  // TRIGGERS.
  // All from here to RETRIGGERS.
     2:
      begin
        // Open Door
        TDoorRoutines.EV_DoDoor(ALine, open);
        ALine.special := 0;
      end;

     3:
      begin
        // Close Door
        TDoorRoutines.EV_DoDoor(ALine, close);
        ALine.special := 0;
      end;

     4:
      begin
        // Raise Door
        TDoorRoutines.EV_DoDoor(ALine, normal);
        ALine.special := 0;
      end;

     5:
      begin
        // Raise Floor
        TFloorRoutines.EV_DoFloor(ALine, raiseFloor);
        ALine.special := 0;
      end;

     6:
      begin
        // Fast Ceiling Crush & Raise
        TCeilingRoutines.EV_DoCeiling(ALine, fastCrushAndRaise);
        ALine.special := 0;
      end;

     8:
      begin
        // Build Stairs
        TFloorRoutines.EV_BuildStairs(ALine, 8 * FRACUNIT);
        ALine.special := 0;
      end;

   106:
      begin
        // Build Stairs
        TFloorRoutines.EV_BuildStairs(ALine, 16 * FRACUNIT);
        ALine.special := 0;
      end;

    10:
      begin
        // PlatDownWaitUp
        TPlatRoutines.EV_DoPlat(ALine, downWaitUpStay, 0);
        ALine.special := 0;
      end;

    12:
      begin
        // Light Turn On - brightest near
        TLightRoutines.EV_LightTurnOn(ALine, 0);
        ALine.special := 0;
      end;

    13:
      begin
        // Light Turn On 255
        TLightRoutines.EV_LightTurnOn(ALine, 255);
        ALine.special := 0;
      end;

    16:
      begin
        // Close Door 30
        TDoorRoutines.EV_DoDoor(ALine, close30ThenOpen);
        ALine.special := 0;
      end;

    17:
      begin
        // Start Light Strobing
        TLightRoutines.EV_StartLightStrobing(ALine);
        ALine.special := 0;
      end;

    19:
      begin
        // Lower Floor
        TFloorRoutines.EV_DoFloor(ALine, lowerFloor);
        ALine.special := 0;
      end;

    22:
      begin
        // Raise floor to nearest height and change texture
        TPlatRoutines.EV_DoPlat(ALine, raiseToNearestAndChange, 0);
        ALine.special := 0;
      end;

    25:
      begin
        // Ceiling Crush and Raise
        TCeilingRoutines.EV_DoCeiling(ALine, crushAndRaise);
        ALine.special := 0;
      end;

    30:
      begin
        // Raise floor to shortest texture height
        //  on either side of lines.
        TFloorRoutines.EV_DoFloor(ALine, raiseToTexture);
        ALine.special := 0;
      end;

    35:
      begin
        // Lights Very Dark
        TLightRoutines.EV_LightTurnOn(ALine, 35);
        ALine.special := 0;
      end;

    36:
      begin
        // Lower Floor (TURBO)
        TFloorRoutines.EV_DoFloor(ALine, turboLower);
        ALine.special := 0;
      end;

    37:
      begin
        // LowerAndChange
        TFloorRoutines.EV_DoFloor(ALine, lowerAndChange);
        ALine.special := 0;
      end;

    38:
      begin
        // Lower Floor To Lowest
        TFloorRoutines.EV_DoFloor(ALine, lowerFloorToLowest);
        ALine.special := 0;
      end;

    39:
      begin
        // TELEPORT!
        TTeleportRoutines.EV_Teleport(ALine, ASide, AThing);
        ALine.special := 0;
      end;

    40:
      begin
        // RaiseCeilingLowerFloor
        TCeilingRoutines.EV_DoCeiling(ALine, raiseToHighest);
        TFloorRoutines.EV_DoFloor(ALine, lowerFloorToLowest);
        ALine.special := 0;
      end;

    44:
      begin
        // Ceiling Crush
        TCeilingRoutines.EV_DoCeiling(ALine, lowerAndCrush);
        ALine.special := 0;
      end;

    52:
      begin
        // EXIT!
        TGameRoutines.G_ExitLevel;
        ALine.special := 0;
      end;

    53:
      begin
        // Perpetual Platform Raise
        TPlatRoutines.EV_DoPlat(ALine, perpetualRaise, 0);
        ALine.special := 0;
      end;

    54:
      begin
        // Platform Stop
        TPlatRoutines.EV_StopPlat(ALine);
        ALine.special := 0;
      end;

    56:
      begin
        // Raise Floor Crush
        TFloorRoutines.EV_DoFloor(ALine, raiseFloorCrush);
        ALine.special := 0;
      end;

    57:
      begin
        // Ceiling Crush Stop
        TCeilingRoutines.EV_CeilingCrushStop(ALine);
        ALine.special := 0;
      end;

    58:
      begin
        // Raise Floor 24
        TFloorRoutines.EV_DoFloor(ALine, raiseFloor24);
        ALine.special := 0;
      end;

    59:
      begin
        // Raise Floor 24 And Change
        TFloorRoutines.EV_DoFloor(ALine, raiseFloor24AndChange);
        ALine.special := 0;
      end;

   104:
      begin
        // Turn lights off in sector(tag)
        TLightRoutines.EV_TurnTagLightsOff(ALine);
        ALine.special := 0;
      end;

   105:
      begin
        // Secret EXIT
        TGameRoutines.G_SecretExitLevel;
      end;

  // RE-DOABLE TRIGGERS
    72:
      begin
        // Ceiling Crush
        TCeilingRoutines.EV_DoCeiling(ALine, lowerAndCrush);
      end;

    73:
      begin
        // Ceiling Crush and Raise
        TCeilingRoutines.EV_DoCeiling(ALine, crushAndRaise);
      end;

    74:
      begin
        // Ceiling Crush Stop
        TCeilingRoutines.EV_CeilingCrushStop(ALine);
      end;

    75:
      begin
        // Close Door
        TDoorRoutines.EV_DoDoor(ALine, close);
      end;

    76:
      begin
        // Close Door 30
        TDoorRoutines.EV_DoDoor(ALine, close30ThenOpen);
      end;

    77:
      begin
        // Fast Ceiling Crush & Raise
        TCeilingRoutines.EV_DoCeiling(ALine, fastCrushAndRaise);
      end;

    79:
      begin
        // Lights Very Dark
        TLightRoutines.EV_LightTurnOn(ALine, 35);
      end;

    80:
      begin
        // Light Turn On - brightest near
        TLightRoutines.EV_LightTurnOn(ALine, 0);
      end;

    81:
      begin
        // Light Turn On 255
        TLightRoutines.EV_LightTurnOn(ALine, 255);
      end;

    82:
      begin
        // Lower Floor To Lowest
        TFloorRoutines.EV_DoFloor(ALine, lowerFloorToLowest);
      end;

    83:
      begin
        // Lower Floor
        TFloorRoutines.EV_DoFloor(ALine, lowerFloor);
      end;

    84:
      begin
        // LowerAndChange
        TFloorRoutines.EV_DoFloor(ALine, lowerAndChange);
      end;

    86:
      begin
        // Open Door
        TDoorRoutines.EV_DoDoor(ALine, open);
      end;

    87:
      begin
        // Perpetual Platform Raise
        TPlatRoutines.EV_DoPlat(ALine, perpetualRaise, 0);
      end;

    88:
      begin
        // PlatDownWaitUp
        TPlatRoutines.EV_DoPlat(ALine, downWaitUpStay, 0);
      end;

    89:
      begin
        // Platform Stop
        TPlatRoutines.EV_StopPlat(ALine);
      end;

    90:
      begin
        // Raise Door
        TDoorRoutines.EV_DoDoor(ALine, normal);
      end;

   100:
      begin
        // Retrigger_Raise_Door_Turbo
        TDoorRoutines.EV_DoDoor(ALine, normal, VDOORSPEED * 3);
      end;

    91:
      begin
        // Raise Floor
        TFloorRoutines.EV_DoFloor(ALine, raiseFloor);
      end;

    92:
      begin
        // Raise Floor 24
        TFloorRoutines.EV_DoFloor(ALine, raiseFloor24);
      end;

    93:
      begin
        // Raise Floor 24 And Change
        TFloorRoutines.EV_DoFloor(ALine, raiseFloor24AndChange);
      end;

    94:
      begin
        // Raise Floor Crush
        TFloorRoutines.EV_DoFloor(ALine, raiseFloorCrush);
      end;

    95:
      begin
        // Raise floor to nearest height
        // and change texture.
        TPlatRoutines.EV_DoPlat(ALine, raiseToNearestAndChange, 0);
      end;

    96:
      begin
        // Raise floor to shortest texture height
        // on either side of lines.
        TFloorRoutines.EV_DoFloor(ALine, raiseToTexture);
      end;

    97:
      begin
        // TELEPORT!
        TTeleportRoutines.EV_Teleport(ALine, ASide, AThing);
      end;

    98:
      begin
        // Lower Floor (TURBO)
        TFloorRoutines.EV_DoFloor(ALine, turboLower);
      end;

  end;
end;

//==============================================================================
//
// P_ShootSpecialLine - IMPACT SPECIALS
// Called when a thing shoots a special line.
//
//==============================================================================
class procedure TSpecRoutines.P_ShootSpecialLine(AThing: Pmobj_t; ALine: Pline_t);
begin
  //  Impacts that other things can activate.
  if not Assigned(AThing.player) then
    case ALine.special of
      46: ; // OPEN DOOR IMPACT
    else
      exit;
    end;

  case ALine.special of
    24:
      begin
        // RAISE FLOOR
        TFloorRoutines.EV_DoFloor(ALine, raiseFloor);
        TSwitchRoutines.P_ChangeSwitchTexture(ALine, false);
      end;

    46:
      begin
        // OPEN DOOR
        TDoorRoutines.EV_DoDoor(ALine, open);
        TSwitchRoutines.P_ChangeSwitchTexture(ALine, true);
      end;

    47:
      begin
        // RAISE FLOOR NEAR AND CHANGE
        TPlatRoutines.EV_DoPlat(ALine, raiseToNearestAndChange, 0);
        TSwitchRoutines.P_ChangeSwitchTexture(ALine, false);
      end;
  end;
end;

//==============================================================================
//
// P_InitLava
//
//==============================================================================
class procedure TSpecRoutines.P_InitLava;
begin
  TDelphiRoutines.memset(@TSpecRulesData.LavaInflictor, 0, SizeOf(mobj_t));
  TSpecRulesData.LavaInflictor._type := Ord(MT_PHOENIXFX2);
  TSpecRulesData.LavaInflictor.flags2 := MF2_FIREDAMAGE or MF2_NODMGTHRUST;
end;

//
// P_PlayerInSpecialSector
// Called every tic frame
//  that the player origin is in a special sector
//
const
  pushTab: array[0..4] of integer = (
    2048 * 5,
    2048 * 10,
    2048 * 25,
    2048 * 30,
    2048 * 35
  );

//==============================================================================
//
// P_PlayerInSpecialSector
//
//==============================================================================
class procedure TSpecRoutines.P_PlayerInSpecialSector(APlayer: Pplayer_t; const ASector: Psector_t; const AHeight: fixed_t);  // JVAL: 3d Floors
begin
  // Falling, not all the way down yet?
  if APlayer.mo.z <> AHeight then
    exit;

  // Ignore all other UDMF line specials:
  // -LIGHT_SEQUENCE_START
  // -LIGHT_SEQUENCE
  // -LIGHT_SEQUENCE_ALT
  // -LIGHTNING_SPECIAL
  // -LIGHTNING_SPECIAL2
  // -STAIR_SECTOR_TYPE
  // -STAIR_SECTOR_TYPE + 1
  if ASector.special > 51 then
    exit;

  // Has hitten ground.
  case ASector.special of
     5:
      begin
        // Damage_LavaWimpy
        if TTickState.LevelTime and 15 = 0 then
          TInteractionRoutines.P_DamageMobj(APlayer.mo, @TSpecRulesData.LavaInflictor, nil, 5);
      end;

     7:
      begin
        // Damage_Sludge
        if TTickState.LevelTime and 31 = 0 then
          TInteractionRoutines.P_DamageMobj(APlayer.mo, nil, nil, 4);
      end;

    16: // Damage_LavaHefty
      begin
        if TTickState.LevelTime and 15 = 0 then
        begin
          TInteractionRoutines.P_DamageMobj(APlayer.mo, @TSpecRulesData.LavaInflictor, nil, 8);
          TMobjBaseRoutines.P_HitFloor(APlayer.mo);
        end;
      end;
     4: // Scroll_EastLavaDamage
      begin
        TPlayerThinkRoutines.P_Thrust(APlayer, 0, 2048 * 28);
        if TTickState.LevelTime and 15 = 0 then
        begin
          TInteractionRoutines.P_DamageMobj(APlayer.mo, @TSpecRulesData.LavaInflictor, nil, 5);
          TMobjBaseRoutines.P_HitFloor(APlayer.mo);
        end;
      end;

     9:
      begin
        // SECRET SECTOR
        APlayer.secretcount := APlayer.secretcount + 1;
        APlayer._message := ShortString(THereticTexts.MSGSECRETSECTOR);
        ASector.special := 0;
      end;

    25, 26, 27, 28, 29: // Scroll_North
      begin
        TPlayerThinkRoutines.P_Thrust(APlayer, ANG90, pushTab[ASector.special - 25]);
      end;

    20, 21, 22, 23, 24: // Scroll_East
      begin
        TPlayerThinkRoutines.P_Thrust(APlayer, 0, pushTab[ASector.special - 20]);
      end;

    30, 31, 32, 33, 34: // Scroll_South
      begin
        TPlayerThinkRoutines.P_Thrust(APlayer, ANG270, pushTab[ASector.special - 30]);
      end;

    35, 36, 37, 38, 39: // Scroll_West
      begin
        TPlayerThinkRoutines.P_Thrust(APlayer, ANG180, pushTab[ASector.special - 35]);
      end;

    40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51:
      begin // Wind specials are handled in (P_mobj):P_XYMovement
      end;

    15: // Friction_Low
      begin // Only used in (P_mobj):P_XYMovement and (P_user):P_Thrust
      end;

  else
    I_Error('P_PlayerInSpecialSector(): unknown special %d', [ASector.special]);
  end;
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
  LAnim: Panim_t;
  LPic: integer;
  LI: integer;
  LJ: integer;
  LLine: Pline_t;
  LButton: Pbutton_t;
begin
  // LEVEL TIMER
  if TSpecRulesData.levelTimer then
  begin
    dec(TSpecRulesData.levelTimeCount);
    if TSpecRulesData.levelTimeCount = 0 then
      TGameRoutines.G_ExitLevel;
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
      99: dec(TSetupBaseRoutines.sides[LLine.sidenum[0]].textureoffset, FRACUNIT);
    // JVAL
    // Added new line specials for scrolling
     142: dec(TSetupBaseRoutines.sides[LLine.sidenum[0]].textureoffset, FRACUNIT);
     143: inc(TSetupBaseRoutines.sides[LLine.sidenum[0]].rowoffset, FRACUNIT);
     144: dec(TSetupBaseRoutines.sides[LLine.sidenum[0]].rowoffset, FRACUNIT);
     145: inc(TSetupBaseRoutines.sides[LLine.sidenum[0]].textureoffset, 2 * FRACUNIT);
     146: dec(TSetupBaseRoutines.sides[LLine.sidenum[0]].textureoffset, 2 * FRACUNIT);
     147: inc(TSetupBaseRoutines.sides[LLine.sidenum[0]].rowoffset, 2 * FRACUNIT);
     148: dec(TSetupBaseRoutines.sides[LLine.sidenum[0]].rowoffset, 2 * FRACUNIT);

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
        TSoundRoutines.S_StartSound(@LButton.soundorg, Ord(sfx_switch));
        TDelphiRoutines.ZeroMemory(LButton, SizeOf(button_t));
      end;

    end;
    inc(LButton);
  end;
end;

//==============================================================================
// EV_DoDonut
//
// Special Stuff that can not be categorized
//
//==============================================================================
class function TSpecRoutines.EV_DoDonut(ALine: Pline_t): integer;
var
  LS1: Psector_t;
  LS2: Psector_t;
  LS3: Psector_t;
  LSecnum: integer;
  LI: integer;
  LFloor: Pfloormove_t;
begin
  result := 0;
  LSecnum := TSpecBaseRoutines.P_FindSectorFromLineTag(ALine, -1);
  while LSecnum >= 0 do
  begin
    LS1 := @TSetupBaseRoutines.sectors[LSecnum];
    LSecnum := TSpecBaseRoutines.P_FindSectorFromLineTag(ALine, LSecnum);

    // ALREADY MOVING?  IF SO, KEEP GOING...
    if Assigned(LS1.specialdata) then
      continue;

    result := 1;
    LS2 := TSpecBaseRoutines.getNextSector(LS1.lines[0], LS1);
    for LI := 0 to LS2.linecount - 1 do
    begin
      if (LS2.lines[LI].flags and ML_TWOSIDED = 0) or
         (LS2.lines[LI].backsector = LS1) then
        continue;
      LS3 := LS2.lines[LI].backsector;
      if not Assigned(LS3) then
        continue;

      //  Spawn rising slime
      LFloor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
      TTickRoutines.P_AddThinker(@LFloor.thinker);
      LS2.specialdata := LFloor;
      LFloor.thinker._function.acp1 := @TFloorRoutines.T_MoveFloor;
      LFloor._type := donutRaise;
      LFloor.crush := false;
      LFloor.direction := 1;
      LFloor.sector := LS2;
      LFloor.speed := FLOORSPEED div 2;
      LFloor.texture := LS3.floorpic;
      LFloor.newspecial := 0;
      LFloor.floordestheight := LS3.floorheight;

      //  Spawn lowering donut-hole
      LFloor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
      TTickRoutines.P_AddThinker(@LFloor.thinker);
      LS1.specialdata := LFloor;
      LFloor.thinker._function.acp1 := @TFloorRoutines.T_MoveFloor;
      LFloor._type := lowerFloor;
      LFloor.crush := false;
      LFloor.direction := -1;
      LFloor.sector := LS1;
      LFloor.speed := FLOORSPEED div 2;
      LFloor.floordestheight := LS3.floorheight;
      break;
    end;
  end;
end;

//==============================================================================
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
  LS: integer;
  LAng: angle_t;
begin
  if TWadRoutines.W_CheckNumForName('texture2') < 0 then
    TGameSession.GameEpisode := 1; // ???

  // See if -TIMER needs to be used.
  TSpecRulesData.levelTimer := false;

  LI := TArgvRoutines.M_CheckParm('-avg');
  if (LI <> 0) and (TGameSession.DeathMatch <> 0) then
  begin
    TSpecRulesData.levelTimer := true;
    TSpecRulesData.levelTimeCount := 20 * 60 * TICRATE;
  end;

  LI := TArgvRoutines.M_CheckParm('-timer');
  if (LI <> 0) and (TGameSession.DeathMatch <> 0) then
  begin
    LTime := TDelphiRoutines.atoi(TArgvRoutines.myargv[LI + 1]) * 60 * TICRATE;
    TSpecRulesData.levelTimer := true;
    TSpecRulesData.levelTimeCount := LTime;
  end;

  //  Init special SECTORs.
  LSector := @TSetupBaseRoutines.sectors[0];
  dec(LSector);
  for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    inc(LSector);
    if LSector.special = 0 then
      continue;

    case LSector.special of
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
        LSector.special := 4;
      end;

     8:
      begin
        // GLOWING LIGHT
        TLightRoutines.P_SpawnGlowingLight(LSector);
      end;

     9:
      begin
        // SECRET SECTOR
        TTickRoutines.P_World.Totals.CountSecret;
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
      48, 99, 142, 143, 144, 145, 146, 147, 148,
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

    // UNUSED: no horizonal sliders.
    //  P_InitSlidingDoorFrames();
  for LI := 0 to TSetupBaseRoutines.numlines - 1 do
    case TSetupBaseRoutines.lines[LI].special of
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
    end;
end;

//==============================================================================
//
// TSpecGameRules.TwoSidedByFlag
//
//==============================================================================
class function TSpecGameRules.TwoSidedByFlag: boolean;
begin
  result := true;
end;

//==============================================================================
//
// TSpecGameRules.NextSectorCompatible
//
//==============================================================================
class function TSpecGameRules.NextSectorCompatible: boolean;
begin
  result := true;
end;

//==============================================================================
//
// TSpecGameRules.HighestFloorStart
//
//==============================================================================
class function TSpecGameRules.HighestFloorStart: fixed_t;
begin
  if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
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
  if TGameRoutines.G_PlayingEngineVersion > VERSION207 then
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
  if TGameRoutines.G_PlayingEngineVersion > VERSION114 then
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
  // Heretic clears every bit: its wind and current specials are above 31
  result := 0;
end;

//==============================================================================
//
// TSpecGameRules.LightingBusy
//
//==============================================================================
class function TSpecGameRules.LightingBusy(ASec: Psector_t): boolean;
begin
  result := Assigned(ASec.specialdata);
end;

//==============================================================================
//
// TSpecGameRules.PlatIsToggle
//
//==============================================================================
class function TSpecGameRules.PlatIsToggle(A_type: plattype_e): boolean;
begin
  // Heretic has no toggle platforms
  result := false;
end;

//==============================================================================
//
// TSpecGameRules.PlatNextSector
//
//==============================================================================
class function TSpecGameRules.PlatNextSector(ALine: Pline_t; var ASecnum: integer): boolean;
begin
  ASecnum := TSpecBaseRoutines.P_FindSectorFromLineTag(ALine, ASecnum);
  result := ASecnum >= 0;
end;

//==============================================================================
//
// TSpecGameRules.PlatSectorBusy
//
//==============================================================================
class function TSpecGameRules.PlatSectorBusy(ASec: Psector_t): boolean;
begin
  result := Assigned(ASec.specialdata);
end;

//==============================================================================
//
// TSpecGameRules.PlatAttach
//
//==============================================================================
class procedure TSpecGameRules.PlatAttach(ASec: Psector_t; APlat: Pplat_t);
begin
  ASec.specialdata := APlat;
end;

//==============================================================================
//
// TSpecGameRules.PlatDetach
//
//==============================================================================
class procedure TSpecGameRules.PlatDetach(ASec: Psector_t);
begin
  ASec.specialdata := nil;
end;
end.
