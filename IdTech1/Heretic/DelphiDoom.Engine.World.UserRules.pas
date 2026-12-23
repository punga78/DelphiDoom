{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Heretic for the player (p_user)           }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.UserRules;

{$I Doom32.inc}

interface

uses
  doomdef,
  d_player,
  m_fixed,
  tables,
  d_ticcmd;

type
  /// <summary>
  ///   What Heretic does in the player code of p_user (issue #185, step 2f-1). The routines that
  ///   are the same in the games are in IdTech1\Base\p_user.pas; the ones that only this game has stay here
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface
  /// </remarks>
  TUserGameRules = class sealed
  public
    const
      /// <summary>The slopes version of P_SlopesCalcHeight keeps the old view height when the player is in the air</summary>
      KeepsOldViewZInAir = True;
      /// <summary>The distance from the floor under which the view height is not let to go (slopes version)</summary>
      SlopesFloorMargin = 4 * FRACUNIT;
      /// <summary>P_DeathThink is a method of the rules (Hexen: the skull and the ice chunk, the poison, the palette, the reborn state)</summary>
      OwnsDeathThink = False;
      /// <summary>The jump and the crouch work out of the new engine too (Strife); the other games run them only in it</summary>
      JumpsAlways = False;
      /// <summary>P_PlayerThink starts by leaving when the player has no thing</summary>
      GuardsNilMobj = False;

    /// <summary>Sets onground, the state of the player towards the floor</summary>
    class procedure SetOnGround(const APlayer: Pplayer_t); static;
    /// <summary>The sector or the map forbids the jump</summary>
    class function MapNoJump: boolean; static;
    /// <summary>The sector or the map forbids the crouch</summary>
    class function MapNoCrouch: boolean; static;
    /// <summary>The movement of the player for the commands of the tic (thrust, flight, the running state)</summary>
    class procedure MoveByCommand(const APlayer: Pplayer_t; const ACmd: Pticcmd_t; const ACmd_jump, ACmd_crouch: byte); static;
    /// <summary>The look up and down of the command</summary>
    class function LookUpDown(const ACmd: Pticcmd_t): integer; static; inline;
    /// <summary>The player turns to a target: the look commands only center the view (Doom, Strife)</summary>
    class function AimsAtTarget(const APlayer: Pplayer_t): boolean; static; inline;
    /// <summary>What comes after the movement and the look (Heretic, Hexen: the flight)</summary>
    class procedure AfterMove(const APlayer: Pplayer_t; const ACmd: Pticcmd_t); static;
    /// <summary>The slot of the inventory has nothing in it (Hexen only checks: a safety)</summary>
    class function SlotIsEmpty(const APlayer: Pplayer_t; const ASlot: integer): boolean; static;
    /// <summary>The artifact slot that the compaction left free is cleared (Hexen)</summary>
    class procedure ClearFreedSlot(const APlayer: Pplayer_t); static;
    /// <summary>
    ///   Death handling hook of Heretic's player rules; it does nothing because Heretic uses the common death logic.
    /// </summary>
    class procedure DeathThink(APlayer: Pplayer_t); static;
    /// <summary>The player thinker (called every tic for every player)</summary>
    class procedure PlayerThink(APlayer: Pplayer_t); static;
    /// <summary>What the player does before the move (Doom, Strife: turn towards a target; Heretic: the chicken)</summary>
    class procedure BeforeMove(const APlayer: Pplayer_t); static;
    /// <summary>What comes after the special sectors (Heretic: the artifacts; Strife: the breath and the inventory)</summary>
    class procedure AfterSector(const APlayer: Pplayer_t; const ACmd: Pticcmd_t); static;
    /// <summary>The change of the weapon the buttons ask for</summary>
    class procedure ChangeWeapon(const APlayer: Pplayer_t; const ACmd: Pticcmd_t); static;
    /// <summary>What comes before the use of the lines (Strife: the dialogs)</summary>
    class procedure BeforeUseLines(const APlayer: Pplayer_t); static;
    /// <summary>What comes before the weapon sprites move (Heretic: the chicken counter)</summary>
    class procedure BeforePsprites(const APlayer: Pplayer_t); static;
    /// <summary>The counters of the powers and of the screen effects</summary>
    class procedure CountDown(const APlayer: Pplayer_t); static;
    /// <summary>The colormap of the view</summary>
    class procedure Colormap(const APlayer: Pplayer_t); static;
    /// <summary>The last thing of the thinker (Doom: the breath of the player)</summary>
    class procedure AtEnd(const APlayer: Pplayer_t); static;
    /// <summary>The thrust of P_Thrust: Heretic and Hexen weaken it on ice and keep it when flying</summary>
    class function ThrustMove(const APlayer: Pplayer_t; const AMove: fixed_t): fixed_t; static;
    /// <summary>The bob of a player that flies is fixed (Heretic, Hexen)</summary>
    class function FlyBobs(const APlayer: Pplayer_t): boolean; static; inline;
    /// <summary>The player is a chicken (Heretic) or a pig (Hexen): no crouch, lower view</summary>
    class function IsMorphed(const APlayer: Pplayer_t): boolean; static; inline;
    /// <summary>What a game does to the view height before the ceiling clamp (feet in water)</summary>
    class procedure AdjustViewZ(const APlayer: Pplayer_t); static; inline;
    /// <summary>What a game does to the view height after the ceiling clamp (the floor clamp)</summary>
    class procedure ClampViewZ(const APlayer: Pplayer_t); static; inline;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TUserRoutines = class sealed
  public
    //==============================================================================
    //
    // P_PlayerUseArtifact
    //
    //==============================================================================
    /// <summary>
    ///   Uses the artifact of the given type from the player's inventory and removes one from the slot if it was
    ///   actually used.
    /// </summary>
    class procedure P_PlayerUseArtifact(APlayer: Pplayer_t; AArti: artitype_t); static;

    //==============================================================================
    //
    // P_UndoPlayerChicken
    //
    //==============================================================================
    /// <summary>
    ///   Turns a chicken player back into a normal player at the same position if there is room; returns False when
    ///   blocked.
    /// </summary>
    class function P_UndoPlayerChicken(APlayer: Pplayer_t): boolean; static;

    //==============================================================================
    //
    // P_UseArtifact
    //
    //==============================================================================
    /// <summary>
    ///   Applies the effect of an artifact (invulnerability, health, fly, torch, bombs, tome of power and so on);
    ///   returns False when it cannot be used.
    /// </summary>
    class function P_UseArtifact(APlayer: Pplayer_t; AArti: artitype_t): boolean; static;
  end;


