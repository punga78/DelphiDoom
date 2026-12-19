{******************************************************************************}
{                                                                              }
{  DelphiDoom: Radix game - the actions of the levels                          }
{  Copyright (C) 1995 by Epic MegaGames, Inc.                                  }
{  Copyright (C) 2004-2024 by Jim Valavanis (original DelphiDoom, Rad-X)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of radix_actions.pas of Rad-X (the 44 kinds of action of RADIX.DAT)    }
{  and of the case of RX_RunAction of radix_logic.pas, on the engine of today. }
{                                                                              }
{  As in Rad-X an action keeps its own state in its parameters, after the ones }
{  of RADIX.DAT (the fields under "RTL" of every record: they are zero in the  }
{  lump). The records are packed and have the layout of RADIX.DAT.             }
{                                                                              }
{  Differences from Rad-X: the fields that Rad-X added to line_t, sector_t,    }
{  player_t and mobj_t are in radixwallinfo/radixsectorinfo (radix_map_extra), }
{  radixlevelplayers (radix_logic), radixplayers (radix_playerstate) and in    }
{  the tid of the mobj (the number of a thing of RADIX.DAT, set when the map   }
{  things are spawned); a wall, a sector, a trigger or a bitmap that the level }
{  does not have is skipped instead of being read out of the arrays; a delay   }
{  of zero tics does not divide by zero; the sounds are not "full volume" and  }
{  the explosions of the massive explosions are not silenced (MF3_EX_NOSOUND   }
{  is not in the engine)                                                       }
{                                                                              }
{******************************************************************************}

unit radix_actions;

{$I Doom32.inc}

interface

uses
  tables,
  m_fixed,
  r_defs,
  d_delphi,
  radix_logic;

type
  radixmissilewall_t = packed record  // stile-ok: S06 historic name of the record
    wall_number: smallint;
    //RTL
    initialized: boolean;
    mobjid: Cardinal;
    linelength: integer;
    baseangle: angle_t;
    nextticfire: integer;
    destheight: fixed_t;  // only the floor and the ceiling walls (24, 25)
  end;
  radixmissilewall_p = ^radixmissilewall_t;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic records of the unit
  TRadixActionsRoutines = class sealed
  strict private
    class function RA_ValidSector(const ASecid: integer): boolean; static;
    class function RA_LineSides(const ALineid: integer; out AS1, AS2: Pside_t): boolean; static;
    class function RA_WallTexture(const ABitmap: integer): integer; static;
    class function RA_FlatTexture(const ABitmap: integer): integer; static;
    class procedure RA_Sound(const AX, AY: fixed_t; const ARadix_snd: integer); static;
    class function RA_SoundRepeat(const ARadix_snd: integer): integer; static;
    class function RA_RandomInRange(const AL, AH: integer): integer; static;
    class function RA_PlayerBlocksSurface(const ASec: Psector_t; const AFl, ACl: fixed_t): boolean; static;
    class function RA_RadixThingAlive(const AIds: PIntegerArray; const ANumids: integer): boolean; static;
    class procedure RA_ScrollingWall(const AAction: Pradixaction_t); static;
    class procedure RA_MovingSurface(const AAction: Pradixaction_t); static;
    class procedure RA_SwitchWallBitmap(const AAction: Pradixaction_t); static;
    class procedure RA_SwitchSecBitmap(const AAction: Pradixaction_t); static;
    class procedure RA_ToggleWallBitmap(const AAction: Pradixaction_t); static;
    class procedure RA_ToggleSecBitmap(const AAction: Pradixaction_t); static;
    class procedure RA_CircleBitmap(const AAction: Pradixaction_t); static;
    class procedure RA_LightFlicker(const AAction: Pradixaction_t); static;
    class procedure RA_LightsOff(const AAction: Pradixaction_t); static;
    class procedure RA_LightsOn(const AAction: Pradixaction_t); static;
    class procedure RA_LightOscilate(const AAction: Pradixaction_t); static;
    class procedure RA_PlaneTeleport(const AAction: Pradixaction_t); static;
    class procedure RA_PlaneTranspo(const AAction: Pradixaction_t); static;
    class procedure RA_NewMovingSurface(const AAction: Pradixaction_t); static;
    class procedure RA_PlaySound(const AAction: Pradixaction_t); static;
    class procedure RA_RandLightsFlicker(const AAction: Pradixaction_t); static;
    class procedure RA_EndOfLevel(const AAction: Pradixaction_t); static;
    class procedure RA_SpriteTriggerActivate(const AAction: Pradixaction_t); static;
    class procedure RA_SectorBasedGravity(const AAction: Pradixaction_t); static;
    class procedure RA_DeactivateTrigger(const AAction: Pradixaction_t); static;
    class procedure RA_ActivateTrigger(const AAction: Pradixaction_t); static;
    class procedure RA_SwapDeadWallTexture(var ATexture: smallint); static;
    class procedure RA_InitMissileWall(const AParms: radixmissilewall_p; const ALi: Pline_t); static;
    class procedure RA_FireWallMissile(const AParms: radixmissilewall_p; const ALi: Pline_t;
      const AZ1, AZ2: fixed_t; const AZlen: integer; const ASeeker: boolean); static;
    class procedure RA_DoCompleteMissileWall(const AAction: Pradixaction_t; const ASeeker: boolean); static;
    class procedure RA_CompleteMissileWall(const AAction: Pradixaction_t); static;
    class procedure RA_SeekCompleteMissileWall(const AAction: Pradixaction_t); static;
    class procedure RA_FloorMissileWall(const AAction: Pradixaction_t); static;
    class procedure RA_CeilingMissileWall(const AAction: Pradixaction_t); static;
    class procedure RA_ScannerJam(const AAction: Pradixaction_t); static;
    class procedure RA_MessageSound(const AMsgid: integer; var ANextsoundtime: integer); static;
    class procedure RA_PrintMessage(const AAction: Pradixaction_t); static;
    class procedure RA_BigSpriteTrig(const AAction: Pradixaction_t); static;
    class procedure RA_SpawnExplosions(const AX1, AY1, AZ1: fixed_t; const ARadious_one_third: integer;
      const ACnt: integer; out AX, AY, AZ: fixed_t); static;
    class procedure RA_MassiveExplosion(const AAction: Pradixaction_t); static;
    class procedure RA_WallDeadCheck(const AAction: Pradixaction_t); static;
    class procedure RA_SecondaryObjective(const AAction: Pradixaction_t); static;
    class procedure RA_LightMovement(const AAction: Pradixaction_t); static;
    class procedure RA_MultLightOscilate(const AAction: Pradixaction_t); static;
    class procedure RA_MultRandLightsFlicker(const AAction: Pradixaction_t); static;
    class procedure RA_KillRatio(const AAction: Pradixaction_t); static;
    class procedure RA_HurtPlayerExplosion(const AAction: Pradixaction_t); static;
    class procedure RA_SwitchShadeType(const AAction: Pradixaction_t); static;
    class procedure RA_SixLightMovement(const AAction: Pradixaction_t); static;
    class procedure RA_SurfacePowerUp(const AAction: Pradixaction_t); static;
    class procedure RA_SecretSprite(const AAction: Pradixaction_t); static;
    class procedure RA_BossEyeHandler(const AAction: Pradixaction_t); static;
    class procedure RA_VertExplosion(const AAction: Pradixaction_t); static;
    class procedure RA_ChangeFloorOffsets(const AAction: Pradixaction_t); static;
    class procedure RA_MassiveLightMovement(const AAction: Pradixaction_t); static;

  public
    /// <summary>Runs an action for one tic, by its kind (action_type)</summary>
    class procedure RX_RunAction(const AAction: Pradixaction_t); static;
  end;

implementation

uses
  doomdef,
  d_player,
  d_think,
  g_game,
  m_rnd,
  p_inter,
  p_map,
  p_mobj_h,
  p_mobj,
  p_tick,
  p_setup,
  p_genlin,
  p_user,
  info_common,
  r_data,
  r_main,
  s_sound,
  w_wad,
  radix_codepointers,
  radix_map_extra,
  radix_playerstate,
  radix_teleport,
  radix_walls,
  radix_pilotsound,
  DelphiDoom.Radix.LevelLogic.Types,
  DelphiDoom.Radix.Action.Rules,
  DelphiDoom.Radix.Messages,
  DelphiDoom.Radix.Pilot.Rules,
  DelphiDoom.Radix.Thing.Spawn;

const
  RX_WALL_PREFIX = 'RDXW';
  RX_FLAT_PREFIX = 'RDXF';
  // the wall of a missile wall that is alive and the one of a dead one
  RX_MISSILEWALL_BITMAP = '0064';
  RX_DEADMISSILEWALL_BITMAP = '0083';
  ACTION_INITIALIZED = $FFFFDDDD;
  TELEPORTZOOM = 15 * FRACUNIT;
  PLAYERMAXSHIELD = 200;

//==============================================================================
//
// RA_ValidSector
//
//==============================================================================
class function TRadixActionsRoutines.RA_ValidSector(const ASecid: integer): boolean;
begin
  result := (ASecid >= 0) and (ASecid < TSetupBaseRoutines.numsectors);
end;

//==============================================================================
//
// RA_LineSides
// The two sides of a wall (nil for the side that is not there); false for a
// wall that the level does not have
//
//==============================================================================
class function TRadixActionsRoutines.RA_LineSides(const ALineid: integer; out AS1, AS2: Pside_t): boolean;
var
  LLi: Pline_t;
begin
  AS1 := nil;
  AS2 := nil;
  result := TRadixWallsRoutines.RX_ValidLine(ALineid);
  if not result then
    exit;
  LLi := @TSetupBaseRoutines.lines[ALineid];
  if LLi.sidenum[0] >= 0 then
    AS1 := @TSetupBaseRoutines.sides[LLi.sidenum[0]];
  if LLi.sidenum[1] >= 0 then
    AS2 := @TSetupBaseRoutines.sides[LLi.sidenum[1]];
end;

//==============================================================================
//
// RA_WallTexture
// The texture of a wall bitmap of RADIX.DAT; -1 when it is not there
//
//==============================================================================
class function TRadixActionsRoutines.RA_WallTexture(const ABitmap: integer): integer;
begin
  result := TRendererData.R_CheckTextureNumForName(RX_WALL_PREFIX + TDelphiRoutines.IntToStrZfill(4, ABitmap + 1));
end;

//==============================================================================
//
// RA_FlatTexture
// The flat of a bitmap of RADIX.DAT; -1 when it is not there
//
//==============================================================================
class function TRadixActionsRoutines.RA_FlatTexture(const ABitmap: integer): integer;
var
  LName: string;
begin
  LName := RX_FLAT_PREFIX + TDelphiRoutines.IntToStrZfill(4, ABitmap + 1);
  if TWadRoutines.W_CheckNumForName(LName) < 0 then
    result := -1
  else
    result := TRendererData.R_FlatNumForName(LName);
end;

//==============================================================================
//
// RA_Sound
// A sound of RADIX.DAT at a place of the map
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_Sound(const AX, AY: fixed_t; const ARadix_snd: integer);
var
  LName: string;
begin
  LName := TRadixLogicRoutines.RX_SoundName(ARadix_snd);
  if LName <> '' then
    TRadixCodePointersRoutines.RX_AmbientSound(AX, AY, LName);
end;

//==============================================================================
//
// RA_SoundRepeat
// The tics before a sound that repeats is played again
//
//==============================================================================
class function TRadixActionsRoutines.RA_SoundRepeat(const ARadix_snd: integer): integer;
begin
  result := TRadixLogicRoutines.RX_SoundDuration(ARadix_snd);
  if result < 0 then
    result := TRadixActionRules.UNKNOWN_SOUND_REPEAT; // JVAL: 10 seconds to replay sound
end;

//==============================================================================
//
// RA_RandomInRange
// P_RandomInRange of Rad-X
//
//==============================================================================
class function TRadixActionsRoutines.RA_RandomInRange(const AL, AH: integer): integer;
begin
  result := AL + round((AH - AL) / 255 * TEngineRandomRoutines.P_Random);
end;

//==============================================================================
//
// RA_PlayerBlocksSurface
// True when a craft is in the sector and would not fit between fl and cl
//
//==============================================================================
class function TRadixActionsRoutines.RA_PlayerBlocksSurface(const ASec: Psector_t; const AFl, ACl: fixed_t): boolean;
var
  LIndex: integer;
  LMo: Pmobj_t;
