{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Hexen for the player (p_user)             }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.World.UserRules;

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
    class procedure SetOnGround(const player: Pplayer_t); static;
    /// <summary>The sector or the map forbids the jump</summary>
    class function MapNoJump: boolean; static;
    /// <summary>The sector or the map forbids the crouch</summary>
    class function MapNoCrouch: boolean; static;
    /// <summary>The movement of the player for the commands of the tic (thrust, flight, the running state)</summary>
    class procedure MoveByCommand(const player: Pplayer_t; const cmd: Pticcmd_t; const cmd_jump, cmd_crouch: byte); static;
    /// <summary>The look up and down of the command</summary>
    class function LookUpDown(const cmd: Pticcmd_t): integer; static; inline;
    /// <summary>The player turns to a target: the look commands only center the view (Doom, Strife)</summary>
    class function AimsAtTarget(const player: Pplayer_t): boolean; static; inline;
    /// <summary>What comes after the movement and the look (Heretic, Hexen: the flight)</summary>
    class procedure AfterMove(const player: Pplayer_t; const cmd: Pticcmd_t); static;
    /// <summary>The slot of the inventory has nothing in it (Hexen only checks: a safety)</summary>
    class function SlotIsEmpty(const player: Pplayer_t; const slot: integer): boolean; static;
    /// <summary>The artifact slot that the compaction left free is cleared (Hexen)</summary>
    class procedure ClearFreedSlot(const player: Pplayer_t); static;
    /// <summary>
    ///   Death behavior of the player: runs the weapon sprites, lets the view settle on the floor and follows the
    ///   killer when respawn is pressed
    /// </summary>
    class procedure DeathThink(player: Pplayer_t); static;
    /// <summary>The player thinker (called every tic for every player)</summary>
    class procedure PlayerThink(player: Pplayer_t); static;
    /// <summary>The thrust of P_Thrust: Heretic and Hexen weaken it on ice and keep it when flying</summary>
    class function ThrustMove(const player: Pplayer_t; const move: fixed_t): fixed_t; static;
    /// <summary>The bob of a player that flies is fixed (Heretic, Hexen)</summary>
    class function FlyBobs(const player: Pplayer_t): boolean; static; inline;
    /// <summary>The player is a chicken (Heretic) or a pig (Hexen): no crouch, lower view</summary>
    class function IsMorphed(const player: Pplayer_t): boolean; static; inline;
    /// <summary>What a game does to the view height before the ceiling clamp (feet in water)</summary>
    class procedure AdjustViewZ(const player: Pplayer_t); static; inline;
    /// <summary>What a game does to the view height after the ceiling clamp (the floor clamp)</summary>
    class procedure ClampViewZ(const player: Pplayer_t); static; inline;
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
  TUserRoutines = class sealed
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
    class procedure P_PlayerUseArtifact(player: Pplayer_t; arti: artitype_t); static;

    //==============================================================================
    //
    // P_UndoPlayerMorph
    //
    //==============================================================================
    /// <summary>
    ///   Changes a pig player back into its class when the morph ends, with teleport fog, giving back the weapon;
    ///   returns False if the space is blocked
    /// </summary>
    class function P_UndoPlayerMorph(player: Pplayer_t): boolean; static;

    //==============================================================================
    //
    // P_UseArtifact
    //
    //==============================================================================
    /// <summary>
    ///   Executes the effect of an artifact (invulnerability, health, mana, flight, teleport and so on); returns False
    ///   when it has no effect
    /// </summary>
    class function P_UseArtifact(player: Pplayer_t; arti: artitype_t): boolean; static;

    //==============================================================================
    //
    // P_TeleportOther
    //
    //==============================================================================
    /// <summary>
    ///   Teleports a victim away: a player to a start, a monster to a map teleporter or removed by its special, as the
    ///   Banishment Device does
    /// </summary>
    class procedure P_TeleportOther(victim: Pmobj_t); static;

    //==============================================================================
    //
    // P_ResetBlasted
    //
    //==============================================================================
    /// <summary>Clears the blasted state of a mobj and removes its slide flag unless it is an ice corpse</summary>
    class procedure P_ResetBlasted(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpeedFade
    //
    //==============================================================================
    /// <summary>Makes the speed boots afterimage translucent shadow and copies the sprite of its target</summary>
    class procedure A_SpeedFade(actor: Pmobj_t); static;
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
class procedure TUserGameRules.DeathThink(player: Pplayer_t);
var
  angle: angle_t;
  delta: angle_t;
  lookDelta: integer;
  palette: PByteArray;
begin
  TPspriteRoutines.P_MovePsprites(player);

  TPlayerThinkRoutines.onground := player.mo.z <= player.mo.floorz;

  if (player.mo._type = Ord(MT_BLOODYSKULL)) or (player.mo._type = Ord(MT_ICECHUNK)) then
  begin // Flying bloody skull or flying ice chunk
    player.viewheight := 6 * FRACUNIT;
    player.deltaviewheight := 0;
    //player.damagecount := 20;
    if TPlayerThinkRoutines.onground then
    begin
      if player.lookdir < 60 then
      begin
        lookDelta := (60 - player.lookdir) div 8;

        if (lookDelta < 1) and (TTickState.LevelTime and 1 <> 0) then
          lookDelta := 1
        else if lookDelta > 6 then
          lookDelta := 6;

        player.lookdir := player.lookdir + lookDelta;

      end;
    end;
  end
  else if player.mo.flags2 and MF2_ICEDAMAGE = 0 then
  begin // Fall to ground (if not frozen)
    player.deltaviewheight := 0;

    if player.viewheight > 6 * FRACUNIT then
      player.viewheight := player.viewheight - FRACUNIT;

    if player.viewheight < 6 * FRACUNIT then
      player.viewheight := 6 * FRACUNIT;

    if player.lookdir > 0 then
      player.lookdir := player.lookdir - 6
    else if player.lookdir < 0 then
      player.lookdir := player.lookdir + 6;

    if abs(player.lookdir) < 6 then
      player.lookdir := 0;

  end;

  player.lookdir16 := player.lookdir * 16;

  TPlayerThinkRoutines.P_SlopesCalcHeight(player); // JVAL: Slopes

  if (player.attacker <> nil) and (player.attacker <> player.mo) then
  begin

    angle := TRendererMain.R_PointToAngle2(
      player.mo.x, player.mo.y, player.attackerx, player.attackery);

    delta := angle - player.mo.angle;

    if (delta < ANG5) or (delta > ANG355) then
    begin
      // Looking at killer,
      //  so fade damage flash down.
      player.mo.angle := angle;

      if player.damagecount > 0 then
        player.damagecount := player.damagecount - 1;

      if player.poisoncount > 0 then
        player.poisoncount := player.poisoncount - 1;

    end
    else if delta < ANG180 then
      player.mo.angle := player.mo.angle + ANG5
    else
      player.mo.angle := player.mo.angle - ANG5;
  end
  else
  begin
    if player.damagecount > 0 then
      player.damagecount := player.damagecount - 1;
    if player.poisoncount > 0 then
      player.poisoncount := player.poisoncount - 1;
  end;

  if player.cmd.buttons and BT_USE <> 0 then
  begin
    if player = @TGameSession.Players[TGameSession.ConsolePlayer] then
    begin
      palette := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
      TVideoRoutines.V_SetDisplayPalette(palette);
      TVideoRoutines.V_SetPalette(palette);
      TZoneRoutines.Z_ChangeTag(palette, PU_CACHE);
      TRendererHires.R_SetPalette(0);

      TStatusBarRoutines.inv_ptr := 0;
      TStatusBarRoutines.curpos := 0;
      TUserRulesData.newtorch := 0;
      TUserRulesData.newtorchdelta := 0;
    end;
    player.playerstate := PST_REBORN;
    player.mo.special1 := Ord(player._class);
    if player.mo.special1 > 2 then
      player.mo.special1 := 0;
    // Let the mobj know the player has entered the reborn state.  Some
    // mobjs need to know when it's ok to remove themselves.
    player.mo.special2 := 666;
  end;
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TUserLocalRoutines = class sealed
  public
    class procedure P_MorphPlayerThink(player: Pplayer_t); static;
    class procedure P_ArtiTele(player: Pplayer_t); static;
    class procedure P_ArtiTeleportOther(player: Pplayer_t); static;
    class procedure P_TeleportToPlayerStarts(victim: Pmobj_t); static;
    class procedure P_TeleportToDeathmatchStarts(victim: Pmobj_t); static;
    class procedure P_BlastMobj(source: Pmobj_t; victim: Pmobj_t; strength: fixed_t); static;
    class procedure P_BlastRadius(player: Pplayer_t); static;
    class function P_HealRadius(player: Pplayer_t): boolean; static;
  end;

//----------------------------------------------------------------------------
//
// PROC P_MorphPlayerThink
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TUserLocalRoutines.P_MorphPlayerThink(player: Pplayer_t);
var
  pmo: Pmobj_t;
begin
  if player.morphTics and 15 <> 0 then
    exit;

  pmo := player.mo;
  if (pmo.momx + pmo.momy = 0) and (TEngineRandomRoutines.P_Random < 64) then
  begin // Snout sniff
    THexenWeaponActions.P_SetPspriteNF(player, ps_weapon, S_SNOUTATK2);
    TSoundRoutines.S_StartSound(pmo, Ord(SFX_PIG_ACTIVE1)); // snort
    exit;
  end;

  if TEngineRandomRoutines.P_Random < 48 then
  begin
    if TEngineRandomRoutines.P_Random < 128 then
      TSoundRoutines.S_StartSound(pmo, Ord(SFX_PIG_ACTIVE1))
    else
      TSoundRoutines.S_StartSound(pmo, Ord(SFX_PIG_ACTIVE2));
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
class function TUserRoutines.P_UndoPlayerMorph(player: Pplayer_t): boolean;
var
  fog: Pmobj_t;
  mo: Pmobj_t;
  pmo: Pmobj_t;
  x: fixed_t;
  y: fixed_t;
  z: fixed_t;
  angle: angle_t;
  playerNum: integer;
  weapon: weapontype_t;
  oldFlags: integer;
  oldFlags2: integer;
  oldBeast: integer;
begin
  pmo := player.mo;
  x := pmo.x;
  y := pmo.y;
  z := pmo.z;
  angle := pmo.angle;
  weapon := weapontype_t(pmo.special1);
  oldFlags := pmo.flags;
  oldFlags2 := pmo.flags2;
  oldBeast := pmo._type;
  TMobjBaseRoutines.P_SetMobjState(pmo, S_FREETARGMOBJ);

  playerNum := TPlayerArtifactRoutines.P_GetPlayerNum(player);

  case TGameSession.PlayerClass[playerNum] of

    PCLASS_FIGHTER:
      mo := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_PLAYER_FIGHTER));

    PCLASS_CLERIC:
      mo := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_PLAYER_CLERIC));

    PCLASS_MAGE:
      mo := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_PLAYER_MAGE));

  else
    begin
      I_Error('P_UndoPlayerMorph(): Unknown player class %d', [Ord(player._class)]);
      mo := nil;
    end;
  end;

  if not TMapBaseRoutines.P_TestMobjLocation(mo) then
  begin // Didn't fit
    TMobjBaseRoutines.P_RemoveMobj(mo);
    mo := TMobjBaseRoutines.P_SpawnMobj(x, y, z, oldBeast);
    mo.angle := angle;
    mo.health := player.health;
    mo.special1 := Ord(weapon);
    mo.player := player;
    mo.flags := oldFlags;
    mo.flags2 := oldFlags2;
    player.mo := mo;
    player.morphTics := 2 * TICRATE;
    result := false;
    exit;
  end;

  if player._class = PCLASS_FIGHTER then
  begin
    // The first type should be blue, and the third should be the
    // Fighter's original gold color
    if playerNum = 0 then
      mo.flags := mo.flags or (2 shl MF_TRANSSHIFT)
    else if playerNum <> 2 then
      mo.flags := mo.flags or (playerNum shl MF_TRANSSHIFT);
  end
  else if playerNum <> 0 then
  begin // Set color translation bits for player sprites
    mo.flags := mo.flags or (playerNum shl MF_TRANSSHIFT);
  end;

  mo.angle := angle;
  mo.player := player;
  mo.reactiontime := 18;
  if oldFlags2 and MF2_FLY <> 0 then
  begin
    mo.flags2 := mo.flags2 or MF2_FLY;
    mo.flags := mo.flags or MF_NOGRAVITY;
  end;

  player.morphTics := 0;

  player.health := TInterRoutines.P_MaxPlayerHealth(player);
  mo.health := player.health;

  player.mo := mo;
  player._class := TGameSession.PlayerClass[playerNum];
  angle := angle shr ANGLETOFINESHIFT;
  fog := TMobjBaseRoutines.P_SpawnMobj(x + 20 * TEngineTableRoutines.finecosine[angle],
                     y + 20 * TEngineTableRoutines.finesine[angle],
                     z + TELEFOGHEIGHT,
                     Ord(MT_TFOG));
  TSoundRoutines.S_StartSound(fog, Ord(SFX_TELEPORT));
  THexenWeaponActions.P_PostMorphWeapon(player, weapon);
  result := true;