implementation

uses
  d_delphi,
  d_event,
  info_h,
  info,
  m_rnd,
{$IFDEF DEBUG}
  i_io,
{$ENDIF}
  g_game,
  p_common,
  p_mobj_h,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules,
  p_tick,
  p_pspr,
  DelphiDoom.Engine.World.PspriteRules,
  p_local,
  p_playertrace,
  p_friends,
  p_setup,    // JVAL: 3d Floors
  p_slopes,   // JVAL: Slopes
  p_3dfloors, // JVAL: Slopes
  p_spec_h,
  p_spec,
  p_map,
  p_telept,
  p_inter,
  DelphiDoom.Engine.World.InterRules,
  r_main,
  r_defs,
  sb_bar,
  sounddata,
  s_sound,
  p_user,
  DelphiDoom.Engine.World.PlayerThinker,
  DelphiDoom.Engine.World.PlayerColormap,
  DelphiDoom.Engine.World.PlayerArtifacts;


type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TUserLocalRoutines = class sealed
  public
    class procedure P_ChickenPlayerThink(APlayer: Pplayer_t); static;
    class procedure P_ArtiTele(APlayer: Pplayer_t); static;
  end;

//----------------------------------------------------------------------------
//
// PROC P_ChickenPlayerThink
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TUserLocalRoutines.P_ChickenPlayerThink(APlayer: Pplayer_t);
var
  LPmo: Pmobj_t;
