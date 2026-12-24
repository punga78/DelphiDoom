{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Hexen for the player (p_user)             }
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
  info_h,
  doomdef,
  d_player,
  m_fixed,
  p_mobj_h,
  tables,
  d_ticcmd;

type
  /// <summary>
  ///   What Hexen does in the player code of p_user (issue #185, step 2f-1). The routines that
  ///   are the same in the games are in IdTech1\Base\p_user.pas; the ones that only this game has stay here
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface
  /// </remarks>
  TUserGameRules = class sealed
  public
    const
      /// <summary>The slopes version of P_SlopesCalcHeight keeps the old view height when the player is in the air</summary>
      KeepsOldViewZInAir = False;
      /// <summary>The distance from the floor under which the view height is not let to go (slopes version)</summary>
      SlopesFloorMargin = 4 * FRACUNIT;
      /// <summary>P_DeathThink is a method of the rules (Hexen: the skull and the ice chunk, the poison, the palette, the reborn state)</summary>
      OwnsDeathThink = True;
      /// <summary>The jump and the crouch work out of the new engine too (Strife); the other games run them only in it</summary>
      JumpsAlways = False;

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
    ///   Death behavior of the player: runs the weapon sprites, lets the view settle on the floor and follows the
    ///   killer when respawn is pressed
    /// </summary>
    class procedure DeathThink(APlayer: Pplayer_t); static;
    /// <summary>The player thinker (called every tic for every player)</summary>
    class procedure PlayerThink(APlayer: Pplayer_t); static;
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

const
  PStateNormal: array[0..Ord(NUMCLASSES) - 1] of statenum_t = (
    S_FPLAY,
    S_CPLAY,
    S_MPLAY,
    S_PIGPLAY
  );

  PStateRun: array[0..Ord(NUMCLASSES) - 1] of statenum_t = (
    S_FPLAY_RUN1,
    S_CPLAY_RUN1,
    S_MPLAY_RUN1,
    S_PIGPLAY_RUN1
  );

  PStateAttack: array[0..Ord(NUMCLASSES) - 1] of statenum_t = (
    S_FPLAY_ATK1,
    S_CPLAY_ATK1,
    S_MPLAY_ATK1,
    S_PIGPLAY_ATK1
  );

  PStateAttackEnd: array[0..Ord(NUMCLASSES) - 1] of statenum_t = (
    S_FPLAY_ATK2,
    S_CPLAY_ATK3,
    S_MPLAY_ATK2,
    S_PIGPLAY_ATK1
  );