end;

//----------------------------------------------------------------------------
//
// PROC P_PlayerThink
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TUserGameRules.PlayerThink(player: Pplayer_t);
var
  cmd: Pticcmd_t;
  newweapon: weapontype_t;
  sec: Psector_t; // JVAL: 3d Floors
  floorType: integer;
  pmo: Pmobj_t;
  speedMo: Pmobj_t;
  playerNum: integer;
  i: integer;
begin
  // No-clip cheat
  if player.cheats and CF_NOCLIP <> 0 then
    player.mo.flags := player.mo.flags or MF_NOCLIP
  else
    player.mo.flags := player.mo.flags and not MF_NOCLIP;

  cmd := @player.cmd;
  if player.mo.flags and MF_JUSTATTACKED <> 0 then
  begin // Gauntlets attack auto forward motion
    cmd.angleturn := 0;
    cmd.forwardmove := $c800 div 512;
    cmd.sidemove := 0;
    player.mo.flags := player.mo.flags and not MF_JUSTATTACKED;
  end;

  if player.quaketics > 0 then
  begin
    Dec(player.quaketics, FRACUNIT);
    if player.quaketics < 0 then
      player.quaketics := 0;
  end;

  if player.teleporttics > 0 then
  begin
    Dec(player.teleporttics, FRACUNIT);
    if player.teleporttics < 0 then
      player.teleporttics := 0;
  end;