begin
  if APlayer.health > 0 then
  begin // Handle beak movement
    THereticWeaponActions.P_UpdateBeak(APlayer, @APlayer.psprites[ps_weapon]);
  end;

  if APlayer.chickenTics and 15 <> 0 then
    exit;

  LPmo := APlayer.mo;
  if (LPmo.momx + LPmo.momy = 0) and (TEngineRandomRoutines.P_Random < 160) then
  begin // Twitch view angle
    LPmo.angle := LPmo.angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 19);
  end;

  if (LPmo.z <= LPmo.floorz) and (TEngineRandomRoutines.P_Random < 32) then
  begin // Jump and noise
    LPmo.momz := LPmo.momz + FRACUNIT;
    TMobjBaseRoutines.P_SetMobjState(LPmo, S_CHICPLAY_PAIN);
    exit;
  end;

  if TEngineRandomRoutines.P_Random < 48 then // Just noise
    TSoundRoutines.S_StartSound(LPmo, Ord(sfx_chicact));
end;

//----------------------------------------------------------------------------
//
// PROC P_ArtiTele
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TUserLocalRoutines.P_ArtiTele(APlayer: Pplayer_t);
var
  LI: integer;
  LSelections: integer;
  LDestX: fixed_t;
  LDestY: fixed_t;
  LDestAngle: angle_t;
begin
  if TGameSession.DeathMatch <> 0 then
  begin
    LSelections := TSetupBaseRoutines.deathmatch_p;
    LI := TEngineRandomRoutines.P_Random mod LSelections;
    LDestX := TSetupBaseRoutines.deathmatchstarts[LI].x * FRACUNIT;
    LDestY := TSetupBaseRoutines.deathmatchstarts[LI].y * FRACUNIT;
    if APlayer.mo.flags2_ex and MF2_EX_PRECISESPAWNANGLE <> 0 then
      LDestAngle := ANG1 * TSetupBaseRoutines.deathmatchstarts[LI].angle
    else
      LDestAngle := ANG45 * (TSetupBaseRoutines.deathmatchstarts[LI].angle div 45);
  end
  else
  begin
    LDestX := TSetupBaseRoutines.playerstarts[0].x * FRACUNIT;
    LDestY := TSetupBaseRoutines.playerstarts[0].y * FRACUNIT;
    if APlayer.mo.flags2_ex and MF2_EX_PRECISESPAWNANGLE <> 0 then
      LDestAngle := ANG1 * TSetupBaseRoutines.playerstarts[0].angle
    else
      LDestAngle := ANG45 * (TSetupBaseRoutines.playerstarts[0].angle div 45);
  end;
  TTeleportRoutines.P_Teleport(APlayer.mo, LDestX, LDestY, LDestAngle);
  TSoundRoutines.S_StartSound(nil, Ord(sfx_wpnup)); // Full volume laugh
end;

//----------------------------------------------------------------------------
//
// PROC P_PlayerNextArtifact
//
//----------------------------------------------------------------------------
//
//----------------------------------------------------------------------------
//
// PROC P_PlayerUseArtifact
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TUserRoutines.P_PlayerUseArtifact(APlayer: Pplayer_t; AArti: artitype_t);
var
  LI: integer;
begin
  for LI := 0 to APlayer.inventorySlotNum - 1 do
  begin
    if APlayer.inventory[LI]._type = Ord(AArti) then
    begin // Found match - try to use
      if P_UseArtifact(APlayer, AArti) then
      begin // Artifact was used - remove it from inventory
        TPlayerArtifactRoutines.P_PlayerRemoveArtifact(APlayer, LI);
        if APlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
        begin
          TSoundRoutines.S_StartSound(nil, Ord(sfx_artiuse));
          TStatusBarRoutines.ArtifactFlash := 4;
        end
      end
      else // Unable to use artifact, advance pointer
        TPlayerArtifactRoutines.P_PlayerNextArtifact(APlayer);
      break;
    end;
  end;
end;

//----------------------------------------------------------------------------
//
// FUNC P_UseArtifact
//
// Returns true if artifact was used.
//
//----------------------------------------------------------------------------
//
//==============================================================================
class function TUserRoutines.P_UseArtifact(APlayer: Pplayer_t; AArti: artitype_t): boolean;
var
  LMo: Pmobj_t;
  LAngle: angle_t;
  LOffs: integer;