begin
  for LIndex := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LIndex] then
    begin
      LMo := TGameSession.Players[LIndex].mo;
      if not Assigned(LMo) then
        continue;
      if ACl - AFl <= LMo.height then
        if (Psubsector_t(LMo.subsector).sector = ASec) or
           (TRendererMain.R_PointInSubsector(LMo.x - LMo.radius, LMo.y - LMo.radius).sector = ASec) or
           (TRendererMain.R_PointInSubsector(LMo.x + LMo.radius, LMo.y - LMo.radius).sector = ASec) or
           (TRendererMain.R_PointInSubsector(LMo.x + LMo.radius, LMo.y + LMo.radius).sector = ASec) or
           (TRendererMain.R_PointInSubsector(LMo.x - LMo.radius, LMo.y + LMo.radius).sector = ASec) then
        begin
          result := true;
          exit;
        end;
    end;
  result := false;
end;

//==============================================================================
//
// RA_RadixThingAlive
// True when an enemy that the map of RADIX.DAT names with one of the numbers
// (a negative number names none) is still alive
//
//==============================================================================
class function TRadixActionsRoutines.RA_RadixThingAlive(const AIds: PIntegerArray; const ANumids: integer): boolean;
var
  LThink: Pthinker_t;
  LMo: Pmobj_t;
  LIndex: integer;
  LAny: boolean;
begin
  result := false;

  LAny := false;
  for LIndex := 0 to ANumids - 1 do
    if AIds[LIndex] >= 0 then
      LAny := true;
  if not LAny then
    exit;

  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LThink);
      if (LMo.tid <> TRadixThingSpawnRules.NO_THING_ID) and (not Assigned(LMo.player)) then
        if (LMo.flags and MF_SHOOTABLE <> 0) and (LMo.health > 0) then
          for LIndex := 0 to ANumids - 1 do
            if (AIds[LIndex] >= 0) and (TRadixThingSpawnRules.ThingId(AIds[LIndex]) = LMo.tid) then
            begin
              result := true;
              exit;
            end;
    end;
    LThink := LThink.next;
  end;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 0
type
  radixscrollingwall_t = packed record  // stile-ok: S06 historic name of the record
    wall_number: smallint;
    direction: byte; // Only 0 (right) in radix.dat - Extended to left, up & down
    speed: byte;
  end;
  radixscrollingwall_p = ^radixscrollingwall_t;

//==============================================================================
//
// RA_ScrollingWall
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_ScrollingWall(const AAction: Pradixaction_t);
var
  LParms: radixscrollingwall_p;
  LS1, LS2: Pside_t;
  LDx: fixed_t;
begin
  LParms := radixscrollingwall_p(@AAction.params);

  LDx := LParms.speed * FRACUNIT;
  if LDx = 0 then
    exit; // No scroll

  if not RA_LineSides(LParms.wall_number, LS1, LS2) then
    exit;

  // JVAL: 20200307 - Set interpolate flag
  TRadixMapExtraRoutines.radixwallinfo[LParms.wall_number].Flags := TRadixMapExtraRoutines.radixwallinfo[LParms.wall_number].Flags or RWF_FORCEINTERPOLATE;

  case LParms.direction of
    0:  // Only 0 in radix.dat v2 remix (right)
      begin
        if Assigned(LS1) then
          LS1.textureoffset := LS1.textureoffset - LDx;
        if Assigned(LS2) then
          LS2.textureoffset := LS2.textureoffset - LDx;
      end;
    // JVAL: 20200307 - Let's extend the direction field
    //   1 -> scroll left
    //   2 -> scroll up
    //   3 -> scroll down
    1, 255:  // left
      begin
        if Assigned(LS1) then
          LS1.textureoffset := LS1.textureoffset + LDx;
        if Assigned(LS2) then
          LS2.textureoffset := LS2.textureoffset + LDx;
      end;
    2:  // up
      begin
        if Assigned(LS1) then
          LS1.rowoffset := LS1.rowoffset + LDx;
        if Assigned(LS2) then
          LS2.rowoffset := LS2.rowoffset + LDx;
      end;
    3:  // down
      begin
        if Assigned(LS1) then
          LS1.rowoffset := LS1.rowoffset - LDx;
        if Assigned(LS2) then
          LS2.rowoffset := LS2.rowoffset - LDx;
      end;
  end;
end;

const
  MOVINGSURFACETHRESHHOLD = TRadixActionRules.SURFACE_SPEED_THRESHOLD;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 1
type
  radixmovingsurface_t = packed record  // stile-ok: S06 historic name of the record
    surface: smallint;
    max_height: smallint;
    min_height: smallint;
    max_delay: smallint;  // JVAL: 20200416 -> 0, 35, 70 in RADIX.DAT
    speed: byte;          // JVAL: 20200416 -> 0, 1, 3, 4, 6, 7, 8, 9, 10 & 12 in RADIX.DAT
    surface_type: byte;   // JVAL: 20200416 -> 0, 1 in RADIX.DAT
    direction: byte;      // JVAL: 20200416 -> 1, 255 in RADIX.DAT
    stop_position: byte;  // JVAL: 20200416 -> 1, 2 in RADIX.DAT
  end;
  radixmovingsurface_p = ^radixmovingsurface_t;

//==============================================================================
//
// RA_MovingSurface
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_MovingSurface(const AAction: Pradixaction_t);
var
  LParms: radixmovingsurface_p;
  LSec: Psector_t;
  LDest_height: fixed_t;
  LStep: fixed_t;
  LFinished: boolean;
begin
  LParms := radixmovingsurface_p(@AAction.params);

  if LParms.max_delay > 0 then
  begin
    dec(LParms.max_delay);
    exit;
  end;

  if not RA_ValidSector(LParms.surface) then
    exit;
  LSec := @TSetupBaseRoutines.sectors[LParms.surface];

  if LParms.direction = 1 then // Up
  begin
    LDest_height := LParms.max_height * FRACUNIT;
    LStep := TRadixActionRules.SurfaceStep(LParms.speed, false) * FRACUNIT;
  end
  else if LParms.direction = $FF then // Down
  begin
    LDest_height := LParms.min_height * FRACUNIT;
    LStep := -TRadixActionRules.SurfaceStep(LParms.speed, false) * FRACUNIT;
  end
  else
    exit; // ouch

  // JVAL: 20200403 - Avoid interpolation for fast moving sectors
  if LParms.speed > MOVINGSURFACETHRESHHOLD - 2 then
    LSec.renderflags := LSec.renderflags or SRF_NO_INTERPOLATE;

  case LParms.surface_type of
    1: // floor
      begin
        if LStep > 0 then
          if RA_PlayerBlocksSurface(LSec, LSec.floorheight + LStep, LSec.ceilingheight) then
            exit;

        LSec.floorheight := LSec.floorheight + LStep;

        if LParms.direction = 1 then // Up
          LFinished := LSec.floorheight >= LDest_height
        else // if parms.direction = -1 then // Down
          LFinished := LSec.floorheight <= LDest_height;
        if LFinished then
        begin
          LSec.floorheight := LDest_height;
          AAction.suspend := 1;  // JVAL: 20200306 - Disable action
        end;
      end;
    0: // ceiling
      begin
        if LStep < 0 then
          if RA_PlayerBlocksSurface(LSec, LSec.floorheight, LSec.ceilingheight + LStep) then
            exit;

        LSec.ceilingheight := LSec.ceilingheight + LStep;

        if LParms.direction = 1 then // Up
          LFinished := LSec.ceilingheight >= LDest_height
        else // if parms.direction = -1 then // Down
          LFinished := LSec.ceilingheight <= LDest_height;
        if LFinished then
        begin
          LSec.ceilingheight := LDest_height;
          AAction.suspend := 1;  // JVAL: 202003 - Disable action
        end;
      end;
  end;

  TMapBaseRoutines.P_ChangeSector(LSec, true);  // JVAL: 20200313
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 2
type
  radixswitchwallbitmap_t = packed record  // stile-ok: S06 historic name of the record
    element_number: smallint;
    switch_bitmap: smallint;
    do_floor: smallint;
  end;
  radixswitchwallbitmap_p = ^radixswitchwallbitmap_t;

//==============================================================================
//
// RA_SwitchWallBitmap
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_SwitchWallBitmap(const AAction: Pradixaction_t);
var
  LParms: radixswitchwallbitmap_p;
  LS1, LS2: Pside_t;
  LTexid: integer;
begin
  LParms := radixswitchwallbitmap_p(@AAction.params);

  AAction.suspend := 1;

  if not RA_LineSides(LParms.element_number, LS1, LS2) then
    exit;

  LTexid := RA_WallTexture(LParms.switch_bitmap);
  if LTexid < 0 then
    exit;

  if LParms.do_floor = 0 then  // Ceiling or mid
  begin
    if Assigned(LS1) then
    begin
      if LS1.toptexture <> 0 then
        LS1.toptexture := LTexid;
      if LS1.midtexture <> 0 then
        LS1.midtexture := LTexid;
    end;
    if Assigned(LS2) then
    begin
      if LS2.toptexture <> 0 then
        LS2.toptexture := LTexid;
      if LS2.midtexture <> 0 then
        LS2.midtexture := LTexid;
    end;
  end
  else if LParms.do_floor = 256 then  // Floor or mid
  begin
    if Assigned(LS1) then
    begin
      if LS1.bottomtexture <> 0 then
        LS1.bottomtexture := LTexid;
      if LS1.midtexture <> 0 then
        LS1.midtexture := LTexid;
    end;
    if Assigned(LS2) then
    begin
      if LS2.bottomtexture <> 0 then
        LS2.bottomtexture := LTexid;
      if LS2.midtexture <> 0 then
        LS2.midtexture := LTexid;
    end;
  end;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 3
type
  radixswitchsecbitmap_t = packed record  // stile-ok: S06 historic name of the record
    element_number: smallint; // sector id
    switch_bitmap: smallint;
    do_floor: smallint;
  end;
  radixswitchsecbitmap_p = ^radixswitchsecbitmap_t;

//==============================================================================
//
// RA_SwitchSecBitmap
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_SwitchSecBitmap(const AAction: Pradixaction_t);
var
  LParms: radixswitchsecbitmap_p;
  LTexid: integer;
begin
  LParms := radixswitchsecbitmap_p(@AAction.params);

  AAction.suspend := 1; // Disable action

  if not RA_ValidSector(LParms.element_number) then
    exit;

  LTexid := RA_FlatTexture(LParms.switch_bitmap);
  if LTexid < 0 then
    exit;

  if LParms.do_floor = 257 then  // floor texture
    TSetupBaseRoutines.sectors[LParms.element_number].floorpic := LTexid
  else
    TSetupBaseRoutines.sectors[LParms.element_number].ceilingpic := LTexid;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 4 - Not presend in radix.dat
type
  radixtogglewallbitmap_t = packed record  // stile-ok: S06 historic name of the record
    element_number: smallint;
    switch_bitmap: smallint;
    do_floor: smallint;
    // RTL
    initialize_flag: Cardinal;
    new_switch_bitmap_top1: char8_t;
    new_switch_bitmap_mid1: char8_t;
    new_switch_bitmap_bot1: char8_t;
    new_switch_bitmap_top2: char8_t;
    new_switch_bitmap_mid2: char8_t;
    new_switch_bitmap_bot2: char8_t;
  end;
  radixtogglewallbitmap_p = ^radixtogglewallbitmap_t;

//==============================================================================
//
// RA_ToggleWallBitmap
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_ToggleWallBitmap(const AAction: Pradixaction_t);
var
  LParms: radixtogglewallbitmap_p;
  LS1, LS2: Pside_t;
  LTexid_top1: integer;
  LTexid_mid1: integer;
  LTexid_bot1: integer;
  LTexid_top2: integer;
  LTexid_mid2: integer;
  LTexid_bot2: integer;