const
  ArmorMax: array[0..Ord(NUMCLASSES) - 1] of integer = (20, 18, 16, 1);

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TUserRoutines = class sealed // stile-ok: S05 nome storico condiviso con il progetto originale
  public
    //==============================================================================
    //
    // P_PlayerUseArtifact
    //
    //==============================================================================
    /// <summary>
    ///   Uses the artifact of the given type from the inventory; if it works removes it, plays the use sound and
    ///   flashes the status bar
    /// </summary>
    class procedure P_PlayerUseArtifact(APlayer: Pplayer_t; AArti: artitype_t); static;

    //==============================================================================
    //
    // P_UndoPlayerMorph
    //
    //==============================================================================
    /// <summary>
    ///   Changes a pig player back into its class when the morph ends, with teleport fog, giving back the weapon;
    ///   returns False if the space is blocked
    /// </summary>
    class function P_UndoPlayerMorph(APlayer: Pplayer_t): boolean; static;

    //==============================================================================
    //
    // P_UseArtifact
    //
    //==============================================================================
    /// <summary>
    ///   Executes the effect of an artifact (invulnerability, health, mana, flight, teleport and so on); returns False
    ///   when it has no effect
    /// </summary>
    class function P_UseArtifact(APlayer: Pplayer_t; AArti: artitype_t): boolean; static;

    //==============================================================================
    //
    // P_TeleportOther
    //
    //==============================================================================
    /// <summary>
    ///   Teleports a victim away: a player to a start, a monster to a map teleporter or removed by its special, as the
    ///   Banishment Device does
    /// </summary>
    class procedure P_TeleportOther(AVictim: Pmobj_t); static;

    //==============================================================================
    //
    // P_ResetBlasted
    //
    //==============================================================================
    /// <summary>Clears the blasted state of a mobj and removes its slide flag unless it is an ice corpse</summary>
    class procedure P_ResetBlasted(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpeedFade
    //
    //==============================================================================
    /// <summary>Makes the speed boots afterimage translucent shadow and copies the sprite of its target</summary>
    class procedure A_SpeedFade(AActor: Pmobj_t); static;
  end;


implementation

uses
  d_delphi,
  doomdata,
  d_event,
  d_think,
  info,
  i_system,
{$IFDEF DEBUG}
  i_io,
{$ENDIF}
  m_rnd,
  g_game,
  p_common,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules,
  p_tick,
  p_pspr,
  DelphiDoom.Engine.World.PspriteRules,
  p_playertrace,
  p_friends,
  p_local,
  p_setup,    // JVAL: 3d Floors
  p_slopes,   // JVAL: Slopes
  p_3dfloors, // JVAL: Slopes
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  p_map,
  DelphiDoom.Engine.World.MapRules,
  p_mapinfo,
  p_maputl,
  udmf_telept,
  p_inter,
  DelphiDoom.Engine.World.InterRules,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  r_main,
  r_defs,
  r_hires,
  sb_bar,
  v_data,
  v_video,
  s_sound,
  sounddata,
  xn_strings,
  z_zone,
  p_user,
  DelphiDoom.Engine.World.PlayerArtifacts;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TUserRulesData = class sealed
  public
    class var
      newtorch: integer; // used in the torch flicker effect.
      newtorchdelta: integer;
  end;

//==============================================================================
//
// P_DeathThink
// Fall on your face when dying.
// Decrease POV height to floor height.
//
//==============================================================================
class procedure TUserGameRules.DeathThink(APlayer: Pplayer_t);
var
  LAngle: angle_t;
  LDelta: angle_t;
  LLookDelta: integer;
  LPalette: PByteArray;
begin
  TPspriteRoutines.P_MovePsprites(APlayer);

  TPlayerThinkRoutines.onground := APlayer.mo.z <= APlayer.mo.floorz;

  if (APlayer.mo._type = Ord(MT_BLOODYSKULL)) or (APlayer.mo._type = Ord(MT_ICECHUNK)) then
  begin // Flying bloody skull or flying ice chunk
    APlayer.viewheight := 6 * FRACUNIT;
    APlayer.deltaviewheight := 0;
    //player.damagecount := 20;
    if TPlayerThinkRoutines.onground then
    begin
      if APlayer.lookdir < 60 then
      begin
        LLookDelta := (60 - APlayer.lookdir) div 8;

        if (LLookDelta < 1) and (TTickState.LevelTime and 1 <> 0) then
          LLookDelta := 1
        else if LLookDelta > 6 then
          LLookDelta := 6;

        APlayer.lookdir := APlayer.lookdir + LLookDelta;

      end;
    end;
  end
  else if APlayer.mo.flags2 and MF2_ICEDAMAGE = 0 then
  begin // Fall to ground (if not frozen)
    APlayer.deltaviewheight := 0;

    if APlayer.viewheight > 6 * FRACUNIT then
      APlayer.viewheight := APlayer.viewheight - FRACUNIT;

    if APlayer.viewheight < 6 * FRACUNIT then
      APlayer.viewheight := 6 * FRACUNIT;

    if APlayer.lookdir > 0 then
      APlayer.lookdir := APlayer.lookdir - 6
    else if APlayer.lookdir < 0 then
      APlayer.lookdir := APlayer.lookdir + 6;

    if abs(APlayer.lookdir) < 6 then
      APlayer.lookdir := 0;

  end;

  APlayer.lookdir16 := APlayer.lookdir * 16;

  TPlayerThinkRoutines.P_SlopesCalcHeight(APlayer); // JVAL: Slopes

  if (Assigned(APlayer.attacker)) and (APlayer.attacker <> APlayer.mo) then
  begin

    LAngle := TRendererMain.R_PointToAngle2(
      APlayer.mo.x, APlayer.mo.y, APlayer.attackerx, APlayer.attackery);

    LDelta := LAngle - APlayer.mo.angle;

    if (LDelta < ANG5) or (LDelta > ANG355) then
    begin
      // Looking at killer,
      //  so fade damage flash down.
      APlayer.mo.angle := LAngle;

      if APlayer.damagecount > 0 then
        APlayer.damagecount := APlayer.damagecount - 1;

      if APlayer.poisoncount > 0 then
        APlayer.poisoncount := APlayer.poisoncount - 1;

    end
    else if LDelta < ANG180 then
      APlayer.mo.angle := APlayer.mo.angle + ANG5
    else
      APlayer.mo.angle := APlayer.mo.angle - ANG5;
  end
  else
  begin
    if APlayer.damagecount > 0 then
      APlayer.damagecount := APlayer.damagecount - 1;
    if APlayer.poisoncount > 0 then
      APlayer.poisoncount := APlayer.poisoncount - 1;
  end;

  if APlayer.cmd.buttons and BT_USE <> 0 then
  begin
    if APlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
    begin
      LPalette := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
      TVideoRoutines.V_SetDisplayPalette(LPalette);
      TVideoRoutines.V_SetPalette(LPalette);
      TZoneRoutines.Z_ChangeTag(LPalette, PU_CACHE);
      TRendererHires.R_SetPalette(0);

      TStatusBarRoutines.inv_ptr := 0;
      TStatusBarRoutines.curpos := 0;
      TUserRulesData.newtorch := 0;
      TUserRulesData.newtorchdelta := 0;
    end;
    APlayer.playerstate := PST_REBORN;
    APlayer.mo.special1 := Ord(APlayer._class);
    if APlayer.mo.special1 > 2 then
      APlayer.mo.special1 := 0;
    // Let the mobj know the player has entered the reborn state.  Some
    // mobjs need to know when it's ok to remove themselves.
    APlayer.mo.special2 := 666;
  end;
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TUserLocalRoutines = class sealed
  public
    class procedure P_MorphPlayerThink(APlayer: Pplayer_t); static;
    class procedure P_ArtiTele(APlayer: Pplayer_t); static;
    class procedure P_ArtiTeleportOther(APlayer: Pplayer_t); static;
    class procedure P_TeleportToPlayerStarts(AVictim: Pmobj_t); static;
    class procedure P_TeleportToDeathmatchStarts(AVictim: Pmobj_t); static;
    class procedure P_BlastMobj(ASource: Pmobj_t; AVictim: Pmobj_t; AStrength: fixed_t); static;
    class procedure P_BlastRadius(APlayer: Pplayer_t); static;
    class function P_HealRadius(APlayer: Pplayer_t): boolean; static;
  end;

//----------------------------------------------------------------------------
//
// PROC P_MorphPlayerThink
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TUserLocalRoutines.P_MorphPlayerThink(APlayer: Pplayer_t);
var
  LPmo: Pmobj_t;
begin
  if APlayer.morphTics and 15 <> 0 then
    exit;

  LPmo := APlayer.mo;
  if (LPmo.momx + LPmo.momy = 0) and (TEngineRandomRoutines.P_Random < 64) then
  begin // Snout sniff
    THexenWeaponActions.P_SetPspriteNF(APlayer, ps_weapon, S_SNOUTATK2);
    TSoundRoutines.S_StartSound(LPmo, Ord(SFX_PIG_ACTIVE1)); // snort
    exit;
  end;

  if TEngineRandomRoutines.P_Random < 48 then
  begin
    if TEngineRandomRoutines.P_Random < 128 then
      TSoundRoutines.S_StartSound(LPmo, Ord(SFX_PIG_ACTIVE1))
    else
      TSoundRoutines.S_StartSound(LPmo, Ord(SFX_PIG_ACTIVE2));
  end;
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
// FUNC P_UndoPlayerMorph
//
//----------------------------------------------------------------------------
//
//==============================================================================
class function TUserRoutines.P_UndoPlayerMorph(APlayer: Pplayer_t): boolean;
var
  LFog: Pmobj_t;
  LMo: Pmobj_t;
  LPmo: Pmobj_t;
  LX: fixed_t;
  LY: fixed_t;
  LZ: fixed_t;
  LAngle: angle_t;
  LPlayerNum: integer;
  LWeapon: weapontype_t;
  LOldFlags: integer;
  LOldFlags2: integer;
  LOldBeast: integer;
begin
  LPmo := APlayer.mo;
  LX := LPmo.x;
  LY := LPmo.y;
  LZ := LPmo.z;
  LAngle := LPmo.angle;
  LWeapon := weapontype_t(LPmo.special1);
  LOldFlags := LPmo.flags;
  LOldFlags2 := LPmo.flags2;
  LOldBeast := LPmo._type;
  TMobjBaseRoutines.P_SetMobjState(LPmo, S_FREETARGMOBJ);

  LPlayerNum := TPlayerArtifactRoutines.P_GetPlayerNum(APlayer);

  case TGameSession.PlayerClass[LPlayerNum] of

    PCLASS_FIGHTER:
      LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_PLAYER_FIGHTER));

    PCLASS_CLERIC:
      LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_PLAYER_CLERIC));

    PCLASS_MAGE:
      LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_PLAYER_MAGE));

  else
    begin
      I_Error('P_UndoPlayerMorph(): Unknown player class %d', [Ord(APlayer._class)]);
      LMo := nil;
    end;
  end;

  if not TMapBaseRoutines.P_TestMobjLocation(LMo) then
  begin // Didn't fit
    TMobjBaseRoutines.P_RemoveMobj(LMo);
    LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, LOldBeast);
    LMo.angle := LAngle;
    LMo.health := APlayer.health;
    LMo.special1 := Ord(LWeapon);
    LMo.player := APlayer;
    LMo.flags := LOldFlags;
    LMo.flags2 := LOldFlags2;
    APlayer.mo := LMo;
    APlayer.morphTics := 2 * TICRATE;
    result := false;
    exit;
  end;

  if APlayer._class = PCLASS_FIGHTER then
  begin
    // The first type should be blue, and the third should be the
    // Fighter's original gold color
    if LPlayerNum = 0 then
      LMo.flags := LMo.flags or (2 shl MF_TRANSSHIFT)
    else if LPlayerNum <> 2 then
      LMo.flags := LMo.flags or (LPlayerNum shl MF_TRANSSHIFT);
  end
  else if LPlayerNum <> 0 then
  begin // Set color translation bits for player sprites
    LMo.flags := LMo.flags or (LPlayerNum shl MF_TRANSSHIFT);
  end;

  LMo.angle := LAngle;
  LMo.player := APlayer;
  LMo.reactiontime := 18;
  if LOldFlags2 and MF2_FLY <> 0 then
  begin
    LMo.flags2 := LMo.flags2 or MF2_FLY;
    LMo.flags := LMo.flags or MF_NOGRAVITY;
  end;

  APlayer.morphTics := 0;

  APlayer.health := TInterRoutines.P_MaxPlayerHealth(APlayer);
  LMo.health := APlayer.health;

  APlayer.mo := LMo;
  APlayer._class := TGameSession.PlayerClass[LPlayerNum];
  LAngle := LAngle shr ANGLETOFINESHIFT;
  LFog := TMobjBaseRoutines.P_SpawnMobj(LX + 20 * TEngineTableRoutines.finecosine[LAngle],
                     LY + 20 * TEngineTableRoutines.finesine[LAngle],
                     LZ + TELEFOGHEIGHT,
                     Ord(MT_TFOG));
  TSoundRoutines.S_StartSound(LFog, Ord(SFX_TELEPORT));
  THexenWeaponActions.P_PostMorphWeapon(APlayer, LWeapon);
  result := true;