begin
  case AArti of
    arti_invulnerability:
      begin
        if not TInterRoutines.P_GivePower(APlayer, Ord(pw_invulnerability)) then
        begin
          result := false;
          exit;
        end;
      end;
    arti_invisibility:
      begin
        if not TInterRoutines.P_GivePower(APlayer, Ord(pw_invisibility)) then
        begin
          result := false;
          exit;
        end;
      end;
    arti_health:
      begin
        if not TInteractionRoutines.P_GiveBody(APlayer, 25) then
        begin
          result := false;
          exit;
        end;
      end;
    arti_superhealth:
      begin
        if not TInteractionRoutines.P_GiveBody(APlayer, 100) then
        begin
          result := false;
          exit;
        end;
      end;
    arti_tomeofpower:
      begin
        if APlayer.chickenTics <> 0 then
        begin // Attempt to undo chicken
          if P_UndoPlayerChicken(APlayer) = false then
            TInteractionRoutines.P_DamageMobj(APlayer.mo, nil, nil, 10000)
          else
          begin // Succeeded
            APlayer.chickenTics := 0;
            TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_wpnup));
          end;
        end
        else
        begin
          if not TInterRoutines.P_GivePower(APlayer, Ord(pw_weaponlevel2)) then
          begin
            result := false;
            exit;
          end;

          if APlayer.readyweapon = wp_staff then
            TPspriteRoutines.P_SetPsprite(APlayer, ps_weapon, S_STAFFREADY2_1)
          else if APlayer.readyweapon = wp_gauntlets then
            TPspriteRoutines.P_SetPsprite(APlayer, ps_weapon, S_GAUNTLETREADY2_1);
        end;
      end;
    arti_torch:
      begin
        if not TInterRoutines.P_GivePower(APlayer, Ord(pw_infrared)) then
        begin
          result := false;
          exit;
        end;
      end;
    arti_firebomb:
      begin
        LAngle := APlayer.mo.angle shr ANGLETOFINESHIFT;
        if APlayer.mo.flags2 and MF2_FEETARECLIPPED <> 0 then
          LOffs := 1
        else
          LOffs := 0;
        LMo := TMobjBaseRoutines.P_SpawnMobj(APlayer.mo.x + 24 * TEngineTableRoutines.finecosine[LAngle],
                          APlayer.mo.y + 24 * TEngineTableRoutines.finesine[LAngle],
                          APlayer.mo.z - 15 * FRACUNIT * LOffs,
                          Ord(MT_FIREBOMB));
        LMo.target := APlayer.mo;
      end;
    arti_egg:
      begin
        LMo := APlayer.mo;
        TMobjBaseRoutines.P_SpawnPlayerMissile(LMo, Ord(MT_EGGFX));
        TMobjRoutines.P_SPMAngle(LMo, Ord(MT_EGGFX), LMo.angle - (ANG45 div 6));
        TMobjRoutines.P_SPMAngle(LMo, Ord(MT_EGGFX), LMo.angle + (ANG45 div 6));
        TMobjRoutines.P_SPMAngle(LMo, Ord(MT_EGGFX), LMo.angle - (ANG45 div 3));
        TMobjRoutines.P_SPMAngle(LMo, Ord(MT_EGGFX), LMo.angle + (ANG45 div 3));
      end;
    arti_fly:
      begin
        if not TInterRoutines.P_GivePower(APlayer, Ord(pw_flight)) then
        begin
          result := false;
          exit;
        end;
      end;
    arti_teleport:
      begin
        TUserLocalRoutines.P_ArtiTele(APlayer);
      end
    else
      begin
        result := false;
        exit;
      end;
  end;

  result := true;
end;

//----------------------------------------------------------------------------
//
// FUNC P_GetPlayerNum
//
//----------------------------------------------------------------------------
//
//==============================================================================
//----------------------------------------------------------------------------
//
// FUNC P_UndoPlayerChicken
//
//----------------------------------------------------------------------------
//
//==============================================================================
class function TUserRoutines.P_UndoPlayerChicken(APlayer: Pplayer_t): boolean;
var
  LFog: Pmobj_t;
  LMo: Pmobj_t;
  LPmo: Pmobj_t;
  LX: fixed_t;
  LY: fixed_t;
  LZ: fixed_t ;
  LAngle: angle_t;
  LPlayerNum: integer;
  LWeapon: weapontype_t;
  LOldFlags: integer;
  LOldFlags2: integer;