begin
  LParms := radixtogglewallbitmap_p(@AAction.params);

  AAction.suspend := 1;

  if not RA_LineSides(LParms.element_number, LS1, LS2) then
    exit;

  if LParms.initialize_flag <> ACTION_INITIALIZED then
  begin
    LParms.new_switch_bitmap_top1 := TWadRoutines.stringtochar8(RX_WALL_PREFIX + TDelphiRoutines.IntToStrZfill(4, LParms.switch_bitmap + 1));
    LParms.new_switch_bitmap_bot1 := LParms.new_switch_bitmap_top1;
    LParms.new_switch_bitmap_mid1 := LParms.new_switch_bitmap_top1;
    LParms.new_switch_bitmap_top2 := LParms.new_switch_bitmap_top1;
    LParms.new_switch_bitmap_bot2 := LParms.new_switch_bitmap_top1;
    LParms.new_switch_bitmap_mid2 := LParms.new_switch_bitmap_top1;
    LParms.initialize_flag := ACTION_INITIALIZED;
  end;

  LTexid_top1 := TRendererData.R_SafeTextureNumForName(TWadRoutines.char8tostring(LParms.new_switch_bitmap_top1));
  LTexid_mid1 := TRendererData.R_SafeTextureNumForName(TWadRoutines.char8tostring(LParms.new_switch_bitmap_mid1));
  LTexid_bot1 := TRendererData.R_SafeTextureNumForName(TWadRoutines.char8tostring(LParms.new_switch_bitmap_bot1));
  LTexid_top2 := TRendererData.R_SafeTextureNumForName(TWadRoutines.char8tostring(LParms.new_switch_bitmap_top2));
  LTexid_mid2 := TRendererData.R_SafeTextureNumForName(TWadRoutines.char8tostring(LParms.new_switch_bitmap_mid2));
  LTexid_bot2 := TRendererData.R_SafeTextureNumForName(TWadRoutines.char8tostring(LParms.new_switch_bitmap_bot2));

  if Assigned(LS1) then
  begin
    LParms.new_switch_bitmap_top1 := TRendererData.R_NameForSideTexture(LS1.toptexture);
    LParms.new_switch_bitmap_bot1 := TRendererData.R_NameForSideTexture(LS1.bottomtexture);
    LParms.new_switch_bitmap_mid1 := TRendererData.R_NameForSideTexture(LS1.midtexture);
  end
  else
  begin
    LParms.new_switch_bitmap_top1 := TWadRoutines.stringtochar8('-');
    LParms.new_switch_bitmap_bot1 := TWadRoutines.stringtochar8('-');
    LParms.new_switch_bitmap_mid1 := TWadRoutines.stringtochar8('-');
  end;

  if Assigned(LS2) then
  begin
    LParms.new_switch_bitmap_top2 := TRendererData.R_NameForSideTexture(LS2.toptexture);
    LParms.new_switch_bitmap_bot2 := TRendererData.R_NameForSideTexture(LS2.bottomtexture);
    LParms.new_switch_bitmap_mid2 := TRendererData.R_NameForSideTexture(LS2.midtexture);
  end
  else
  begin
    LParms.new_switch_bitmap_top2 := TWadRoutines.stringtochar8('-');
    LParms.new_switch_bitmap_bot2 := TWadRoutines.stringtochar8('-');
    LParms.new_switch_bitmap_mid2 := TWadRoutines.stringtochar8('-');
  end;

  if LParms.do_floor = 0 then  // Ceiling or mid
  begin
    if Assigned(LS1) then
    begin
      if LS1.toptexture <> 0 then
        LS1.toptexture := LTexid_top1;
      if LS1.midtexture <> 0 then
        LS1.midtexture := LTexid_mid1;
    end;
    if Assigned(LS2) then
    begin
      if LS2.toptexture <> 0 then
        LS2.toptexture := LTexid_top2;
      if LS2.midtexture <> 0 then
        LS2.midtexture := LTexid_mid2;
    end;
  end
  else if LParms.do_floor = 256 then  // Floor or mid
  begin
    if Assigned(LS1) then
    begin
      if LS1.bottomtexture <> 0 then
        LS1.bottomtexture := LTexid_bot1;
      if LS1.midtexture <> 0 then
        LS1.midtexture := LTexid_mid1;
    end;
    if Assigned(LS2) then
    begin
      if LS2.bottomtexture <> 0 then
        LS2.bottomtexture := LTexid_bot2;
      if LS2.midtexture <> 0 then
        LS2.midtexture := LTexid_mid2;
    end;
  end;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 5 - Not presend in radix.dat
type
  radixtongglesecbitmap_t = packed record  // stile-ok: S06 historic name of the record
    element_number: smallint; // sector id
    switch_bitmap: smallint;
    do_floor: smallint;
    // RTL
    initialize_flag: Cardinal;
    new_switch_bitmap: integer;
  end;
  radixtongglesecbitmap_p = ^radixtongglesecbitmap_t;

//==============================================================================
//
// RA_ToggleSecBitmap
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_ToggleSecBitmap(const AAction: Pradixaction_t);
var
  LParms: radixtongglesecbitmap_p;
  LTexid: integer;
begin
  LParms := radixtongglesecbitmap_p(@AAction.params);

  AAction.suspend := 1; // Disable action

  if not RA_ValidSector(LParms.element_number) then
    exit;

  if LParms.initialize_flag <> ACTION_INITIALIZED then
  begin
    LParms.new_switch_bitmap := RA_FlatTexture(LParms.switch_bitmap);
    LParms.initialize_flag := ACTION_INITIALIZED;
  end;

  LTexid := LParms.new_switch_bitmap;
  if LTexid < 0 then
    exit;

  if LParms.do_floor = 257 then  // floor texture
  begin
    LParms.new_switch_bitmap := TSetupBaseRoutines.sectors[LParms.element_number].floorpic;
    TSetupBaseRoutines.sectors[LParms.element_number].floorpic := LTexid;
  end
  else
  begin
    LParms.new_switch_bitmap := TSetupBaseRoutines.sectors[LParms.element_number].ceilingpic;
    TSetupBaseRoutines.sectors[LParms.element_number].ceilingpic := LTexid;
  end;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 6
type
  radixcirclebitmap_t = packed record  // stile-ok: S06 historic name of the record
    max_delay: integer;
    bitmap_1: smallint;
    bitmap_2: smallint;
    bitmap_3: smallint;
    // RTL params here
    calced: boolean;
    flat_1: integer;
    flat_2: integer;
    flat_3: integer;
    texture_1: integer;
    texture_2: integer;
    texture_3: integer;
    tick: integer;
  end;
  radixcirclebitmap_p = ^radixcirclebitmap_t;

//==============================================================================
//
// RA_CircleBitmap
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_CircleBitmap(const AAction: Pradixaction_t);
var
  LParms: radixcirclebitmap_p;
  LFlat: integer;
  LTexture: integer;
begin
  LParms := radixcirclebitmap_p(@AAction.params);

  if LParms.max_delay <= 0 then
    exit;

  if not LParms.calced then
  begin
    LParms.flat_1 := RA_FlatTexture(LParms.bitmap_1);
    LParms.flat_2 := RA_FlatTexture(LParms.bitmap_2);
    LParms.flat_3 := RA_FlatTexture(LParms.bitmap_3);
    LParms.texture_1 := RA_WallTexture(LParms.bitmap_1);
    LParms.texture_2 := RA_WallTexture(LParms.bitmap_2);
    LParms.texture_3 := RA_WallTexture(LParms.bitmap_3);
    LParms.calced := true;
    LParms.tick := 0;
  end;

  if LParms.tick = 0 then
    LParms.tick := 3 * LParms.max_delay;

  dec(LParms.tick);
  case LParms.tick div LParms.max_delay of
    0:
      begin
        LFlat := LParms.flat_1;
        LTexture := LParms.texture_1;
      end;
    1:
      begin
        LFlat := LParms.flat_2;
        LTexture := LParms.texture_2;
      end;
  else
    begin
      LFlat := LParms.flat_3;
      LTexture := LParms.texture_3;
    end;
  end;

  if (LParms.flat_1 >= 0) and (LFlat >= 0) then
    TRendererData.flats[LParms.flat_1].translation := LFlat;
  if (LParms.texture_1 >= 0) and (LTexture >= 0) then
    TRendererData.texturetranslation[LParms.texture_1] := LTexture;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 7
type
  radixlightflicker_t = packed record  // stile-ok: S06 historic name of the record
    off_delay: smallint;
    on_delay: integer;
    off_light_level: smallint;  // 0-63
    on_light_level: smallint; // 0-63
    sector: smallint;
    // RTL
    countdown: integer;
    oncountdown: boolean;
  end;
  radixlightflicker_p = ^radixlightflicker_t;

//==============================================================================
//
// RA_LightFlicker
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_LightFlicker(const AAction: Pradixaction_t);
var
  LParms: radixlightflicker_p;
begin
  LParms := radixlightflicker_p(@AAction.params);

  if LParms.countdown > 0 then
  begin
    dec(LParms.countdown);
    exit;
  end;

  if LParms.oncountdown then
  begin
    TRadixMapExtraRoutines.RX_SetSectorLight(LParms.sector, LParms.on_light_level);
    LParms.countdown := LParms.on_delay;
  end
  else
  begin
    TRadixMapExtraRoutines.RX_SetSectorLight(LParms.sector, LParms.off_light_level);
    LParms.countdown := LParms.off_delay;
  end;

  LParms.oncountdown := not LParms.oncountdown;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 8
type
  radixlightsoff_t = packed record  // stile-ok: S06 historic name of the record
    foo1, foo2, foo3: smallint;
    off_light_level: integer; // 0-63
    sector: smallint;
  end;
  radixlightsoff_p = ^radixlightsoff_t;

//==============================================================================
//
// RA_LightsOff
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_LightsOff(const AAction: Pradixaction_t);
var
  LParms: radixlightsoff_p;
begin
  LParms := radixlightsoff_p(@AAction.params);

  TRadixMapExtraRoutines.RX_SetSectorLight(LParms.sector, LParms.off_light_level);

  AAction.suspend := 1; // Disable action
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 9
type
  radixlightson_t = packed record  // stile-ok: S06 historic name of the record
    foo1, foo2, foo3, foo4: smallint; // Always 0 inside radix.dat
    on_light_level: smallint; // 0-63
    sector: smallint;
  end;
  radixlightson_p = ^radixlightson_t;

//==============================================================================
//
// RA_LightsOn
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_LightsOn(const AAction: Pradixaction_t);
var
  LParms: radixlightson_p;
begin
  LParms := radixlightson_p(@AAction.params);

  TRadixMapExtraRoutines.RX_SetSectorLight(LParms.sector, LParms.on_light_level);

  AAction.suspend := 1; // Disable action
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 10
type
  radixlightoscilate_t = packed record  // stile-ok: S06 historic name of the record
    max_light: smallint; // JVAL: Values > 63 in radix.dat (fog ?)
    min_light: smallint; // JVAL: Values > 63 in radix.dat (fog ?)
    direction: smallint;
    speed: smallint;
    sector: smallint;
    // RTL
    curlevel: integer;
  end;
  radixlightoscilate_p = ^radixlightoscilate_t;

//==============================================================================
//
// RA_LightOscilate
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_LightOscilate(const AAction: Pradixaction_t);
var
  LParms: radixlightoscilate_p;
  LRising: boolean;
begin
  LParms := radixlightoscilate_p(@AAction.params);

  LRising := LParms.direction = 0;
  LParms.curlevel := TRadixActionRules.Oscillate(LParms.curlevel, LParms.min_light, LParms.max_light, LRising);
  if LRising then
    LParms.direction := 0
  else
    LParms.direction := 1;

  TRadixMapExtraRoutines.RX_SetSectorLight(LParms.sector, LParms.curlevel);
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 11
type
  radixplaneteleport_t = packed record  // stile-ok: S06 historic name of the record
    new_angle: smallint; // 0-256
    new_x: integer;
    new_y: integer;
    change_height: byte;
    new_height: smallint;
    change_speed: byte;
    new_speed:  smallint;
    new_height_angle: smallint; // 0-256
    delay: smallint;
  end;
  radixplaneteleport_p = ^radixplaneteleport_t;

//==============================================================================
//
// RA_PlaneTeleport
// Missing from Rad-X: new_speed and new_height_angle were not used there either
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_PlaneTeleport(const AAction: Pradixaction_t);
var
  LParms: radixplaneteleport_p;
  LP: Pplayer_t;
  LX, LY: fixed_t;
  LS, LC: fixed_t;
  LMomx, LMomy: fixed_t;
  LAngle: angle_t;
  LDeltaviewheight: integer;
begin
  LParms := radixplaneteleport_p(@AAction.params);

  if LParms.delay > 0 then
  begin
    dec(LParms.delay);
    exit;
  end;

  LP := @TGameSession.Players[TRadixLogicRoutines.radixplayer];
  if not Assigned(LP.mo) then
    exit;

  LX := TRadixMapExtraRoutines.RX_RadixX2Doom(LParms.new_x, LParms.new_y) * FRACUNIT;
  LY := TRadixMapExtraRoutines.RX_RadixY2Doom(LParms.new_x, LParms.new_y) * FRACUNIT;

  // Momentum of thing crossing teleporter linedef
  LMomx := LP.mo.momx;
  LMomy := LP.mo.momy;

  // JVAL: 20200504 - Disappear teleport fog
  TRadixTeleportRoutines.RX_SpawnTeleportForceField(LP.mo);

  if not TMapBaseRoutines.P_TeleportMove(LP.mo, LX, LY) then
    exit;

  LAngle := Cardinal(LParms.new_angle) * (ANGLE_MAX div 256);

  // Sine, cosine of angle adjustment
  LS := TEngineTableRoutines.finesine[LAngle shr ANGLETOFINESHIFT];
  LC := TEngineTableRoutines.finecosine[LAngle shr ANGLETOFINESHIFT];

  if LParms.change_height <> 0 then
    LP.mo.z := LParms.new_height * FRACUNIT;

  if LP.mo.z < LP.mo.floorz then
    LP.mo.z := LP.mo.floorz
  else if LP.mo.z > LP.mo.ceilingz - LP.mo.height then
    LP.mo.z := LP.mo.ceilingz - LP.mo.height;

  LP.mo.angle := LAngle;

  // Rotate thing's momentum to come out of exit just like it entered
  LP.mo.momx := TEngineFixedRoutines.FixedMul(LMomx, LC) - TEngineFixedRoutines.FixedMul(LMomy, LS);
  LP.mo.momy := TEngineFixedRoutines.FixedMul(LMomy, LC) + TEngineFixedRoutines.FixedMul(LMomx, LS);

  // Save the current deltaviewheight, used in stepping
  LDeltaviewheight := LP.deltaviewheight;

  // Clear deltaviewheight, since we don't want any changes
  LP.deltaviewheight := 0;

  // Set player's view according to the newly set parameters
  TPlayerThinkRoutines.P_CalcHeight(LP);

  // Reset the delta to have the same dynamics as before
  LP.deltaviewheight := LDeltaviewheight;

  LP.mo.reactiontime := 18;
  LP.teleporttics := TELEPORTZOOM;

  // JVAL: 20200504 - Reappear teleport fog
  TRadixTeleportRoutines.RX_SpawnTeleportForceField(LP.mo);

  AAction.suspend := 1;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 12 (forcefield)