// messageTics is above the rest of the counters so that messages will
//     go away, even in death.
  dec(player.messageTics); // Can go negative
  if player.messageTics <= 0 then
  begin // Refresh the screen when a message goes away
    player.ultimateMessage := false; // clear out any chat messages.
    player.yellowMessage := false;
    player.messageTics := 0;
  end;

  inc(player.worldTimer);

  // JVAL: MARS - Retrieve TMapAim.LineTarget
  TMapBaseRoutines.P_AimLineAttack(player.mo, player.mo.angle, 16 * 64 * FRACUNIT);
  if (player.plinetarget = nil) and (TMapAim.LineTarget <> nil) then
    player.pcrosstic := TTickState.LevelTime;
  player.plinetarget := TMapAim.LineTarget;

  if player.playerstate = PST_DEAD then
  begin
    TPlayerThinkRoutines.P_DeathThink(player);
    exit;
  end;

  TPlayerTraceRoutines.P_PlayerHistoryNotify(player);  // JVAL: 20211224 - Notify player history
  TFriendRoutines.P_HandleFriendsNearMe(player);  // JVAL: 20220107 - Handle nearby friends

  if player.jumpTics > 0 then
    dec(player.jumpTics);

  if player.morphTics > 0 then
    TUserLocalRoutines.P_MorphPlayerThink(player);

  // Handle movement
  if player.mo.reactiontime > 0 then
  begin // Player is frozen
    dec(player.mo.reactiontime);
  end
  else
  begin
    TPlayerThinkRoutines.P_MovePlayer(player);
    pmo := player.mo;
    if (player.powers[Ord(pw_speed)] > 0) and
       (TTickState.LevelTime and 1 = 0) and
       (TMapUtilRoutines.P_AproxDistance(pmo.momx, pmo.momy) > 12 * FRACUNIT) then
    begin

      speedMo := TMobjBaseRoutines.P_SpawnMobj(pmo.x, pmo.y, pmo.z, Ord(MT_PLAYER_SPEED));
      if speedMo <> nil then
      begin
        speedMo.angle := pmo.angle;
        playerNum := TPlayerArtifactRoutines.P_GetPlayerNum(player);
        if player._class = PCLASS_FIGHTER then
        begin
          // The first type should be blue, and the
          // third should be the Fighter's original gold color
          if playerNum = 0 then
            speedMo.flags := speedMo.flags or (2 shl MF_TRANSSHIFT)
          else if playerNum <> 2 then
            speedMo.flags := speedMo.flags or (playerNum shl MF_TRANSSHIFT);
        end
        else if playerNum > 0 then
        begin // Set color translation bits for player sprites
          speedMo.flags := speedMo.flags or (playerNum shl MF_TRANSSHIFT);
        end;
        speedMo.target := pmo;
        speedMo.special1 := Ord(player._class);
        if speedMo.special1 > 2 then
          speedMo.special1 := 0;
        speedMo.sprite := pmo.sprite;
        speedMo.floorclip := pmo.floorclip;
        if player = @TGameSession.Players[TGameSession.ConsolePlayer] then
        begin
          speedMo.flags2 := speedMo.flags2 or MF2_DONTDRAW;
        end;
      end;
    end;
  end;

  TPlayerThinkRoutines.P_SlopesCalcHeight(player); // JVAL: Slopes

  // JVAL: 3d Floors
  sec := Psubsector_t(player.mo.subsector).sector;
  if sec.special <> 0 then
    TSpecRoutines.P_PlayerInSpecialSector(player, sec, TSlopeRoutines.P_FloorHeight(sec, player.mo.x, player.mo.y));    // JVAL: 3d Floors
  if sec.midsec >= 0 then
    if TSetupBaseRoutines.sectors[sec.midsec].special <> 0 then
      TSpecRoutines.P_PlayerInSpecialSector(player, @TSetupBaseRoutines.sectors[sec.midsec], TSetupBaseRoutines.sectors[sec.midsec].ceilingheight);  // JVAL: 3d Floors

  floorType := TMobjBaseRoutines.P_GetThingFloorType(player.mo);
  if floorType <> FLOOR_SOLID then
    TSpecRoutines.P_PlayerOnSpecialFlat(player, floorType);

  case player._class of

    PCLASS_FIGHTER:
      begin
        if (player.mo.momz <= -35 * FRACUNIT) and
           (player.mo.momz >= -40 * FRACUNIT) and
           (player.morphTics = 0) and
           (not TSoundRoutines.S_GetSoundPlayingInfo(player.mo, Ord(SFX_PLAYER_FIGHTER_FALLING_SCREAM))) then
          TSoundRoutines.S_StartSound(player.mo, Ord(SFX_PLAYER_FIGHTER_FALLING_SCREAM));
      end;

    PCLASS_CLERIC:
      begin
        if (player.mo.momz <= -35 * FRACUNIT) and
           (player.mo.momz >= -40 * FRACUNIT) and
           (player.morphTics = 0) and
           (not TSoundRoutines.S_GetSoundPlayingInfo(player.mo, Ord(SFX_PLAYER_CLERIC_FALLING_SCREAM))) then
          TSoundRoutines.S_StartSound(player.mo, Ord(SFX_PLAYER_CLERIC_FALLING_SCREAM));
      end;

    PCLASS_MAGE:
      begin
        if (player.mo.momz <= -35 * FRACUNIT) and
           (player.mo.momz >= -40 * FRACUNIT) and
           (player.morphTics = 0) and
           (not TSoundRoutines.S_GetSoundPlayingInfo(player.mo, Ord(SFX_PLAYER_MAGE_FALLING_SCREAM))) then
          TSoundRoutines.S_StartSound(player.mo, Ord(SFX_PLAYER_MAGE_FALLING_SCREAM));
      end;

  end;

  if cmd.arti <> 0 then
  begin // Use an artifact
    if (cmd.arti and AFLAG_JUMP <> 0) and TPlayerThinkRoutines.onground and (player.jumpTics = 0) then
    begin
      if player.morphTics <> 0 then
      begin
        player.mo.momz := 6 * FRACUNIT;
      end
      else
      begin
        player.mo.momz := 9 * FRACUNIT;
      end;
      player.mo.flags2 := player.mo.flags2 and not MF2_ONMOBJ;
      player.jumpTics := 18;
    end
    else if cmd.arti and AFLAG_SUICIDE <> 0 then
    begin
      TInteractionRoutines.P_DamageMobj(player.mo, nil, nil, 10000);
    end;
    if artitype_t(cmd.arti) = NUMARTIFACTS then
    begin // use one of each artifact (except puzzle artifacts)
      for i := 1 to arti_firstpuzzitem - 1 do
        TUserRoutines.P_PlayerUseArtifact(player, artitype_t(i));
    end
    else
    begin
      TUserRoutines.P_PlayerUseArtifact(player, artitype_t(cmd.arti and AFLAG_MASK));
    end;
  end;

  // Check for weapon change
  if cmd.buttons and BT_SPECIAL <> 0 then
  begin // A special event has no other buttons
    cmd.buttons := 0;
  end;
  if (cmd.buttons and BT_CHANGE <> 0) and (player.morphTics = 0) then
  begin
    // The actual changing of the weapon is done when the weapon
    // psprite can do it (A_WeaponReady), so it doesn't happen in
    // the middle of an attack.
    newweapon := weapontype_t(TDelphiRoutines._SHR(cmd.buttons and BT_WEAPONMASK, BT_WEAPONSHIFT));
    if player.weaponowned[Ord(newweapon)] and (newweapon <> player.readyweapon) then
      player.pendingweapon := newweapon;
  end;

  // Check for use
  if cmd.buttons and BT_USE <> 0 then
  begin
    if not player.usedown then
    begin
      TMapBaseRoutines.P_UseLines(player);
      player.usedown := true;
    end;
  end
  else
    player.usedown := false;

  // Morph counter
  if player.morphTics > 0 then
  begin
    dec(player.morphTics);
    if player.morphTics = 0 then
    begin // Attempt to undo the pig
      TUserRoutines.P_UndoPlayerMorph(player);
    end;
  end;
  // Cycle psprites
  TPspriteRoutines.P_MovePsprites(player);

  // Other Counters
  if player.powers[Ord(pw_invulnerability)] > 0 then
  begin
    if player._class = PCLASS_CLERIC then
    begin
      if (TTickState.LevelTime and 7 = 0) and
         (player.mo.flags and MF_SHADOW <> 0) and
         (player.mo.flags2 and MF2_DONTDRAW = 0) then
      begin
        player.mo.flags := player.mo.flags and not MF_SHADOW;
        if player.mo.flags and MF_ALTSHADOW = 0 then
        begin
          player.mo.flags2 := player.mo.flags2 or MF2_DONTDRAW or MF2_NONSHOOTABLE;
        end;
      end;
      if TTickState.LevelTime and 31 = 0 then
      begin
        if player.mo.flags2 and MF2_DONTDRAW <> 0 then
        begin
          if player.mo.flags and MF_SHADOW = 0 then
            player.mo.flags := player.mo.flags or MF_SHADOW or MF_ALTSHADOW
          else
            player.mo.flags2 := player.mo.flags2 and not (MF2_DONTDRAW or MF2_NONSHOOTABLE);
        end
        else
        begin
          player.mo.flags := player.mo.flags or MF_SHADOW;
          player.mo.flags := player.mo.flags and not MF_ALTSHADOW;
        end;
      end;
    end;
    if player.powers[Ord(pw_invulnerability)] > 0 then
    begin
      dec(player.powers[Ord(pw_invulnerability)]);
      if player.powers[Ord(pw_invulnerability)] = 0 then
      begin
        player.mo.flags2 := player.mo.flags2 and not MF2_INVULNERABLE;
        player.mo.flags_ex := player.mo.flags_ex and not MF_EX_INVULNERABLE;
        player.mo.flags2_ex := player.mo.flags2_ex and not MF2_EX_REFLECTIVE;
        if player._class = PCLASS_CLERIC then
        begin
          player.mo.flags2 := player.mo.flags2 and not (MF2_DONTDRAW or MF2_NONSHOOTABLE);
          player.mo.flags := player.mo.flags and not (MF_SHADOW or MF_ALTSHADOW);
        end;
      end;
    end;
  end;

  if player.powers[Ord(pw_minotaur)] > 0 then
  begin
    dec(player.powers[Ord(pw_minotaur)]);
  end;

  if (player.powers[Ord(pw_flight)] > 0) and TGameSession.NetGame then
  begin
    dec(player.powers[Ord(pw_flight)]);
    if player.powers[Ord(pw_flight)] = 0 then
    begin
      if player.mo.z <> player.mo.floorz then
      begin
        player.centering := true;
      end;
      player.mo.flags2 := player.mo.flags2 and not MF2_FLY;
      player.mo.flags := player.mo.flags and not MF_NOGRAVITY;
    end;
  end;

  if player.powers[Ord(pw_speed)] > 0 then
  begin
    dec(player.powers[Ord(pw_speed)]);
  end;

  if player.damagecount > 0 then
  begin
    dec(player.damagecount);
  end;

  if player.bonuscount > 0 then
  begin
    dec(player.bonuscount);
  end;

  if (player.poisoncount > 0) and (TTickState.LevelTime and 15 = 0) then
  begin
    player.poisoncount := player.poisoncount - 5;
    if player.poisoncount < 0 then
    begin
      player.poisoncount := 0;
    end;
    TInterRoutines.P_PoisonDamage(player, player.poisoner, 1, true);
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

  if player.powers[Ord(pw_infrared)] > 0 then
  begin
    dec(player.powers[Ord(pw_infrared)]);
  end;

  if player.powers[Ord(pw_infrared)] > 0 then
  begin
    if player.powers[Ord(pw_infrared)] <= BLINKTHRESHOLD then
    begin
      if player.powers[Ord(pw_infrared)] and 8 <> 0 then
        player.fixedcolormap := 0
      else
        player.fixedcolormap := 1;
    end
    else if (TTickState.LevelTime and 16 = 0) and (player = @TGameSession.Players[TGameSession.ConsolePlayer]) then
    begin
      if TUserRulesData.newtorch <> 0 then
      begin
        if (player.fixedcolormap + TUserRulesData.newtorchdelta > 7) or
           (player.fixedcolormap + TUserRulesData.newtorchdelta < 1) or
           (TUserRulesData.newtorch = player.fixedcolormap) then
          TUserRulesData.newtorch := 0
        else
          player.fixedcolormap := player.fixedcolormap + TUserRulesData.newtorchdelta;
      end
      else
      begin
        TUserRulesData.newtorch := (TEngineRandomRoutines.M_Random and 7) + 1;
        if TUserRulesData.newtorch = player.fixedcolormap then
          TUserRulesData.newtorchdelta := 0
        else if TUserRulesData.newtorch > player.fixedcolormap then
          TUserRulesData.newtorchdelta := 1
        else
          TUserRulesData.newtorchdelta := -1;
      end;
    end;
  end
  else
    player.fixedcolormap := 0;
