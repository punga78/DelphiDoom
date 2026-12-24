{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - a thing hits a liquid floor (P_HitFloor)               }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.World.HitFloor;

interface

uses
  p_mobj_h;

type
  /// <summary>
  ///   P_HitFloor for Doom and Strife (issue #185, step 2c-4): the two copies were one routine;
  ///   what a game does differently is in TMobjGameRules of the game (HitFloorIgnoredByVersion,
  ///   NukageSplashZ, NukageSplashSound). Heretic and Hexen have another routine (the order of
  ///   the checks, the splashes that are not asked for, the terrain of their own) and keep their
  ///   methods: their projects do not compile this unit
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface
  /// </remarks>
  TMobjHitFloor = class sealed
  public
    /// <summary>
    ///   Called when a thing lands on the floor: splashes on water, lava, sludge and nukage.
    ///   Gives the type of floor (FLOOR_SOLID when there is no splash)
    /// </summary>
    class function Hit(AThing: Pmobj_t): integer; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  m_fixed,
  info_h,
  r_defs,
  g_game,
  m_rnd,
  p_local,
  p_mobj,
  s_sound,
  sounddata,
  DelphiDoom.Engine.World.MobjRules;

class function TMobjHitFloor.Hit(AThing: Pmobj_t): integer;
var
  LMo: Pmobj_t;
  LSec: Psector_t;
  LZ: fixed_t; // JVAL: 3d Floors
  LSs: Psubsector_t;
begin
  result := FLOOR_SOLID;

  // don't splash if has MF2_EX_NOHITFLOOR flag
  if AThing.flags2_ex and MF2_EX_NOHITFLOOR <> 0 then
    exit;

  // Exit if playing old engine demo or in compatibility mode
  if TGameRoutines.G_NeedsCompatibilityMode then
    exit;

  if TMobjGameRules.HitFloorIgnoredByVersion then
    exit;

  LSs := AThing.subsector;

  if LSs.flags and SSF_BRIDGE <> 0 then
    if TGameRoutines.G_PlayingEngineVersion >= VERSION204 then
      exit;

  LSec := LSs.sector;
  // don't splash if landing on the edge above water/lava/etc....
  if AThing.floorz <> LSec.floorheight then
    exit;

  if LSec.heightsec <> -1 then
    exit;

  // JVAL: 3d Floors
  if TGameRoutines.G_PlayingEngineVersion >= VERSION122 then
    LZ := AThing.floorz
  else
    LZ := ONFLOORZ;

  case TMobjBaseRoutines.P_GetThingFloorType(AThing) of
    FLOOR_WATER:
      begin
      // JVAL
      // If we record a demo or playing demo (version > 114)
      // then we force splashes
        if TEngineMapBlockRoutines.allowterrainsplashes or TGameSession.DemoRecording or TGameSession.DemoPlayback then
        begin
          TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, LZ, TSplashTypes.MT_SPLASHBASE);
          LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, LZ, TSplashTypes.MT_SPLASH);
          LMo.target := AThing;
          LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
          LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
          LMo.momz := 2 * FRACUNIT + (TEngineRandomRoutines.P_Random * 256);
          TSoundRoutines.S_StartSound(LMo, Ord(sfx_gloop));
        end;
        result := FLOOR_WATER;
        exit;
      end;
    FLOOR_LAVA:
      begin
        if TEngineMapBlockRoutines.allowterrainsplashes or TGameSession.DemoRecording or TGameSession.DemoPlayback then
        begin
          TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, LZ, TSplashTypes.MT_LAVASPLASH);
          LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, LZ, TSplashTypes.MT_LAVASMOKE);
          LMo.momz := FRACUNIT + (TEngineRandomRoutines.P_Random * 128);
          TSoundRoutines.S_StartSound(LMo, Ord(sfx_burn));
        end;
        result := FLOOR_LAVA;
        exit;
      end;
    FLOOR_SLUDGE:
      begin
        if TEngineMapBlockRoutines.allowterrainsplashes or TGameSession.DemoRecording or TGameSession.DemoPlayback then
        begin
          TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, LZ, TSplashTypes.MT_SLUDGESPLASH);
          LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, LZ, TSplashTypes.MT_SLUDGECHUNK);
          LMo.target := AThing;
          LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
          LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
          LMo.momz := FRACUNIT + (TEngineRandomRoutines.P_Random * 256);
          TSoundRoutines.S_StartSound(LMo, Ord(sfx_sgloop));
        end;
        result := FLOOR_SLUDGE;
        exit;
      end;
    FLOOR_NUKAGE:
      begin
        if TEngineMapBlockRoutines.allowterrainsplashes or TGameSession.DemoRecording or TGameSession.DemoPlayback then
        begin
          TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, TMobjGameRules.NukageSplashZ(LZ), TSplashTypes.MT_NUKAGESPLASH);
          LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, TMobjGameRules.NukageSplashZ(LZ), TSplashTypes.MT_NUKAGECHUNK);
          LMo.target := AThing;
          LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
          LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
          LMo.momz := FRACUNIT + (TEngineRandomRoutines.P_Random * 256);
          TSoundRoutines.S_StartSound(LMo, TMobjGameRules.NukageSplashSound);
        end;
        result := FLOOR_NUKAGE;
        exit;
      end;
  end;
end;

end.