type
  radixplanetranspo_t = packed record  // stile-ok: S06 historic name of the record
    target_x: integer;
    target_y: integer;
    target_height: smallint; // can be negative ?
    approx_start_x: integer;
    approx_start_y: integer;
    approx_start_height: integer; // can be negative ?
    tick_count: smallint;
    line_angle: word;
  end;
  radixplanetranspo_p = ^radixplanetranspo_t;

//==============================================================================
//
// RA_PlaneTranspo
// The craft is carried by RX_PlaneTranspoMove (radix_logic) in the next tics.
// Missing from Rad-X: the pilot keeps the controls of the view, P_MovePlayer
// is not stopped (its thrust is replaced every tic by the one of the transporter)
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_PlaneTranspo(const AAction: Pradixaction_t);
var
  LParms: radixplanetranspo_p;
  LPlayer: Pplayer_t;
  LLp: Pradixlevelplayer_t;
begin
  LParms := radixplanetranspo_p(@AAction.params);

  AAction.suspend := 1;

  LPlayer := @TGameSession.Players[TRadixLogicRoutines.radixplayer];
  LLp := @TRadixLogicRoutines.radixlevelplayers[TRadixLogicRoutines.radixplayer];
  if not Assigned(LPlayer.mo) then
    exit;

  if LLp.planetranspo_tics > 0 then
    exit; // Already transported

  if LParms.tick_count <= 0 then
    exit;

  LLp.planetranspo_start_x := LPlayer.mo.x;
  LLp.planetranspo_start_y := LPlayer.mo.y;
  LLp.planetranspo_start_z := LPlayer.mo.z;
  LLp.planetranspo_start_a := LPlayer.mo.angle;
  LLp.planetranspo_target_x := TRadixMapExtraRoutines.RX_RadixX2Doom(LParms.target_x, LParms.target_y) * FRACUNIT;
  LLp.planetranspo_target_y := TRadixMapExtraRoutines.RX_RadixY2Doom(LParms.target_x, LParms.target_y) * FRACUNIT;
  LLp.planetranspo_target_z := LParms.target_height * FRACUNIT;
  LLp.planetranspo_target_a := Cardinal(LParms.line_angle) * (ANGLE_MAX div 256);
  LLp.planetranspo_start_tics := LParms.tick_count;
  LLp.planetranspo_tics := LParms.tick_count;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 13
type
  radixnewmovingsurface_t = packed record  // stile-ok: S06 historic name of the record
    surface: smallint;
    max_height: smallint;
    min_height: smallint;
    max_delay: integer;
    speed: byte;
    surface_type: byte; // 1-> floor, 0-> ceiling
    direction: byte;  // 1-> up, 0-> delayed, -1($FF) -> down
    stop_position: byte; // 0-> no stop, 1-> maxstop, 2-> minstop, 3-> allstop
    approx_x: integer;
    approx_y: integer;
    start_sound: smallint;
    stop_sound: smallint;
    activate_trig: smallint;
    trigger_number: smallint;
    // RTL
    sound_initialized: boolean;
    delay_saved: boolean;
    save_delay: integer;
    dir_initialized: boolean;
    initial_direction: byte;
  end;
  radixnewmovingsurface_p = ^radixnewmovingsurface_t;

//==============================================================================
//
// RA_NewMovingSurface
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_NewMovingSurface(const AAction: Pradixaction_t);
var
  LParms: radixnewmovingsurface_p;
  LSec: Psector_t;
  LDest_height: fixed_t;
  LStep: fixed_t;
  LFinished: boolean;
  LChanged_direction: boolean;

  // After finishing checks if need to change direction
  procedure finishcheck;
  begin
    // JVAL: 20200405
    //  If "direction" is Up (1) and "stop position" is Min (2)
    //  We continue changing movement down
    if (LParms.direction = 1) and (LParms.stop_position = 2) then
    begin
      LChanged_direction := true;
      LParms.direction := $FF;
      LParms.stop_position := 1;
    end
    // JVAL: 20200405
    //  If "direction" is Down ($FF) and "stop position" is Max (1)
    //  We continue changing movement up
    else if (LParms.direction = $FF) and (LParms.stop_position = 1) then
    begin
      LChanged_direction := true;
      LParms.direction := 1;
      LParms.stop_position := 2;
    end;
  end;

begin
  LParms := radixnewmovingsurface_p(@AAction.params);

  if not LParms.delay_saved then
  begin
    LParms.save_delay := LParms.max_delay;
    LParms.delay_saved := true;
  end;

  if LParms.max_delay > 0 then
  begin
    dec(LParms.max_delay);
    exit;
  end;

  if not RA_ValidSector(LParms.surface) then
  begin
    AAction.suspend := 1;
    exit;
  end;
  LSec := @TSetupBaseRoutines.sectors[LParms.surface];

  if not LParms.sound_initialized then
  begin
    RA_Sound(LSec.soundorg.x, LSec.soundorg.y, LParms.start_sound);
    LParms.sound_initialized := true;
  end;

  if not LParms.dir_initialized then
  begin
    LParms.initial_direction := LParms.direction;
    LParms.dir_initialized := true;
  end;

  if LParms.direction = 1 then // Up
  begin
    LDest_height := LParms.max_height * FRACUNIT;
    LStep := TRadixActionRules.SurfaceStep(LParms.speed, true) * FRACUNIT;
  end
  else if (LParms.direction = $FF) or ((LParms.direction = 0) and (LParms.stop_position = 2)) then // Down
  begin
    LDest_height := LParms.min_height * FRACUNIT;
    LStep := -TRadixActionRules.SurfaceStep(LParms.speed, true) * FRACUNIT;
  end
  else if LParms.direction = 0 then
  begin
    if LParms.surface_type = 1 then // floor
    begin
      LParms.direction := $FF; // Down
      LParms.stop_position := 1;
    end
    else
    begin
      LParms.direction := 1; // Up
      LParms.stop_position := 2;
    end;
    exit; // ouch
  end
  else
    exit;

  LChanged_direction := false;

  // JVAL: 20200403 - Avoid interpolation for fast moving sectors
  if LParms.speed > MOVINGSURFACETHRESHHOLD div 2 then
    LSec.renderflags := LSec.renderflags or SRF_NO_INTERPOLATE;

  LFinished := false;
  case LParms.surface_type of
    1: // floor
      begin
        if LStep > 0 then
          if RA_PlayerBlocksSurface(LSec, LSec.floorheight + LStep, LSec.ceilingheight) then
            exit;

        LSec.floorheight := LSec.floorheight + LStep;

        if LParms.direction = 1 then // Up
          LFinished := LSec.floorheight >= LDest_height
        else // if parms.direction = -1 then // Down
          LFinished := LSec.floorheight <= LDest_height;
        if LFinished then
        begin
          LSec.floorheight := LDest_height;
          finishcheck;
        end;
      end;
    0: // ceiling
      begin
        if LStep < 0 then
          if RA_PlayerBlocksSurface(LSec, LSec.floorheight, LSec.ceilingheight + LStep) then
            exit;

        LSec.ceilingheight := LSec.ceilingheight + LStep;

        if LParms.direction = 1 then // Up
          LFinished := LSec.ceilingheight >= LDest_height
        else // if parms.direction = -1 then // Down
          LFinished := LSec.ceilingheight <= LDest_height;
        if LFinished then
        begin
          LSec.ceilingheight := LDest_height;
          finishcheck;
        end;
      end;
  end;

  TMapBaseRoutines.P_ChangeSector(LSec, true);  // JVAL: 20200313

  if not LFinished then
    exit;

  RA_Sound(LSec.soundorg.x, LSec.soundorg.y, LParms.stop_sound);
  LParms.sound_initialized := false;

  if not LChanged_direction then
    AAction.suspend := 1  // JVAL: 202003 - Disable action
  else if (LParms.initial_direction = LParms.direction) and (LParms.stop_position in [1, 2]) then
    AAction.suspend := 1;

  LParms.max_delay := LParms.save_delay;  // JVAL: 20200405 - Restore old delay

  if LParms.activate_trig <> 0 then
    TRadixLogicRoutines.RX_ActivateAndRunTrigger(LParms.trigger_number);
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 14
type
  radixplaysound_t = packed record  // stile-ok: S06 historic name of the record
    sound_number: smallint; // Values 17 - 31
    repeating: smallint;
    x_pos: integer;
    y_pos: integer;
    // RTL
    doom_x: fixed_t;
    doom_y: fixed_t;
    countdown: integer;
    calced: boolean;
  end;
  radixplaysound_p = ^radixplaysound_t;

//==============================================================================
//
// RA_PlaySound
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_PlaySound(const AAction: Pradixaction_t);
var
  LParms: radixplaysound_p;
begin
  LParms := radixplaysound_p(@AAction.params);

  if LParms.countdown > 0 then
  begin
    dec(LParms.countdown);
    exit;
  end;

  if not LParms.calced then
  begin
    LParms.doom_x := TRadixMapExtraRoutines.RX_RadixX2Doom(LParms.x_pos, LParms.y_pos) * FRACUNIT;
    LParms.doom_y := TRadixMapExtraRoutines.RX_RadixY2Doom(LParms.x_pos, LParms.y_pos) * FRACUNIT;
    LParms.calced := true;
  end;

  RA_Sound(LParms.doom_x, LParms.doom_y, LParms.sound_number);

  if LParms.repeating = 0 then
    AAction.suspend := 1
  else
    LParms.countdown := RA_SoundRepeat(LParms.sound_number); // JVAL: 20200312 - Restart sound after it finishes
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 15
type
  radixrandlightsflicker_t = packed record  // stile-ok: S06 historic name of the record
    off_countdown: smallint;  // RTL
    on_countdown: smallint;   // RTL
    off_min_delay: smallint;
    off_max_delay: smallint;
    on_min_delay: smallint;
    on_max_delay: smallint;
    on_off: smallint;         // RTL
    off_light_level: smallint;
    on_light_level: smallint;
    sector: smallint;
  end;
  radixrandlightsflicker_p = ^radixrandlightsflicker_t;

//==============================================================================
//
// RA_RandLightsFlicker
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_RandLightsFlicker(const AAction: Pradixaction_t);
var
  LParms: radixrandlightsflicker_p;
begin
  LParms := radixrandlightsflicker_p(@AAction.params);

  if LParms.on_off = 0 then
  begin
    if LParms.off_countdown <= 0 then
    begin
      TRadixMapExtraRoutines.RX_SetSectorLight(LParms.sector, LParms.on_light_level);
      LParms.on_countdown := RA_RandomInRange(LParms.on_min_delay, LParms.on_max_delay);
      LParms.on_off := 1;
    end
    else
      dec(LParms.off_countdown);
  end
  else
  begin
    if LParms.on_countdown <= 0 then
    begin
      TRadixMapExtraRoutines.RX_SetSectorLight(LParms.sector, LParms.off_light_level);
      LParms.off_countdown := RA_RandomInRange(LParms.off_min_delay, LParms.off_max_delay);
      LParms.on_off := 0;
    end
    else
      dec(LParms.on_countdown);
  end;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 16
type
  radixendoflevel_t = packed record  // stile-ok: S06 historic name of the record
    // return_value = -1 -> End of episode
    // return_value = 9 -> End level, go to secret level (E?M9)
    // return_value = 0 -> End level, go to next level
    // return_value <> 0 -> End secret level, go to next level normal (non secret) level
    return_value: smallint;
    foo1, foo2, foo3: smallint; // the rest of the parameters of RADIX.DAT (0, 257, 0)
    // RTL
    initialized: boolean;
    tics: integer;
  end;
  radixendoflevel_p = ^radixendoflevel_t;

