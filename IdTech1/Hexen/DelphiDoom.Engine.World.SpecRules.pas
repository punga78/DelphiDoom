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

unit DelphiDoom.Engine.World.SpecRules;

{$I Doom32.inc}

interface

uses
  d_delphi,
  m_fixed,
  d_player,
  p_local,
  p_mobj_h,
  p_tick,
  r_defs,
  p_spec_h;

//==============================================================================
//
// P_FindSectorFromTag
//
//==============================================================================
function P_FindSectorFromTag(ATag: integer; AStart: integer): integer;

//==============================================================================
//
// P_FindSectorFromTag2
//
//==============================================================================
function P_FindSectorFromTag2(const ATag: integer; var ASec: integer): integer;

//==============================================================================
//
// P_ExecuteLineSpecial
//
//==============================================================================
function P_ExecuteLineSpecial(ASpecial: integer; AArgs: PByteArray; ALine: Pline_t;

  ASide: integer; AMo: Pmobj_t): boolean;

//==============================================================================
//
// P_FindLine
//
//==============================================================================
function P_FindLine(ALineTag: integer; ASearchPosition: PInteger): Pline_t;

type
  /// <summary>
  ///   What Hexen does differently in the sector utilities of IdTech1\Base\p_spec.pas (issue #185, step 2g)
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
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TSpecRoutines = class sealed // stile-ok: S05 nome storico condiviso con il progetto originale
  public
    //==============================================================================
    //
    // EVH_SectorSoundChange
    //
    //==============================================================================
    /// <summary>
    ///   Sets the sound sequence type of every sector with the tag in args[0] to the type in args[1]; returns whether
    ///   any sector changed
    /// </summary>
    class function EVH_SectorSoundChange(AArgs: PByteArray): boolean; static;
    //==============================================================================
    //
    // CheckedLockedDoor
    //
    //==============================================================================
    /// <summary>
    ///   Tells whether the mobj has the key for the lock number; otherwise shows a locked message and plays the locked
    ///   door sound
    /// </summary>
    class function CheckedLockedDoor(AMo: Pmobj_t; ALock: byte): boolean; static;
    //==============================================================================
    //
    // P_ActivateLine
    //
    //==============================================================================
    /// <summary>
    ///   Activates the special of a line when its activation type matches; monsters may only use cross-missile lines,
    ///   secret lines are unreachable
    /// </summary>
    class function P_ActivateLine(ALine: Pline_t; AMo: Pmobj_t; ASide: integer; AActivationType: integer): boolean; static;
    //==============================================================================
    //
    // P_InitLava
    //
    //==============================================================================
    /// <summary>
    ///   Prepares the lava inflictor mobj (circle flame, fire damage, no thrust) that damages players standing on lava
    /// </summary>
    class procedure P_InitLava; static;

    //==============================================================================
    //
    // EVH_LineSearchForPuzzleItem
    //
    //==============================================================================
    /// <summary>
    ///   Looks for the puzzle item that the line special needs in the player inventory and uses it up; returns whether
    ///   it was found
    /// </summary>
    class function EVH_LineSearchForPuzzleItem(ALine: Pline_t; AArgs: PByteArray; AMo: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // P_PlayerInSpecialSector
    //
    //==============================================================================
    /// <summary>
    ///   Applies the effect of the special sector under the player: secret area counting and the scrolling floors that
    ///   push the player
    /// </summary>
    class procedure P_PlayerInSpecialSector(APlayer: Pplayer_t; const ASector: Psector_t; const AHeight: fixed_t); static;

    //==============================================================================
    //
    // P_PlayerOnSpecialFlat
    //
    //==============================================================================
    /// <summary>Damages a player touching lava every 32 tics and plays the lava sizzle sound</summary>
    class procedure P_PlayerOnSpecialFlat(APlayer: Pplayer_t; AFloorType: integer); static;

    //==============================================================================
    //
    // P_UpdateSpecials
    //
    //==============================================================================
    /// <summary>
    ///   Per-tic update of the specials: counts down the switch buttons, restoring the switch texture, and runs the
    ///   line animations
    /// </summary>
    class procedure P_UpdateSpecials; static;

    //==============================================================================
    //
    // P_SpawnSpecials
    //
    //==============================================================================
    /// <summary>
    ///   Spawns the map specials: the phased lights and light sequences of the sectors, and resets the line special
    ///   count
    /// </summary>
    class procedure P_SpawnSpecials; static;
  end;


implementation

uses
  p_spec,
  a_action,
  xn_strings,
  doomdef,
  doomdata,
  i_system,
  info_h,
  r_ripple,
  g_game,
  p_mapinfo,
  p_setup,
  p_inter,
  DelphiDoom.Engine.World.InterRules,
  DelphiDoom.Engine.World.SwitchRules,
  p_switch,
  udmf_ceilng,
  udmf_plats,
  udmf_lights,
  udmf_doors,
  p_user,
  DelphiDoom.Engine.World.UserRules,
  DelphiDoom.Engine.World.PlayerArtifacts,
  udmf_floor,
  udmf_telept,
  p_acs,
  p_anim,
  p_things,
  po_man,
  p_common,
  tables,
  sb_bar,
  s_sound,
  s_sndseq,
  sounddata;

//==============================================================================
//
// P_InitLava
//
//==============================================================================
class procedure TSpecRoutines.P_InitLava;
begin
  TDelphiRoutines.memset(@TSpecHeaderState.LavaInflictor, 0, SizeOf(mobj_t));
  TSpecHeaderState.LavaInflictor._type := Ord(MT_CIRCLEFLAME);
  TSpecHeaderState.LavaInflictor.flags2 := MF2_FIREDAMAGE or MF2_NODMGTHRUST;
end;

//==============================================================================
//
// P_FindSectorFromTag
//
//==============================================================================
function P_FindSectorFromTag(ATag: integer; AStart: integer): integer;
var
  LI: integer;
begin
  for LI := AStart + 1 to TSetupBaseRoutines.numsectors - 1 do
    if TSetupBaseRoutines.sectors[LI].tag = ATag then
    begin
      result := LI;
      exit;
    end;

  result := -1;
end;

//==============================================================================
//
// P_FindSectorFromTag2
//
//==============================================================================
function P_FindSectorFromTag2(const ATag: integer; var ASec: integer): integer;
begin
  result := P_FindSectorFromTag(ATag, ASec);
  ASec := result;
end;

const
  MAX_TAGGED_LINES = 64;

// PRIVATE DATA DEFINITIONS ------------------------------------------------
type
  taggedlineitem_t = record // stile-ok: S06 nome storico condiviso con il progetto originale
    line: Pline_t;
    lineTag: integer;
  end;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TSpecRulesData = class sealed
  public
    class var
      TaggedLines: array[0..MAX_TAGGED_LINES - 1] of taggedlineitem_t;
      TaggedLineCount: integer;
  end;

//==============================================================================
//
// EVH_SectorSoundChange
//
//==============================================================================
class function TSpecRoutines.EVH_SectorSoundChange(AArgs: PByteArray): boolean;
var
  LSecNum: integer;
begin

  if AArgs[0] = 0 then
  begin
    result := false;
    exit;
  end;

  result := false;
  LSecNum := -1;
  while P_FindSectorFromTag2(AArgs[0], LSecNum) >= 0 do
  begin
    TSetupBaseRoutines.sectors[LSecNum].seqType := seqtype_t(AArgs[1]);
    result := true;
  end;
end;

//==============================================================================
//
// CheckedLockedDoor
//
//==============================================================================
class function TSpecRoutines.CheckedLockedDoor(AMo: Pmobj_t; ALock: byte): boolean;
var
  LLockedBuffer: string;
begin
  if not Assigned(AMo.player) then
  begin
    result := false;
    exit;
  end;

  if ALock = 0 then
  begin
    result := true;
    exit;
  end;

  if Pplayer_t(AMo.player).keys and TDelphiRoutines._SHL(1, ALock - 1) = 0 then
  begin
    TDelphiRoutines.sprintf(LLockedBuffer, 'YOU NEED THE %s', [TGameDefState.TextKeyMessages[ALock - 1]]);
    TInterRoutines.P_SetMessage(AMo.player, LLockedBuffer, true);
    TSoundRoutines.S_StartSound(AMo, Ord(SFX_DOOR_LOCKED));
    result := false;
    exit;
  end;

  result := true;
end;

//==============================================================================
//
// EVH_LineSearchForPuzzleItem
//
//==============================================================================
class function TSpecRoutines.EVH_LineSearchForPuzzleItem(ALine: Pline_t; AArgs: PByteArray; AMo: Pmobj_t): boolean;
var
  LPlayer: Pplayer_t;
  LI: integer;
  LArti: artitype_t;
  L_type: integer;
begin
  if not Assigned(AMo) then
  begin
    result := false;
    exit;
  end;

  LPlayer := AMo.player;
  if not Assigned(LPlayer) then
  begin
    result := false;
    exit;
  end;

  // Search player's inventory for puzzle items
  for LI := 0 to LPlayer.artifactCount - 1 do
  begin
    LArti := artitype_t(LPlayer.inventory[LI]._type);
    L_type := Ord(LArti) - arti_firstpuzzitem;
    if L_type < 0 then
      continue;

    if L_type = ALine.arg1 then
    begin
      // A puzzle item was found for the line
      if TUserRoutines.P_UseArtifact(LPlayer, LArti) then
      begin
        // A puzzle item was found for the line
        TPlayerArtifactRoutines.P_PlayerRemoveArtifact(LPlayer, LI);
        if LPlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
        begin
          if Ord(LArti) < arti_firstpuzzitem then
            TSoundRoutines.S_StartSound(nil, Ord(SFX_ARTIFACT_USE))
          else
            TSoundRoutines.S_StartSound(nil, Ord(SFX_PUZZLE_SUCCESS));
          TStatusBarRoutines.ArtifactFlash := 4;
        end;
        result := true;
        exit;
      end;
    end;
  end;

  result := false;
end;

//
//
// EVENTS
//
// Events are operations triggered by using, crossing, or shooting special lines,
// or by timed thinkers
//
//

//==============================================================================
//
// P_ExecuteLineSpecial
//
//==============================================================================
function P_ExecuteLineSpecial(ASpecial: integer; AArgs: PByteArray; ALine: Pline_t;
  ASide: integer; AMo: Pmobj_t): boolean;
begin
  result := false;

  case ASpecial of

    1: // Poly Start Line
      begin
      end;

    2: // Poly Rotate Left
      begin
        result := TPolyobjRoutines.EVH_RotatePoly(ALine, AArgs, 1, false);
      end;

    3: // Poly Rotate Right
      begin
        result := TPolyobjRoutines.EVH_RotatePoly(ALine, AArgs, -1, false);
      end;

    4: // Poly Move
      begin
        result := TPolyobjRoutines.EVH_MovePoly(ALine, AArgs, false, false);
      end;

    5: // Poly Explicit Line:  Only used in initialization
      begin
      end;

    6: // Poly Move Times 8
      begin
        result := TPolyobjRoutines.EVH_MovePoly(ALine, AArgs, true, false);
      end;

    7: // Poly Door Swing
      begin
        result := TPolyobjRoutines.EVH_OpenPolyDoor(ALine, AArgs, PODOOR_SWING);
      end;

    8: // Poly Door Slide
      begin
        result := TPolyobjRoutines.EVH_OpenPolyDoor(ALine, AArgs, PODOOR_SLIDE);
      end;

    10: // Door Close
      begin
        result := TUdmfDoorRoutines.EVH_DoDoor(ALine, AArgs, DREV_CLOSE);
      end;

    11: // Door Open
      begin
        if AArgs[0] = 0 then
          result := TUdmfDoorRoutines.EVH_VerticalDoor(ALine, AMo)
        else
          result := TUdmfDoorRoutines.EVH_DoDoor(ALine, AArgs, DREV_OPEN);
      end;

    12: // Door Raise
      begin
        if AArgs[0] = 0 then
          result := TUdmfDoorRoutines.EVH_VerticalDoor(ALine, AMo)
        else
          result := TUdmfDoorRoutines.EVH_DoDoor(ALine, AArgs, DREV_NORMAL);
      end;

    13: // Door Locked_Raise
      begin
        if TSpecRoutines.CheckedLockedDoor(AMo, AArgs[3]) then
        begin
          if AArgs[0] = 0 then
            result := TUdmfDoorRoutines.EVH_VerticalDoor(ALine, AMo)
          else
            result := TUdmfDoorRoutines.EVH_DoDoor(ALine, AArgs, DREV_NORMAL);
        end;
      end;

    20: // Floor Lower by Value
      begin
        result := TUdmfFloorRoutines.EVH_DoFloor(ALine, AArgs, FLEV_LOWERFLOORBYVALUE);
      end;

    21: // Floor Lower to Lowest
      begin
        result := TUdmfFloorRoutines.EVH_DoFloor(ALine, AArgs, FLEV_LOWERFLOORTOLOWEST);
      end;

    22: // Floor Lower to Nearest
      begin
        result := TUdmfFloorRoutines.EVH_DoFloor(ALine, AArgs, FLEV_LOWERFLOOR);
      end;

    23: // Floor Raise by Value
      begin
        result := TUdmfFloorRoutines.EVH_DoFloor(ALine, AArgs, FLEV_RAISEFLOORBYVALUE);
      end;

    24: // Floor Raise to Highest
      begin
        result := TUdmfFloorRoutines.EVH_DoFloor(ALine, AArgs, FLEV_RAISEFLOOR);
      end;

    25: // Floor Raise to Nearest
      begin
        result := TUdmfFloorRoutines.EVH_DoFloor(ALine, AArgs, FLEV_RAISEFLOORTONEAREST);
      end;

    26: // Stairs Build Down Normal
      begin
        result := TUdmfFloorRoutines.EVH_BuildStairs(ALine, AArgs, -1, STAIRS_NORMAL);
      end;

    27: // Build Stairs Up Normal
      begin
        result := TUdmfFloorRoutines.EVH_BuildStairs(ALine, AArgs, 1, STAIRS_NORMAL);
      end;

    28: // Floor Raise and Crush
      begin
        result := TUdmfFloorRoutines.EVH_DoFloor(ALine, AArgs, FLEV_RAISEFLOORCRUSH);
      end;

    29: // Build Pillar (no crushing)
      begin
        result := TUdmfFloorRoutines.EVH_BuildPillar(ALine, AArgs, false);
      end;

    30: // Open Pillar
      begin
        result := TUdmfFloorRoutines.EVH_OpenPillar(ALine, AArgs);
      end;

    31: // Stairs Build Down Sync
      begin
        result := TUdmfFloorRoutines.EVH_BuildStairs(ALine, AArgs, -1, STAIRS_SYNC);
      end;

    32: // Build Stairs Up Sync
      begin
        result := TUdmfFloorRoutines.EVH_BuildStairs(ALine, AArgs, 1, STAIRS_SYNC);
      end;

    35: // Raise Floor by Value Times 8
      begin
        result := TUdmfFloorRoutines.EVH_DoFloor(ALine, AArgs, FLEV_RAISEBYVALUETIMES8);
      end;

    36: // Lower Floor by Value Times 8
      begin
        result := TUdmfFloorRoutines.EVH_DoFloor(ALine, AArgs, FLEV_LOWERBYVALUETIMES8);
      end;

    40: // Ceiling Lower by Value
      begin
        result := TUdmfCeilingRoutines.EVH_DoCeiling(ALine, AArgs, CLEV_LOWERBYVALUE);
      end;

    41: // Ceiling Raise by Value
      begin
        result := TUdmfCeilingRoutines.EVH_DoCeiling(ALine, AArgs, CLEV_RAISEBYVALUE);
      end;

    42: // Ceiling Crush and Raise
      begin
        result := TUdmfCeilingRoutines.EVH_DoCeiling(ALine, AArgs, CLEV_CRUSHANDRAISE);
      end;

    43: // Ceiling Lower and Crush
      begin
        result := TUdmfCeilingRoutines.EVH_DoCeiling(ALine, AArgs, CLEV_LOWERANDCRUSH);
      end;

    44: // Ceiling Crush Stop
      begin
        result := TUdmfCeilingRoutines.EVH_CeilingCrushStop(ALine, AArgs);
      end;

    45: // Ceiling Crush Raise and Stay
      begin
        result := TUdmfCeilingRoutines.EVH_DoCeiling(ALine, AArgs, CLEV_CRUSHRAISEANDSTAY);
      end;

    46: // Floor Crush Stop
      begin
        result := TUdmfFloorRoutines.EVH_FloorCrushStop(ALine, AArgs);
      end;

    60: // Plat Perpetual Raise
      begin
        result := TUdmfPlatRoutines.EVH_DoPlat(ALine, AArgs, PLAT_PERPETUALRAISE, 0);
      end;

    61: // Plat Stop
      begin
        TUdmfPlatRoutines.EVH_StopPlat(ALine, AArgs);
      end;

    62: // Plat Down-Wait-Up-Stay
      begin
        result := TUdmfPlatRoutines.EVH_DoPlat(ALine, AArgs, PLAT_DOWNWAITUPSTAY, 0);
      end;

    63: // Plat Down-by-Value*8-Wait-Up-Stay
      begin
        result := TUdmfPlatRoutines.EVH_DoPlat(ALine, AArgs, PLAT_DOWNBYVALUEWAITUPSTAY, 0);
      end;

    64: // Plat Up-Wait-Down-Stay
      begin
        result := TUdmfPlatRoutines.EVH_DoPlat(ALine, AArgs, PLAT_UPWAITDOWNSTAY, 0);
      end;

    65: // Plat Up-by-Value*8-Wait-Down-Stay
      begin
        result := TUdmfPlatRoutines.EVH_DoPlat(ALine, AArgs, PLAT_UPBYVALUEWAITDOWNSTAY, 0);
      end;

    66: // Floor Lower Instant * 8
      begin
        result := TUdmfFloorRoutines.EVH_DoFloor(ALine, AArgs, FLEV_LOWERTIMES8INSTANT);
      end;

    67: // Floor Raise Instant * 8
      begin
        result := TUdmfFloorRoutines.EVH_DoFloor(ALine, AArgs, FLEV_RAISETIMES8INSTANT);
      end;

    68: // Floor Move to Value * 8
      begin
        result := TUdmfFloorRoutines.EVH_DoFloor(ALine, AArgs, FLEV_MOVETOVALUETIMES8);
      end;

    69: // Ceiling Move to Value * 8
      begin
        result := TUdmfCeilingRoutines.EVH_DoCeiling(ALine, AArgs, CLEV_MOVETOVALUETIMES8);
      end;

    70: // Teleport
      begin
        if ASide = 0 then
        begin // Only teleport when crossing the front side of a line
          result := TUdmfTeleportRoutines.EVH_Teleport(AArgs[0], AMo, true);
        end;
      end;

    71: // Teleport, no fog
      begin
        if ASide = 0 then
        begin // Only teleport when crossing the front side of a line
          result := TUdmfTeleportRoutines.EVH_Teleport(AArgs[0], AMo, false);
        end;
      end;

    72: // Thrust Mobj
      begin
        if ASide = 0 then // Only thrust on side 0
        begin
          TCommonMovementActions.P_ThrustMobj(AMo, AArgs[0] * (ANG90 div 64), AArgs[1] * FRACUNIT);
          result := true;
        end;
      end;

    73: // Damage Mobj
      begin
        if AArgs[0] <> 0 then
          TInteractionRoutines.P_DamageMobj(AMo, nil, nil, AArgs[0])
        else  // If arg1 is zero, then guarantee a kill
          TInteractionRoutines.P_DamageMobj(AMo, nil, nil, 10000);
        result := true;
      end;

    74: // Teleport_NewMap
      begin
        if ASide = 0 then
        begin // Only teleport when crossing the front side of a line
          if not ((Assigned(AMo)) and (Assigned(AMo.player)) and (Pplayer_t(AMo.player).playerstate = PST_DEAD)) then // Players must be alive to teleport
          begin
            if TMapInfoRoutines.P_GetMapCluster(AArgs[0]) = 0 then
            begin
              TInterRoutines.P_SetMessage(AMo.player, THexenTexts.GACCESSDENIEDDEMO);
              result := false;
            end
            else
            begin
              TGameRoutines.G_Completed(AArgs[0], AArgs[1]);
              result := true;
            end;
          end;
        end;
      end;

    75: // Teleport_EndGame
      begin
        if ASide = 0 then
        begin // Only teleport when crossing the front side of a line
          if not ((Assigned(AMo)) and (Assigned(AMo.player)) and (Pplayer_t(AMo.player).playerstate = PST_DEAD)) then // Players must be alive to teleport
          begin
            result := true;
            if TGameSession.DeathMatch <> 0 then
            begin // Winning in deathmatch just goes back to map 1
              TGameRoutines.G_Completed(1, 0);
            end
            else
            begin // Passing -1, -1 to G_Completed starts the Finale
              TGameRoutines.G_Completed(-1, -1);
            end;
          end;
        end;
      end;

    80: // ACS_Execute
      begin
        result := TAcsScriptRoutines.P_StartACS(AArgs[0], AArgs[1], @AArgs[2], AMo, ALine, ASide);
      end;

    81: // ACS_Suspend
      begin
        result := TAcsScriptRoutines.P_SuspendACS(AArgs[0], AArgs[1]);
      end;

    82: // ACS_Terminate
      begin
        result := TAcsScriptRoutines.P_TerminateACS(AArgs[0], AArgs[1]);
      end;

    83: // ACS_LockedExecute
      begin
        result := TAcsScriptRoutines.P_StartLockedACS(ALine, AArgs, AMo, ASide);
      end;

    90: // Poly Rotate Left Override
      begin
        result := TPolyobjRoutines.EVH_RotatePoly(ALine, AArgs, 1, true);
      end;

    91: // Poly Rotate Right Override
      begin
        result := TPolyobjRoutines.EVH_RotatePoly(ALine, AArgs, -1, true);
      end;

    92: // Poly Move Override
      begin
        result := TPolyobjRoutines.EVH_MovePoly(ALine, AArgs, false, true);
      end;

    93: // Poly Move Times 8 Override
      begin
        result := TPolyobjRoutines.EVH_MovePoly(ALine, AArgs, true, true);
      end;

    94: // Build Pillar Crush
      begin
        result := TUdmfFloorRoutines.EVH_BuildPillar(ALine, AArgs, true);
      end;

    95: // Lower Floor and Ceiling
      begin
        result := TUdmfFloorRoutines.EVH_DoFloorAndCeiling(ALine, AArgs, false);
      end;

    96: // Raise Floor and Ceiling
      begin
        result := TUdmfFloorRoutines.EVH_DoFloorAndCeiling(ALine, AArgs, true);
      end;

    109: // Force Lightning
      begin
        result := true;
        THexenAnimationRoutines.P_ForceLightning;
      end;

    110: // Light Raise by Value
      begin
        result := TUdmfLightRoutines.EVH_SpawnLight(ALine, AArgs, LITE_RAISEBYVALUE);
      end;

    111: // Light Lower by Value
      begin
        result := TUdmfLightRoutines.EVH_SpawnLight(ALine, AArgs, LITE_LOWERBYVALUE);
      end;

    112: // Light Change to Value
      begin
        result := TUdmfLightRoutines.EVH_SpawnLight(ALine, AArgs, LITE_CHANGETOVALUE);
      end;

    113: // Light Fade
      begin
        result := TUdmfLightRoutines.EVH_SpawnLight(ALine, AArgs, LITE_FADE);
      end;

    114: // Light Glow
      begin
        result := TUdmfLightRoutines.EVH_SpawnLight(ALine, AArgs, LITE_GLOW);
      end;

    115: // Light Flicker
      begin
        result := TUdmfLightRoutines.EVH_SpawnLight(ALine, AArgs, LITE_FLICKER);
      end;

    116: // Light Strobe
      begin
        result := TUdmfLightRoutines.EVH_SpawnLight(ALine, AArgs, LITE_STROBE);
      end;

    120: // Quake Tremor
      begin
        result := THexenActions.A_LocalQuake(AArgs, AMo);
      end;

    129: // UsePuzzleItem
      begin
        result := TSpecRoutines.EVH_LineSearchForPuzzleItem(ALine, AArgs, AMo);
      end;

    130: // Thing_Activate
      begin
        result := THexenThingRoutines.EVH_ThingActivate(AArgs[0]);
      end;

    131: // Thing_Deactivate
      begin
        result := THexenThingRoutines.EVH_ThingDeactivate(AArgs[0]);
      end;

    132: // Thing_Remove
      begin
        result := THexenThingRoutines.EVH_ThingRemove(AArgs[0]);
      end;

    133: // Thing_Destroy
      begin
        result := THexenThingRoutines.EVH_ThingDestroy(AArgs[0]);
      end;

    134: // Thing_Projectile
      begin
        result := THexenThingRoutines.EVH_ThingProjectile(AArgs, false);
      end;

    135: // Thing_Spawn
      begin
        result := THexenThingRoutines.EVH_ThingSpawn(AArgs, true);
      end;

    136: // Thing_ProjectileGravity
      begin
        result := THexenThingRoutines.EVH_ThingProjectile(AArgs, true);
      end;

    137: // Thing_SpawnNoFog
      begin
        result := THexenThingRoutines.EVH_ThingSpawn(AArgs, false);
      end;

    138: // Floor_Waggle
      begin
        result := TUdmfFloorRoutines.EVH_StartFloorWaggle(AArgs[0], AArgs[1], AArgs[2], AArgs[3], AArgs[4]);
      end;

    140: // Sector_SoundChange
      begin
        result := TSpecRoutines.EVH_SectorSoundChange(AArgs);
      end;

    // Line specials only processed during level initialization
    // 100: Scroll_Texture_Left
    // 101: Scroll_Texture_Right
    // 102: Scroll_Texture_Up
    // 103: Scroll_Texture_Down
    // 121: Line_SetIdentification

    // Inert Line specials
  end;
end;

//==============================================================================
//
// P_ActivateLine
//
//==============================================================================
class function TSpecRoutines.P_ActivateLine(ALine: Pline_t; AMo: Pmobj_t; ASide: integer; AActivationType: integer): boolean;
var
  LLineActivation: integer;
  LDorepeat: boolean;
  LButtonSuccess: boolean;
begin
  LLineActivation := TDelphiRoutines._SHR(ALine.flags and ML_SPAC_MASK, ML_SPAC_SHIFT);
  if LLineActivation <> AActivationType then
  begin
    result := false;
    exit;
  end;

  if (not Assigned(AMo.player)) and (AMo.flags and MF_MISSILE = 0) then
  begin

    if LLineActivation <> SPAC_MCROSS then
    begin // currently, monsters can only activate the MCROSS activation type
       result := false;
       exit;
    end;

    if ALine.flags and ML_SECRET <> 0 then
    begin
      result := false;  // never open secret doors
      exit;
    end;

  end;

  LDorepeat := ALine.flags and ML_REPEAT_SPECIAL <> 0;
  LButtonSuccess := P_ExecuteLineSpecial(ALine.special, @ALine.arg1, ALine, ASide, AMo);

  if not LDorepeat and LButtonSuccess then
  begin // clear the special on non-retriggerable lines
    ALine.special := 0;
  end;

  if ((LLineActivation = SPAC_USE) or (LLineActivation = SPAC_IMPACT)) and LButtonSuccess then
    TSwitchRoutines.P_ChangeSwitchTexture(ALine, LDorepeat);

  result := true;
end;

//----------------------------------------------------------------------------
//
// PROC P_PlayerInSpecialSector
//
// Called every tic frame that the player origin is in a special sector.
//
//----------------------------------------------------------------------------

const
  pushTab: array[0..2] of integer = (
     5 * 2048,
    10 * 2048,
    25 * 2048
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

  case ASector.special of
    9: // SecretArea
      begin
        inc(APlayer.secretcount);
        APlayer._message := ShortString(THexenTexts.MSGSECRETSECTOR);
        ASector.special := 0;
      end;

    201, 202, 203: // Scroll_North_xxx
      begin
        TPlayerThinkRoutines.P_Thrust(APlayer, ANG90, pushTab[ASector.special - 201]);
      end;

    204, 205, 206: // Scroll_East_xxx
      begin
        TPlayerThinkRoutines.P_Thrust(APlayer, 0, pushTab[ASector.special - 204]);
      end;

    207, 208, 209: // Scroll_South_xxx
      begin
        TPlayerThinkRoutines.P_Thrust(APlayer, ANG270, pushTab[ASector.special - 207]);
      end;

    210, 211, 212: // Scroll_West_xxx
      begin
        TPlayerThinkRoutines.P_Thrust(APlayer, ANG180, pushTab[ASector.special - 210]);
      end;

    213, 214, 215: // Scroll_NorthWest_xxx
      begin
        TPlayerThinkRoutines.P_Thrust(APlayer, ANG90 + ANG45, pushTab[ASector.special - 213]);
      end;

    216, 217, 218: // Scroll_NorthEast_xxx
      begin
        TPlayerThinkRoutines.P_Thrust(APlayer, ANG45, pushTab[ASector.special - 216]);
      end;

    219, 220, 221: // Scroll_SouthEast_xxx
      begin
        TPlayerThinkRoutines.P_Thrust(APlayer, ANG270 + ANG45, pushTab[ASector.special - 219]);
      end;

    222, 223, 224: // Scroll_SouthWest_xxx
      begin
        TPlayerThinkRoutines.P_Thrust(APlayer, ANG180 + ANG45, pushTab[ASector.special - 222]);
      end;

    40, 41, 42, 43, 44, 45,
    46, 47, 48, 49, 50, 51:
      // Wind specials are handled in (P_mobj):P_XYMovement
      begin
      end;

    26: ;// Stairs_Special1
    27: ;// Stairs_Special2
      // Used in (P_floor):ProcessStairSector

    198: ; // Lightning Special
    199: ; // Lightning Flash special
    200: ; // Sky2
      // Used in (R_plane):R_Drawplanes
    else
      I_Error('P_PlayerInSpecialSector(): unknown special %d', [ASector.special]);
  end;
end;

//==============================================================================
//
// P_PlayerOnSpecialFlat
//
//==============================================================================
class procedure TSpecRoutines.P_PlayerOnSpecialFlat(APlayer: Pplayer_t; AFloorType: integer);
begin
  if APlayer.mo.z <> APlayer.mo.floorz then
  begin // Player is not touching the floor
    exit;
  end;

  if AFloorType = FLOOR_LAVA then
  begin
    if TTickState.LevelTime and 31 = 0 then
    begin
      TInteractionRoutines.P_DamageMobj(APlayer.mo, @TSpecHeaderState.LavaInflictor, nil, 10);
      TSoundRoutines.S_StartSound(APlayer.mo, Ord(SFX_LAVA_SIZZLE));
    end;
  end;

end;

//----------------------------------------------------------------------------
//
// PROC P_UpdateSpecials
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TSpecRoutines.P_UpdateSpecials;
var
  LI: integer;
begin
  // Handle buttons
  for LI := 0 to MAXBUTTONS - 1 do
  begin
    if TButtonRoutines.buttonlist[LI].btimer > 0 then
    begin
      dec(TButtonRoutines.buttonlist[LI].btimer);
      if TButtonRoutines.buttonlist[LI].btimer = 0 then
      begin
        case TButtonRoutines.buttonlist[LI].where of
          SWTCH_TOP:
            TSetupBaseRoutines.sides[TButtonRoutines.buttonlist[LI].line.sidenum[0]].toptexture := TButtonRoutines.buttonlist[LI].btexture;

          SWTCH_MIDDLE:
            TSetupBaseRoutines.sides[TButtonRoutines.buttonlist[LI].line.sidenum[0]].midtexture := TButtonRoutines.buttonlist[LI].btexture;

          SWTCH_BOTTOM:
            TSetupBaseRoutines.sides[TButtonRoutines.buttonlist[LI].line.sidenum[0]].bottomtexture := TButtonRoutines.buttonlist[LI].btexture;

        end;
        //S_StartSound((mobj_t *)&buttonlist[i].soundorg, sfx_switch);
        TDelphiRoutines.memset(@TButtonRoutines.buttonlist[LI], 0, SizeOf(button_t));
      end;
    end;
  end;

  TRendererRipple.curripple := @TRendererRipple.r_defripple[TTickState.LevelTime and 31];

end;

//==============================================================================
//
// P_SpawnSpecials
//
// After the map has been loaded, scan for specials that
// spawn thinkers
//
//==============================================================================
class procedure TSpecRoutines.P_SpawnSpecials;
var
  LSector: Psector_t;
  LI: integer;
  LS: integer;
begin
  //
  //      Init special SECTORs
  //
  for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    LSector := @TSetupBaseRoutines.sectors[LI];
    if LSector.special = 0 then
      continue;

    case LSector.special of
      1: // Phased light
         // Hardcoded base, use sector.lightlevel as the index
        TUdmfLightRoutines.P_SpawnPhasedLight(LSector, 80, -1);

      2: // Phased light sequence start
        TUdmfLightRoutines.P_SpawnLightSequence(LSector, 1);
      // Specials 3 & 4 are used by the phased light sequences

    end;

  end;

  //
  //      Init line EFFECTs
  //
  THexenAnimationRoutines.numlinespecials := 0;
  TSpecRulesData.TaggedLineCount := 0;
  for LI := 0 to TSetupBaseRoutines.numlines - 1 do
  begin
    case TSetupBaseRoutines.lines[LI].special of
      100, // Scroll_Texture_Left
      101, // Scroll_Texture_Right
      102, // Scroll_Texture_Up
      103: // Scroll_Texture_Down
        begin
          if THexenAnimationRoutines.numlinespecials < MAXLINEANIMS then
          begin
            THexenAnimationRoutines.linespeciallist[THexenAnimationRoutines.numlinespecials] := @TSetupBaseRoutines.lines[LI];
            inc(THexenAnimationRoutines.numlinespecials);
          end;
        end;
      121: // Line_SetIdentification
        begin
          if TSetupBaseRoutines.lines[LI].arg1 <> 0 then
          begin
            if TSpecRulesData.TaggedLineCount = MAX_TAGGED_LINES then
              I_Error('P_SpawnSpecials(): MAX_TAGGED_LINES (%d) exceeded.', [MAX_TAGGED_LINES]);
            TSpecRulesData.TaggedLines[TSpecRulesData.TaggedLineCount].line := @TSetupBaseRoutines.lines[LI];
            TSpecRulesData.TaggedLines[TSpecRulesData.TaggedLineCount].lineTag := TSetupBaseRoutines.lines[LI].arg1;
            inc(TSpecRulesData.TaggedLineCount);
          end;
          TSetupBaseRoutines.lines[LI].special := 0;
        end;
    end;
  end;

  //
  //      Init other misc stuff
  //
  TTickRoutines.P_World.ActiveCeilings.Clear;
  TTickRoutines.P_World.UdmfCeilings.Clear;
  TTickRoutines.P_World.ActivePlats.Clear;
  TTickRoutines.P_World.UdmfPlats.Clear;

  for LI := 0 to MAXBUTTONS - 1 do
    TDelphiRoutines.memset(@TButtonRoutines.buttonlist[LI], 0, SizeOf(button_t));

  // Initialize flat and texture animations
  THexenAnimationRoutines.P_InitFTAnims;

  for LI := 0 to TSetupBaseRoutines.numlines - 1 do
    case TSetupBaseRoutines.lines[LI].special of
      // JVAL: Slip while descenting a sloped sector
      251:
        begin
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[LI], LS) >= 0 do
            TSetupBaseRoutines.sectors[LS].flags := TSetupBaseRoutines.sectors[LS].flags or SF_SLIPSLOPEDESCENT;
        end;
      // JVAL: Ladder
      254:
        begin
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[LI], LS) >= 0 do
            TSetupBaseRoutines.sectors[LS].flags := TSetupBaseRoutines.sectors[LS].flags or SF_LADDER;
        end;
      // JVAL: ripple effect to tagged sectors floor/Ceiling
      255:
        begin
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[LI], LS) >= 0 do
          begin
            if TSetupBaseRoutines.lines[LI].arg2 <> 0 then
              TSetupBaseRoutines.sectors[LS].renderflags := TSetupBaseRoutines.sectors[LS].renderflags or SRF_RIPPLE_FLOOR;
            if TSetupBaseRoutines.lines[LI].arg3 <> 0 then
              TSetupBaseRoutines.sectors[LS].renderflags := TSetupBaseRoutines.sectors[LS].renderflags or SRF_RIPPLE_CEILING;
          end;
        end;
    end;
end;

//==============================================================================
//
// P_FindLine
//
//==============================================================================
function P_FindLine(ALineTag: integer; ASearchPosition: PInteger): Pline_t;
var
  LI: integer;
begin
  for LI := ASearchPosition^ + 1 to TSpecRulesData.TaggedLineCount - 1 do
  begin
    if TSpecRulesData.TaggedLines[LI].lineTag = ALineTag then
    begin
      ASearchPosition^ := LI;
      result := TSpecRulesData.TaggedLines[LI].line;
      exit;
    end;
  end;
  ASearchPosition^ := -1;
  result := nil;
end;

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
  result := MAXINT;
end;

//==============================================================================
//
// TSpecGameRules.HighestCeilingStart
//
//==============================================================================
class function TSpecGameRules.HighestCeilingStart: fixed_t;
begin
  if TGameRoutines.G_PlayingEngineVersion > VERSION141 then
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
  result := ALine.arg1;
end;
end.