end;

//----------------------------------------------------------------------------
//
// PROC P_ArtiTele
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TUserLocalRoutines.P_ArtiTele(player: Pplayer_t);
var
  i: integer;
  selections: integer;
  destX: fixed_t;
  destY: fixed_t;
  destAngle: angle_t;
  mt: Pmapthing_t;
begin
  if TGameSession.DeathMatch <> 0 then
  begin
    selections := TSetupBaseRoutines.deathmatch_p;
    i := TEngineRandomRoutines.P_Random mod selections;
    destX := TSetupBaseRoutines.deathmatchstarts[i].x * FRACUNIT;
    destY := TSetupBaseRoutines.deathmatchstarts[i].y * FRACUNIT;
    mt := @TSetupBaseRoutines.deathmatchstarts[i];
    if player.mo.flags2_ex and MF2_EX_PRECISESPAWNANGLE <> 0 then
      destAngle := ANG1 * TSetupBaseRoutines.deathmatchstarts[i].angle
    else
      destAngle := ANG45 * (TSetupBaseRoutines.deathmatchstarts[i].angle div 45);
  end
  else
  begin
    destX := TSetupBaseRoutines.playerstarts[0, 0].x * FRACUNIT;
    destY := TSetupBaseRoutines.playerstarts[0, 0].y * FRACUNIT;
    mt := @TSetupBaseRoutines.playerstarts[0, 0];
    if player.mo.flags2_ex and MF2_EX_PRECISESPAWNANGLE <> 0 then
      destAngle := ANG1 * TSetupBaseRoutines.playerstarts[0][0].angle
    else
      destAngle := ANG45 * (TSetupBaseRoutines.playerstarts[0][0].angle div 45);
  end;
  TUdmfTeleportRoutines.PH_Teleport(player.mo, destX, destY, destAngle, true, T3dFloorRoutines.P_3dFloorFindMapthingFloorZ(mt), T3dFloorRoutines.P_3dFloorFindMapthingCeilingZ(mt));
  if player.morphTics <> 0 then
  begin // Teleporting away will undo any morph effects (pig)
    TUserRoutines.P_UndoPlayerMorph(player);
  end;