//==============================================================================
//
// RA_EndOfLevel
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_EndOfLevel(const AAction: Pradixaction_t);
var
  LParms: radixendoflevel_p;
  LMo: Pmobj_t;
begin
  LParms := radixendoflevel_p(@AAction.params);

  if not LParms.initialized then
  begin
    LParms.tics := TRadixLogicRoutines.RX_SoundDuration(TRadixMessages.SOUND_END_OF_LEVEL) + 1;
    LMo := TGameSession.Players[TRadixLogicRoutines.radixplayer].mo;
    if Assigned(LMo) then
      RA_Sound(LMo.x, LMo.y, TRadixMessages.SOUND_END_OF_LEVEL);
    LParms.initialized := true;
    exit;
  end;

  if LParms.tics > 0 then
  begin
    dec(LParms.tics);
    exit;
  end;

  AAction.suspend := 1; // the level ends once
  TRadixLogicRoutines.RX_ExitLevel(LParms.return_value);
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 17
type
  radixspritetriggeractivate_t = packed record  // stile-ok: S06 historic name of the record
    trigger_number: integer;
    the_sprites: packed array[0..4] of integer; // JVAL: 20200310 - sprite in editor
  end;
  radixspritetriggeractivate_p = ^radixspritetriggeractivate_t;

//==============================================================================
//
// RA_SpriteTriggerActivate
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_SpriteTriggerActivate(const AAction: Pradixaction_t);
var
  LParms: radixspritetriggeractivate_p;
begin
  LParms := radixspritetriggeractivate_p(@AAction.params);

  if RA_RadixThingAlive(@LParms.the_sprites, 5) then
    exit;

  TRadixLogicRoutines.RX_ActivateAndRunTrigger(LParms.trigger_number);

  AAction.suspend := 1;  // JVAL: 20200411 - Disable action
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 18
type
  radixsectorbasedgravity_t = packed record  // stile-ok: S06 historic name of the record
    direction: smallint; // 1/-1 inside radix.dat
    strength: smallint; // from 0 to 3 inside radix.dat
    sector_id: smallint;
    approx_x: integer;
    approx_y: integer;
    // RTL
    doom_x: fixed_t;
    doom_y: fixed_t;
    sndcountdown: integer;
    sndcalced: boolean;
  end;
  radixsectorbasedgravity_p = ^radixsectorbasedgravity_t;

//==============================================================================
//
// RA_SectorBasedGravity
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_SectorBasedGravity(const AAction: Pradixaction_t);
var
  LParms: radixsectorbasedgravity_p;
  LIndex: integer;
  LMo: Pmobj_t;
begin
  LParms := radixsectorbasedgravity_p(@AAction.params);

  for LIndex := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LIndex] then
    begin
      LMo := TGameSession.Players[LIndex].mo;
      if Assigned(LMo) then
        if TRadixMapExtraRoutines.RX_SectorIndex(Psubsector_t(LMo.subsector).sector) = LParms.sector_id then
          LMo.momz := TRadixActionRules.GravityMomentum(LMo.momz, LParms.direction, LParms.strength);
    end;

  if not LParms.sndcalced then
  begin
    LParms.doom_x := TRadixMapExtraRoutines.RX_RadixX2Doom(LParms.approx_x, LParms.approx_y) * FRACUNIT;
    LParms.doom_y := TRadixMapExtraRoutines.RX_RadixY2Doom(LParms.approx_x, LParms.approx_y) * FRACUNIT;
    LParms.sndcalced := true;
  end;

  if LParms.sndcountdown > 0 then
  begin
    dec(LParms.sndcountdown);
    exit;
  end;

  RA_Sound(LParms.doom_x, LParms.doom_y, TRadixMessages.SOUND_GRAVITY_WELL);

  LParms.sndcountdown := RA_SoundRepeat(TRadixMessages.SOUND_GRAVITY_WELL); // JVAL: 20200415 - Restart sound after it finishes
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 19
type
  radixdeactivatetrigger_t = packed record  // stile-ok: S06 historic name of the record
    trigger: byte;
  end;
  radixdeactivatetrigger_p = ^radixdeactivatetrigger_t;

//==============================================================================
//
// RA_DeactivateTrigger
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_DeactivateTrigger(const AAction: Pradixaction_t);
var
  LParms: radixdeactivatetrigger_p;
begin
  LParms := radixdeactivatetrigger_p(@AAction.params);

  TRadixLogicRoutines.radixlogic.DeactivateTrigger(LParms.trigger);

  AAction.suspend := 1;  // JVAL: 202003 - Disable action
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 20
type
  radixactivatetrigger_t = packed record  // stile-ok: S06 historic name of the record
    trigger: byte;
  end;
  radixactivatetrigger_p = ^radixactivatetrigger_t;

//==============================================================================
//
// RA_ActivateTrigger
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_ActivateTrigger(const AAction: Pradixaction_t);
var
  LParms: radixactivatetrigger_p;
begin
  LParms := radixactivatetrigger_p(@AAction.params);

  TRadixLogicRoutines.radixlogic.ActivateTrigger(LParms.trigger);

  AAction.suspend := 1;  // JVAL: 202003 - Disable action
end;

const
  WALLMISSILEOFFSET = 16;

////////////////////////////////////////////////////////////////////////////////
// Sprite types = 21, 24, 25, 30: the walls that fire missiles
type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TRadixActionsData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      wallmissile_id: integer = -1;
      radixenemymissile_id: integer = -1;
      radixenemyseekermissile_id: integer = -1;
  end;

//==============================================================================
//
// RA_SwapDeadWallTexture
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_SwapDeadWallTexture(var ATexture: smallint);
var
  LAlive, LDead: integer;
begin
  LAlive := TRendererData.R_CheckTextureNumForName(RX_WALL_PREFIX + RX_MISSILEWALL_BITMAP);
  LDead := TRendererData.R_CheckTextureNumForName(RX_WALL_PREFIX + RX_DEADMISSILEWALL_BITMAP);
  if (LAlive >= 0) and (LDead >= 0) and (ATexture = LAlive) then
    ATexture := LDead;
end;

//==============================================================================
//
// RA_InitMissileWall
// The target of the missiles of a wall: an object in the middle of it
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_InitMissileWall(const AParms: radixmissilewall_p; const ALi: Pline_t);
var
  LTarget: Pmobj_t;
begin
  if TRadixActionsData.wallmissile_id < 0 then
    TRadixActionsData.wallmissile_id := TInfoCommonRoutines.Info_GetMobjNumForName('MT_MISSILEWALL');
  AParms.mobjid := 0;
  if TRadixActionsData.wallmissile_id >= 0 then
  begin
    LTarget :=
      TMobjBaseRoutines.P_SpawnMobj(
        ALi.v1.x div 2 + ALi.v2.x div 2,
        ALi.v1.y div 2 + ALi.v2.y div 2,
        ALi.frontsector.ceilingheight div 2 + ALi.frontsector.floorheight div 2,
        TRadixActionsData.wallmissile_id
      );
    AParms.mobjid := LTarget.key;
  end;
  AParms.linelength := round(TRadixMapExtraRoutines.RX_LineLengthf(ALi));
  AParms.baseangle := TRendererMain.R_PointToAngle2(ALi.v1.x, ALi.v1.y, ALi.v2.x, ALi.v2.y) - ANG90;
  AParms.nextticfire := -1;
  AParms.initialized := true;
end;

//==============================================================================
//
// RA_FireWallMissile
// A missile from a random place of the wall, between the heights z1 and z2
// (zlen: the height in pieces of 64 units)
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_FireWallMissile(const AParms: radixmissilewall_p; const ALi: Pline_t;
  const AZ1, AZ2: fixed_t; const AZlen: integer; const ASeeker: boolean);
var
  LX, LY, LZ: integer;
  LXlen: integer;
  LXpos, LZpos: integer;
  LAn: angle_t;
  LC, LS: fixed_t;
  LMo: Pmobj_t;
  LMissile_id: integer;
begin
  if ASeeker then
  begin
    if TRadixActionsData.radixenemyseekermissile_id < 0 then
      TRadixActionsData.radixenemyseekermissile_id := TInfoCommonRoutines.Info_GetMobjNumForName('MT_ENEMYSEEKERMISSILE');
    LMissile_id := TRadixActionsData.radixenemyseekermissile_id;
  end
  else
  begin
    if TRadixActionsData.radixenemymissile_id < 0 then
      TRadixActionsData.radixenemymissile_id := TInfoCommonRoutines.Info_GetMobjNumForName('MT_ENEMYMISSILE');
    LMissile_id := TRadixActionsData.radixenemymissile_id;
  end;
  if LMissile_id < 0 then
    exit; // the actors of Radix are not loaded

  LXlen := (AParms.linelength + 64) div 128;

  if LXlen = 0 then
  begin
    LX := ALi.v1.x div 2 + ALi.v2.x div 2;
    LY := ALi.v1.y div 2 + ALi.v2.y div 2;
  end
  else
  begin
    LXpos := TEngineRandomRoutines.Sys_Random mod LXlen;
    LX := round((ALi.v1.x div LXlen) * (LXpos + 0.5) + (ALi.v2.x div LXlen) * (LXlen - LXpos - 0.5));
    LY := round((ALi.v1.y div LXlen) * (LXpos + 0.5) + (ALi.v2.y div LXlen) * (LXlen - LXpos - 0.5));
  end;

  if AZlen = 0 then
    LZ := AZ1 div 2 + AZ2 div 2
  else
  begin
    LZpos := TEngineRandomRoutines.Sys_Random mod AZlen;
    LZ := round((AZ1 div AZlen) * (LZpos + 0.5) + (AZ2 div AZlen) * (AZlen - LZpos - 0.5));
  end;

  LAn := AParms.baseangle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 21);
  LC := TEngineTableRoutines.finecosine[LAn shr ANGLETOFINESHIFT];
  LS := TEngineTableRoutines.finesine[LAn shr ANGLETOFINESHIFT];
  LX := LX + WALLMISSILEOFFSET * LC;
  LY := LY + WALLMISSILEOFFSET * LS;

  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, LMissile_id);
  if not Assigned(LMo) then
    exit;

  LMo.angle := LAn;
  if AParms.mobjid <> 0 then
    LMo.target := TMobjBaseRoutines.P_FindMobjFromKey(AParms.mobjid);
  LMo.momx := TEngineFixedRoutines.FixedMul(LMo.info.speed, LC);
  LMo.momy := TEngineFixedRoutines.FixedMul(LMo.info.speed, LS);
  TMobjBaseRoutines.P_CheckMissileSpawn(LMo);
end;

//==============================================================================
//
// RA_DoCompleteMissileWall
// A one sided wall that fires from its whole height (types 21 and 30)
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_DoCompleteMissileWall(const AAction: Pradixaction_t; const ASeeker: boolean);
var
  LParms: radixmissilewall_p;
  LLi: Pline_t;
  LZlen: integer;
begin
  LParms := radixmissilewall_p(@AAction.params);

  if not TRadixWallsRoutines.RX_ValidLine(LParms.wall_number) then
    exit;

  LLi := @TSetupBaseRoutines.lines[LParms.wall_number];
  if (Assigned(LLi.backsector)) or (not Assigned(LLi.frontsector)) or (LLi.sidenum[0] < 0) then
    exit;

  if TRadixWallsRoutines.RX_LineHitPoints(LParms.wall_number) <= 0 then  // Died
  begin
    RA_SwapDeadWallTexture(TSetupBaseRoutines.sides[LLi.sidenum[0]].midtexture);
    AAction.suspend := 1;
    exit;
  end;

  if not LParms.initialized then
    RA_InitMissileWall(LParms, LLi);

  if TTickState.LevelTime < LParms.nextticfire then
    exit;
  LParms.nextticfire := TTickState.LevelTime + TICRATE;

  LZlen := (LLi.frontsector.ceilingheight div FRACUNIT - LLi.frontsector.floorheight div FRACUNIT + 32) div 64;
  RA_FireWallMissile(LParms, LLi, LLi.frontsector.ceilingheight, LLi.frontsector.floorheight, LZlen, ASeeker);
end;

//==============================================================================
//
// RA_CompleteMissileWall
// Sprite type = 21
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_CompleteMissileWall(const AAction: Pradixaction_t);
begin
  RA_DoCompleteMissileWall(AAction, false);
end;

//==============================================================================
//
// RA_SeekCompleteMissileWall
// Sprite type = 30
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_SeekCompleteMissileWall(const AAction: Pradixaction_t);
begin
  RA_DoCompleteMissileWall(AAction, true);
end;

//==============================================================================
//
// RA_FloorMissileWall
// Sprite type = 24
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_FloorMissileWall(const AAction: Pradixaction_t);
var
  LParms: radixmissilewall_p;
  LLi: Pline_t;
  LZlen: integer;