begin
  LPmo := APlayer.mo;
  LX := LPmo.x;
  LY := LPmo.y;
  LZ := LPmo.z;
  LAngle := LPmo.angle;
  LWeapon := weapontype_t(LPmo.special1);
  LOldFlags := LPmo.flags;
  LOldFlags2 := LPmo.flags2;
  TMobjBaseRoutines.P_SetMobjState(LPmo, S_FREETARGMOBJ);
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_PLAYER));
  if not TMapBaseRoutines.P_TestMobjLocation(LMo) then
  begin // Didn't fit
    TMobjBaseRoutines.P_RemoveMobj(LMo);
    LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_CHICPLAYER));
    LMo.angle := LAngle;
    LMo.health := APlayer.health;
    LMo.special1 := Ord(LWeapon);
    LMo.player := APlayer;
    LMo.flags := LOldFlags;
    LMo.flags2 := LOldFlags2;
    APlayer.mo := LMo;
    APlayer.chickenTics := 2 * TICRATE;
    result := false;
    exit;
  end;

  LPlayerNum := TPlayerArtifactRoutines.P_GetPlayerNum(APlayer);
  if LPlayerNum <> 0 then // Set color translation
    LMo.flags := LMo.flags or (LPlayerNum shl MF_TRANSSHIFT);

  LMo.angle := LAngle;
  LMo.player := APlayer;
  LMo.reactiontime := 18;
  if LOldFlags2 and MF2_FLY <> 0 then
  begin
    LMo.flags2 := LMo.flags2 or MF2_FLY;
    LMo.flags := LMo.flags or MF_NOGRAVITY;
  end;
  APlayer.chickenTics := 0;
  APlayer.powers[Ord(pw_weaponlevel2)] := 0;
  APlayer.health := TInfoRoutines.mobjinfo[Ord(MT_PLAYER)].spawnhealth;
  LMo.health := TInfoRoutines.mobjinfo[Ord(MT_PLAYER)].spawnhealth;
  APlayer.mo := LMo;
  LAngle := LAngle shr ANGLETOFINESHIFT;
  LFog := TMobjBaseRoutines.P_SpawnMobj(LX + 20 * TEngineTableRoutines.finecosine[LAngle], LY + 20 * TEngineTableRoutines.finesine[LAngle], LZ + TELEFOGHEIGHT, Ord(MT_TFOG));
  TSoundRoutines.S_StartSound(LFog, Ord(sfx_telept));
  THereticWeaponActions.P_PostChickenWeapon(APlayer, LWeapon);
  result := true;
end;

//==============================================================================
//
// TUserGameRules.ThrustMove
//
//==============================================================================
class function TUserGameRules.ThrustMove(const APlayer: Pplayer_t; const AMove: fixed_t): fixed_t;
begin
  if (APlayer.powers[Ord(pw_flight)] <> 0) and (APlayer.mo.z > APlayer.mo.floorz) then
    result := AMove
  else if Psubsector_t(APlayer.mo.subsector).sector.special = 15 then // Friction_Low
    result := AMove div 4
  else
    result := AMove;
end;

//==============================================================================
//
// TUserGameRules.FlyBobs
//
//==============================================================================
class function TUserGameRules.FlyBobs(const APlayer: Pplayer_t): boolean;
begin
  result := (APlayer.mo.flags2 and MF2_FLY <> 0) and not TPlayerThinkRoutines.onground;
end;

//==============================================================================
//
// TUserGameRules.IsMorphed
//
//==============================================================================
class function TUserGameRules.IsMorphed(const APlayer: Pplayer_t): boolean;
begin
  result := APlayer.chickenTics <> 0;
end;

//==============================================================================
//
// TUserGameRules.AdjustViewZ
//
//==============================================================================
class procedure TUserGameRules.AdjustViewZ(const APlayer: Pplayer_t);
begin
end;

//==============================================================================
//
// TUserGameRules.ClampViewZ
//
//==============================================================================
class procedure TUserGameRules.ClampViewZ(const APlayer: Pplayer_t);
begin
  if APlayer.viewz < APlayer.mo.floorz + 4 * FRACUNIT then
    APlayer.viewz := APlayer.mo.floorz + 4 * FRACUNIT;
end;

//==============================================================================
//
// TUserGameRules.DeathThink
//
//==============================================================================
class procedure TUserGameRules.DeathThink(APlayer: Pplayer_t);
begin
end;