end;

//----------------------------------------------------------------------------
//
// PROC P_ArtiTeleportOther
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TUserLocalRoutines.P_ArtiTeleportOther(player: Pplayer_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_TELOTHER_FX1));
  if mo <> nil then
    mo.target := player.mo;
end;

//==============================================================================
//
// P_TeleportToPlayerStarts
//
//==============================================================================
class procedure TUserLocalRoutines.P_TeleportToPlayerStarts(victim: Pmobj_t);
var
  i, selections: integer;
  destX, destY: fixed_t;
  destAngle: angle_t;
begin
  selections := 0;

  for i := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[i] then
      inc(selections);
  i := TEngineRandomRoutines.P_Random mod selections;
  destX := TSetupBaseRoutines.playerstarts[0][i].x * FRACUNIT;
  destY := TSetupBaseRoutines.playerstarts[0][i].y * FRACUNIT;
  if victim.flags2_ex and MF2_EX_PRECISESPAWNANGLE <> 0 then
    destAngle := ANG1 * TSetupBaseRoutines.playerstarts[0][i].angle
  else
    destAngle := ANG45 * (TSetupBaseRoutines.playerstarts[0][i].angle div 45);
  TUdmfTeleportRoutines.PH_Teleport(victim, destX, destY, destAngle, true, T3dFloorRoutines.P_3dFloorFindMapthingFloorZ(@TSetupBaseRoutines.playerstarts[0][i]), T3dFloorRoutines.P_3dFloorFindMapthingCeilingZ(@TSetupBaseRoutines.playerstarts[0][i]));
end;

//==============================================================================
//
// P_TeleportToDeathmatchStarts
//
//==============================================================================
class procedure TUserLocalRoutines.P_TeleportToDeathmatchStarts(victim: Pmobj_t);
var
  i, selections: integer;
  destX, destY: fixed_t;
  destAngle: angle_t;
begin
  selections := TSetupBaseRoutines.deathmatch_p;
  if selections > 0 then
  begin
    i := TEngineRandomRoutines.P_Random mod selections;
    destX := TSetupBaseRoutines.deathmatchstarts[i].x * FRACUNIT;
    destY := TSetupBaseRoutines.deathmatchstarts[i].y * FRACUNIT;
    if victim.flags2_ex and MF2_EX_PRECISESPAWNANGLE <> 0 then
      destAngle := ANG1 * TSetupBaseRoutines.deathmatchstarts[i].angle
    else
      destAngle := ANG45 * (TSetupBaseRoutines.deathmatchstarts[i].angle div 45);
    TUdmfTeleportRoutines.PH_Teleport(victim, destX, destY, destAngle, true, T3dFloorRoutines.P_3dFloorFindMapthingFloorZ(@TSetupBaseRoutines.deathmatchstarts[i]), T3dFloorRoutines.P_3dFloorFindMapthingCeilingZ(@TSetupBaseRoutines.deathmatchstarts[i]));
  end
  else
    P_TeleportToPlayerStarts(victim);
end;

//----------------------------------------------------------------------------
//
// PROC P_TeleportOther
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TUserRoutines.P_TeleportOther(victim: Pmobj_t);
begin
  if victim.player <> nil then
  begin
    if TGameSession.DeathMatch <> 0 then
      TUserLocalRoutines.P_TeleportToDeathmatchStarts(victim)
    else
      TUserLocalRoutines.P_TeleportToPlayerStarts(victim);
  end
  else
  begin
    // If death action, run it upon teleport
    if (victim.flags and MF_COUNTKILL <> 0) and (victim.special <> 0) then
    begin
      TMobjRoutines.P_RemoveMobjFromTIDList(victim);
      P_ExecuteLineSpecial(victim.special, @victim.args, nil, 0, victim); // JVAL SOS
      victim.special := 0;
    end;

    // Send all monsters to deathmatch spots
    TUserLocalRoutines.P_TeleportToDeathmatchStarts(victim);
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
class procedure TUserRoutines.P_ResetBlasted(mo: Pmobj_t);
begin
  mo.flags2 := mo.flags2 and not MF2_BLASTED;
  if mo.flags and MF_ICECORPSE = 0 then
    mo.flags2 := mo.flags2 and not MF2_SLIDE;
end;

//==============================================================================
//
// P_BlastMobj
//
//==============================================================================
class procedure TUserLocalRoutines.P_BlastMobj(source: Pmobj_t; victim: Pmobj_t; strength: fixed_t);
var
  angle, ang: angle_t;
  mo: Pmobj_t;
  x, y, z: fixed_t;