begin
  LParms := radixmissilewall_p(@AAction.params);

  if not TRadixWallsRoutines.RX_ValidLine(LParms.wall_number) then
    exit;

  LLi := @TSetupBaseRoutines.lines[LParms.wall_number];
  if (not Assigned(LLi.backsector)) or (not Assigned(LLi.frontsector)) or (LLi.sidenum[0] < 0) or (LLi.sidenum[1] < 0) then
    exit;

  if TRadixWallsRoutines.RX_LineHitPoints(LParms.wall_number) <= 0 then  // Died
  begin
    RA_SwapDeadWallTexture(TSetupBaseRoutines.sides[LLi.sidenum[0]].bottomtexture);
    RA_SwapDeadWallTexture(TSetupBaseRoutines.sides[LLi.sidenum[1]].bottomtexture);
    AAction.suspend := 1;
    exit;
  end;

  if not LParms.initialized then
  begin
    RA_InitMissileWall(LParms, LLi);
    LParms.destheight := LLi.backsector.ceilingheight;
  end;

  // JVAL: 20200413 - Raise backsector's floor
  if LLi.backsector.floorheight < LParms.destheight then
  begin
    LLi.backsector.floorheight := LLi.backsector.floorheight + 2 * FRACUNIT;
    if LLi.backsector.floorheight > LParms.destheight then
      LLi.backsector.floorheight := LParms.destheight;
  end;

  if TTickState.LevelTime < LParms.nextticfire then
    exit;
  LParms.nextticfire := TTickState.LevelTime + TICRATE;

  if LLi.frontsector.floorheight > LLi.backsector.floorheight then
    LZlen := (LLi.frontsector.floorheight div FRACUNIT - LLi.backsector.floorheight div FRACUNIT + 32) div 64  // back side
  else
    LZlen := (LLi.backsector.floorheight div FRACUNIT - LLi.frontsector.floorheight div FRACUNIT + 32) div 64; // front side
  if LZlen = 0 then
    exit;

  RA_FireWallMissile(LParms, LLi, LLi.frontsector.floorheight, LLi.backsector.floorheight, LZlen, false);
end;

//==============================================================================
//
// RA_CeilingMissileWall
// Sprite type = 25
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_CeilingMissileWall(const AAction: Pradixaction_t);
var
  LParms: radixmissilewall_p;
  LLi: Pline_t;
  LZlen: integer;
begin
  LParms := radixmissilewall_p(@AAction.params);

  if not TRadixWallsRoutines.RX_ValidLine(LParms.wall_number) then
    exit;

  LLi := @TSetupBaseRoutines.lines[LParms.wall_number];
  if (not Assigned(LLi.backsector)) or (not Assigned(LLi.frontsector)) or (LLi.sidenum[0] < 0) or (LLi.sidenum[1] < 0) then
    exit;

  if TRadixWallsRoutines.RX_LineHitPoints(LParms.wall_number) <= 0 then  // Died
  begin
    RA_SwapDeadWallTexture(TSetupBaseRoutines.sides[LLi.sidenum[0]].toptexture);
    RA_SwapDeadWallTexture(TSetupBaseRoutines.sides[LLi.sidenum[1]].toptexture);
    AAction.suspend := 1;
    exit;
  end;

  if not LParms.initialized then
  begin
    RA_InitMissileWall(LParms, LLi);
    LParms.destheight := LLi.backsector.floorheight;
  end;

  // JVAL: 20200414 - Lower backsector's ceiling
  if LLi.backsector.ceilingheight > LParms.destheight then
  begin
    LLi.backsector.ceilingheight := LLi.backsector.ceilingheight - 2 * FRACUNIT;
    if LLi.backsector.ceilingheight < LParms.destheight then
      LLi.backsector.ceilingheight := LParms.destheight;
  end;

  if TTickState.LevelTime < LParms.nextticfire then
    exit;
  LParms.nextticfire := TTickState.LevelTime + TICRATE;

  if LLi.frontsector.ceilingheight > LLi.backsector.ceilingheight then
    LZlen := (LLi.frontsector.ceilingheight div FRACUNIT - LLi.backsector.ceilingheight div FRACUNIT + 32) div 64  // front side
  else
    LZlen := (LLi.backsector.ceilingheight div FRACUNIT - LLi.frontsector.ceilingheight div FRACUNIT + 32) div 64; // back side
  if LZlen = 0 then
    exit;

  RA_FireWallMissile(LParms, LLi, LLi.frontsector.ceilingheight, LLi.backsector.ceilingheight, LZlen, false);
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 22
type
  radixscannerjam_t = packed record  // stile-ok: S06 historic name of the record
    on_off: smallint; // 1-> jam radar, 0-> enable radar
  end;
  radixscannerjam_p = ^radixscannerjam_t;

//==============================================================================
//
// RA_ScannerJam
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_ScannerJam(const AAction: Pradixaction_t);
var
  LParms: radixscannerjam_p;
begin
  LParms := radixscannerjam_p(@AAction.params);

  TRadixPlayerStateRoutines.RX_PlayerState(@TGameSession.Players[TRadixLogicRoutines.radixplayer]).scannerjam := LParms.on_off = 1;
end;

//==============================================================================
//
// RA_MessageSound
// The voice of a message, not before the one of the last time has finished
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_MessageSound(const AMsgid: integer; var ANextsoundtime: integer);
var
  LSnd: integer;
  LName: string;
begin
  if TTickState.LevelTime < ANextsoundtime then
    exit;

  LSnd := TRadixMessages.Get(AMsgid).Sound;
  if LSnd >= 0 then
  begin
    LName := TRadixLogicRoutines.RX_SoundName(LSnd);
    if (LName <> '') and (Assigned(TGameSession.Players[TRadixLogicRoutines.radixplayer].mo)) then
      TSoundRoutines.S_StartSound(TRadixPilotSoundRoutines.RX_PilotMessageOrigin(TRadixLogicRoutines.radixplayer, @TGameSession.Players[TRadixLogicRoutines.radixplayer]), LName);
  end;
  ANextsoundtime := TTickState.LevelTime + TRadixLogicRoutines.RX_SoundDuration(LSnd) + 1;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type 23
type
  radixprintmessage_t = packed record  // stile-ok: S06 historic name of the record
    message_id: integer; // id's 0-12
    // RTL
    nextsoundtime: integer;
    initialized: boolean;
    playcount: integer;
  end;
  radixprintmessage_p = ^radixprintmessage_t;

//==============================================================================
//
// RA_PrintMessage
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_PrintMessage(const AAction: Pradixaction_t);
var
  LParms: radixprintmessage_p;
begin
  LParms := radixprintmessage_p(@AAction.params);

  if not LParms.initialized then
  begin
    LParms.nextsoundtime := -1;
    LParms.initialized := true;
    LParms.playcount := 0;
  end;

  if TRadixMessages.IsMessage(LParms.message_id) then
    if not TRadixMessages.Get(LParms.message_id).AutoDisable or (LParms.playcount = 0) then  // Avoid repeating some messages
      if TRadixLogicRoutines.RX_PlayerMessage(@TGameSession.Players[TRadixLogicRoutines.radixplayer], LParms.message_id) then
      begin
        inc(LParms.playcount);
        RA_MessageSound(LParms.message_id, LParms.nextsoundtime);
      end;

  AAction.suspend := 1;  // JVAL: 20200306 - Disable action
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 26
type
  radixbigspritetrig_t = packed record  // stile-ok: S06 historic name of the record
    trigger_number: integer;
    the_sprites: packed array[0..19] of integer; // Negative do not count
  end;
  radixbigspritetrig_p = ^radixbigspritetrig_t;

//==============================================================================
//
// RA_BigSpriteTrig
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_BigSpriteTrig(const AAction: Pradixaction_t);
var
  LParms: radixbigspritetrig_p;
begin
  LParms := radixbigspritetrig_p(@AAction.params);

  if RA_RadixThingAlive(@LParms.the_sprites, 20) then
    exit;

  TRadixLogicRoutines.RX_ActivateAndRunTrigger(LParms.trigger_number);

  AAction.suspend := 1; // JVAL: 20200315 - Disable action
end;

//==============================================================================
//
// RA_SpawnExplosions
// cnt big explosions around a point (x1, y1, z1), not farther than three times
// radious_one_third on each axis; the last one is returned in x, y, z
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_SpawnExplosions(const AX1, AY1, AZ1: fixed_t; const ARadious_one_third: integer;
  const ACnt: integer; out AX, AY, AZ: fixed_t);
var
  LIndex: integer;
  LRnd: integer;
begin
  AX := AX1;
  AY := AY1;
  AZ := AZ1;
  for LIndex := 0 to ACnt - 1 do
  begin
    LRnd := TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random;
    AX := AX1 + (2 * LRnd * ARadious_one_third) * (FRACUNIT div 256);
    LRnd := TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random;
    AY := AY1 + (2 * LRnd * ARadious_one_third) * (FRACUNIT div 256);
    LRnd := TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random;
    AZ := AZ1 + (2 * LRnd * ARadious_one_third) * (FRACUNIT div 256);
    TRadixCodePointersRoutines.RX_SpawnRadixBigExplosion(AX, AY, AZ);
  end;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type 27
type
  radixmassiveexplosion_t = packed record  // stile-ok: S06 historic name of the record
    number_of_explosions: integer;
    x_coord: integer;
    y_coord: integer;
    height: integer;
    delta_x: integer;
    delta_y: integer;
    delay_length: integer;
    radious_one_third: integer;
    number_of_bitmaps_per: smallint;
    // RTL
    delay_cnt: integer;
  end;
  radixmassiveexplosion_p = ^radixmassiveexplosion_t;

//==============================================================================
//
// RA_MassiveExplosion
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_MassiveExplosion(const AAction: Pradixaction_t);
var
  LParms: radixmassiveexplosion_p;
  LX, LY, LZ: fixed_t;
  LX1, LY1, LZ1: fixed_t;
begin
  LParms := radixmassiveexplosion_p(@AAction.params);

  if LParms.number_of_explosions <= 0 then
  begin
    AAction.suspend := 1;
    exit;
  end;

  if LParms.delay_cnt <= 0 then
  begin
    LX1 := TRadixMapExtraRoutines.RX_RadixX2Doom(LParms.x_coord, LParms.y_coord) * FRACUNIT;
    LY1 := TRadixMapExtraRoutines.RX_RadixY2Doom(LParms.x_coord, LParms.y_coord) * FRACUNIT;
    LZ1 := LParms.height * FRACUNIT;
    RA_SpawnExplosions(LX1, LY1, LZ1, LParms.radious_one_third, LParms.number_of_bitmaps_per, LX, LY, LZ);
    if LParms.number_of_explosions and 1 <> 0 then // JVAL: 20200506 - Do not bottleneck sound system
      TRadixCodePointersRoutines.RX_AmbientSound(LX1, LY1, 'radix/SndExplode');
    LParms.x_coord := LParms.x_coord + LParms.delta_x;
    LParms.y_coord := LParms.y_coord + LParms.delta_y;
    LParms.delay_cnt := LParms.delay_length;
    dec(LParms.number_of_explosions);
  end
  else
    dec(LParms.delay_cnt);
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 28
type
  radixwalldeadcheck_t = packed record  // stile-ok: S06 historic name of the record
    trigger: integer;
    the_walls: packed array[0..4] of integer; // Wall values can be negative
  end;
  radixwalldeadcheck_p = ^radixwalldeadcheck_t;

//==============================================================================
//
// RA_WallDeadCheck
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_WallDeadCheck(const AAction: Pradixaction_t);
var
  LParms: radixwalldeadcheck_p;
  LIndex: integer;
  LW: integer;
begin
  LParms := radixwalldeadcheck_p(@AAction.params);

  for LIndex := 0 to 4 do
  begin
    LW := LParms.the_walls[LIndex];
    if LW >= 0 then
      if TRadixWallsRoutines.RX_LineHitPoints(LW) > 0 then
        exit;
  end;

  TRadixLogicRoutines.RX_ActivateAndRunTrigger(LParms.trigger);
  AAction.suspend := 1;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 29
type
  radixsecondaryobjective_t = packed record  // stile-ok: S06 historic name of the record
    return_value: integer;
    foo1, foo2: smallint; // the rest of the parameters of RADIX.DAT (257, 0)
    // RTL
    nextsoundtime: integer;
    initialized: boolean;
  end;
  radixsecondaryobjective_p = ^radixsecondaryobjective_t;

//==============================================================================
//
// RA_SecondaryObjective
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_SecondaryObjective(const AAction: Pradixaction_t);
var
  LParms: radixsecondaryobjective_p;