end;

//----------------------------------------------------------------------------
//
// PROC P_PlayerThink
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TUserGameRules.PlayerThink(APlayer: Pplayer_t);
var
  LCmd: Pticcmd_t;
  LNewweapon: weapontype_t;
  LSec: Psector_t; // JVAL: 3d Floors
  LFloorType: integer;
  LPmo: Pmobj_t;
  LSpeedMo: Pmobj_t;
  LPlayerNum: integer;
  LI: integer;
begin
  // No-clip cheat
  if APlayer.cheats and CF_NOCLIP <> 0 then
    APlayer.mo.flags := APlayer.mo.flags or MF_NOCLIP
  else
    APlayer.mo.flags := APlayer.mo.flags and not MF_NOCLIP;

  LCmd := @APlayer.cmd;
  if APlayer.mo.flags and MF_JUSTATTACKED <> 0 then
  begin // Gauntlets attack auto forward motion
    LCmd.angleturn := 0;
    LCmd.forwardmove := $c800 div 512;
    LCmd.sidemove := 0;
    APlayer.mo.flags := APlayer.mo.flags and not MF_JUSTATTACKED;
  end;

  if APlayer.quaketics > 0 then
  begin
    Dec(APlayer.quaketics, FRACUNIT);
    if APlayer.quaketics < 0 then
      APlayer.quaketics := 0;
  end;

  if APlayer.teleporttics > 0 then
  begin
    Dec(APlayer.teleporttics, FRACUNIT);
    if APlayer.teleporttics < 0 then
      APlayer.teleporttics := 0;
  end;