begin
  angle := TRendererMain.R_PointToAngle2(source.x, source.y, victim.x, victim.y);
  angle := angle shr ANGLETOFINESHIFT;
  if strength < BLAST_FULLSTRENGTH then
  begin
    victim.momx := TEngineFixedRoutines.FixedMul(strength, TEngineTableRoutines.finecosine[angle]);
    victim.momy := TEngineFixedRoutines.FixedMul(strength, TEngineTableRoutines.finesine[angle]);
    if victim.player = nil then // Players handled automatically
    begin
      victim.flags2 := victim.flags2 or MF2_SLIDE;
      victim.flags2 := victim.flags2 or MF2_BLASTED;
    end;
  end
  else    // full strength blast from artifact
  begin
    if victim.flags and MF_MISSILE <> 0 then
    begin
      case victim._type of
        Ord(MT_SORCBALL1),  // don't blast sorcerer balls
        Ord(MT_SORCBALL2),
        Ord(MT_SORCBALL3):
          exit;

        Ord(MT_MSTAFF_FX2):  // Reflect to originator
          begin
            victim.special1 := NativeInt(victim.target);
            victim.target := source;
          end;
      end;
    end;

    if victim._type = Ord(MT_HOLY_FX) then
      if Pmobj_t(victim.special1) = source then
      begin
        victim.special1 := NativeInt(victim.target);
        victim.target := source;
      end;

    victim.momx := TEngineFixedRoutines.FixedMul(BLAST_SPEED, TEngineTableRoutines.finecosine[angle]);
    victim.momy := TEngineFixedRoutines.FixedMul(BLAST_SPEED, TEngineTableRoutines.finesine[angle]);

    // Spawn blast puff
    ang := TRendererMain.R_PointToAngle2(victim.x, victim.y, source.x, source.y);
    ang := ang shr ANGLETOFINESHIFT;
    x := victim.x + TEngineFixedRoutines.FixedMul(victim.radius + FRACUNIT, TEngineTableRoutines.finecosine[ang]);
    y := victim.y + TEngineFixedRoutines.FixedMul(victim.radius + FRACUNIT, TEngineTableRoutines.finesine[ang]);
    z := victim.z - victim.floorclip + TDelphiRoutines._SHR1(victim.height);
    mo := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_BLASTEFFECT));
    if mo <> nil then
    begin
      mo.momx := victim.momx;
      mo.momy := victim.momy;
    end;

    if victim.flags and MF_MISSILE <> 0 then
    begin
      victim.momz := 8 * FRACUNIT;
      mo.momz := victim.momz;
    end
    else
    begin
      if victim.mass <= 1 then
        victim.momz := 1000 * FRACUNIT
      else
        victim.momz := (1000 div victim.mass) * FRACUNIT;
    end;

    if victim.player = nil then // Players handled automatically
    begin
      victim.flags2 := victim.flags2 or MF2_SLIDE;
      victim.flags2 := victim.flags2 or MF2_BLASTED;
    end;
  end;
end;

//==============================================================================
// P_BlastRadius
//
// Blast all mobj things away
//
//==============================================================================
class procedure TUserLocalRoutines.P_BlastRadius(player: Pplayer_t);
var
  mo: Pmobj_t;
  pmo: Pmobj_t;
  think: Pthinker_t;
  dist: fixed_t;
begin
  pmo := player.mo;
  TSoundRoutines.S_StartSound(pmo, Ord(SFX_ARTIFACT_BLAST));
  TEnemyBaseRoutines.P_NoiseAlert(player.mo, player.mo);

  think := TTickState.ThinkerCap.next;
  while think <> @TTickState.ThinkerCap do
  begin
    if @think._function.acp1 <> @TMobjBaseRoutines.P_MobjThinker then
    begin // Not a mobj thinker
      think := think.next;
      continue;
    end;
    mo := Pmobj_t(think);
    if (mo = pmo) or (mo.flags2 and MF2_BOSS <> 0) or (mo.flags_ex and MF_EX_BOSS <> 0) then
    begin // Not a valid monster
      think := think.next;
      continue;
    end;

    if (mo._type = Ord(MT_POISONCLOUD)) or    // poison cloud
       (mo._type = Ord(MT_HOLY_FX)) or        // holy fx
       (mo.flags and MF_ICECORPSE <> 0) then  // frozen corpse
    begin
      // Let these special cases go
    end
    else if (mo.flags and MF_COUNTKILL <> 0) and (mo.health <= 0) then
    begin
      think := think.next;
      continue;
    end
    else if (mo.flags and MF_COUNTKILL = 0) and
            (mo.player = nil) and
            (mo.flags and MF_MISSILE = 0) then
    begin  // Must be monster, player, or missile
      think := think.next;
      continue;
    end;

    if mo.flags2 and MF2_DORMANT <> 0 then
    begin
      think := think.next;
      continue;    // no dormant creatures
    end;

    if (mo._type = Ord(MT_WRAITHB)) and (mo.flags2 and MF2_DONTDRAW <> 0) then
    begin
      think := think.next;
      continue;    // no underground wraiths
    end;

    if (mo._type = Ord(MT_SPLASHBASE)) or (mo._type = Ord(MT_SPLASH)) then
    begin
      think := think.next;
      continue;
    end;

    if (mo._type = Ord(MT_SERPENT)) or (mo._type = Ord(MT_SERPENTLEADER)) then
    begin
      think := think.next;
      continue;
    end;

    dist := TMapUtilRoutines.P_AproxDistance(pmo.x - mo.x, pmo.y - mo.y);
    if dist > BLAST_RADIUS_DIST then
    begin // Out of range
      think := think.next;
      continue;
    end;

    P_BlastMobj(pmo, mo, BLAST_FULLSTRENGTH);
    think := think.next;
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
class function TUserLocalRoutines.P_HealRadius(player: Pplayer_t): boolean;
var
  mo: Pmobj_t;
  pmo: Pmobj_t;
  think: Pthinker_t;
  dist: fixed_t;
  amount: integer;
begin
  pmo := player.mo;
  result := false;
  think := TTickState.ThinkerCap.next;
  while think <> @TTickState.ThinkerCap do
  begin
    if @think._function.acp1 <> @TMobjBaseRoutines.P_MobjThinker then
    begin // Not a mobj thinker
      think := think.next;
      continue;
    end;

    mo := Pmobj_t(think);

    if mo.player = nil then
    begin
      think := think.next;
      continue;
    end;

    if mo.health <= 0 then
    begin
      think := think.next;
      continue;
    end;

    dist := TMapUtilRoutines.P_AproxDistance(pmo.x - mo.x, pmo.y - mo.y);
    if dist > HEAL_RADIUS_DIST then
    begin // Out of range
      think := think.next;
      continue;
    end;

    case player._class of

      PCLASS_FIGHTER:    // Radius armor boost
        begin
          if (TInterRoutines.P_GiveArmor(mo.player, ARMOR_ARMOR, 1)) or
             (TInterRoutines.P_GiveArmor(mo.player, ARMOR_SHIELD, 1)) or
             (TInterRoutines.P_GiveArmor(mo.player, ARMOR_HELMET, 1)) or
             (TInterRoutines.P_GiveArmor(mo.player, ARMOR_AMULET, 1)) then
          begin
            result := true;
            TSoundRoutines.S_StartSound(mo, Ord(SFX_MYSTICINCANT));
          end;
        end;

      PCLASS_CLERIC:      // Radius heal
        begin
          amount := 50 + (TEngineRandomRoutines.P_Random mod 50);
          if TInteractionRoutines.P_GiveBody(mo.player, amount) then
          begin
            result := true;
            TSoundRoutines.S_StartSound(mo, Ord(SFX_MYSTICINCANT));
          end;
        end;

      PCLASS_MAGE:      // Radius mana boost
        begin
          amount := 50 + (TEngineRandomRoutines.P_Random mod 50);
          if (TInterRoutines.P_GiveMana(mo.player, MANA_1, amount)) or
             (TInterRoutines.P_GiveMana(mo.player, MANA_2, amount)) then
          begin
            result := true;
            TSoundRoutines.S_StartSound(mo, Ord(SFX_MYSTICINCANT));
          end;
        end;

    end;

    think := think.next;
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
class procedure TUserRoutines.P_PlayerUseArtifact(player: Pplayer_t; arti: artitype_t);
var
  i: integer;