//==============================================================================
//
// TUserGameRules.SetOnGround
//
//==============================================================================
class procedure TUserGameRules.SetOnGround(const APlayer: Pplayer_t);
begin
  TPlayerThinkRoutines.onground := (APlayer.mo.z <= APlayer.mo.floorz) or (APlayer.mo.flags2 and MF2_ONMOBJ <> 0);
end;

//==============================================================================
//
// TUserGameRules.MapNoJump
//
//==============================================================================
class function TUserGameRules.MapNoJump: boolean;
begin
  result := (Assigned(TGameSession.GameMapInfo)) and TGameSession.GameMapInfo.nojump;
end;

//==============================================================================
//
// TUserGameRules.MapNoCrouch
//
//==============================================================================
class function TUserGameRules.MapNoCrouch: boolean;
begin
  result := (Assigned(TGameSession.GameMapInfo)) and TGameSession.GameMapInfo.nocrouch;
end;

//==============================================================================
//
// TUserGameRules.MoveByCommand
//
//==============================================================================
class procedure TUserGameRules.MoveByCommand(const APlayer: Pplayer_t; const ACmd: Pticcmd_t; const ACmd_jump, ACmd_crouch: byte);
var
  LOnair: boolean;
  LMfactor: integer;
begin
  LOnair := (APlayer.cheats and CF_LOWGRAVITY <> 0) or (APlayer.mo.flags2 and MF2_FLY <> 0);
  if APlayer.chickenTics <> 0 then
    LMfactor := 2500
  else
    LMfactor := 2048;

  if (ACmd.forwardmove <> 0) and
     (TPlayerThinkRoutines.onground or (LOnair and (APlayer.powers[Ord(pw_flight)] > 0)) or ((ACmd_jump > 0) and (APlayer.mo.momx = 0) and (APlayer.mo.momy = 0))) then
    TPlayerThinkRoutines.P_Thrust(APlayer, APlayer.mo.angle, ACmd.forwardmove * LMfactor);

  if (ACmd.sidemove <> 0) and
     (TPlayerThinkRoutines.onground or (LOnair and (APlayer.powers[Ord(pw_flight)] > 0)) or ((ACmd_jump > 0) and (APlayer.mo.momx = 0) and (APlayer.mo.momy = 0))) then
    TPlayerThinkRoutines.P_Thrust(APlayer, APlayer.mo.angle - ANG90, ACmd.sidemove * LMfactor);

  // JVAL: Adjust speed while flying, bye-bye compatibility :(
  if LOnair and (APlayer.mo.z > APlayer.mo.floorz) then
  begin
    if APlayer.mo.momx > 18 * FRACUNIT then
      APlayer.mo.momx := 18 * FRACUNIT
    else if APlayer.mo.momx < -18 * FRACUNIT then
      APlayer.mo.momx := -18 * FRACUNIT;
    if APlayer.mo.momy > 18 * FRACUNIT then
      APlayer.mo.momy := 18 * FRACUNIT
    else if APlayer.mo.momy < -18 * FRACUNIT then
      APlayer.mo.momy := -18 * FRACUNIT;

    if (ACmd.forwardmove = 0) and (ACmd.sidemove = 0) then
    begin
      APlayer.mo.momx := APlayer.mo.momx * 15 div 16;
      APlayer.mo.momy := APlayer.mo.momy * 15 div 16;
    end;
  end;

  if (ACmd.forwardmove <> 0) or (ACmd.sidemove <> 0) then
  begin
    if APlayer.chickenTics <> 0 then
    begin
      if APlayer.mo.state = @TInfoRoutines.states[Ord(S_CHICPLAY)] then
        TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_CHICPLAY_RUN1);
    end
    else
    begin
      if APlayer.mo.state = @TInfoRoutines.states[Ord(S_PLAY)] then
        TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_PLAY_RUN1);
    end;
  end;
end;

//==============================================================================
//
// TUserGameRules.LookUpDown
//
//==============================================================================
class function TUserGameRules.LookUpDown(const ACmd: Pticcmd_t): integer;
begin
  result := ACmd.lookfly and 15;
end;

//==============================================================================
//
// TUserGameRules.AimsAtTarget
//
//==============================================================================
class function TUserGameRules.AimsAtTarget(const APlayer: Pplayer_t): boolean;
begin
  result := false;
end;