// messageTics is above the rest of the counters so that messages will
//     go away, even in death.
  dec(APlayer.messageTics); // Can go negative
  if APlayer.messageTics <= 0 then
  begin // Refresh the screen when a message goes away
    APlayer.ultimateMessage := false; // clear out any chat messages.
    APlayer.yellowMessage := false;
    APlayer.messageTics := 0;
  end;

  inc(APlayer.worldTimer);

  // JVAL: MARS - Retrieve TMapAim.LineTarget
  TMapBaseRoutines.P_AimLineAttack(APlayer.mo, APlayer.mo.angle, 16 * 64 * FRACUNIT);
  if (not Assigned(APlayer.plinetarget)) and (Assigned(TMapAim.LineTarget)) then
    APlayer.pcrosstic := TTickState.LevelTime;
  APlayer.plinetarget := TMapAim.LineTarget;

  if APlayer.playerstate = PST_DEAD then
  begin
    TPlayerThinkRoutines.P_DeathThink(APlayer);
    exit;
  end;

  TPlayerTraceRoutines.P_PlayerHistoryNotify(APlayer);  // JVAL: 20211224 - Notify player history
  TFriendRoutines.P_HandleFriendsNearMe(APlayer);  // JVAL: 20220107 - Handle nearby friends

  if APlayer.jumpTics > 0 then
    dec(APlayer.jumpTics);

  if APlayer.morphTics > 0 then
    TUserLocalRoutines.P_MorphPlayerThink(APlayer);

  // Handle movement
  if APlayer.mo.reactiontime > 0 then
  begin // Player is frozen
    dec(APlayer.mo.reactiontime);
  end
  else
  begin
    TPlayerThinkRoutines.P_MovePlayer(APlayer);
    LPmo := APlayer.mo;
    if (APlayer.powers[Ord(pw_speed)] > 0) and
       (TTickState.LevelTime and 1 = 0) and
       (TMapUtilRoutines.P_AproxDistance(LPmo.momx, LPmo.momy) > 12 * FRACUNIT) then
    begin

      LSpeedMo := TMobjBaseRoutines.P_SpawnMobj(LPmo.x, LPmo.y, LPmo.z, Ord(MT_PLAYER_SPEED));
      if Assigned(LSpeedMo) then
      begin
        LSpeedMo.angle := LPmo.angle;
        LPlayerNum := TPlayerArtifactRoutines.P_GetPlayerNum(APlayer);
        if APlayer._class = PCLASS_FIGHTER then
        begin
          // The first type should be blue, and the
          // third should be the Fighter's original gold color
          if LPlayerNum = 0 then
            LSpeedMo.flags := LSpeedMo.flags or (2 shl MF_TRANSSHIFT)
          else if LPlayerNum <> 2 then
            LSpeedMo.flags := LSpeedMo.flags or (LPlayerNum shl MF_TRANSSHIFT);
        end
        else if LPlayerNum > 0 then
        begin // Set color translation bits for player sprites
          LSpeedMo.flags := LSpeedMo.flags or (LPlayerNum shl MF_TRANSSHIFT);
        end;
        LSpeedMo.target := LPmo;
        LSpeedMo.special1 := Ord(APlayer._class);
        if LSpeedMo.special1 > 2 then
          LSpeedMo.special1 := 0;
        LSpeedMo.sprite := LPmo.sprite;
        LSpeedMo.floorclip := LPmo.floorclip;
        if APlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
        begin
          LSpeedMo.flags2 := LSpeedMo.flags2 or MF2_DONTDRAW;
        end;
      end;
    end;
  end;

  TPlayerThinkRoutines.P_SlopesCalcHeight(APlayer); // JVAL: Slopes

  // JVAL: 3d Floors
  LSec := Psubsector_t(APlayer.mo.subsector).sector;
  if LSec.special <> 0 then
    TSpecRoutines.P_PlayerInSpecialSector(APlayer, LSec, TSlopeRoutines.P_FloorHeight(LSec, APlayer.mo.x, APlayer.mo.y));    // JVAL: 3d Floors
  if LSec.midsec >= 0 then
    if TSetupBaseRoutines.sectors[LSec.midsec].special <> 0 then
      TSpecRoutines.P_PlayerInSpecialSector(APlayer, @TSetupBaseRoutines.sectors[LSec.midsec], TSetupBaseRoutines.sectors[LSec.midsec].ceilingheight);  // JVAL: 3d Floors

  LFloorType := TMobjBaseRoutines.P_GetThingFloorType(APlayer.mo);
  if LFloorType <> FLOOR_SOLID then
    TSpecRoutines.P_PlayerOnSpecialFlat(APlayer, LFloorType);

  case APlayer._class of

    PCLASS_FIGHTER:
      begin
        if (APlayer.mo.momz <= -35 * FRACUNIT) and
           (APlayer.mo.momz >= -40 * FRACUNIT) and
           (APlayer.morphTics = 0) and
           (not TSoundRoutines.S_GetSoundPlayingInfo(APlayer.mo, Ord(SFX_PLAYER_FIGHTER_FALLING_SCREAM))) then
          TSoundRoutines.S_StartSound(APlayer.mo, Ord(SFX_PLAYER_FIGHTER_FALLING_SCREAM));
      end;

    PCLASS_CLERIC:
      begin
        if (APlayer.mo.momz <= -35 * FRACUNIT) and
           (APlayer.mo.momz >= -40 * FRACUNIT) and
           (APlayer.morphTics = 0) and
           (not TSoundRoutines.S_GetSoundPlayingInfo(APlayer.mo, Ord(SFX_PLAYER_CLERIC_FALLING_SCREAM))) then
          TSoundRoutines.S_StartSound(APlayer.mo, Ord(SFX_PLAYER_CLERIC_FALLING_SCREAM));
      end;

    PCLASS_MAGE:
      begin
        if (APlayer.mo.momz <= -35 * FRACUNIT) and
           (APlayer.mo.momz >= -40 * FRACUNIT) and
           (APlayer.morphTics = 0) and
           (not TSoundRoutines.S_GetSoundPlayingInfo(APlayer.mo, Ord(SFX_PLAYER_MAGE_FALLING_SCREAM))) then
          TSoundRoutines.S_StartSound(APlayer.mo, Ord(SFX_PLAYER_MAGE_FALLING_SCREAM));
      end;

  end;

  if LCmd.arti <> 0 then
  begin // Use an artifact
    if (LCmd.arti and AFLAG_JUMP <> 0) and TPlayerThinkRoutines.onground and (APlayer.jumpTics = 0) then
    begin
      if APlayer.morphTics <> 0 then
      begin
        APlayer.mo.momz := 6 * FRACUNIT;
      end
      else
      begin
        APlayer.mo.momz := 9 * FRACUNIT;
      end;
      APlayer.mo.flags2 := APlayer.mo.flags2 and not MF2_ONMOBJ;
      APlayer.jumpTics := 18;
    end
    else if LCmd.arti and AFLAG_SUICIDE <> 0 then
    begin
      TInteractionRoutines.P_DamageMobj(APlayer.mo, nil, nil, 10000);
    end;
    if artitype_t(LCmd.arti) = NUMARTIFACTS then
    begin // use one of each artifact (except puzzle artifacts)
      for LI := 1 to arti_firstpuzzitem - 1 do
        TUserRoutines.P_PlayerUseArtifact(APlayer, artitype_t(LI));
    end
    else
    begin
      TUserRoutines.P_PlayerUseArtifact(APlayer, artitype_t(LCmd.arti and AFLAG_MASK));
    end;
  end;

  // Check for weapon change
  if LCmd.buttons and BT_SPECIAL <> 0 then
  begin // A special event has no other buttons
    LCmd.buttons := 0;
  end;
  if (LCmd.buttons and BT_CHANGE <> 0) and (APlayer.morphTics = 0) then
  begin
    // The actual changing of the weapon is done when the weapon
    // psprite can do it (A_WeaponReady), so it doesn't happen in
    // the middle of an attack.
    LNewweapon := weapontype_t(TDelphiRoutines._SHR(LCmd.buttons and BT_WEAPONMASK, BT_WEAPONSHIFT));
    if APlayer.weaponowned[Ord(LNewweapon)] and (LNewweapon <> APlayer.readyweapon) then
      APlayer.pendingweapon := LNewweapon;
  end;

  // Check for use
  if LCmd.buttons and BT_USE <> 0 then
  begin
    if not APlayer.usedown then
    begin
      TMapBaseRoutines.P_UseLines(APlayer);
      APlayer.usedown := true;
    end;
  end
  else
    APlayer.usedown := false;

  // Morph counter
  if APlayer.morphTics > 0 then
  begin
    dec(APlayer.morphTics);
    if APlayer.morphTics = 0 then
    begin // Attempt to undo the pig
      TUserRoutines.P_UndoPlayerMorph(APlayer);
    end;
  end;
  // Cycle psprites
  TPspriteRoutines.P_MovePsprites(APlayer);

  // Other Counters
  if APlayer.powers[Ord(pw_invulnerability)] > 0 then
  begin
    if APlayer._class = PCLASS_CLERIC then
    begin
      if (TTickState.LevelTime and 7 = 0) and
         (APlayer.mo.flags and MF_SHADOW <> 0) and
         (APlayer.mo.flags2 and MF2_DONTDRAW = 0) then
      begin
        APlayer.mo.flags := APlayer.mo.flags and not MF_SHADOW;
        if APlayer.mo.flags and MF_ALTSHADOW = 0 then
        begin
          APlayer.mo.flags2 := APlayer.mo.flags2 or MF2_DONTDRAW or MF2_NONSHOOTABLE;
        end;
      end;
      if TTickState.LevelTime and 31 = 0 then
      begin
        if APlayer.mo.flags2 and MF2_DONTDRAW <> 0 then
        begin
          if APlayer.mo.flags and MF_SHADOW = 0 then
            APlayer.mo.flags := APlayer.mo.flags or MF_SHADOW or MF_ALTSHADOW
          else
            APlayer.mo.flags2 := APlayer.mo.flags2 and not (MF2_DONTDRAW or MF2_NONSHOOTABLE);
        end
        else
        begin
          APlayer.mo.flags := APlayer.mo.flags or MF_SHADOW;
          APlayer.mo.flags := APlayer.mo.flags and not MF_ALTSHADOW;
        end;
      end;
    end;
    if APlayer.powers[Ord(pw_invulnerability)] > 0 then
    begin
      dec(APlayer.powers[Ord(pw_invulnerability)]);
      if APlayer.powers[Ord(pw_invulnerability)] = 0 then
      begin
        APlayer.mo.flags2 := APlayer.mo.flags2 and not MF2_INVULNERABLE;
        APlayer.mo.flags_ex := APlayer.mo.flags_ex and not MF_EX_INVULNERABLE;
        APlayer.mo.flags2_ex := APlayer.mo.flags2_ex and not MF2_EX_REFLECTIVE;
        if APlayer._class = PCLASS_CLERIC then
        begin
          APlayer.mo.flags2 := APlayer.mo.flags2 and not (MF2_DONTDRAW or MF2_NONSHOOTABLE);
          APlayer.mo.flags := APlayer.mo.flags and not (MF_SHADOW or MF_ALTSHADOW);
        end;
      end;
    end;
  end;

  if APlayer.powers[Ord(pw_minotaur)] > 0 then
  begin
    dec(APlayer.powers[Ord(pw_minotaur)]);
  end;

  if (APlayer.powers[Ord(pw_flight)] > 0) and TGameSession.NetGame then
  begin
    dec(APlayer.powers[Ord(pw_flight)]);
    if APlayer.powers[Ord(pw_flight)] = 0 then
    begin
      if APlayer.mo.z <> APlayer.mo.floorz then
      begin
        APlayer.centering := true;
      end;
      APlayer.mo.flags2 := APlayer.mo.flags2 and not MF2_FLY;
      APlayer.mo.flags := APlayer.mo.flags and not MF_NOGRAVITY;
    end;
  end;

  if APlayer.powers[Ord(pw_speed)] > 0 then
  begin
    dec(APlayer.powers[Ord(pw_speed)]);
  end;

  if APlayer.damagecount > 0 then
  begin
    dec(APlayer.damagecount);
  end;

  if APlayer.bonuscount > 0 then
  begin
    dec(APlayer.bonuscount);
  end;

  if (APlayer.poisoncount > 0) and (TTickState.LevelTime and 15 = 0) then
  begin
    APlayer.poisoncount := APlayer.poisoncount - 5;
    if APlayer.poisoncount < 0 then
    begin
      APlayer.poisoncount := 0;
    end;
    TInterRoutines.P_PoisonDamage(APlayer, APlayer.poisoner, 1, true);
  end;
  // Colormaps