begin
  LParms := radixsecondaryobjective_p(@AAction.params);

  if not LParms.initialized then
  begin
    LParms.nextsoundtime := -1;
    LParms.initialized := true;
  end;

  TRadixLogicRoutines.radixlevelplayers[TRadixLogicRoutines.radixplayer].secondaryobjective := true;
  if TRadixLogicRoutines.RX_PlayerMessage(@TGameSession.Players[TRadixLogicRoutines.radixplayer], TRadixMessages.SECONDARY_OBJECTIVE_COMPLETED) then
    RA_MessageSound(TRadixMessages.SECONDARY_OBJECTIVE_COMPLETED, LParms.nextsoundtime);

  AAction.suspend := 1; // Disable action;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type 31
type
  radixspritelightmovement_t = packed record  // stile-ok: S06 historic name of the record
    on_level: smallint;   // light level from 0 to 63
    off_level: smallint;  // light level from 0 to 63
    delay: smallint;
    the_sectors: packed array[0..3] of smallint;  // Sector can be -1
    // RTL
    tick: integer;
  end;
  radixspritelightmovement_p = ^radixspritelightmovement_t;

//==============================================================================
//
// RA_LightMovement
// The light goes from one of the four sectors to the next
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_LightMovement(const AAction: Pradixaction_t);
var
  LParms: radixspritelightmovement_p;
  LIndex: integer;
  LLit: integer;
begin
  LParms := radixspritelightmovement_p(@AAction.params);

  if LParms.delay <= 0 then
    exit;

  if LParms.tick = 0 then
    LParms.tick := 4 * LParms.delay;

  dec(LParms.tick);

  LLit := LParms.tick div LParms.delay;
  for LIndex := 0 to 3 do
    if LParms.the_sectors[LIndex] >= 0 then
    begin
      if LIndex = LLit then
        TRadixMapExtraRoutines.RX_SetSectorLight(LParms.the_sectors[LIndex], LParms.on_level)
      else
        TRadixMapExtraRoutines.RX_SetSectorLight(LParms.the_sectors[LIndex], LParms.off_level);
    end;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 32
type
  radixmultlightoscilate_t = packed record  // stile-ok: S06 historic name of the record
    max_light: smallint; // light level from 0 to 63, grater values mask to sector color ?
    min_light: smallint; // light level from 0 to 63
    direction: smallint;
    speed: smallint;
    the_sectors: packed array[0..29] of smallint; // Negative values (-1) means no sector
    // RTL
    curlevel: integer;
  end;
  radixmultlightoscilate_p = ^radixmultlightoscilate_t;

//==============================================================================
//
// RA_MultLightOscilate
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_MultLightOscilate(const AAction: Pradixaction_t);
var
  LParms: radixmultlightoscilate_p;
  LIndex: integer;
  LRising: boolean;
begin
  LParms := radixmultlightoscilate_p(@AAction.params);

  LRising := LParms.direction = 0;
  LParms.curlevel := TRadixActionRules.Oscillate(LParms.curlevel, LParms.min_light, LParms.max_light, LRising);
  if LRising then
    LParms.direction := 0
  else
    LParms.direction := 1;

  for LIndex := 0 to 29 do
    if LParms.the_sectors[LIndex] >= 0 then
      TRadixMapExtraRoutines.RX_SetSectorLight(LParms.the_sectors[LIndex], LParms.curlevel);
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 33
type
  radixmultrandlightsinfo_t = packed record  // stile-ok: S06 historic name of the record
    off_light_level: smallint; // Range is 0-63
    on_light_level: smallint; // Range is 0-63
    sector: smallint; // Sector value can be negative (-1)
  end;

  radixmultrandlightsflicker_t = packed record  // stile-ok: S06 historic name of the record
    foo: Cardinal;
    off_min_delay: smallint;
    off_max_delay: smallint;
    on_min_delay: smallint;
    on_max_delay: integer;
    info: packed array[0..4] of radixmultrandlightsinfo_t;
    // RTL
    on_off: byte;
    off_countdown: integer;
    on_countdown: integer;
  end;
  radixmultrandlightsflicker_p = ^radixmultrandlightsflicker_t;

//==============================================================================
//
// RA_MultRandLightsFlicker
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_MultRandLightsFlicker(const AAction: Pradixaction_t);
var
  LParms: radixmultrandlightsflicker_p;
  LIndex: integer;
begin
  LParms := radixmultrandlightsflicker_p(@AAction.params);

  if LParms.on_off = 0 then
  begin
    if LParms.off_countdown <= 0 then
    begin
      for LIndex := 0 to 4 do
        if LParms.info[LIndex].sector >= 0 then
          TRadixMapExtraRoutines.RX_SetSectorLight(LParms.info[LIndex].sector, LParms.info[LIndex].on_light_level);
      LParms.on_countdown := RA_RandomInRange(LParms.on_min_delay, LParms.on_max_delay);
      LParms.on_off := 1;
    end
    else
      dec(LParms.off_countdown);
  end
  else
  begin
    if LParms.on_countdown <= 0 then
    begin
      for LIndex := 0 to 4 do
        if LParms.info[LIndex].sector >= 0 then
          TRadixMapExtraRoutines.RX_SetSectorLight(LParms.info[LIndex].sector, LParms.info[LIndex].off_light_level);
      LParms.off_countdown := RA_RandomInRange(LParms.off_min_delay, LParms.off_max_delay);
      LParms.on_off := 0;
    end
    else
      dec(LParms.on_countdown);
  end;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 34
type
  radixkillratio_t = packed record  // stile-ok: S06 historic name of the record
    trigger_number: integer;
    percentage: smallint;
  end;
  radixkillratio_p = ^radixkillratio_t;

//==============================================================================
//
// RA_KillRatio
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_KillRatio(const AAction: Pradixaction_t);
var
  LParms: radixkillratio_p;
  LRuntrigger: boolean;
  LMo: Pmobj_t;
  LThink: Pthinker_t;
  LLiving: integer;
begin
  LParms := radixkillratio_p(@AAction.params);

  LRuntrigger := TRadixActionRules.KillRatioReached(TRadixLogicRoutines.totalradixkills, TTickRoutines.P_World.Totals.Kills,
    TGameSession.Players[TRadixLogicRoutines.radixplayer].killcount, LParms.percentage);

  if not LRuntrigger and (TTickState.LevelTime and 31 = 0) then
  begin
    // JVAL: 20200429 - To compensate for dead enemies that the player didn't kill (count living radix map enemies)
    LLiving := 0;
    LThink := TTickState.ThinkerCap.next;
    while LThink <> @TTickState.ThinkerCap do
    begin
      if @LThink._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
      begin
        LMo := Pmobj_t(LThink);
        if (LMo.flags and MF_COUNTKILL <> 0) and (LMo.health > 0) and (not Assigned(LMo.player)) then
          if LMo.tid <> TRadixThingSpawnRules.NO_THING_ID then
            inc(LLiving);
      end;
      LThink := LThink.next;
    end;
    LRuntrigger := TRadixActionRules.KillRatioReachedByLiving(TRadixLogicRoutines.totalradixkills, LLiving, TTickRoutines.P_World.Totals.Kills,
      LParms.percentage);
  end;

  if LRuntrigger then
  begin
    TRadixLogicRoutines.RX_ActivateAndRunTrigger(LParms.trigger_number);
    AAction.suspend := 1; // JVAL: 20200414 - Disable action
  end;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 35
type
  radixhurtplayerexplosion_t = packed record  // stile-ok: S06 historic name of the record
    hit_points_at_center: integer;
    number_of_explosions: integer;
    x_coord: integer;
    y_coord: integer;
    height: integer;
    delta_x: integer;
    delta_y: integer;
    delay_length: integer;
    radious_one_third: integer;
    // RTL
    delay_cnt: integer;
  end;
  radixhurtplayerexplosion_p = ^radixhurtplayerexplosion_t;

//==============================================================================
//
// RA_HurtPlayerExplosion
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_HurtPlayerExplosion(const AAction: Pradixaction_t);
var
  LParms: radixhurtplayerexplosion_p;
  LX, LY, LZ: fixed_t;
  LX1, LY1, LZ1: fixed_t;
  LMo: Pmobj_t;
  LIndex: integer;
  LDist, LMaxdist: fixed_t;
  LDamage: integer;
  LMax_radius: integer;
begin
  LParms := radixhurtplayerexplosion_p(@AAction.params);

  if LParms.number_of_explosions <= 0 then
  begin
    AAction.suspend := 1;
    exit;
  end;

  if LParms.delay_cnt <= 0 then
  begin
    LX1 := TRadixMapExtraRoutines.RX_RadixX2Doom(LParms.x_coord, LParms.y_coord) * FRACUNIT;
    LY1 := TRadixMapExtraRoutines.RX_RadixY2Doom(LParms.x_coord, LParms.y_coord) * FRACUNIT;
    LZ1 := LParms.height * FRACUNIT;
    RA_SpawnExplosions(LX1, LY1, LZ1, LParms.radious_one_third, 1, LX, LY, LZ);
    LParms.x_coord := LParms.x_coord + LParms.delta_x;
    LParms.y_coord := LParms.y_coord + LParms.delta_y;
    LParms.delay_cnt := LParms.delay_length;
    dec(LParms.number_of_explosions);

    LMax_radius := LParms.radious_one_third * 3;
    for LIndex := 0 to MAXPLAYERS - 1 do
      if TGameSession.PlayerInGame[LIndex] then
      begin
        LMo := TGameSession.Players[LIndex].mo;
        if Assigned(LMo) then
        begin
          LMaxdist := 0;
          LDist := abs(LX - LMo.x);
          if LDist > LMaxdist then
            LMaxdist := LDist;
          LDist := abs(LY - LMo.y);
          if LDist > LMaxdist then
            LMaxdist := LDist;
          LDist := abs(LZ - LMo.z);
          if LDist > LMaxdist then
            LMaxdist := LDist;
          LDamage := TRadixActionRules.ExplosionDamage(LParms.hit_points_at_center, TRadixPlayerStateRoutines.PLAYERSPAWNSHIELD,
            LMax_radius, LMaxdist div FRACUNIT);
          if LDamage > 0 then
            TInteractionRoutines.P_DamageMobj(LMo, nil, nil, LDamage);
        end;
      end;
  end
  else
    dec(LParms.delay_cnt);
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 36
type
  radixswitchshadetype_t = packed record  // stile-ok: S06 historic name of the record
    sector_id: smallint;
    new_light_level: smallint; // Can be > 63, first 6 bits (0-63) is lightlevel, bits 7 & 8 are shade type?
  end;
  radixswitchshadetype_p = ^radixswitchshadetype_t;

//==============================================================================
//
// RA_SwitchShadeType
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_SwitchShadeType(const AAction: Pradixaction_t);
var
  LParms: radixswitchshadetype_p;
begin
  LParms := radixswitchshadetype_p(@AAction.params);

  TRadixMapExtraRoutines.RX_SetSectorLight(LParms.sector_id, LParms.new_light_level);

  AAction.suspend := 1;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 37
type
  radix6lightmovement_t = packed record  // stile-ok: S06 historic name of the record
    on_level: smallint; // 0-63
    off_level: smallint;  // 0-63
    delay: smallint; // 1-20 in radix.dat v2
    the_sectors: packed array[0..11] of smallint; // -1 -> no sector
    // RTL
    currid: integer;
    countdown: integer;
    initialized: boolean;
  end;
  radix6lightmovement_p = ^radix6lightmovement_t;

//==============================================================================
//
// RA_SixLightMovement
// As in Rad-X the delay of RADIX.DAT is not used: the light moves every tic
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_SixLightMovement(const AAction: Pradixaction_t);
var
  LParms: radix6lightmovement_p;
  LIndex: integer;
  LSecid: integer;
begin
  LParms := radix6lightmovement_p(@AAction.params);

  if not LParms.initialized then
  begin
    LParms.currid := -1;
    LParms.initialized := true;
  end;

  if LParms.countdown > 0 then
  begin
    dec(LParms.countdown);
    exit;
  end;

  inc(LParms.currid);
  if (LParms.currid < 0) or (LParms.currid >= 12) then
    LParms.currid := 0
  else if LParms.the_sectors[LParms.currid] = -1 then
    LParms.currid := 0;

  for LIndex := 0 to 11 do
  begin
    LSecid := LParms.the_sectors[LIndex];
    if LSecid >= 0 then
    begin
      if LIndex = LParms.currid then
        TRadixMapExtraRoutines.RX_SetSectorLight(LSecid, LParms.on_level)
      else
        TRadixMapExtraRoutines.RX_SetSectorLight(LSecid, LParms.off_level);
    end;
  end;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 38
type
  radixsurfacepowerup_t = packed record  // stile-ok: S06 historic name of the record
    sector_id: smallint;
    armour_inc: smallint;
    shield_inc: smallint;
    energy_inc: smallint;
  end;
  radixsurfacepowerup_p = ^radixsurfacepowerup_t;