//==============================================================================
//
// TUserGameRules.AfterMove
//
//==============================================================================
class procedure TUserGameRules.AfterMove(const APlayer: Pplayer_t; const ACmd: Pticcmd_t);
var
  LFly: integer;
begin
  LFly := TDelphiRoutines._SHR(ACmd.lookfly, 4);
  if LFly > 7 then
    LFly := LFly - 16;

  if (LFly <> 0) and (APlayer.powers[Ord(pw_flight)] <> 0) then
  begin
    if LFly <> TOCENTER then
    begin
      APlayer.flyheight := LFly * 2;
      if APlayer.mo.flags2 and MF2_FLY = 0 then
      begin
        APlayer.mo.flags2 := APlayer.mo.flags2 or MF2_FLY;
        APlayer.mo.flags := APlayer.mo.flags or MF_NOGRAVITY;
      end;
    end
    else
    begin
      APlayer.mo.flags2 := APlayer.mo.flags2 and not MF2_FLY;
      APlayer.mo.flags := APlayer.mo.flags and not MF_NOGRAVITY;
    end;
  end
  else if LFly > 0 then
    TUserRoutines.P_PlayerUseArtifact(APlayer, arti_fly);

  if APlayer.mo.flags2 and MF2_FLY <> 0 then
  begin
    APlayer.mo.momz := APlayer.flyheight * FRACUNIT;
    if APlayer.flyheight <> 0 then
      APlayer.flyheight := APlayer.flyheight div 2;
  end;
end;

//==============================================================================
//
// TUserGameRules.PlayerThink
//
//==============================================================================
class procedure TUserGameRules.PlayerThink(APlayer: Pplayer_t);
begin
  TPlayerThinker.Think(APlayer);
end;

//==============================================================================
//
// TUserGameRules.BeforeMove
//
//==============================================================================
class procedure TUserGameRules.BeforeMove(const APlayer: Pplayer_t);
begin
  if APlayer.chickenTics <> 0 then
    TUserLocalRoutines.P_ChickenPlayerThink(APlayer);
end;

//==============================================================================
//
// TUserGameRules.AfterSector
//
//==============================================================================
class procedure TUserGameRules.AfterSector(const APlayer: Pplayer_t; const ACmd: Pticcmd_t);
begin
  if ACmd.arti <> 0 then
  begin // Use an artifact
    if ACmd.arti = $ff then
      TPlayerArtifactRoutines.P_PlayerNextArtifact(APlayer)
    else
      TUserRoutines.P_PlayerUseArtifact(APlayer, artitype_t(ACmd.arti));
  end;
end;

//==============================================================================
//
// TUserGameRules.ChangeWeapon
//
//==============================================================================
class procedure TUserGameRules.ChangeWeapon(const APlayer: Pplayer_t; const ACmd: Pticcmd_t);
var
  LNewweapon: weapontype_t;
begin
  if ACmd.buttons and BT_CHANGE <> 0 then
  begin
    // The actual changing of the weapon is done
    //  when the weapon psprite can do it
    //  (read: not in the middle of an attack).
    LNewweapon := weapontype_t(TDelphiRoutines._SHR(ACmd.buttons and BT_WEAPONMASK, BT_WEAPONSHIFT));

    if (LNewweapon = wp_staff) and
       (APlayer.weaponowned[Ord(wp_gauntlets)] <> 0) and
       (APlayer.readyweapon <> wp_gauntlets) then
    begin
      LNewweapon := wp_gauntlets;
      // JVAL: If readyweapon is already the wp_gauntlets return to wp_staff
      // Only if we don't have old compatibility mode suspended
      if not TGameRoutines.G_NeedsCompatibilityMode then
        if APlayer.readyweapon = wp_gauntlets then
          LNewweapon := wp_staff;
    end;

    if (APlayer.weaponowned[Ord(LNewweapon)] <> 0) and
       (LNewweapon <> APlayer.readyweapon) then
      APlayer.pendingweapon := LNewweapon;
  end;
end;

//==============================================================================
//
// TUserGameRules.BeforeUseLines
//
//==============================================================================
class procedure TUserGameRules.BeforeUseLines(const APlayer: Pplayer_t);
begin
end;