//  if player.powers[pw_invulnerability])
//  begin
//    if player.powers[pw_invulnerability] > BLINKTHRESHOLD
//      or (player.powers[pw_invulnerability]&8))
//    begin
//      player.fixedcolormap := INVERSECOLORMAP;
//    end;
//    else
//    begin
//      player.fixedcolormap := 0;
//    end;
//  end;
//  else

  if APlayer.powers[Ord(pw_infrared)] > 0 then
  begin
    dec(APlayer.powers[Ord(pw_infrared)]);
  end;

  if APlayer.powers[Ord(pw_infrared)] > 0 then
  begin
    if APlayer.powers[Ord(pw_infrared)] <= BLINKTHRESHOLD then
    begin
      if APlayer.powers[Ord(pw_infrared)] and 8 <> 0 then
        APlayer.fixedcolormap := 0
      else
        APlayer.fixedcolormap := 1;
    end
    else if (TTickState.LevelTime and 16 = 0) and (APlayer = @TGameSession.Players[TGameSession.ConsolePlayer]) then
    begin
      if TUserRulesData.newtorch <> 0 then
      begin
        if (APlayer.fixedcolormap + TUserRulesData.newtorchdelta > 7) or
           (APlayer.fixedcolormap + TUserRulesData.newtorchdelta < 1) or
           (TUserRulesData.newtorch = APlayer.fixedcolormap) then
          TUserRulesData.newtorch := 0
        else
          APlayer.fixedcolormap := APlayer.fixedcolormap + TUserRulesData.newtorchdelta;
      end
      else
      begin
        TUserRulesData.newtorch := (TEngineRandomRoutines.M_Random and 7) + 1;
        if TUserRulesData.newtorch = APlayer.fixedcolormap then
          TUserRulesData.newtorchdelta := 0
        else if TUserRulesData.newtorch > APlayer.fixedcolormap then
          TUserRulesData.newtorchdelta := 1
        else
          TUserRulesData.newtorchdelta := -1;
      end;
    end;
  end
  else
    APlayer.fixedcolormap := 0;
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
  LMt: Pmapthing_t;
begin
  if TGameSession.DeathMatch <> 0 then
  begin
    LSelections := TSetupBaseRoutines.deathmatch_p;
    LI := TEngineRandomRoutines.P_Random mod LSelections;
    LDestX := TSetupBaseRoutines.deathmatchstarts[LI].x * FRACUNIT;
    LDestY := TSetupBaseRoutines.deathmatchstarts[LI].y * FRACUNIT;
    LMt := @TSetupBaseRoutines.deathmatchstarts[LI];
    if APlayer.mo.flags2_ex and MF2_EX_PRECISESPAWNANGLE <> 0 then
      LDestAngle := ANG1 * TSetupBaseRoutines.deathmatchstarts[LI].angle
    else
      LDestAngle := ANG45 * (TSetupBaseRoutines.deathmatchstarts[LI].angle div 45);
  end
  else
  begin
    LDestX := TSetupBaseRoutines.playerstarts[0, 0].x * FRACUNIT;
    LDestY := TSetupBaseRoutines.playerstarts[0, 0].y * FRACUNIT;
    LMt := @TSetupBaseRoutines.playerstarts[0, 0];
    if APlayer.mo.flags2_ex and MF2_EX_PRECISESPAWNANGLE <> 0 then
      LDestAngle := ANG1 * TSetupBaseRoutines.playerstarts[0][0].angle
    else
      LDestAngle := ANG45 * (TSetupBaseRoutines.playerstarts[0][0].angle div 45);
  end;
  TUdmfTeleportRoutines.PH_Teleport(APlayer.mo, LDestX, LDestY, LDestAngle, true, T3dFloorRoutines.P_3dFloorFindMapthingFloorZ(LMt), T3dFloorRoutines.P_3dFloorFindMapthingCeilingZ(LMt));
  if APlayer.morphTics <> 0 then
  begin // Teleporting away will undo any morph effects (pig)
    TUserRoutines.P_UndoPlayerMorph(APlayer);
  end;
end;

//----------------------------------------------------------------------------
//
// PROC P_ArtiTeleportOther
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TUserLocalRoutines.P_ArtiTeleportOther(APlayer: Pplayer_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_TELOTHER_FX1));
  if Assigned(LMo) then
    LMo.target := APlayer.mo;
end;

//==============================================================================
//
// P_TeleportToPlayerStarts
//
//==============================================================================
class procedure TUserLocalRoutines.P_TeleportToPlayerStarts(AVictim: Pmobj_t);
var
  LI, LSelections: integer;
  LDestX, LDestY: fixed_t;
  LDestAngle: angle_t;
begin
  LSelections := 0;

  for LI := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LI] then
      inc(LSelections);
  LI := TEngineRandomRoutines.P_Random mod LSelections;
  LDestX := TSetupBaseRoutines.playerstarts[0][LI].x * FRACUNIT;
  LDestY := TSetupBaseRoutines.playerstarts[0][LI].y * FRACUNIT;
  if AVictim.flags2_ex and MF2_EX_PRECISESPAWNANGLE <> 0 then
    LDestAngle := ANG1 * TSetupBaseRoutines.playerstarts[0][LI].angle
  else
    LDestAngle := ANG45 * (TSetupBaseRoutines.playerstarts[0][LI].angle div 45);
  TUdmfTeleportRoutines.PH_Teleport(AVictim, LDestX, LDestY, LDestAngle, true, T3dFloorRoutines.P_3dFloorFindMapthingFloorZ(@TSetupBaseRoutines.playerstarts[0][LI]), T3dFloorRoutines.P_3dFloorFindMapthingCeilingZ(@TSetupBaseRoutines.playerstarts[0][LI]));
end;

//==============================================================================
//
// P_TeleportToDeathmatchStarts
//
//==============================================================================
class procedure TUserLocalRoutines.P_TeleportToDeathmatchStarts(AVictim: Pmobj_t);
var
  LI, LSelections: integer;
  LDestX, LDestY: fixed_t;
  LDestAngle: angle_t;
begin
  LSelections := TSetupBaseRoutines.deathmatch_p;
  if LSelections > 0 then
  begin
    LI := TEngineRandomRoutines.P_Random mod LSelections;
    LDestX := TSetupBaseRoutines.deathmatchstarts[LI].x * FRACUNIT;
    LDestY := TSetupBaseRoutines.deathmatchstarts[LI].y * FRACUNIT;
    if AVictim.flags2_ex and MF2_EX_PRECISESPAWNANGLE <> 0 then
      LDestAngle := ANG1 * TSetupBaseRoutines.deathmatchstarts[LI].angle
    else
      LDestAngle := ANG45 * (TSetupBaseRoutines.deathmatchstarts[LI].angle div 45);
    TUdmfTeleportRoutines.PH_Teleport(AVictim, LDestX, LDestY, LDestAngle, true, T3dFloorRoutines.P_3dFloorFindMapthingFloorZ(@TSetupBaseRoutines.deathmatchstarts[LI]), T3dFloorRoutines.P_3dFloorFindMapthingCeilingZ(@TSetupBaseRoutines.deathmatchstarts[LI]));
  end
  else
    P_TeleportToPlayerStarts(AVictim);