begin
  for i := 0 to player.inventorySlotNum - 1 do
  begin
    if player.inventory[i]._type = Ord(arti) then
    begin // Found match - try to use
      if P_UseArtifact(player, arti) then
      begin // Artifact was used - remove it from inventory
        TPlayerArtifactRoutines.P_PlayerRemoveArtifact(player, i);
        if player = @TGameSession.Players[TGameSession.ConsolePlayer] then
        begin
          if Ord(arti) < arti_firstpuzzitem then
            TSoundRoutines.S_StartSound(nil, Ord(SFX_ARTIFACT_USE))
          else
            TSoundRoutines.S_StartSound(nil, Ord(SFX_PUZZLE_SUCCESS));
          TStatusBarRoutines.ArtifactFlash := 4;
        end;
      end
      else if Ord(arti) < arti_firstpuzzitem then
      begin // Unable to use artifact, advance pointer
        TPlayerArtifactRoutines.P_PlayerNextArtifact(player);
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
class function TUserRoutines.P_UseArtifact(player: Pplayer_t; arti: artitype_t): boolean;
var
  mo: Pmobj_t;
  angle: angle_t;
  i: integer;
  count: integer;
begin
  case arti of

    arti_invulnerability:
      begin
        if not TInterRoutines.P_GivePower(player, pw_invulnerability) then
        begin
          result := false;
          exit;
        end;
      end;

    arti_health:
      begin
        if not TInteractionRoutines.P_GiveBody(player, TInterGameRules.p_quartzflaskhealth) then
        begin
          result := false;
          exit;
        end;
      end;

    arti_superhealth:
      begin
        if not TInteractionRoutines.P_GiveBody(player, TInterGameRules.p_mysticurnhealth) then
        begin
          result := false;
          exit;
        end;
      end;

    arti_healingradius:
      begin
        if not TUserLocalRoutines.P_HealRadius(player) then
        begin
          result := false;
          exit;
        end;
      end;

    arti_torch:
      begin
        if not TInterRoutines.P_GivePower(player, pw_infrared) then
        begin
          result := false;
          exit;
        end;
      end;

    arti_egg:
      begin
        mo := player.mo;
        TMobjBaseRoutines.P_SpawnPlayerMissile(mo, Ord(MT_EGGFX));
        TMobjRoutines.P_SPMAngle(mo, Ord(MT_EGGFX), mo.angle - (ANG45 div 6));
        TMobjRoutines.P_SPMAngle(mo, Ord(MT_EGGFX), mo.angle + (ANG45 div 6));
        TMobjRoutines.P_SPMAngle(mo, Ord(MT_EGGFX), mo.angle - (ANG45 div 3));
        TMobjRoutines.P_SPMAngle(mo, Ord(MT_EGGFX), mo.angle + (ANG45 div 3));
      end;

    arti_fly:
      begin
        if not TInterRoutines.P_GivePower(player, pw_flight) then
        begin
          result := false;
          exit;
        end;
        if player.mo.momz <= -35 * FRACUNIT then
        begin // stop falling scream
          TSoundRoutines.S_StopSound(player.mo);
        end;
      end;

    arti_summon:
      begin
        mo := TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_SUMMON_FX));
        if mo <> nil then
        begin
          mo.target := player.mo;
          mo.special1 := NativeInt(player.mo);
          mo.momz := 5 * FRACUNIT;
        end;
      end;

    arti_teleport:
      begin
        TUserLocalRoutines.P_ArtiTele(player);
      end;

    arti_teleportother:
      begin
        TUserLocalRoutines.P_ArtiTeleportOther(player);
      end;

    arti_poisonbag:
      begin
        angle := player.mo.angle shr ANGLETOFINESHIFT;
        if player._class = PCLASS_CLERIC then
        begin
          mo := TMobjBaseRoutines.P_SpawnMobj(player.mo.x + 16 * TEngineTableRoutines.finecosine[angle],
                            player.mo.y + 24 * TEngineTableRoutines.finesine[angle],
                            player.mo.z - player.mo.floorclip + 8 * FRACUNIT,
                            Ord(MT_POISONBAG));
          if mo <> nil then
            mo.target := player.mo;
        end
        else if player._class = PCLASS_MAGE then
        begin
          mo := TMobjBaseRoutines.P_SpawnMobj(player.mo.x + 16 * TEngineTableRoutines.finecosine[angle],
                            player.mo.y + 24 * TEngineTableRoutines.finesine[angle],
                            player.mo.z - player.mo.floorclip + 8 * FRACUNIT,
                            Ord(MT_FIREBOMB));
          if mo <> nil then
            mo.target := player.mo;
        end
        else // PCLASS_FIGHTER, obviously (also pig, not so obviously)
        begin
          mo := TMobjBaseRoutines.P_SpawnMobj(player.mo.x,
                            player.mo.y,
                            player.mo.z - player.mo.floorclip + 35 * FRACUNIT,
                            Ord(MT_THROWINGBOMB));
          if mo <> nil then
          begin
            mo.angle := player.mo.angle + TDelphiRoutines._SHLW((TEngineRandomRoutines.P_Random and 7) - 4, 24);
            mo.momz := 4 * FRACUNIT + player.lookdir * 4096;
            mo.z := mo.z + player.lookdir * 4096;
            TCommonMovementActions.P_ThrustMobj(mo, mo.angle, mo.info.speed);
            mo.momx := mo.momx + TDelphiRoutines._SHR1(player.mo.momx);
            mo.momy := mo.momy + TDelphiRoutines._SHR1(player.mo.momy);
            mo.target := player.mo;
            mo.tics := mo.tics - TEngineRandomRoutines.P_Random and 3;
            TMobjBaseRoutines.P_CheckMissileSpawn(mo);
          end;
        end;
      end;

    arti_speed:
      begin
        if not TInterRoutines.P_GivePower(player, pw_speed) then
        begin
          result := false;
          exit;
        end;
      end;

    arti_boostmana:
      begin
        if not TInterRoutines.P_GiveMana(player, MANA_1, TGameDefState.MAX_MANA) then
        begin
          if not TInterRoutines.P_GiveMana(player, MANA_2, TGameDefState.MAX_MANA) then
          begin
            result := false;
            exit;
          end;
        end
        else
          TInterRoutines.P_GiveMana(player, MANA_2, TGameDefState.MAX_MANA);
      end;

    arti_boostarmor:
      begin
        count := 0;

        for i := 0 to Ord(NUMARMOR) - 1 do
        begin
          if TInterRoutines.P_GiveArmor(player, armortype_t(i), 1) then; // 1 point per armor type
            inc(count);
        end;
        if count = 0 then
        begin
          result := false;
          exit;
        end;
      end;

    arti_blastradius:
      begin
        TUserLocalRoutines.P_BlastRadius(player);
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
        if TMapRoutines.P_UsePuzzleItem(player, Ord(arti) - arti_firstpuzzitem) then
        begin
          result := true;
          exit;
        end
        else
        begin
          TInterRoutines.P_SetYellowMessage(player, THexenTexts.TXT_USEPUZZLEFAILED, false);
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
class procedure TUserRoutines.A_SpeedFade(actor: Pmobj_t);
begin
  actor.flags := actor.flags or MF_SHADOW;
  actor.flags := actor.flags and not MF_ALTSHADOW;
  actor.sprite := actor.target.sprite;