//==============================================================================
//
// TUserGameRules.BeforePsprites
//
//==============================================================================
class procedure TUserGameRules.BeforePsprites(const APlayer: Pplayer_t);
begin
  // Chicken counter
  if APlayer.chickenTics <> 0 then
  begin
    if APlayer.chickenPeck <> 0 then // Chicken attack counter
      APlayer.chickenPeck := APlayer.chickenPeck - 3;

    dec(APlayer.chickenTics);
    if APlayer.chickenTics = 0 then  // Attempt to undo the chicken
      TUserRoutines.P_UndoPlayerChicken(APlayer);
  end;
end;

//==============================================================================
//
// TUserGameRules.CountDown
//
//==============================================================================
class procedure TUserGameRules.CountDown(const APlayer: Pplayer_t);
begin
  if APlayer.powers[Ord(pw_invulnerability)] <> 0 then
    APlayer.powers[Ord(pw_invulnerability)] := APlayer.powers[Ord(pw_invulnerability)] - 1;

  if APlayer.powers[Ord(pw_invisibility)] <> 0 then
  begin
    APlayer.powers[Ord(pw_invisibility)] := APlayer.powers[Ord(pw_invisibility)] - 1;
    if APlayer.powers[Ord(pw_invisibility)] = 0 then
      APlayer.mo.flags := APlayer.mo.flags and not MF_SHADOW;
  end;

  if APlayer.powers[Ord(pw_infrared)] <> 0 then
    APlayer.powers[Ord(pw_infrared)] := APlayer.powers[Ord(pw_infrared)] - 1;

  if APlayer.powers[Ord(pw_flight)] <> 0 then
  begin
    APlayer.powers[Ord(pw_flight)] := APlayer.powers[Ord(pw_flight)] - 1;
    if APlayer.powers[Ord(pw_flight)] = 0 then
    begin
      if APlayer.mo.z <> APlayer.mo.floorz then
        APlayer.centering := true;

      APlayer.mo.flags2 := APlayer.mo.flags2 and not MF2_FLY;
      APlayer.mo.flags := APlayer.mo.flags and not MF_NOGRAVITY;
    end;
  end;

  if APlayer.powers[Ord(pw_weaponlevel2)] <> 0 then
  begin
    APlayer.powers[Ord(pw_weaponlevel2)] := APlayer.powers[Ord(pw_weaponlevel2)] - 1;
    if APlayer.powers[Ord(pw_weaponlevel2)] = 0 then
    begin
      if((APlayer.readyweapon = wp_phoenixrod) and
         (APlayer.psprites[ps_weapon].state <> @TInfoRoutines.states[Ord(S_PHOENIXREADY)]) and
         (APlayer.psprites[ps_weapon].state <> @TInfoRoutines.states[Ord(S_PHOENIXUP)])) then
      begin
        TPspriteRoutines.P_SetPsprite(APlayer, ps_weapon, S_PHOENIXREADY);
        APlayer.ammo[Ord(am_phoenixrod)] := APlayer.ammo[Ord(am_phoenixrod)] - USE_PHRD_AMMO_2;
        APlayer.refire := 0;
      end
      else if (APlayer.readyweapon = wp_gauntlets) or
              (APlayer.readyweapon = wp_staff) then
        APlayer.pendingweapon := APlayer.readyweapon;
    end;
  end;

  if APlayer.damagecount <> 0 then
    APlayer.damagecount := APlayer.damagecount - 1;

  if APlayer.bonuscount <> 0 then
    APlayer.bonuscount := APlayer.bonuscount - 1;
end;

//==============================================================================
//
// TUserGameRules.Colormap
//
//==============================================================================
class procedure TUserGameRules.Colormap(const APlayer: Pplayer_t);
begin
  TPlayerColormap.Standard(APlayer);
end;

//==============================================================================
//
// TUserGameRules.AtEnd
//
//==============================================================================
class procedure TUserGameRules.AtEnd(const APlayer: Pplayer_t);
begin
end;

//==============================================================================
//
// TUserGameRules.SlotIsEmpty
//
//==============================================================================
class function TUserGameRules.SlotIsEmpty(const APlayer: Pplayer_t; const ASlot: integer): boolean;
begin
  result := false;
end;

//==============================================================================
//
// TUserGameRules.ClearFreedSlot
//
//==============================================================================
class procedure TUserGameRules.ClearFreedSlot(const APlayer: Pplayer_t);
begin
end;

end.