end;

//----------------------------------------------------------------------------
//
// PROC P_TeleportOther
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TUserRoutines.P_TeleportOther(AVictim: Pmobj_t);
begin
  if Assigned(AVictim.player) then
  begin
    if TGameSession.DeathMatch <> 0 then
      TUserLocalRoutines.P_TeleportToDeathmatchStarts(AVictim)
    else
      TUserLocalRoutines.P_TeleportToPlayerStarts(AVictim);
  end
  else
  begin
    // If death action, run it upon teleport
    if (AVictim.flags and MF_COUNTKILL <> 0) and (AVictim.special <> 0) then
    begin
      TMobjRoutines.P_RemoveMobjFromTIDList(AVictim);
      P_ExecuteLineSpecial(AVictim.special, @AVictim.args, nil, 0, AVictim); // JVAL SOS
      AVictim.special := 0;
    end;

    // Send all monsters to deathmatch spots
    TUserLocalRoutines.P_TeleportToDeathmatchStarts(AVictim);
  end;
end;

const
  BLAST_RADIUS_DIST = 255 * FRACUNIT;
  BLAST_SPEED = 20 * FRACUNIT;
  BLAST_FULLSTRENGTH = 255;

//==============================================================================
//
// P_ResetBlasted
//
//==============================================================================
class procedure TUserRoutines.P_ResetBlasted(AMo: Pmobj_t);
begin
  AMo.flags2 := AMo.flags2 and not MF2_BLASTED;
  if AMo.flags and MF_ICECORPSE = 0 then
    AMo.flags2 := AMo.flags2 and not MF2_SLIDE;
end;

//==============================================================================
//
// P_BlastMobj
//
//==============================================================================
class procedure TUserLocalRoutines.P_BlastMobj(ASource: Pmobj_t; AVictim: Pmobj_t; AStrength: fixed_t);
var
  LAngle, LAng: angle_t;
  LMo: Pmobj_t;
  LX, LY, LZ: fixed_t;
begin
  LAngle := TRendererMain.R_PointToAngle2(ASource.x, ASource.y, AVictim.x, AVictim.y);
  LAngle := LAngle shr ANGLETOFINESHIFT;
  if AStrength < BLAST_FULLSTRENGTH then
  begin
    AVictim.momx := TEngineFixedRoutines.FixedMul(AStrength, TEngineTableRoutines.finecosine[LAngle]);
    AVictim.momy := TEngineFixedRoutines.FixedMul(AStrength, TEngineTableRoutines.finesine[LAngle]);
    if not Assigned(AVictim.player) then // Players handled automatically
    begin
      AVictim.flags2 := AVictim.flags2 or MF2_SLIDE;
      AVictim.flags2 := AVictim.flags2 or MF2_BLASTED;
    end;
  end
  else    // full strength blast from artifact
  begin
    if AVictim.flags and MF_MISSILE <> 0 then
    begin
      case AVictim._type of
        Ord(MT_SORCBALL1),  // don't blast sorcerer balls
        Ord(MT_SORCBALL2),
        Ord(MT_SORCBALL3):
          exit;

        Ord(MT_MSTAFF_FX2):  // Reflect to originator
          begin
            AVictim.special1 := NativeInt(AVictim.target);
            AVictim.target := ASource;
          end;
      end;
    end;

    if AVictim._type = Ord(MT_HOLY_FX) then
      if Pmobj_t(AVictim.special1) = ASource then
      begin
        AVictim.special1 := NativeInt(AVictim.target);
        AVictim.target := ASource;
      end;

    AVictim.momx := TEngineFixedRoutines.FixedMul(BLAST_SPEED, TEngineTableRoutines.finecosine[LAngle]);
    AVictim.momy := TEngineFixedRoutines.FixedMul(BLAST_SPEED, TEngineTableRoutines.finesine[LAngle]);

    // Spawn blast puff
    LAng := TRendererMain.R_PointToAngle2(AVictim.x, AVictim.y, ASource.x, ASource.y);
    LAng := LAng shr ANGLETOFINESHIFT;
    LX := AVictim.x + TEngineFixedRoutines.FixedMul(AVictim.radius + FRACUNIT, TEngineTableRoutines.finecosine[LAng]);
    LY := AVictim.y + TEngineFixedRoutines.FixedMul(AVictim.radius + FRACUNIT, TEngineTableRoutines.finesine[LAng]);
    LZ := AVictim.z - AVictim.floorclip + TDelphiRoutines._SHR1(AVictim.height);
    LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_BLASTEFFECT));
    if Assigned(LMo) then
    begin
      LMo.momx := AVictim.momx;
      LMo.momy := AVictim.momy;
    end;

    if AVictim.flags and MF_MISSILE <> 0 then
    begin
      AVictim.momz := 8 * FRACUNIT;
      LMo.momz := AVictim.momz;
    end
    else
    begin
      if AVictim.mass <= 1 then
        AVictim.momz := 1000 * FRACUNIT
      else
        AVictim.momz := (1000 div AVictim.mass) * FRACUNIT;
    end;

    if not Assigned(AVictim.player) then // Players handled automatically
    begin
      AVictim.flags2 := AVictim.flags2 or MF2_SLIDE;
      AVictim.flags2 := AVictim.flags2 or MF2_BLASTED;
    end;
  end;
end;

//==============================================================================
// P_BlastRadius
//
// Blast all mobj things away
//
//==============================================================================
class procedure TUserLocalRoutines.P_BlastRadius(APlayer: Pplayer_t);
var
  LMo: Pmobj_t;
  LPmo: Pmobj_t;
  LThink: Pthinker_t;
  LDist: fixed_t;
begin
  LPmo := APlayer.mo;
  TSoundRoutines.S_StartSound(LPmo, Ord(SFX_ARTIFACT_BLAST));
  TEnemyBaseRoutines.P_NoiseAlert(APlayer.mo, APlayer.mo);

  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 <> @TMobjBaseRoutines.P_MobjThinker then
    begin // Not a mobj thinker
      LThink := LThink.next;
      continue;
    end;
    LMo := Pmobj_t(LThink);
    if (LMo = LPmo) or (LMo.flags2 and MF2_BOSS <> 0) or (LMo.flags_ex and MF_EX_BOSS <> 0) then
    begin // Not a valid monster
      LThink := LThink.next;
      continue;
    end;

    if (LMo._type = Ord(MT_POISONCLOUD)) or    // poison cloud
       (LMo._type = Ord(MT_HOLY_FX)) or        // holy fx
       (LMo.flags and MF_ICECORPSE <> 0) then  // frozen corpse
    begin
      // Let these special cases go
    end
    else if (LMo.flags and MF_COUNTKILL <> 0) and (LMo.health <= 0) then
    begin
      LThink := LThink.next;
      continue;
    end
    else if (LMo.flags and MF_COUNTKILL = 0) and
            (not Assigned(LMo.player)) and
            (LMo.flags and MF_MISSILE = 0) then
    begin  // Must be monster, player, or missile
      LThink := LThink.next;
      continue;
    end;

    if LMo.flags2 and MF2_DORMANT <> 0 then
    begin
      LThink := LThink.next;
      continue;    // no dormant creatures
    end;

    if (LMo._type = Ord(MT_WRAITHB)) and (LMo.flags2 and MF2_DONTDRAW <> 0) then
    begin
      LThink := LThink.next;
      continue;    // no underground wraiths
    end;

    if (LMo._type = Ord(MT_SPLASHBASE)) or (LMo._type = Ord(MT_SPLASH)) then
    begin
      LThink := LThink.next;
      continue;
    end;

    if (LMo._type = Ord(MT_SERPENT)) or (LMo._type = Ord(MT_SERPENTLEADER)) then
    begin
      LThink := LThink.next;
      continue;
    end;

    LDist := TMapUtilRoutines.P_AproxDistance(LPmo.x - LMo.x, LPmo.y - LMo.y);
    if LDist > BLAST_RADIUS_DIST then
    begin // Out of range
      LThink := LThink.next;
      continue;
    end;

    P_BlastMobj(LPmo, LMo, BLAST_FULLSTRENGTH);
    LThink := LThink.next;
  end;