end;

//==============================================================================
//
// TUserGameRules.ThrustMove
//
//==============================================================================
class function TUserGameRules.ThrustMove(const player: Pplayer_t; const move: fixed_t): fixed_t;
begin
  if (player.powers[Ord(pw_flight)] <> 0) and (player.mo.z > player.mo.floorz) then
    result := move
  else if TMobjBaseRoutines.P_GetThingFloorType(player.mo) = FLOOR_ICE then // Friction_Low
    result := move div 4
  else
    result := move;
end;

//==============================================================================
//
// TUserGameRules.FlyBobs
//
//==============================================================================
class function TUserGameRules.FlyBobs(const player: Pplayer_t): boolean;
begin
  result := (player.mo.flags2 and MF2_FLY <> 0) and not TPlayerThinkRoutines.onground;
end;

//==============================================================================
//
// TUserGameRules.IsMorphed
//
//==============================================================================
class function TUserGameRules.IsMorphed(const player: Pplayer_t): boolean;
begin
  result := player.morphTics <> 0;
end;

//==============================================================================
//
// TUserGameRules.AdjustViewZ
//
//==============================================================================
class procedure TUserGameRules.AdjustViewZ(const player: Pplayer_t);
begin
  if (player.mo.floorclip <> 0) and
     (player.playerstate <> PST_DEAD) and
     (player.mo.z <= player.mo.floorz) then
    player.viewz := player.viewz - player.mo.floorclip;
end;

//==============================================================================
//
// TUserGameRules.ClampViewZ
//
//==============================================================================
class procedure TUserGameRules.ClampViewZ(const player: Pplayer_t);
begin
  if player.viewz < player.mo.floorz + 4 * FRACUNIT then
    player.viewz := player.mo.floorz + 4 * FRACUNIT;
end;

//==============================================================================
//
// TUserGameRules.SetOnGround
//
//==============================================================================
class procedure TUserGameRules.SetOnGround(const player: Pplayer_t);
begin
  TPlayerThinkRoutines.onground := (player.mo.z <= player.mo.floorz) or (player.mo.flags2 and MF2_ONMOBJ <> 0);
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
class procedure TUserGameRules.MoveByCommand(const player: Pplayer_t; const cmd: Pticcmd_t; const cmd_jump, cmd_crouch: byte);
var
  onair: boolean;
begin
  onair := (player.cheats and CF_LOWGRAVITY <> 0) or (player.mo.flags2 and MF2_FLY <> 0);

  if (cmd.forwardmove <> 0) and
     (TPlayerThinkRoutines.onground or (onair and (player.powers[Ord(pw_flight)] > 0)) or ((cmd_jump > 0) and (player.mo.momx = 0) and (player.mo.momy = 0))) then
    TPlayerThinkRoutines.P_Thrust(player, player.mo.angle, cmd.forwardmove * 2048);

  if (cmd.sidemove <> 0) and
     (TPlayerThinkRoutines.onground or (onair and (player.powers[Ord(pw_flight)] > 0)) or ((cmd_jump > 0) and (player.mo.momx = 0) and (player.mo.momy = 0))) then
    TPlayerThinkRoutines.P_Thrust(player, player.mo.angle - ANG90, cmd.sidemove * 2048);

  // JVAL: Adjust speed while flying, bye-bye compatibility :(
  if onair and (player.mo.z > player.mo.floorz) then
  begin
    if player.mo.momx > 18 * FRACUNIT then
      player.mo.momx := 18 * FRACUNIT
    else if player.mo.momx < -18 * FRACUNIT then
      player.mo.momx := -18 * FRACUNIT;
    if player.mo.momy > 18 * FRACUNIT then
      player.mo.momy := 18 * FRACUNIT
    else if player.mo.momy < -18 * FRACUNIT then
      player.mo.momy := -18 * FRACUNIT;

    if (cmd.forwardmove = 0) and (cmd.sidemove = 0) then
    begin
      player.mo.momx := player.mo.momx * 15 div 16;
      player.mo.momy := player.mo.momy * 15 div 16;
    end;
  end;

  if (cmd.forwardmove <> 0) or (cmd.sidemove <> 0) then
  begin
    if player.mo.state = @TInfoRoutines.states[Ord(PStateNormal[Ord(player._class)])] then
      TMobjBaseRoutines.P_SetMobjState(player.mo, PStateRun[Ord(player._class)]);
  end;
end;

//==============================================================================
//
// TUserGameRules.LookUpDown
//
//==============================================================================
class function TUserGameRules.LookUpDown(const cmd: Pticcmd_t): integer;
begin
  result := cmd.lookfly and 15;
end;

//==============================================================================
//
// TUserGameRules.AimsAtTarget
//
//==============================================================================
class function TUserGameRules.AimsAtTarget(const player: Pplayer_t): boolean;
begin
  result := false;
end;

//==============================================================================
//
// TUserGameRules.AfterMove
//
//==============================================================================
class procedure TUserGameRules.AfterMove(const player: Pplayer_t; const cmd: Pticcmd_t);
var
  fly: integer;
begin
  fly := TDelphiRoutines._SHR(cmd.lookfly, 4);
  if fly > 7 then
    fly := fly - 16;

  if (fly <> 0) and (player.powers[Ord(pw_flight)] <> 0) then
  begin
    if fly <> TOCENTER then
    begin
      player.flyheight := fly * 2;
      if player.mo.flags2 and MF2_FLY = 0 then
      begin
        player.mo.flags2 := player.mo.flags2 or MF2_FLY;
        player.mo.flags := player.mo.flags or MF_NOGRAVITY;
        if player.mo.momz <= -39 * FRACUNIT then // stop falling scream
          TSoundRoutines.S_StopSound(player.mo);
      end;
    end
    else
    begin
      player.mo.flags2 := player.mo.flags2 and not MF2_FLY;
      player.mo.flags := player.mo.flags and not MF_NOGRAVITY;
    end;
  end
  else if fly > 0 then
    TUserRoutines.P_PlayerUseArtifact(player, arti_fly);

  if player.mo.flags2 and MF2_FLY <> 0 then
  begin
    player.mo.momz := player.flyheight * FRACUNIT;
    if player.flyheight <> 0 then
      player.flyheight := player.flyheight div 2;
  end;
end;

//==============================================================================
//
// TUserGameRules.SlotIsEmpty
//
//==============================================================================
class function TUserGameRules.SlotIsEmpty(const player: Pplayer_t; const slot: integer): boolean;
begin
  result := player.inventory[slot].count = 0; // JVAL -> safety
end;

//==============================================================================
//
// TUserGameRules.ClearFreedSlot
//
//==============================================================================
class procedure TUserGameRules.ClearFreedSlot(const player: Pplayer_t);
begin
  player.inventory[player.inventorySlotNum - 1]._type := 0;
  player.inventory[player.inventorySlotNum - 1].count := 0;
end;

end.