//==============================================================================
//
// RA_SurfacePowerUp
// A craft in the sector gets armour, shield and energy every eight tics. The
// shield of the craft is the health of the player of Doom and of its body
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_SurfacePowerUp(const AAction: Pradixaction_t);
var
  LParms: radixsurfacepowerup_p;
  LIndex: integer;
  LP: Pplayer_t;
  LRp: Pradixplayer_t;
  LLimits: TRadixPilotLimits;
begin
  LParms := radixsurfacepowerup_p(@AAction.params);

  if TTickState.LevelTime and 7 <> 0 then
    exit;

  LLimits := TRadixPilotLimits.Default;
  for LIndex := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LIndex] and (Assigned(TGameSession.Players[LIndex].mo)) then
    begin
      LP := @TGameSession.Players[LIndex];
      if LP.playerstate <> PST_LIVE then
        continue;
      if TRadixMapExtraRoutines.RX_SectorIndex(Psubsector_t(LP.mo.subsector).sector) <> LParms.sector_id then
        continue;
      LRp := TRadixPlayerStateRoutines.RX_PlayerState(LP);
      LP.armorpoints := TDelphiRoutines.GetIntegerInRange(LP.armorpoints + LParms.armour_inc, 0, LLimits.MaxArmor);
      LP.health := TDelphiRoutines.GetIntegerInRange(LP.health + LParms.shield_inc, 0, PLAYERMAXSHIELD);
      if LP.health < 1 then
        LP.health := 1; // the surface does not kill: the old code left a craft with no shield alive
      LP.mo.health := LP.health;
      LRp.energy := TDelphiRoutines.GetIntegerInRange(LRp.energy + LParms.energy_inc, 0, LLimits.MaxEnergy);
    end;
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type 39
type
  radixsecretsprite_t = packed record  // stile-ok: S06 historic name of the record
    the_sectors: packed array[0..14] of smallint; // Sector value can be -1
  end;
  radixsecretsprite_p = ^radixsecretsprite_t;

//==============================================================================
//
// RA_SecretSprite
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_SecretSprite(const AAction: Pradixaction_t);
var
  LParms: radixsecretsprite_p;
  LIndex: integer;
  LSecid: integer;
begin
  LParms := radixsecretsprite_p(@AAction.params);

  for LIndex := 0 to 14 do
  begin
    LSecid := LParms.the_sectors[LIndex];
    if RA_ValidSector(LSecid) then
      if TSetupBaseRoutines.sectors[LSecid].special and SECRET_MASK = 0 then
      begin
        TSetupBaseRoutines.sectors[LSecid].special := TSetupBaseRoutines.sectors[LSecid].special or SECRET_MASK; // JVAL: 20200311 -> Use BOOM generalized type
        TTickRoutines.P_World.Totals.CountSecret;
      end;
  end;

  AAction.suspend := 1;
end;

//==============================================================================
//
// RA_BossEyeHandler
// Sprite type 40: nothing in Rad-X either (the wall of the eye of the boss)
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_BossEyeHandler(const AAction: Pradixaction_t);
begin
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 41
type
  radixvertexplosion_t = packed record  // stile-ok: S06 historic name of the record
    number_of_explosions: integer;
    x_coord: integer;
    y_coord: integer;
    height: integer;
    delta_x: integer;
    delta_y: integer;
    delta_height: integer;
    delay_length: integer; // Value 2-3 inside dat files
    radious_one_third: integer;
    number_of_bitmaps_per: smallint;
    // RTL
    delay_cnt: integer;
  end;
  radixvertexplosion_p = ^radixvertexplosion_t;

//==============================================================================
//
// RA_VertExplosion
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_VertExplosion(const AAction: Pradixaction_t);
var
  LParms: radixvertexplosion_p;
  LX, LY, LZ: fixed_t;
  LX1, LY1, LZ1: fixed_t;
begin
  LParms := radixvertexplosion_p(@AAction.params);

  if LParms.number_of_explosions <= 0 then
  begin
    AAction.suspend := 1;
    exit;
  end;

  if LParms.delay_cnt <= 0 then
  begin
    LX1 := TRadixMapExtraRoutines.RX_RadixX2Doom(LParms.x_coord, LParms.y_coord) * FRACUNIT;
    LY1 := TRadixMapExtraRoutines.RX_RadixY2Doom(LParms.x_coord, LParms.y_coord) * FRACUNIT;
    LZ1 := LParms.height * FRACUNIT;
    RA_SpawnExplosions(LX1, LY1, LZ1, LParms.radious_one_third, LParms.number_of_bitmaps_per, LX, LY, LZ);
    if LParms.number_of_explosions and 1 <> 0 then // JVAL: 20200506 - Do not bottleneck sound system
      TRadixCodePointersRoutines.RX_AmbientSound(LX1, LY1, 'radix/SndExplode');
    LParms.x_coord := LParms.x_coord + LParms.delta_x;
    LParms.y_coord := LParms.y_coord + LParms.delta_y;
    LParms.height := LParms.height + LParms.delta_height;
    LParms.delay_cnt := LParms.delay_length;
    dec(LParms.number_of_explosions);
  end
  else
    dec(LParms.delay_cnt);
end;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 42
type
  radixchangeflooroffsets_t = packed record  // stile-ok: S06 historic name of the record
    sector: smallint;
    x_offs: smallint;
    y_offs: smallint;
  end;
  radixchangeflooroffsets_p = ^radixchangeflooroffsets_t;

//==============================================================================
//
// RA_ChangeFloorOffsets
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_ChangeFloorOffsets(const AAction: Pradixaction_t);
var
  LParms: radixchangeflooroffsets_p;
  LSec: Psector_t;
begin
  LParms := radixchangeflooroffsets_p(@AAction.params);

  if not RA_ValidSector(LParms.sector) then
    exit;

  LSec := @TSetupBaseRoutines.sectors[LParms.sector];
  LSec.floor_xoffs := LSec.floor_xoffs + LParms.x_offs * FRACUNIT;
  LSec.floor_yoffs := LSec.floor_yoffs + LParms.y_offs * FRACUNIT;
end;

const
  MASSIVELIGHTSECTORS = 41;

////////////////////////////////////////////////////////////////////////////////
// Sprite type = 43
type
  radixmassivelightmovement_t = packed record  // stile-ok: S06 historic name of the record
    on_light_level: smallint;
    off_light_level: smallint;
    speed: smallint;
    the_sectors: packed array[0..MASSIVELIGHTSECTORS - 1] of smallint;  // Sector can be -1
    //RTL
    currsectoridx: integer;
    countdown: integer;
  end;
  radixmassivelightmovement_p = ^radixmassivelightmovement_t;

//==============================================================================
//
// RA_MassiveLightMovement
//
//==============================================================================
class procedure TRadixActionsRoutines.RA_MassiveLightMovement(const AAction: Pradixaction_t);
var
  LParms: radixmassivelightmovement_p;
  LIndex: integer;
  LSecid: integer;
begin
  LParms := radixmassivelightmovement_p(@AAction.params);

  if LParms.countdown <= 0 then
    LParms.countdown := LParms.speed;

  dec(LParms.countdown);
  if LParms.countdown <= 0 then
  begin
    for LIndex := 0 to MASSIVELIGHTSECTORS - 1 do
    begin
      LSecid := LParms.the_sectors[LIndex];
      if LSecid >= 0 then
      begin
        if LIndex = LParms.currsectoridx then
          TRadixMapExtraRoutines.RX_SetSectorLight(LSecid, LParms.on_light_level)
        else
          TRadixMapExtraRoutines.RX_SetSectorLight(LSecid, LParms.off_light_level);
      end;
    end;
    inc(LParms.currsectoridx);
    if (LParms.currsectoridx < 0) or (LParms.currsectoridx >= MASSIVELIGHTSECTORS) then
      LParms.currsectoridx := 0
    else if LParms.the_sectors[LParms.currsectoridx] < 0 then
      LParms.currsectoridx := 0;
  end;
end;

//==============================================================================
//
// RX_RunAction
//
//==============================================================================
class procedure TRadixActionsRoutines.RX_RunAction(const AAction: Pradixaction_t);
begin
  case AAction.ActionType of
    RADIX_ACTION_SCROLLING_WALL: RA_ScrollingWall(AAction);
    RADIX_ACTION_MOVING_SURFACE: RA_MovingSurface(AAction);
    RADIX_ACTION_SWITCH_WALL_BITMAP: RA_SwitchWallBitmap(AAction);
    RADIX_ACTION_SWITCH_SECTOR_BITMAP: RA_SwitchSecBitmap(AAction);
    RADIX_ACTION_TOGGLE_WALL_BITMAP: RA_ToggleWallBitmap(AAction);
    RADIX_ACTION_TOGGLE_SECTOR_BITMAP: RA_ToggleSecBitmap(AAction);
    RADIX_ACTION_CIRCLE_BITMAP: RA_CircleBitmap(AAction);
    RADIX_ACTION_LIGHT_FLICKER: RA_LightFlicker(AAction);
    RADIX_ACTION_LIGHTS_OFF: RA_LightsOff(AAction);
    RADIX_ACTION_LIGHTS_ON: RA_LightsOn(AAction);
    RADIX_ACTION_LIGHT_OSCILLATE: RA_LightOscilate(AAction);
    RADIX_ACTION_PLANE_TELEPORT: RA_PlaneTeleport(AAction);
    RADIX_ACTION_PLANE_TRANSPO: RA_PlaneTranspo(AAction);
    RADIX_ACTION_NEW_MOVING_SURFACE: RA_NewMovingSurface(AAction);
    RADIX_ACTION_PLAY_SOUND: RA_PlaySound(AAction);
    RADIX_ACTION_RANDOM_LIGHTS_FLICKER: RA_RandLightsFlicker(AAction);
    RADIX_ACTION_END_OF_LEVEL: RA_EndOfLevel(AAction);
    RADIX_ACTION_SPRITE_TRIGGER_ACTIVATE: RA_SpriteTriggerActivate(AAction);
    RADIX_ACTION_SECTOR_BASED_GRAVITY: RA_SectorBasedGravity(AAction);
    RADIX_ACTION_DEACTIVATE_TRIGGER: RA_DeactivateTrigger(AAction);
    RADIX_ACTION_ACTIVATE_TRIGGER: RA_ActivateTrigger(AAction);
    RADIX_ACTION_COMPLETE_MISSILE_WALL: RA_CompleteMissileWall(AAction);
    RADIX_ACTION_SCANNER_JAM: RA_ScannerJam(AAction);
    RADIX_ACTION_PRINT_MESSAGE: RA_PrintMessage(AAction);
    RADIX_ACTION_FLOOR_MISSILE_WALL: RA_FloorMissileWall(AAction);
    RADIX_ACTION_CEILING_MISSILE_WALL: RA_CeilingMissileWall(AAction);
    RADIX_ACTION_BIG_SPRITE_TRIGGER: RA_BigSpriteTrig(AAction);
    RADIX_ACTION_MASSIVE_EXPLOSION: RA_MassiveExplosion(AAction);
    RADIX_ACTION_WALL_DEAD_CHECK: RA_WallDeadCheck(AAction);
    RADIX_ACTION_SECONDARY_OBJECTIVE: RA_SecondaryObjective(AAction);
    RADIX_ACTION_SEEK_COMPLETE_MISSILE_WALL: RA_SeekCompleteMissileWall(AAction);
    RADIX_ACTION_LIGHT_MOVEMENT: RA_LightMovement(AAction);
    RADIX_ACTION_MULTIPLE_LIGHT_OSCILLATE: RA_MultLightOscilate(AAction);
    RADIX_ACTION_MULTIPLE_RANDOM_LIGHTS_FLICKER: RA_MultRandLightsFlicker(AAction);
    RADIX_ACTION_KILL_RATIO: RA_KillRatio(AAction);
    RADIX_ACTION_HURT_PLAYER_EXPLOSION: RA_HurtPlayerExplosion(AAction);
    RADIX_ACTION_SWITCH_SHADE_TYPE: RA_SwitchShadeType(AAction);
    RADIX_ACTION_SIX_LIGHT_MOVEMENT: RA_SixLightMovement(AAction);
    RADIX_ACTION_SURFACE_POWER_UP: RA_SurfacePowerUp(AAction);
    RADIX_ACTION_SECRET_SPRITE: RA_SecretSprite(AAction);
    RADIX_ACTION_BOSS_EYE_HANDLER: RA_BossEyeHandler(AAction);
    RADIX_ACTION_VERTICAL_EXPLOSION: RA_VertExplosion(AAction);
    RADIX_ACTION_CHANGE_FLOOR_OFFSETS: RA_ChangeFloorOffsets(AAction);
    RADIX_ACTION_MASSIVE_LIGHT_MOVEMENT: RA_MassiveLightMovement(AAction);
  end;
end;

end.