end;

const
  HEAL_RADIUS_DIST = 255 * FRACUNIT;

//==============================================================================
// P_HealRadius
//
// Do class specific effect for everyone in radius
//
//==============================================================================
class function TUserLocalRoutines.P_HealRadius(APlayer: Pplayer_t): boolean;
var
  LMo: Pmobj_t;
  LPmo: Pmobj_t;
  LThink: Pthinker_t;
  LDist: fixed_t;
  LAmount: integer;
begin
  LPmo := APlayer.mo;
  result := false;
  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 <> @TMobjBaseRoutines.P_MobjThinker then
    begin // Not a mobj thinker
      LThink := LThink.next;
      continue;
    end;

    LMo := Pmobj_t(LThink);

    if not Assigned(LMo.player) then
    begin
      LThink := LThink.next;
      continue;
    end;

    if LMo.health <= 0 then
    begin
      LThink := LThink.next;
      continue;
    end;

    LDist := TMapUtilRoutines.P_AproxDistance(LPmo.x - LMo.x, LPmo.y - LMo.y);
    if LDist > HEAL_RADIUS_DIST then
    begin // Out of range
      LThink := LThink.next;
      continue;
    end;

    case APlayer._class of

      PCLASS_FIGHTER:    // Radius armor boost
        begin
          if (TInterRoutines.P_GiveArmor(LMo.player, ARMOR_ARMOR, 1)) or
             (TInterRoutines.P_GiveArmor(LMo.player, ARMOR_SHIELD, 1)) or
             (TInterRoutines.P_GiveArmor(LMo.player, ARMOR_HELMET, 1)) or
             (TInterRoutines.P_GiveArmor(LMo.player, ARMOR_AMULET, 1)) then
          begin
            result := true;
            TSoundRoutines.S_StartSound(LMo, Ord(SFX_MYSTICINCANT));
          end;
        end;

      PCLASS_CLERIC:      // Radius heal
        begin
          LAmount := 50 + (TEngineRandomRoutines.P_Random mod 50);
          if TInteractionRoutines.P_GiveBody(LMo.player, LAmount) then
          begin
            result := true;
            TSoundRoutines.S_StartSound(LMo, Ord(SFX_MYSTICINCANT));
          end;
        end;

      PCLASS_MAGE:      // Radius mana boost
        begin
          LAmount := 50 + (TEngineRandomRoutines.P_Random mod 50);
          if (TInterRoutines.P_GiveMana(LMo.player, MANA_1, LAmount)) or
             (TInterRoutines.P_GiveMana(LMo.player, MANA_2, LAmount)) then
          begin
            result := true;
            TSoundRoutines.S_StartSound(LMo, Ord(SFX_MYSTICINCANT));
          end;
        end;

    end;

    LThink := LThink.next;
  end;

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
          if Ord(AArti) < arti_firstpuzzitem then
            TSoundRoutines.S_StartSound(nil, Ord(SFX_ARTIFACT_USE))
          else
            TSoundRoutines.S_StartSound(nil, Ord(SFX_PUZZLE_SUCCESS));
          TStatusBarRoutines.ArtifactFlash := 4;
        end;
      end
      else if Ord(AArti) < arti_firstpuzzitem then
      begin // Unable to use artifact, advance pointer
        TPlayerArtifactRoutines.P_PlayerNextArtifact(APlayer);
      end;

      exit;
    end;
  end;
end;

//==============================================================================
//
// P_UseArtifact
//
// Returns true if the artifact was used.
//
//==============================================================================
class function TUserRoutines.P_UseArtifact(APlayer: Pplayer_t; AArti: artitype_t): boolean;
var
  LMo: Pmobj_t;
  LAngle: angle_t;
  LI: integer;
  LCount: integer;
begin
  case AArti of

    arti_invulnerability:
      begin
        if not TInterRoutines.P_GivePower(APlayer, pw_invulnerability) then
        begin
          result := false;
          exit;
        end;
      end;

    arti_health:
      begin
        if not TInteractionRoutines.P_GiveBody(APlayer, TInterGameRules.p_quartzflaskhealth) then
        begin
          result := false;
          exit;
        end;
      end;

    arti_superhealth:
      begin
        if not TInteractionRoutines.P_GiveBody(APlayer, TInterGameRules.p_mysticurnhealth) then
        begin
          result := false;
          exit;
        end;
      end;

    arti_healingradius:
      begin
        if not TUserLocalRoutines.P_HealRadius(APlayer) then
        begin
          result := false;
          exit;
        end;
      end;

    arti_torch:
      begin
        if not TInterRoutines.P_GivePower(APlayer, pw_infrared) then
        begin
          result := false;
          exit;
        end;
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
        if not TInterRoutines.P_GivePower(APlayer, pw_flight) then
        begin
          result := false;
          exit;
        end;
        if APlayer.mo.momz <= -35 * FRACUNIT then
        begin // stop falling scream
          TSoundRoutines.S_StopSound(APlayer.mo);
        end;
      end;

    arti_summon:
      begin
        LMo := TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_SUMMON_FX));
        if Assigned(LMo) then
        begin
          LMo.target := APlayer.mo;
          LMo.special1 := NativeInt(APlayer.mo);
          LMo.momz := 5 * FRACUNIT;
        end;
      end;

    arti_teleport:
      begin
        TUserLocalRoutines.P_ArtiTele(APlayer);
      end;

    arti_teleportother:
      begin
        TUserLocalRoutines.P_ArtiTeleportOther(APlayer);
      end;

    arti_poisonbag:
      begin
        LAngle := APlayer.mo.angle shr ANGLETOFINESHIFT;
        if APlayer._class = PCLASS_CLERIC then
        begin
          LMo := TMobjBaseRoutines.P_SpawnMobj(APlayer.mo.x + 16 * TEngineTableRoutines.finecosine[LAngle],
                            APlayer.mo.y + 24 * TEngineTableRoutines.finesine[LAngle],
                            APlayer.mo.z - APlayer.mo.floorclip + 8 * FRACUNIT,
                            Ord(MT_POISONBAG));
          if Assigned(LMo) then
            LMo.target := APlayer.mo;
        end
        else if APlayer._class = PCLASS_MAGE then
        begin
          LMo := TMobjBaseRoutines.P_SpawnMobj(APlayer.mo.x + 16 * TEngineTableRoutines.finecosine[LAngle],
                            APlayer.mo.y + 24 * TEngineTableRoutines.finesine[LAngle],
                            APlayer.mo.z - APlayer.mo.floorclip + 8 * FRACUNIT,
                            Ord(MT_FIREBOMB));
          if Assigned(LMo) then
            LMo.target := APlayer.mo;
        end
        else // PCLASS_FIGHTER, obviously (also pig, not so obviously)
        begin
          LMo := TMobjBaseRoutines.P_SpawnMobj(APlayer.mo.x,
                            APlayer.mo.y,
                            APlayer.mo.z - APlayer.mo.floorclip + 35 * FRACUNIT,
                            Ord(MT_THROWINGBOMB));
          if Assigned(LMo) then
          begin
            LMo.angle := APlayer.mo.angle + TDelphiRoutines._SHLW((TEngineRandomRoutines.P_Random and 7) - 4, 24);
            LMo.momz := 4 * FRACUNIT + APlayer.lookdir * 4096;
            LMo.z := LMo.z + APlayer.lookdir * 4096;
            TCommonMovementActions.P_ThrustMobj(LMo, LMo.angle, LMo.info.speed);
            LMo.momx := LMo.momx + TDelphiRoutines._SHR1(APlayer.mo.momx);
            LMo.momy := LMo.momy + TDelphiRoutines._SHR1(APlayer.mo.momy);
            LMo.target := APlayer.mo;
            LMo.tics := LMo.tics - TEngineRandomRoutines.P_Random and 3;
            TMobjBaseRoutines.P_CheckMissileSpawn(LMo);
          end;
        end;
      end;

    arti_speed:
      begin
        if not TInterRoutines.P_GivePower(APlayer, pw_speed) then
        begin
          result := false;
          exit;
        end;
      end;

    arti_boostmana:
      begin
        if not TInterRoutines.P_GiveMana(APlayer, MANA_1, TGameDefState.MAX_MANA) then
        begin
          if not TInterRoutines.P_GiveMana(APlayer, MANA_2, TGameDefState.MAX_MANA) then
          begin
            result := false;
            exit;
          end;
        end
        else
          TInterRoutines.P_GiveMana(APlayer, MANA_2, TGameDefState.MAX_MANA);
      end;

    arti_boostarmor:
      begin
        LCount := 0;

        for LI := 0 to Ord(NUMARMOR) - 1 do
        begin
          if TInterRoutines.P_GiveArmor(APlayer, armortype_t(LI), 1) then; // 1 point per armor type
            inc(LCount);
        end;
        if LCount = 0 then
        begin
          result := false;
          exit;
        end;
      end;

    arti_blastradius:
      begin
        TUserLocalRoutines.P_BlastRadius(APlayer);
      end;

    arti_puzzskull,
    arti_puzzgembig,
    arti_puzzgemred,
    arti_puzzgemgreen1,
    arti_puzzgemgreen2,
    arti_puzzgemblue1,
    arti_puzzgemblue2,
    arti_puzzbook1,
    arti_puzzbook2,
    arti_puzzskull2,
    arti_puzzfweapon,
    arti_puzzcweapon,
    arti_puzzmweapon,
    arti_puzzgear1,
    arti_puzzgear2,
    arti_puzzgear3,
    arti_puzzgear4:
      begin
        if TMapRoutines.P_UsePuzzleItem(APlayer, Ord(AArti) - arti_firstpuzzitem) then
        begin
          result := true;
          exit;
        end
        else
        begin
          TInterRoutines.P_SetYellowMessage(APlayer, THexenTexts.TXT_USEPUZZLEFAILED, false);
          result := false;
          exit;
        end;
      end;

  else
    begin
      result := false;
      exit;
    end;

  end;

  result := true;
end;

//==============================================================================
//
// A_SpeedFade
//
//==============================================================================
class procedure TUserRoutines.A_SpeedFade(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags or MF_SHADOW;
  AActor.flags := AActor.flags and not MF_ALTSHADOW;
  AActor.sprite := AActor.target.sprite;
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
  else if TMobjBaseRoutines.P_GetThingFloorType(APlayer.mo) = FLOOR_ICE then // Friction_Low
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
  result := APlayer.morphTics <> 0;
end;

//==============================================================================
//
// TUserGameRules.AdjustViewZ
//
//==============================================================================
class procedure TUserGameRules.AdjustViewZ(const APlayer: Pplayer_t);
begin
  if (APlayer.mo.floorclip <> 0) and
     (APlayer.playerstate <> PST_DEAD) and
     (APlayer.mo.z <= APlayer.mo.floorz) then
    APlayer.viewz := APlayer.viewz - APlayer.mo.floorclip;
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
  result := TMapInfoRoutines.P_GetMapNoJump(TGameSession.GameMap);
end;

//==============================================================================
//
// TUserGameRules.MapNoCrouch
//
//==============================================================================
class function TUserGameRules.MapNoCrouch: boolean;
begin
  result := TMapInfoRoutines.P_GetMapNoCrouch(TGameSession.GameMap);
end;

//==============================================================================
//
// TUserGameRules.MoveByCommand
//
//==============================================================================
class procedure TUserGameRules.MoveByCommand(const APlayer: Pplayer_t; const ACmd: Pticcmd_t; const ACmd_jump, ACmd_crouch: byte);
var
  LOnair: boolean;
begin
  LOnair := (APlayer.cheats and CF_LOWGRAVITY <> 0) or (APlayer.mo.flags2 and MF2_FLY <> 0);

  if (ACmd.forwardmove <> 0) and
     (TPlayerThinkRoutines.onground or (LOnair and (APlayer.powers[Ord(pw_flight)] > 0)) or ((ACmd_jump > 0) and (APlayer.mo.momx = 0) and (APlayer.mo.momy = 0))) then
    TPlayerThinkRoutines.P_Thrust(APlayer, APlayer.mo.angle, ACmd.forwardmove * 2048);

  if (ACmd.sidemove <> 0) and
     (TPlayerThinkRoutines.onground or (LOnair and (APlayer.powers[Ord(pw_flight)] > 0)) or ((ACmd_jump > 0) and (APlayer.mo.momx = 0) and (APlayer.mo.momy = 0))) then
    TPlayerThinkRoutines.P_Thrust(APlayer, APlayer.mo.angle - ANG90, ACmd.sidemove * 2048);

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
    if APlayer.mo.state = @TInfoRoutines.states[Ord(PStateNormal[Ord(APlayer._class)])] then
      TMobjBaseRoutines.P_SetMobjState(APlayer.mo, PStateRun[Ord(APlayer._class)]);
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
        if APlayer.mo.momz <= -39 * FRACUNIT then // stop falling scream
          TSoundRoutines.S_StopSound(APlayer.mo);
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
// TUserGameRules.SlotIsEmpty
//
//==============================================================================
class function TUserGameRules.SlotIsEmpty(const APlayer: Pplayer_t; const ASlot: integer): boolean;
begin
  result := APlayer.inventory[ASlot].count = 0; // JVAL -> safety
end;

//==============================================================================
//
// TUserGameRules.ClearFreedSlot
//
//==============================================================================
class procedure TUserGameRules.ClearFreedSlot(const APlayer: Pplayer_t);
begin
  APlayer.inventory[APlayer.inventorySlotNum - 1]._type := 0;
  APlayer.inventory[APlayer.inventorySlotNum - 1].count := 0;
end;

end.

