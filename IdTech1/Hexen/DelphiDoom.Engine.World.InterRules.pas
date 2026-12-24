{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Hexen for items and damage (p_inter)      }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.InterRules;

{$I Doom32.inc}

interface

uses
  doomdef,
  xn_strings,
  sounddata,
  m_fixed,
  i_system,
  am_map,
  p_local,
  p_mobj_h,
  s_sound,
  d_player;

type
  /// <summary>
  ///   What Hexen does in the item and damage code of p_inter (issue #185, step 2f-2). The routines that
  ///   are the same in the games are in IdTech1\Base\p_inter.pas; the ones that only this game has stay here
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface
  /// </remarks>
  TInterGameRules = class sealed
  public
    const
      /// <summary>P_GiveBody is the method GiveBody of the rules (Strife: the stamina and the medic of the Front)</summary>
      OwnsGiveBody = False;
      /// <summary>The dice of the damage of a charging Maulotaur (P_MinotaurSlam)</summary>
      MinotaurSlamDice = 4;

      // Typed constants the game writes (DeHackEd): the same data as the old variables with a value (issue #277)
      p_maxmorphhealth: integer = 30;
      p_maxartifacts: integer = 25;
      p_quartzflaskhealth: integer = 25;
      p_mysticurnhealth: integer = 100;

      ArmorIncrement: array[0..Ord(NUMCLASSES) - 1, 0..Ord(NUMARMOR) - 1] of integer = (
        ( 25 * FRACUNIT, 20 * FRACUNIT, 15 * FRACUNIT,  5 * FRACUNIT ),
        ( 10 * FRACUNIT, 25 * FRACUNIT,  5 * FRACUNIT, 20 * FRACUNIT ),
        (  5 * FRACUNIT, 15 * FRACUNIT, 10 * FRACUNIT, 25 * FRACUNIT ),
        ( 0, 0, 0, 0 )
      );

      AutoArmorSave: array[0..Ord(NUMCLASSES) - 1] of integer =
        (15 * FRACUNIT, 10 * FRACUNIT, 5 * FRACUNIT, 0 );

    /// <summary>The player touches a special thing (pickup); the body of P_TouchSpecialThing</summary>
    class procedure TouchSpecialThing(ASpecial: Pmobj_t; AToucher: Pmobj_t); static;
    /// <summary>Damages both enemies and players; the body of P_DamageMobj</summary>
    class procedure DamageMobj(ATarget: Pmobj_t; AInflictor: Pmobj_t; ASource: Pmobj_t; ADamage: integer); static;
    /// <summary>What a pickup does when it comes back, before it is drawn again (the mace of Heretic goes to a new place)</summary>
    class procedure RepositionSpecial(AThing: Pmobj_t); static;
    /// <summary>The highest health a player can be given by P_GiveBody</summary>
    class function MaxPlayerHealth(APlayer: Pplayer_t): integer; static;
    /// <summary>The body of P_GiveBody when OwnsGiveBody</summary>
    class function GiveBody(APlayer: Pplayer_t; ANum: integer): boolean; static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TInterRoutines = class sealed // stile-ok: S05 nome storico condiviso con il progetto originale
  public
    //==============================================================================
    //
    // P_GiveArmor
    //
    //==============================================================================
    /// <summary>
    ///   Gives the player armor of the given type, using the class armor increment when amount is -1; returns False if
    ///   nothing was added
    /// </summary>
    class function P_GiveArmor(APlayer: Pplayer_t; AArmortype: armortype_t; AAmount: integer): boolean; static;
    //==============================================================================
    //
    // P_SpawnDroppedMobj
    //
    //==============================================================================
    /// <summary>
    ///   Spawns an item dropped by a monster, thrown up with some upward momentum when not in compatibility mode
    /// </summary>
    class function P_SpawnDroppedMobj(AX, AY, AZ: fixed_t; A_type: integer): Pmobj_t; static;
    //==============================================================================
    //
    // P_GiveMana
    //
    //==============================================================================
    /// <summary>
    ///   Adds mana of one type to the player, up to MAX_MANA; returns False for no mana or when the type is already
    ///   full
    /// </summary>
    class function P_GiveMana(APlayer: Pplayer_t; AMana: manatype_t; ANum: integer): boolean; static;

    //==============================================================================
    //
    // P_MaxPlayerHealth
    //
    //==============================================================================
    /// <summary>
    ///   Returns the maximum health of the player: the morph limit when morphed, otherwise the spawn health of the
    ///   class
    /// </summary>
    class function P_MaxPlayerHealth(APlayer: Pplayer_t): integer; static;

    //==============================================================================
    //
    // P_GiveKey
    //
    //==============================================================================
    /// <summary>Gives the player a key bit, with a bonus flash; returns False if already owned</summary>
    class function P_GiveKey(APlayer: Pplayer_t; AKey: integer): boolean; static;

    //==============================================================================
    //
    // P_GivePower
    //
    //==============================================================================
    /// <summary>
    ///   Gives a timed power (invulnerability, flight, infrared, and so on) with its flags and duration; returns False
    ///   if the player already has it above the blink threshold
    /// </summary>
    class function P_GivePower(APlayer: Pplayer_t; APower: powertype_t): boolean; static;

    //==============================================================================
    //
    // P_MorphPlayer
    //
    //==============================================================================
    /// <summary>
    ///   Turns the player into a pig (MT_PIGPLAYER) with a teleport fog, clearing armor and starting the morph timer;
    ///   refuses if already morphed or invulnerable
    /// </summary>
    class function P_MorphPlayer(APlayer: Pplayer_t): boolean; static;

    //==============================================================================
    //
    // P_ActiveMinotaur
    //
    //==============================================================================
    /// <summary>
    ///   Scans the thinkers for a living Maulotaur summoned by the given player and returns it, or nil if there is none
    /// </summary>
    class function P_ActiveMinotaur(AMaster: Pplayer_t): Pmobj_t; static;

    //==============================================================================
    //
    // P_MorphMonster
    //
    //==============================================================================
    /// <summary>
    ///   Turns a killable monster into a pig that remembers its old type, with teleport fog; refuses players, bosses,
    ///   pigs and non-counted monsters
    /// </summary>
    class function P_MorphMonster(AActor: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // P_TryPickupWeapon
    //
    //==============================================================================
    /// <summary>
    ///   Handles the pickup of a weapon: for the wrong class it only gives mana, otherwise gives the weapon and plays
    ///   the pickup sound and message
    /// </summary>
    class procedure P_TryPickupWeapon(APlayer: Pplayer_t; AWeaponClass: pclass_t;
      AWeaponType: weapontype_t; AWeapon: Pmobj_t; const A_message: string); static;

    //==============================================================================
    //
    // P_TryPickupWeaponPiece
    //
    //==============================================================================
    /// <summary>
    ///   Handles the pickup of a piece of the fourth weapon and gives the assembled weapon when all three pieces are
    ///   owned
    /// </summary>
    class procedure P_TryPickupWeaponPiece(APlayer: Pplayer_t; AMatchClass: pclass_t;
      APieceValue: integer; APieceMobj: Pmobj_t); static;

    //==============================================================================
    //
    // P_GiveArtifact
    //
    //==============================================================================
    /// <summary>
    ///   Adds an artifact to the inventory stack (puzzle items kept after the others), up to the maximum count; returns
    ///   False if it cannot be added
    /// </summary>
    class function P_GiveArtifact(APlayer: Pplayer_t; AArti: artitype_t; AMo: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // P_SetDormantArtifact
    //
    //==============================================================================
    /// <summary>
    ///   Makes a picked artifact non-special and sends it to the dormant respawn state that matches its type, or
    ///   removes it
    /// </summary>
    class procedure P_SetDormantArtifact(AArti: Pmobj_t); static;

    //==============================================================================
    //
    // P_TryPickupArtifact
    //
    //==============================================================================
    /// <summary>
    ///   Gives the artifact, runs its attached line special, and plays the pickup sound and message; hides the item for
    ///   respawn if needed
    /// </summary>
    class procedure P_TryPickupArtifact(APlayer: Pplayer_t; AArtifactType: artitype_t;
      AArtifact: Pmobj_t); static;

    //==============================================================================
    //
    // P_FallingDamage
    //
    //==============================================================================
    /// <summary>
    ///   Damages the player after a fast fall, in proportion to the vertical momentum, or kills it when the speed is
    ///   too high
    /// </summary>
    class procedure P_FallingDamage(APlayer: Pplayer_t); static;

    //==============================================================================
    //
    // P_PoisonPlayer
    //
    //==============================================================================
    /// <summary>
    ///   Adds poison to the player (maximum 100) and remembers the poisoner; ignored in god mode or when invulnerable
    /// </summary>
    class procedure P_PoisonPlayer(APlayer: Pplayer_t; APoisoner: Pmobj_t; APoison: integer); static;

    //==============================================================================
    //
    // P_PoisonDamage
    //
    //==============================================================================
    /// <summary>
    ///   Applies one poison damage hit to the player body, ignoring invulnerable targets and scaling the damage by
    ///   skill, optionally without the pain sound
    /// </summary>
    class procedure P_PoisonDamage(APlayer: Pplayer_t; ASource: Pmobj_t; ADamage: integer;
      APlayPainSound: boolean); static;

    //==============================================================================
    //
    // P_SetMessage
    //
    //==============================================================================
    /// <summary>
    ///   Sets the white pick-up message of the player, unless a priority message or the messages option blocks it
    /// </summary>
    class procedure P_SetMessage(APlayer: Pplayer_t; const AMsg: string; AUltmsg: boolean = false); static;

    //==============================================================================
    //
    // P_SetYellowMessage
    //
    //==============================================================================
    /// <summary>
    ///   Sets the yellow message of the player, unless a priority message or the messages option blocks it
    /// </summary>
    class procedure P_SetYellowMessage(APlayer: Pplayer_t; const AMsg: string; AUltmsg: boolean = false); static;

    //==============================================================================
    //
    // P_ClearMessage
    //
    //==============================================================================
    /// <summary>Clears the message of the player and its priority and color flags</summary>
    class procedure P_ClearMessage(APlayer: Pplayer_t); static;
  end;


implementation

uses
  c_cmds,
  d_delphi,
  d_think,
  info_h,
  info,
  m_menu,
  m_rnd,
  g_demo,
  g_game,
  p_friends,
  p_common,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules,
  p_obituaries,
  p_3dfloors,
  p_pspr,
  DelphiDoom.Engine.World.PspriteRules,
  p_pspr_h,
  p_tick,
  p_user,
  DelphiDoom.Engine.World.UserRules,
  DelphiDoom.Engine.World.PlayerArtifacts,
  DelphiDoom.Engine.World.SpecialRespawn,
  DelphiDoom.Engine.World.MinotaurSlam,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  p_acs,
  ps_main, // JVAL: Script Events
  r_defs,
  r_main,
  sb_bar,
  udmf_telept,
  tables,
  p_inter;

const
  BONUSADD = 6;

//==============================================================================
//
// GET STUFF
//
//==============================================================================

//==============================================================================
//
// FUNC P_GiveMana
//
// Returns true if the player accepted the mana, false if it was
// refused (player has MAX_MANA).
//
//==============================================================================
class function TInterRoutines.P_GiveMana(APlayer: Pplayer_t; AMana: manatype_t; ANum: integer): boolean;
var
  LPrevmana: integer;
begin
  if (AMana = MANA_NONE) or (AMana = MANA_BOTH) then
  begin
    result := false;
    exit;
  end;

  if (Ord(AMana) < 0) or (Ord(AMana) > Ord(NUMMANA)) then
    I_Error('P_GiveMana(): bad type %d', [Ord(AMana)]);

  if APlayer.mana[Ord(AMana)] = TGameDefState.MAX_MANA then
  begin
    result := false;
    exit;
  end;

  if (TGameSession.GameSkill = sk_baby) or (TGameSession.GameSkill = sk_nightmare) then
  begin
    // extra ammo in baby mode and nightmare mode
    ANum := ANum  + ANum div 2
  end;

  LPrevmana := APlayer.mana[Ord(AMana)];
  APlayer.mana[Ord(AMana)] := APlayer.mana[Ord(AMana)] + ANum;

  if APlayer.mana[Ord(AMana)] > TGameDefState.MAX_MANA then
    APlayer.mana[Ord(AMana)] := TGameDefState.MAX_MANA;

  if(APlayer._class = PCLASS_FIGHTER) and (APlayer.readyweapon = WP_SECOND) and (AMana = MANA_1) and (LPrevmana <= 0) then
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), S_FAXEREADY_G);

  result := true;
end;

//==============================================================================
//
// PROC P_MaxPlayerHealth
//
// JVAL: Retrieve maximum player health
//
//==============================================================================
class function TInterRoutines.P_MaxPlayerHealth(APlayer: Pplayer_t): integer;
begin
  if APlayer.morphTics <> 0 then
    result := TInterGameRules.p_maxmorphhealth
  else
  begin
    case TGameSession.PlayerClass[TPlayerArtifactRoutines.P_GetPlayerNum(APlayer)] of
      PCLASS_FIGHTER: result := TInfoRoutines.mobjinfo[Ord(MT_PLAYER_FIGHTER)].spawnhealth;
      PCLASS_CLERIC:  result := TInfoRoutines.mobjinfo[Ord(MT_PLAYER_CLERIC)].spawnhealth;
      PCLASS_MAGE:    result := TInfoRoutines.mobjinfo[Ord(MT_PLAYER_MAGE)].spawnhealth;
    else
      result := TInterGameRules.p_maxmorphhealth;
    end;
  end;
end;

//==============================================================================
//
// P_GiveKey
//
//==============================================================================
class function TInterRoutines.P_GiveKey(APlayer: Pplayer_t; AKey: integer): boolean;
begin
  if APlayer.keys and (1 shl AKey) <> 0 then
  begin
    result := false;
    exit;
  end;

  APlayer.bonuscount := APlayer.bonuscount + BONUSADD;
  APlayer.keys := APlayer.keys or (1 shl AKey);
  result := true;
end;

//==============================================================================
//
// P_GivePower
//
//==============================================================================
class function TInterRoutines.P_GivePower(APlayer: Pplayer_t; APower: powertype_t): boolean;
begin
  if APower = pw_invulnerability then
  begin
    if APlayer.powers[Ord(APower)] > BLINKTHRESHOLD then
    begin // Already have it
      result := false;
      exit;
    end;
    APlayer.powers[Ord(APower)] := INVULNTICS;
    APlayer.mo.flags2 := APlayer.mo.flags2 or MF2_INVULNERABLE;
    APlayer.mo.flags_ex := APlayer.mo.flags_ex or MF_EX_INVULNERABLE;
    if APlayer._class = PCLASS_MAGE then
      APlayer.mo.flags2_ex := APlayer.mo.flags2_ex or MF2_EX_REFLECTIVE;
    result := true;
    exit;
  end;

  if APower = pw_flight then
  begin
    if APlayer.powers[Ord(APower)] > BLINKTHRESHOLD then
    begin // Already have it
      result := false;
      exit;
    end;
    APlayer.powers[Ord(APower)] := FLIGHTTICS;
    APlayer.mo.flags2 := APlayer.mo.flags2 or MF2_FLY;
    APlayer.mo.flags := APlayer.mo.flags or MF_NOGRAVITY;
    if APlayer.mo.z <= APlayer.mo.floorz then
      APlayer.flyheight := 10; // thrust the player in the air a bit
    result := true;
    exit;
  end;

  if APower = pw_infrared then
  begin
    if APlayer.powers[Ord(APower)] > BLINKTHRESHOLD then
    begin // Already have it
      result := false;
      exit;
    end;
    APlayer.powers[Ord(APower)] := INFRATICS;
    result := true;
    exit;
  end;

  if APower = pw_speed then
  begin
    if APlayer.powers[Ord(APower)] > BLINKTHRESHOLD then
    begin // Already have it
      result := false;
      exit;
    end;
    APlayer.powers[Ord(APower)] := SPEEDTICS;
    result := true;
    exit;
  end;

  if APower = pw_minotaur then
  begin
    // Doesn't matter if already have power, renew ticker
    APlayer.powers[Ord(APower)] := MAULATORTICS;
    result := true;
    exit;
  end;

  if APlayer.powers[Ord(APower)] <> 0 then
    result := false // already got it
  else
  begin
    APlayer.powers[Ord(APower)] := 1;
    result := true;
  end;
end;

//==============================================================================
//
// FUNC P_MorphPlayer
//
// Returns true if the player gets turned into a pig.
//
//==============================================================================
class function TInterRoutines.P_MorphPlayer(APlayer: Pplayer_t): boolean;
var
  LPmo: Pmobj_t;
  LFog: Pmobj_t;
  LBeast: Pmobj_t;
  LX, LY, LZ: fixed_t;
  LAngle: angle_t;
  LOldFlags2: integer;
begin
  if APlayer.morphTics <> 0 then
  begin
    result := false;
    exit;
  end;

  if APlayer.powers[Ord(pw_invulnerability)] <> 0 then
  begin // Immune when invulnerable
    result := false;
    exit;
  end;

  LPmo := APlayer.mo;
  LX := LPmo.x;
  LY := LPmo.y;
  LZ := LPmo.z;
  LAngle := LPmo.angle;
  LOldFlags2 := LPmo.flags2;
  TMobjBaseRoutines.P_SetMobjState(LPmo, S_FREETARGMOBJ);
  LFog := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ + TELEFOGHEIGHT, Ord(MT_TFOG));
  TSoundRoutines.S_StartSound(LFog, Ord(SFX_TELEPORT));
  LBeast := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_PIGPLAYER));
  LBeast.special1 := Ord(APlayer.readyweapon);
  LBeast.angle := LAngle;
  LBeast.player := APlayer;
  APlayer.health := TInterGameRules.p_maxmorphhealth;
  LBeast.health := TInterGameRules.p_maxmorphhealth;
  APlayer.mo := LBeast;
  TDelphiRoutines.memset(@APlayer.armorpoints[0], 0, Ord(NUMARMOR) * SizeOf(integer));
  APlayer._class := PCLASS_PIG;
  if LOldFlags2 and MF2_FLY <> 0 then
    LBeast.flags2 := LBeast.flags2 or MF2_FLY;
  APlayer.morphTics := MORPHTICS;
  THexenWeaponActions.P_ActivateMorphWeapon(APlayer);
  result := true;
end;

//==============================================================================
// P_ActiveMinotaur
//
// Search thinker list for minotaur
//
//==============================================================================
class function TInterRoutines.P_ActiveMinotaur(AMaster: Pplayer_t): Pmobj_t;
var
  LMo: Pmobj_t;
  LPlr: Pplayer_t;
  LThink: Pthinker_t;
  LStarttime: PInteger;
begin
  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 <> @TMobjBaseRoutines.P_MobjThinker then
    begin
      LThink := LThink.next;
      continue;
    end;

    LMo := Pmobj_t(LThink);
    if LMo._type <> Ord(MT_MINOTAUR) then
    begin
      LThink := LThink.next;
      continue;
    end;

    if LMo.health <= 0 then
    begin
      LThink := LThink.next;
      continue;
    end;

    if LMo.flags and MF_COUNTKILL = 0 then // for morphed minotaurs
    begin
      LThink := LThink.next;
      continue;
    end;

    if LMo.flags and MF_CORPSE <> 0 then
    begin
      LThink := LThink.next;
      continue;
    end;

    LStarttime := PInteger(@LMo.args[0]);
    if TTickState.LevelTime - LStarttime^ >= MAULATORTICS then
    begin
      LThink := LThink.next;
      continue;
    end;

    LPlr := Pmobj_t(LMo.special1).player;
    if LPlr = AMaster then
    begin
      result := LMo;
      exit;
    end;
  end;
  result := nil;
end;

//==============================================================================
//
// FUNC P_MorphMonster
//
//==============================================================================
class function TInterRoutines.P_MorphMonster(AActor: Pmobj_t): boolean;
var
  LFog: Pmobj_t;
  LBeast: Pmobj_t;
  LMoType: integer;
  LX, LY, LZ: fixed_t;
  LOldmo: mobj_t;
  LI: integer;
  LMaster: Pmobj_t;
begin
  if Assigned(AActor.player) then
  begin
    result := false;
    exit;
  end;

  if AActor.flags and MF_COUNTKILL = 0 then
  begin
    result := false;
    exit;
  end;

  if (AActor.flags2 and MF2_BOSS <> 0) or (AActor.flags_ex and MF_EX_BOSS <> 0) then
  begin
    result := false;
    exit;
  end;

  LMoType := AActor._type;
  case LMoType of
    Ord(MT_PIG),
    Ord(MT_FIGHTER_BOSS),
    Ord(MT_CLERIC_BOSS),
    Ord(MT_MAGE_BOSS):
      begin
        result := false;
        exit;
      end;
  end;

  LOldmo := AActor^;
  LX := LOldmo.x;
  LY := LOldmo.y;
  LZ := LOldmo.z;
  TMobjRoutines.P_RemoveMobjFromTIDList(AActor);
  TMobjBaseRoutines.P_SetMobjState(AActor, S_FREETARGMOBJ);
  LFog := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ + TELEFOGHEIGHT, Ord(MT_TFOG));
  TSoundRoutines.S_StartSound(LFog, Ord(SFX_TELEPORT));
  LBeast := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_PIG));
  LBeast.special2 := LMoType;
  LBeast.special1 := MORPHTICS + TEngineRandomRoutines.P_Random;
  LBeast.flags := LBeast.flags or (LOldmo.flags and MF_SHADOW);
  LBeast.target := LOldmo.target;
  LBeast.angle := LOldmo.angle;
  LBeast.tid := LOldmo.tid;
  LBeast.special := LOldmo.special;
  TMobjRoutines.P_InsertMobjIntoTIDList(LBeast, LOldmo.tid);
  for LI := 0 to 4 do
    LBeast.args[LI] := LOldmo.args[LI];

  // check for turning off minotaur power for active icon
  if LMoType = Ord(MT_MINOTAUR) then
  begin
    LMaster := Pmobj_t(LOldmo.special1);
    if LMaster.health > 0 then
      if not Assigned(P_ActiveMinotaur(LMaster.player)) then
        Pplayer_t(LMaster.player).powers[Ord(pw_minotaur)] := 0;
  end;

  result := true;
end;

//==============================================================================
//
// P_TryPickupWeapon
//
//==============================================================================
class procedure TInterRoutines.P_TryPickupWeapon(APlayer: Pplayer_t; AWeaponClass: pclass_t;
  AWeaponType: weapontype_t; AWeapon: Pmobj_t; const A_message: string);
var
  LRemove, LGaveMana, LGaveWeapon: boolean;
begin
  LRemove := true;
  if APlayer._class <> AWeaponClass then
  begin // Wrong class, but try to pick up for mana
    if TGameSession.NetGame and (TGameSession.DeathMatch = 0) then
    begin // Can't pick up weapons for other classes in coop netplay
      exit;
    end;
    if AWeaponType = WP_SECOND then
    begin
      if not P_GiveMana(APlayer, MANA_1, 25) then
      begin
        exit;
      end;
    end
    else
    begin
      if not P_GiveMana(APlayer, MANA_2, 25) then
      begin
        exit;
      end;
    end;
  end
  else if TGameSession.NetGame and (TGameSession.DeathMatch = 0) then
  begin // Cooperative net-game
    if APlayer.weaponowned[Ord(AWeaponType)] then
    begin
      exit;
    end;
    APlayer.weaponowned[Ord(AWeaponType)] := true;
    if AWeaponType = WP_SECOND then
    begin
      P_GiveMana(APlayer, MANA_1, 25);
    end
    else
    begin
      P_GiveMana(APlayer, MANA_2, 25);
    end;
    APlayer.pendingweapon := AWeaponType;
    LRemove := false;
  end
  else
  begin // Deathmatch or single player game
    if AWeaponType = WP_SECOND then
    begin
      LGaveMana := P_GiveMana(APlayer, MANA_1, 25);
    end
    else
    begin
      LGaveMana := P_GiveMana(APlayer, MANA_2, 25);
    end;
    if APlayer.weaponowned[Ord(AWeaponType)] then
    begin
      LGaveWeapon := false;
    end
    else
    begin
      LGaveWeapon := true;
      APlayer.weaponowned[Ord(AWeaponType)] := true;
      if Ord(AWeaponType) > Ord(APlayer.readyweapon) then
      begin // Only switch to more powerful weapons
        APlayer.pendingweapon := AWeaponType;
      end;
    end;
    if not (LGaveWeapon or LGaveMana) then
    begin // Player didn't need the weapon or any mana
      exit;
    end;
  end;

  P_SetMessage(APlayer, A_message, false);
  if AWeapon.special <> 0 then
  begin
    P_ExecuteLineSpecial(AWeapon.special, @AWeapon.args, nil, 0, APlayer.mo);
    AWeapon.special := 0;
  end;

  if LRemove then
  begin
    if (TGameSession.DeathMatch <> 0) and (AWeapon.flags2 and MF2_DROPPED = 0) then
    begin
      TSpecialRespawnRoutines.P_HideSpecialThing(AWeapon);
    end
    else
    begin
      TMobjBaseRoutines.P_RemoveMobj(AWeapon);
    end;
  end;

  APlayer.bonuscount := APlayer.bonuscount + BONUSADD;
  if APlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
  begin
    TSoundRoutines.S_StartSound(nil, Ord(SFX_PICKUP_WEAPON));
    TStatusBarRoutines.SB_PaletteFlash(false);
  end;
end;

//
// P_TryPickupWeaponPiece
//

type
  /// <summary>Data of the unit only: same data as the old variable, no initialization code (issue #277)</summary>
  TInterLocalData = class sealed
  public
    const
      pieceValueTrans: array[0..4] of integer = (
        0,                              // 0: never
        WPIECE1 or WPIECE2 or WPIECE3,  // WPIECE1 (1)
        WPIECE2 or WPIECE3,             // WPIECE2 (2)
        0,                              // 3: never
        WPIECE3                         // WPIECE3 (4)
      );
  end;

//==============================================================================
//
// P_TryPickupWeaponPiece
//
//==============================================================================
class procedure TInterRoutines.P_TryPickupWeaponPiece(APlayer: Pplayer_t; AMatchClass: pclass_t;
  APieceValue: integer; APieceMobj: Pmobj_t);
var
  LRemove, LCheckAssembled, LGaveWeapon: boolean;
  LGaveMana: boolean;
  LGaveMana1: boolean;
  LGaveMana2: boolean;
begin
  LRemove := true;
  LCheckAssembled := true;
  LGaveWeapon := false;
  if APlayer._class <> AMatchClass then
  begin // Wrong class, but try to pick up for mana
    if TGameSession.NetGame and (TGameSession.DeathMatch = 0) then
    begin // Can't pick up wrong-class weapons in coop netplay
      exit;
    end;
    LCheckAssembled := false;
    LGaveMana1 := P_GiveMana(APlayer, MANA_1, 20);
    LGaveMana2 := P_GiveMana(APlayer, MANA_2, 20);
    LGaveMana := LGaveMana1 or LGaveMana2;
    if not LGaveMana then
    begin // Didn't need the mana, so don't pick it up
      exit;
    end;
  end
  else if TGameSession.NetGame and (TGameSession.DeathMatch = 0) then
  begin // Cooperative net-game
    if APlayer.pieces and APieceValue <> 0 then
    begin // Already has the piece
      exit;
    end;
    APieceValue := TInterLocalData.pieceValueTrans[APieceValue];
    P_GiveMana(APlayer, MANA_1, 20);
    P_GiveMana(APlayer, MANA_2, 20);
    LRemove := false;
  end
  else
  begin // Deathmatch or single player game
    LGaveMana1 := P_GiveMana(APlayer, MANA_1, 20);
    LGaveMana2 := P_GiveMana(APlayer, MANA_2, 20);
    LGaveMana := LGaveMana1 or LGaveMana2;
    if APlayer.pieces and APieceValue <> 0 then
    begin // Already has the piece, check if mana needed
      if not LGaveMana then
      begin // Didn't need the mana, so don't pick it up
        exit;
      end;
      LCheckAssembled := false;
    end;
  end;

  // Pick up the weapon piece
  if APieceMobj.special <> 0 then
  begin
    P_ExecuteLineSpecial(APieceMobj.special, @APieceMobj.args, nil, 0, APlayer.mo);
    APieceMobj.special := 0;
  end;
  if LRemove then
  begin
    if (TGameSession.DeathMatch <> 0) and (APieceMobj.flags2 and MF2_DROPPED = 0) then
    begin
      TSpecialRespawnRoutines.P_HideSpecialThing(APieceMobj);
    end
    else
    begin
      TMobjBaseRoutines.P_RemoveMobj(APieceMobj);
    end;
  end;
  APlayer.bonuscount := APlayer.bonuscount + BONUSADD;
  if APlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
  begin
    TStatusBarRoutines.SB_PaletteFlash(false);
  end;

  // Check if fourth weapon assembled
  if LCheckAssembled then
  begin
    APlayer.pieces := APlayer.pieces or APieceValue;
    if APlayer.pieces = (WPIECE1 or WPIECE2 or WPIECE3) then
    begin
      LGaveWeapon := true;
      APlayer.weaponowned[Ord(WP_FOURTH)] := true;
      APlayer.pendingweapon := WP_FOURTH;
    end;
  end;

  if LGaveWeapon then
  begin
    P_SetMessage(APlayer, THexenTexts.fourthWeaponText[Ord(AMatchClass)], false);
    // Play the build-sound full volume for all players
    TSoundRoutines.S_StartSound(nil, Ord(SFX_WEAPON_BUILD));
  end
  else
  begin
    P_SetMessage(APlayer, THexenTexts.weaponPieceText[Ord(AMatchClass)], false);
    if APlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
    begin
      TSoundRoutines.S_StartSound(nil, Ord(SFX_PICKUP_WEAPON));
    end;
  end;
end;

//==============================================================================
//
// FUNC P_GiveArmor
//
// Returns false if the armor is worse than the current armor.
//
//==============================================================================
class function TInterRoutines.P_GiveArmor(APlayer: Pplayer_t; AArmortype: armortype_t; AAmount: integer): boolean;
var
  LHits: integer;
  LTotalArmor: integer;
begin
  if AAmount = -1 then
  begin
    LHits := TInterGameRules.ArmorIncrement[Ord(APlayer._class), Ord(AArmortype)];
    if APlayer.armorpoints[Ord(AArmortype)] >= LHits then
    begin
      result := false;
      exit;
    end
    else
    begin
      APlayer.armorpoints[Ord(AArmortype)] := LHits;
    end;
  end
  else
  begin
    LHits := AAmount * 5 * FRACUNIT;
    LTotalArmor := APlayer.armorpoints[Ord(ARMOR_ARMOR)] +
                  APlayer.armorpoints[Ord(ARMOR_SHIELD)] +
                  APlayer.armorpoints[Ord(ARMOR_HELMET)] +
                  APlayer.armorpoints[Ord(ARMOR_AMULET)] +
                  TInterGameRules.AutoArmorSave[Ord(APlayer._class)];
    if LTotalArmor < ArmorMax[Ord(APlayer._class)] * 5 * FRACUNIT then
    begin
      APlayer.armorpoints[Ord(AArmortype)] := APlayer.armorpoints[Ord(AArmortype)] + LHits;
    end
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
// FUNC P_GiveArtifact
//
// Returns true if artifact accepted.
//
//==============================================================================
class function TInterRoutines.P_GiveArtifact(APlayer: Pplayer_t; AArti: artitype_t; AMo: Pmobj_t): boolean;
var
  LI, LJ: integer;
  LSlidePointer: boolean;
begin
  LSlidePointer := false;
  LI := 0;
  while (APlayer.inventory[LI]._type <> Ord(AArti)) and (LI < APlayer.inventorySlotNum) do
    inc(LI);

  if LI = APlayer.inventorySlotNum then
  begin
    if AArti < artitype_t(arti_firstpuzzitem) then
    begin
      LI := 0;
      while (APlayer.inventory[LI]._type < arti_firstpuzzitem) and
            (LI < APlayer.inventorySlotNum) do
        inc(LI);
      if LI <> APlayer.inventorySlotNum then
      begin
        LJ := APlayer.inventorySlotNum;
        while LJ > LI do
        begin
          APlayer.inventory[LJ].count := APlayer.inventory[LJ - 1].count;
          APlayer.inventory[LJ]._type := APlayer.inventory[LJ - 1]._type;
          LSlidePointer := true;
          dec(LJ);
        end;
      end;
    end;
    APlayer.inventory[LI].count := 1;
    APlayer.inventory[LI]._type := Ord(AArti);
    inc(APlayer.inventorySlotNum);
  end
  else
  begin
    if (Ord(AArti) >= arti_firstpuzzitem) and TGameSession.NetGame and (TGameSession.DeathMatch = 0) then
    begin // Can't carry more than 1 puzzle item in coop netplay
      result := false;
      exit;
    end;

    if APlayer.inventory[LI].count >= TInterGameRules.p_maxartifacts then
    begin // Player already has p_maxartifacts of this item
      result := false;
      exit;
    end;
    inc(APlayer.inventory[LI].count);
  end;
  if APlayer.artifactCount = 0 then
  begin
    APlayer.readyArtifact := AArti;
  end
  else if (APlayer = @TGameSession.Players[TGameSession.ConsolePlayer]) and LSlidePointer and (LI <= TStatusBarRoutines.inv_ptr) then
  begin
    inc(TStatusBarRoutines.inv_ptr);
    inc(TStatusBarRoutines.curpos);
    if TStatusBarRoutines.curpos > 6 then
      TStatusBarRoutines.curpos := 6;
  end;
  inc(APlayer.artifactCount);
  result := true;
end;

//==============================================================================
// P_SetDormantArtifact
//
// SetDormantArtifact
//
// Removes the MF_SPECIAL flag and initiates the artifact pickup
// animation.
//
//==============================================================================
class procedure TInterRoutines.P_SetDormantArtifact(AArti: Pmobj_t);
begin
  AArti.flags := AArti.flags and not MF_SPECIAL;
  if (TGameSession.DeathMatch <> 0) and (AArti.flags2 and MF2_DROPPED = 0) then
  begin
    if AArti._type = Ord(MT_ARTIINVULNERABILITY) then
    begin
      TMobjBaseRoutines.P_SetMobjState(AArti, S_DORMANTARTI3_1);
    end
    else if (AArti._type = Ord(MT_SUMMONMAULATOR)) or (AArti._type = Ord(MT_ARTIFLY)) then
    begin
      TMobjBaseRoutines.P_SetMobjState(AArti, S_DORMANTARTI2_1);
    end
    else
    begin
      TMobjBaseRoutines.P_SetMobjState(AArti, S_DORMANTARTI1_1);
    end;
  end
  else
  begin // Don't respawn
    TMobjBaseRoutines.P_SetMobjState(AArti, S_DEADARTI1);
  end;
end;

//==============================================================================
//
// P_TryPickupArtifact
//
//==============================================================================
class procedure TInterRoutines.P_TryPickupArtifact(APlayer: Pplayer_t; AArtifactType: artitype_t;
  AArtifact: Pmobj_t);
begin
  if P_GiveArtifact(APlayer, AArtifactType, AArtifact) then
  begin
    if AArtifact.special <> 0 then
    begin
      P_ExecuteLineSpecial(AArtifact.special, @AArtifact.args, nil, 0, nil);
      AArtifact.special := 0;
    end;
    APlayer.bonuscount := APlayer.bonuscount + BONUSADD;
    if AArtifactType < artitype_t(arti_firstpuzzitem) then
    begin
      P_SetDormantArtifact(AArtifact);
      TSoundRoutines.S_StartSound(AArtifact, Ord(SFX_PICKUP_ARTIFACT));
      P_SetMessage(APlayer, THexenTexts.artifactMessages[Ord(AArtifactType)], false);
    end
    else
    begin // Puzzle item
      TSoundRoutines.S_StartSound(nil, Ord(SFX_PICKUP_ITEM));
      P_SetMessage(APlayer, THexenTexts.artifactMessages[Ord(AArtifactType)], true);
      if not TGameSession.NetGame or (TGameSession.DeathMatch <> 0) then
      begin // Remove puzzle items if not cooperative netplay
        TMobjBaseRoutines.P_RemoveMobj(AArtifact);
      end;
    end;
  end;
end;

//==============================================================================
//
// PROC P_TouchSpecialThing
//
//==============================================================================
class procedure TInterGameRules.TouchSpecialThing(ASpecial: Pmobj_t; AToucher: Pmobj_t);
var
  LPlayer: Pplayer_t;
  LDelta: fixed_t;
  LSound: integer;
  LRespawn: boolean;
begin
  LDelta := ASpecial.z - AToucher.z;
  if (LDelta > AToucher.height) or (LDelta < -32 * FRACUNIT) then
  begin // Out of reach
    exit;
  end;

  if AToucher.health <= 0 then
  begin // Toucher is dead
    exit;
  end;

  LSound := Ord(SFX_PICKUP_ITEM);
  LPlayer := AToucher.player;
  LRespawn := true;
  case ASpecial.sprite of
    // Items
    Ord(SPR_PTN1): // Item_HealingPotion
      begin
        if not TInteractionRoutines.P_GiveBody(LPlayer, 10) then
        begin
          exit;
        end;
        TInterRoutines.P_SetMessage(LPlayer, THexenTexts.TXT_ITEMHEALTH, false);
      end;

    Ord(SPR_ARM1):
      begin
        if not TInterRoutines.P_GiveArmor(LPlayer, ARMOR_ARMOR, -1) then
        begin
          exit;
        end;
        TInterRoutines.P_SetMessage(LPlayer, THexenTexts.TXT_ARMOR1, false);
      end;

    Ord(SPR_ARM2):
      begin
        if not TInterRoutines.P_GiveArmor(LPlayer, ARMOR_SHIELD, -1) then
        begin
          exit;
        end;
        TInterRoutines.P_SetMessage(LPlayer, THexenTexts.TXT_ARMOR2, false);
      end;

    Ord(SPR_ARM3):
      begin
        if not TInterRoutines.P_GiveArmor(LPlayer, ARMOR_HELMET, -1) then
        begin
          exit;
        end;
        TInterRoutines.P_SetMessage(LPlayer, THexenTexts.TXT_ARMOR3, false);
      end;

    Ord(SPR_ARM4):
      begin
        if not TInterRoutines.P_GiveArmor(LPlayer, ARMOR_AMULET, -1) then
        begin
          exit;
        end;
        TInterRoutines.P_SetMessage(LPlayer, THexenTexts.TXT_ARMOR4, false);
      end;

    // Keys
    Ord(SPR_KEY1),
    Ord(SPR_KEY2),
    Ord(SPR_KEY3),
    Ord(SPR_KEY4),
    Ord(SPR_KEY5),
    Ord(SPR_KEY6),
    Ord(SPR_KEY7),
    Ord(SPR_KEY8),
    Ord(SPR_KEY9),
    Ord(SPR_KEYA),
    Ord(SPR_KEYB):
      begin
        if not TInterRoutines.P_GiveKey(LPlayer, ASpecial.sprite - Ord(SPR_KEY1)) then
        begin
          exit;
        end;
        TInterRoutines.P_SetMessage(LPlayer, TGameDefState.TextKeyMessages[ASpecial.sprite - Ord(SPR_KEY1)]);
        LSound := Ord(SFX_PICKUP_KEY);

        // Check and process the special now in the key doesn't
        // get removed for coop netplay
        if ASpecial.special <> 0 then
        begin
          P_ExecuteLineSpecial(ASpecial.special, @ASpecial.args, nil, 0, AToucher);
          ASpecial.special := 0;
        end;

        if TGameSession.NetGame then // Only remove keys in single player game
        begin
          LPlayer.bonuscount := LPlayer.bonuscount + BONUSADD;
          if LPlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
          begin
            TSoundRoutines.S_StartSound(nil, LSound);
            TStatusBarRoutines.SB_PaletteFlash(false);
          end;
        end;
      end;

    // Artifacts
    Ord(SPR_PTN2):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_health, ASpecial);
        exit;
      end;

    Ord(SPR_SOAR):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_fly, ASpecial);
        exit;
      end;

    Ord(SPR_INVU):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_invulnerability, ASpecial);
        exit;
      end;

    Ord(SPR_SUMN):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_summon, ASpecial);
        exit;
      end;

    Ord(SPR_PORK):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_egg, ASpecial);
        exit;
      end;

    Ord(SPR_SPHL):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_superhealth, ASpecial);
        exit;
      end;

    Ord(SPR_HRAD):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_healingradius, ASpecial);
        exit;
      end;

    Ord(SPR_TRCH):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_torch, ASpecial);
        exit;
      end;

    Ord(SPR_ATLP):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_teleport, ASpecial);
        exit;
      end;

    Ord(SPR_TELO):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_teleportother, ASpecial);
        exit;
      end;

    Ord(SPR_PSBG):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_poisonbag, ASpecial);
        exit;
      end;

    Ord(SPR_SPED):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_speed, ASpecial);
        exit;
      end;

    Ord(SPR_BMAN):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_boostmana, ASpecial);
        exit;
      end;

    Ord(SPR_BRAC):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_boostarmor, ASpecial);
        exit;
      end;

    Ord(SPR_BLST):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_blastradius, ASpecial);
        exit;
      end;

    // Puzzle artifacts
    Ord(SPR_ASKU):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_puzzskull, ASpecial);
        exit;
      end;

    Ord(SPR_ABGM):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_puzzgembig, ASpecial);
        exit;
      end;

    Ord(SPR_AGMR):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_puzzgemred, ASpecial);
        exit;
      end;

    Ord(SPR_AGMG):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_puzzgemgreen1, ASpecial);
        exit;
      end;

    Ord(SPR_AGG2):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_puzzgemgreen2, ASpecial);
        exit;
      end;

    Ord(SPR_AGMB):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_puzzgemblue1, ASpecial);
        exit;
      end;

    Ord(SPR_AGB2):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_puzzgemblue2, ASpecial);
        exit;
      end;

    Ord(SPR_ABK1):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_puzzbook1, ASpecial);
        exit;
      end;

    Ord(SPR_ABK2):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_puzzbook2, ASpecial);
        exit;
      end;

    Ord(SPR_ASK2):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_puzzskull2, ASpecial);
        exit;
      end;

    Ord(SPR_AFWP):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_puzzfweapon, ASpecial);
        exit;
      end;

    Ord(SPR_ACWP):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_puzzcweapon, ASpecial);
        exit;
      end;

    Ord(SPR_AMWP):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_puzzmweapon, ASpecial);
        exit;
      end;

    Ord(SPR_AGER):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_puzzgear1, ASpecial);
        exit;
      end;

    Ord(SPR_AGR2):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_puzzgear2, ASpecial);
        exit;
      end;

    Ord(SPR_AGR3):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_puzzgear3, ASpecial);
        exit;
      end;

    Ord(SPR_AGR4):
      begin
        TInterRoutines.P_TryPickupArtifact(LPlayer, arti_puzzgear4, ASpecial);
        exit;
      end;

    // Mana
    Ord(SPR_MAN1):
      begin
        if not TInterRoutines.P_GiveMana(LPlayer, MANA_1, 15) then
        begin
          exit;
        end;
        TInterRoutines.P_SetMessage(LPlayer, THexenTexts.TXT_MANA_1, false);
      end;

    Ord(SPR_MAN2):
      begin
        if not TInterRoutines.P_GiveMana(LPlayer, MANA_2, 15) then
        begin
          exit;
        end;
        TInterRoutines.P_SetMessage(LPlayer, THexenTexts.TXT_MANA_2, false);
      end;

    Ord(SPR_MAN3): // Double Mana Dodecahedron
      begin
        if not TInterRoutines.P_GiveMana(LPlayer, MANA_1, 20) then
        begin
          if not TInterRoutines.P_GiveMana(LPlayer, MANA_2, 20) then
          begin
            exit;
          end;
        end
        else
        begin
          TInterRoutines.P_GiveMana(LPlayer, MANA_2, 20);
        end;
        TInterRoutines.P_SetMessage(LPlayer, THexenTexts.TXT_MANA_BOTH, false);
      end;

    // 2nd and 3rd Mage Weapons
    Ord(SPR_WMCS): // Frost Shards
      begin
        TInterRoutines.P_TryPickupWeapon(LPlayer, PCLASS_MAGE, WP_SECOND, ASpecial, THexenTexts.TXT_WEAPON_M2);
        exit;
      end;

    Ord(SPR_WMLG): // Arc of Death
      begin
        TInterRoutines.P_TryPickupWeapon(LPlayer, PCLASS_MAGE, WP_THIRD, ASpecial, THexenTexts.TXT_WEAPON_M3);
        exit;
      end;

    // 2nd and 3rd Fighter Weapons
    Ord(SPR_WFAX): // Timon's Axe
      begin
        TInterRoutines.P_TryPickupWeapon(LPlayer, PCLASS_FIGHTER, WP_SECOND, ASpecial, THexenTexts.TXT_WEAPON_F2);
        exit;
      end;

    Ord(SPR_WFHM): // Hammer of Retribution
      begin
        TInterRoutines.P_TryPickupWeapon(LPlayer, PCLASS_FIGHTER, WP_THIRD, ASpecial, THexenTexts.TXT_WEAPON_F3);
        exit;
      end;

    // 2nd and 3rd Cleric Weapons
    Ord(SPR_WCSS): // Serpent Staff
      begin
        TInterRoutines.P_TryPickupWeapon(LPlayer, PCLASS_CLERIC, WP_SECOND, ASpecial, THexenTexts.TXT_WEAPON_C2);
        exit;
      end;

    Ord(SPR_WCFM): // Firestorm
      begin
        TInterRoutines.P_TryPickupWeapon(LPlayer, PCLASS_CLERIC, WP_THIRD, ASpecial, THexenTexts.TXT_WEAPON_C3);
        exit;
      end;

    // Fourth Weapon Pieces
    Ord(SPR_WFR1):
      begin
        TInterRoutines.P_TryPickupWeaponPiece(LPlayer, PCLASS_FIGHTER, WPIECE1, ASpecial);
        exit;
      end;

    Ord(SPR_WFR2):
      begin
        TInterRoutines.P_TryPickupWeaponPiece(LPlayer, PCLASS_FIGHTER, WPIECE2, ASpecial);
        exit;
      end;

    Ord(SPR_WFR3):
      begin
        TInterRoutines.P_TryPickupWeaponPiece(LPlayer, PCLASS_FIGHTER, WPIECE3, ASpecial);
        exit;
      end;

    Ord(SPR_WCH1):
      begin
        TInterRoutines.P_TryPickupWeaponPiece(LPlayer, PCLASS_CLERIC, WPIECE1, ASpecial);
        exit;
      end;

    Ord(SPR_WCH2):
      begin
        TInterRoutines.P_TryPickupWeaponPiece(LPlayer, PCLASS_CLERIC, WPIECE2, ASpecial);
        exit;
      end;

    Ord(SPR_WCH3):
      begin
        TInterRoutines.P_TryPickupWeaponPiece(LPlayer, PCLASS_CLERIC, WPIECE3, ASpecial);
        exit;
      end;

    Ord(SPR_WMS1):
      begin
        TInterRoutines.P_TryPickupWeaponPiece(LPlayer, PCLASS_MAGE, WPIECE1, ASpecial);
        exit;
      end;

    Ord(SPR_WMS2):
      begin
        TInterRoutines.P_TryPickupWeaponPiece(LPlayer, PCLASS_MAGE, WPIECE2, ASpecial);
        exit;
      end;

    Ord(SPR_WMS3):
      begin
        TInterRoutines.P_TryPickupWeaponPiece(LPlayer, PCLASS_MAGE, WPIECE3, ASpecial);
        exit;
      end;

  else
    I_Error('P_SpecialThing(): Unknown gettable thing (sprite number = %d', [ASpecial.sprite]);
  end;

  if ASpecial.special <> 0 then
  begin
    P_ExecuteLineSpecial(ASpecial.special, @ASpecial.args, nil, 0, AToucher);
    ASpecial.special := 0;
  end;

  if (TGameSession.DeathMatch <> 0) and LRespawn and (ASpecial.flags2 and MF2_DROPPED = 0) then
  begin
    TSpecialRespawnRoutines.P_HideSpecialThing(ASpecial);
  end
  else
  begin
    TMobjBaseRoutines.P_RemoveMobj(ASpecial);
  end;

  LPlayer.bonuscount := LPlayer.bonuscount + BONUSADD;
  if LPlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
  begin
    TSoundRoutines.S_StartSound(nil, LSound);
    TStatusBarRoutines.SB_PaletteFlash(false);
  end;
end;

//==============================================================================
//
// P_SpawnDroppedMobj
//
//==============================================================================
class function TInterRoutines.P_SpawnDroppedMobj(AX, AY, AZ: fixed_t; A_type: integer): Pmobj_t;
begin
  result := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, A_type);
  // JVAL Dropped items fall down to floor.
  if not TGameSession.CompatibilityMode then
  begin
    result.z := result.z + 32 * FRACUNIT;
    result.momz := 4 * FRACUNIT;
  end;
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TInterLocalRoutines = class sealed
  public
    class procedure P_KillMobj(ASource: Pmobj_t; ATarget: Pmobj_t); static;
  end;

//==============================================================================
//
// P_KillMobj
//
//==============================================================================
class procedure TInterLocalRoutines.P_KillMobj(ASource: Pmobj_t; ATarget: Pmobj_t);
var
  LDummy: int64;
  LMaster: Pmobj_t;
  LPl: Pplayer_t;
  LItem: integer;
  LGibhealth: integer;
  LZpos: integer;
begin
  ATarget.flags := ATarget.flags and not (MF_SHOOTABLE or MF_FLOAT or MF_SKULLFLY);
  if ATarget.flags3_ex and MF3_EX_NOGRAVITYDEATH = 0 then
    ATarget.flags := ATarget.flags and not MF_NOGRAVITY;

  ATarget.flags3_ex := ATarget.flags3_ex and not MF3_EX_BOUNCE;
  ATarget.flags := ATarget.flags or MF_CORPSE or MF_DROPOFF;
  ATarget.flags2 := ATarget.flags2 and not MF2_PASSMOBJ;
  ATarget.height := TDelphiRoutines._SHR2(ATarget.height);
  if ((ATarget.flags and MF_COUNTKILL <> 0) or (ATarget._type = Ord(MT_ZBELL))) and
     (ATarget.special <> 0) then
  begin // Initiate monster death actions
    if ATarget._type = Ord(MT_SORCBOSS) then
    begin
      LDummy := 0;
      TAcsScriptRoutines.P_StartACS(ATarget.special, 0, PByteArray(@LDummy), ATarget, nil, 0);
    end
    else
    begin
      P_ExecuteLineSpecial(ATarget.special, @ATarget.args, nil, 0, ATarget);
    end;
  end;
  if (Assigned(ASource)) and (Assigned(ASource.player)) then
  begin // Check for frag changes
  // JVAL SOS Removed!
{    if target.player <> nil then
    begin
      if target = source then
      begin // Self-frag
        dec(Pplayer_t(target.player).frags[(NativeInt(target.player) - NativeInt(@TGameSession.Players[0])) div SizeOf(player_t)]);
        if cmdfrag and TGameSession.NetGame and source.player = @TGameSession.Players[TGameSession.ConsolePlayer] then
        begin // Send out a frag count packet
          NET_SendFrags(source.player);
        end;
      end
      else
      begin
        inc(source.player.frags[(NativeInt(target.player) - NativeInt(TGameSession.Players)) div SizeOf(player_t)]);
        if cmdfrag and TGameSession.NetGame and (source.player = @TGameSession.Players[TGameSession.ConsolePlayer]) then
        begin // Send out a frag count packet
          NET_SendFrags(source.player);
        end;
      end;
    end;}
  end;

  if Assigned(ATarget.player) then
  begin // Player death
  // JVAL SOS Removed!
{
    if source = nil then
    begin // Self-frag
      dec(target.player.frags[(NativeInt(target.player) - NativeInt(TGameSession.Players)) div SizeOf(player_t)]);
      if cmdfrag and TGameSession.NetGame and (target.player = @TGameSession.Players[TGameSession.ConsolePlayer]) then
      begin // Send out a frag count packet
        NET_SendFrags(target.player);
      end;
    end;
}
    LPl := ATarget.player;
    ATarget.flags := ATarget.flags and not MF_SOLID;
    ATarget.flags2 := ATarget.flags2 and not MF2_FLY;
    LPl.powers[Ord(pw_flight)] := 0;
    LPl.playerstate := PST_DEAD;

    // JVAL
    // Save the attacker coordinates
    if Assigned(LPl.attacker) then
    begin
      LPl.attackerx := LPl.attacker.x;
      LPl.attackery := LPl.attacker.y;
    end;

    TPspriteRoutines.P_DropWeapon(ATarget.player);

    if (LPl = @TGameSession.Players[TGameSession.ConsolePlayer]) and (TAutomapRoutines.amstate = am_only) then
    begin
      // don't die in auto map,
      // switch view prior to dying
      TAutomapRoutines.amstate := am_inactive;
      TAutomapRoutines.AM_Stop;
    end;

    if ATarget.flags2 and MF2_FIREDAMAGE <> 0 then
    begin // Player flame death
      case LPl._class of
        PCLASS_FIGHTER:
          begin
            TSoundRoutines.S_StartSound(ATarget, Ord(SFX_PLAYER_FIGHTER_BURN_DEATH));
            TMobjBaseRoutines.P_SetMobjState(ATarget, S_PLAY_F_FDTH1);
            exit;
          end;
        PCLASS_CLERIC:
          begin
            TSoundRoutines.S_StartSound(ATarget, Ord(SFX_PLAYER_CLERIC_BURN_DEATH));
            TMobjBaseRoutines.P_SetMobjState(ATarget, S_PLAY_C_FDTH1);
            exit;
          end;
        PCLASS_MAGE:
          begin
            TSoundRoutines.S_StartSound(ATarget, Ord(SFX_PLAYER_MAGE_BURN_DEATH));
            TMobjBaseRoutines.P_SetMobjState(ATarget, S_PLAY_M_FDTH1);
            exit;
          end;
      end;
    end;
    if ATarget.flags2 and MF2_ICEDAMAGE <> 0 then
    begin // Player ice death
      ATarget.flags := ATarget.flags and not TDelphiRoutines._SHL(7, MF_TRANSSHIFT); //no translation
      ATarget.flags := ATarget.flags or MF_ICECORPSE;
      case LPl._class of
        PCLASS_FIGHTER:
          begin
            TMobjBaseRoutines.P_SetMobjState(ATarget, S_FPLAY_ICE);
            exit;
          end;
        PCLASS_CLERIC:
          begin
            TMobjBaseRoutines.P_SetMobjState(ATarget, S_CPLAY_ICE);
            exit;
          end;
        PCLASS_MAGE:
          begin
            TMobjBaseRoutines.P_SetMobjState(ATarget, S_MPLAY_ICE);
            exit;
          end;
        PCLASS_PIG:
          begin
            TMobjBaseRoutines.P_SetMobjState(ATarget, S_PIG_ICE);
            exit;
          end;
      end;
    end;
  end;
  if ATarget.flags2 and MF2_FIREDAMAGE <> 0 then
  begin
    if (ATarget._type = Ord(MT_FIGHTER_BOSS)) or
       (ATarget._type = Ord(MT_CLERIC_BOSS)) or
       (ATarget._type = Ord(MT_MAGE_BOSS)) then
    begin
      case ATarget._type of

        Ord(MT_FIGHTER_BOSS):
          begin
            TSoundRoutines.S_StartSound(ATarget, Ord(SFX_PLAYER_FIGHTER_BURN_DEATH));
            TMobjBaseRoutines.P_SetMobjState(ATarget, S_PLAY_F_FDTH1);
            exit;
          end;

        Ord(MT_CLERIC_BOSS):
          begin
            TSoundRoutines.S_StartSound(ATarget, Ord(SFX_PLAYER_CLERIC_BURN_DEATH));
            TMobjBaseRoutines.P_SetMobjState(ATarget, S_PLAY_C_FDTH1);
            exit;
          end;

        Ord(MT_MAGE_BOSS):
          begin
            TSoundRoutines.S_StartSound(ATarget, Ord(SFX_PLAYER_MAGE_BURN_DEATH));
            TMobjBaseRoutines.P_SetMobjState(ATarget, S_PLAY_M_FDTH1);
            exit;
          end;

      end;
    end
    else if ATarget._type = Ord(MT_TREEDESTRUCTIBLE) then
    begin
      TMobjBaseRoutines.P_SetMobjState(ATarget, S_ZTREEDES_X1);
      ATarget.height := 24 * FRACUNIT;
      TSoundRoutines.S_StartSound(ATarget, Ord(SFX_TREE_EXPLODE));
      exit;
    end;
  end;
  if ATarget.flags2 and MF2_ICEDAMAGE <> 0 then
  begin
    ATarget.flags := ATarget.flags or MF_ICECORPSE;
    case ATarget._type of
      Ord(MT_BISHOP):
        begin
          TMobjBaseRoutines.P_SetMobjState(ATarget, S_BISHOP_ICE);
          exit;
        end;
      Ord(MT_CENTAUR),
      Ord(MT_CENTAURLEADER):
        begin
          TMobjBaseRoutines.P_SetMobjState(ATarget, S_CENTAUR_ICE);
          exit;
        end;
      Ord(MT_DEMON),
      Ord(MT_DEMON2):
        begin
          TMobjBaseRoutines.P_SetMobjState(ATarget, S_DEMON_ICE);
          exit;
        end;
      Ord(MT_SERPENT),
      Ord(MT_SERPENTLEADER):
        begin
          TMobjBaseRoutines.P_SetMobjState(ATarget, S_SERPENT_ICE);
          exit;
        end;
      Ord(MT_WRAITH),
      Ord(MT_WRAITHB):
        begin
          TMobjBaseRoutines.P_SetMobjState(ATarget, S_WRAITH_ICE);
          exit;
        end;
      Ord(MT_ETTIN):
        begin
          TMobjBaseRoutines.P_SetMobjState(ATarget, S_ETTIN_ICE1);
          exit;
        end;
      Ord(MT_FIREDEMON):
        begin
          TMobjBaseRoutines.P_SetMobjState(ATarget, S_FIRED_ICE1);
          exit;
        end;
      Ord(MT_FIGHTER_BOSS):
        begin
          TMobjBaseRoutines.P_SetMobjState(ATarget, S_FIGHTER_ICE);
          exit;
        end;
      Ord(MT_CLERIC_BOSS):
        begin
          TMobjBaseRoutines.P_SetMobjState(ATarget, S_CLERIC_ICE);
          exit;
        end;
      Ord(MT_MAGE_BOSS):
        begin
          TMobjBaseRoutines.P_SetMobjState(ATarget, S_MAGE_ICE);
          exit;
        end;
      Ord(MT_PIG):
        begin
          TMobjBaseRoutines.P_SetMobjState(ATarget, S_PIG_ICE);
          exit;
        end;
    else
      ATarget.flags := ATarget.flags and not MF_ICECORPSE;
    end;
  end;

  if ATarget._type = Ord(MT_MINOTAUR) then
  begin
    LMaster := Pmobj_t(ATarget.special1);
    if Assigned(LMaster) then
    begin
      if LMaster.health > 0 then
      begin
        if not Assigned(TInterRoutines.P_ActiveMinotaur(LMaster.player)) then
        begin
          Pplayer_t(LMaster.player).powers[Ord(pw_minotaur)] := 0;
        end;
      end;
    end;
  end
  else if ATarget._type = Ord(MT_TREEDESTRUCTIBLE) then
  begin
    ATarget.height := 24 * FRACUNIT;
  end;

  LGibhealth := ATarget.info.gibhealth;
  if LGibhealth >= 0 then
    LGibhealth := -TDelphiRoutines._SHR1(ATarget.info.spawnhealth);

  if (ATarget.health < LGibhealth) and
     (ATarget.info.xdeathstate <> 0) then
  begin // Extreme death
    TMobjBaseRoutines.P_SetMobjState(ATarget, statenum_t(ATarget.info.xdeathstate));
  end
  else
  begin // Normal death
    if (ATarget._type = Ord(MT_FIREDEMON)) and
       (ATarget.z <= ATarget.floorz + 2 * FRACUNIT) and
       (ATarget.info.xdeathstate <> 0) then
    begin
      // This is to fix the imps' staying in fall state
      TMobjBaseRoutines.P_SetMobjState(ATarget, statenum_t(ATarget.info.xdeathstate));
    end
    else
    begin
      TMobjBaseRoutines.P_SetMobjState(ATarget, statenum_t(ATarget.info.deathstate));
    end;
  end;
  ATarget.tics := ATarget.tics - TEngineRandomRoutines.P_Random and 3;

  if Assigned(ATarget.player) then    // JVAL: Script Events
    TScriptMainRoutines.PS_EventPlayerDied(TDelphiRoutines.pDiff(@TGameSession.Players[0], ATarget.player, SizeOf(player_t)), ASource);
  TScriptMainRoutines.PS_EventActorDied(ATarget, ASource); // JVAL: Script Events

  // Drop stuff.
  // This determines the kind of object spawned
  // during the death frame of a thing.

  if ATarget.info.dropitem > 0 then
    LItem := ATarget.info.dropitem
  else
    LItem := 0;

// JVAL: Check if dropitem is set to drop a custom item.
  if ATarget.flags2_ex and MF2_EX_CUSTOMDROPITEM <> 0 then
    LItem := ATarget.dropitem;

// JVAL: 20200301 - Fix P_SpawnDroppedMobj() bug
  if LItem <= 0 then
    Exit;

  if ATarget.flags4_ex and MF4_EX_ABSOLUTEDROPITEMPOS <> 0 then
    TInterRoutines.P_SpawnDroppedMobj(ATarget.x, ATarget.y, ATarget.z, LItem)
  else if Psubsector_t(ATarget.subsector).sector.midsec >= 0 then // JVAL: 3d Floors
  begin
    LZpos := T3dFloorRoutines.P_3dFloorHeight(ATarget);
    TInterRoutines.P_SpawnDroppedMobj(ATarget.x, ATarget.y, LZpos, LItem)
  end
  else
    TInterRoutines.P_SpawnDroppedMobj(ATarget.x, ATarget.y, ONFLOORZ, LItem);
end;

//==============================================================================
//
// P_DamageMobj
//
// Damages both enemies and players
// inflictor is the thing that caused the damage
//     creature or missile, can be NULL (slime, etc)
// source is the thing to target after taking damage
//    creature or NULL
// Source and inflictor are the same for melee attacks
// source can be null for barrel explosions and other environmental stuff
//
//==============================================================================
class procedure TInterGameRules.DamageMobj(ATarget: Pmobj_t; AInflictor: Pmobj_t; ASource: Pmobj_t; ADamage: integer);
var
  LAng: angle_t;
  LSaved: integer;
  LSavedPercent: fixed_t;
  LPlayer: Pplayer_t;
  LMaster: Pmobj_t;
  LThrust: fixed_t;
  LI: integer;
  LMass: integer;
  LIgnore: boolean;
begin
  if ATarget.flags and MF_SHOOTABLE = 0 then
  begin
    // Shouldn't happen
    exit;
  end;

  if ATarget.flags2_ex and MF2_EX_NODAMAGE <> 0 then
  begin
    exit;
  end;

  if not TInteractionRoutines.P_DamageFlagFilter(ATarget, AInflictor, ADamage) then
    exit;

  if ATarget.health <= 0 then
  begin
    if (Assigned(AInflictor)) and (AInflictor.flags2 and MF2_ICEDAMAGE <> 0) then
    begin
      exit;
    end
    else if ATarget.flags and MF_ICECORPSE <> 0 then // frozen
    begin
      ATarget.tics := 1;
      ATarget.momx := 0;
      ATarget.momy := 0;
    end;
    exit;
  end;

  if ((ATarget.flags2 and MF2_INVULNERABLE <> 0) or (ATarget.flags_ex and MF_EX_INVULNERABLE <> 0)) and
     (ADamage < 10000) then
  begin // mobj is invulnerable
    if Assigned(ATarget.player) then
      exit;  // for player, no exceptions

    if Assigned(AInflictor) then
    begin
      case AInflictor._type of
        // These inflictors aren't foiled by invulnerability
        Ord(MT_HOLY_FX),
        Ord(MT_POISONCLOUD),
        Ord(MT_FIREBOMB):
          begin
          end;
      else
        exit;
      end;
    end
    else
      exit;
  end;

  LPlayer := ATarget.player;
  if Assigned(LPlayer) then
    if (ADamage < 1000) and
      ((LPlayer.cheats and CF_GODMODE <> 0) or (LPlayer.powers[Ord(pw_invulnerability)] <> 0)) then
      exit;

  if ATarget.flags and MF_SKULLFLY <> 0 then
  begin
    ATarget.momx := 0;
    ATarget.momy := 0;
    ATarget.momz := 0;
  end;

  if ATarget.flags2 and MF2_DORMANT <> 0 then
  begin
    // Invulnerable, and won't wake up
    exit;
  end;

  if (Assigned(LPlayer)) and (TGameSession.GameSkill = sk_baby) then
  begin
    // Take half damage in trainer mode
    ADamage := TDelphiRoutines._SHR1(ADamage);
  end;
  // Special damage types
  if Assigned(AInflictor) then
  begin

    case AInflictor._type of

      Ord(MT_EGGFX):
        begin
          if Assigned(LPlayer) then
            TInterRoutines.P_MorphPlayer(LPlayer)
          else
            TInterRoutines.P_MorphMonster(ATarget);
          exit; // Always return
        end;

      Ord(MT_TELOTHER_FX1),
      Ord(MT_TELOTHER_FX2),
      Ord(MT_TELOTHER_FX3),
      Ord(MT_TELOTHER_FX4),
      Ord(MT_TELOTHER_FX5):
        begin
          if (ATarget.flags and MF_COUNTKILL <> 0) and
             (ATarget._type <> Ord(MT_SERPENT)) and
             (ATarget._type <> Ord(MT_SERPENTLEADER)) and
             (ATarget.flags2 and MF2_BOSS = 0) and
             (ATarget.flags_ex and MF_EX_BOSS = 0) then
            TUserRoutines.P_TeleportOther(ATarget);
          exit;
        end;

      Ord(MT_MINOTAUR):
        begin
          if AInflictor.flags and MF_SKULLFLY <> 0 then
          begin // Slam only when in charge mode
            TMinotaurSlamRoutines.P_MinotaurSlam(AInflictor, ATarget);
            exit;
          end;
        end;

      Ord(MT_BISH_FX):
        begin
          // Bishops are just too nasty
          ADamage := TDelphiRoutines._SHR1(ADamage);
        end;

      Ord(MT_SHARDFX1):
        begin
          case AInflictor.special2 of
            3: ADamage := ADamage * 8;
            2: ADamage := ADamage * 4;
            1: ADamage := ADamage * 2;
          end;
        end;

      Ord(MT_CSTAFF_MISSILE):
        begin
          // Cleric Serpent Staff does poison damage
          if Assigned(ATarget.player) then
          begin
            TInterRoutines.P_PoisonPlayer(ATarget.player, ASource, 20);
            ADamage := TDelphiRoutines._SHR1(ADamage);
          end;
        end;

      Ord(MT_ICEGUY_FX2):
        begin
          ADamage := TDelphiRoutines._SHR1(ADamage);
        end;

      Ord(MT_POISONDART):
        begin
          if Assigned(LPlayer) then
          begin
            TInterRoutines.P_PoisonPlayer(LPlayer, ASource, 20);
            ADamage := TDelphiRoutines._SHR1(ADamage);
          end;
        end;

      Ord(MT_POISONCLOUD):
        begin
          if Assigned(LPlayer) then
          begin
            if LPlayer.poisoncount < 4 then
            begin
              TInterRoutines.P_PoisonDamage(LPlayer, ASource, 15 + (TEngineRandomRoutines.P_Random and 15), false); // Don't play painsound
              TInterRoutines.P_PoisonPlayer(LPlayer, ASource, 50);
              TSoundRoutines.S_StartSound(ATarget, Ord(SFX_PLAYER_POISONCOUGH));
            end;
            exit;
          end
          else if ATarget.flags and MF_COUNTKILL = 0 then
          begin // only damage monsters/players with the poison cloud
            exit;
          end;
        end;

      Ord(MT_FSWORD_MISSILE):
        begin
          if Assigned(ATarget.player) then
          begin
            ADamage := ADamage - TDelphiRoutines._SHR2(ADamage);
          end;
        end;

    end;
  end;

  // Push the target unless source is using the gauntlets
  if (Assigned(AInflictor)) and
     ((not Assigned(ASource)) or (not Assigned(ASource.player))) and
     (AInflictor.flags2 and MF2_NODMGTHRUST = 0) then
  begin
    LAng := TRendererMain.R_PointToAngle2(AInflictor.x, AInflictor.y, ATarget.x, ATarget.y);
    LMass := ATarget.mass;
    if (LMass = 0) or (TGameRoutines.G_PlayingEngineVersion < VERSION204) then  // JVAL: 20180218 - VERSION 2.0.4.715 Change from (<> 0) to (= 0)
      LThrust := 0
    else
      LThrust := ADamage * (FRACUNIT div 8) * 150 div LMass;
    // make fall forwards sometimes
    if (ADamage < 40) and
       (ADamage > ATarget.health) and
       (ATarget.z - AInflictor.z > 64 * FRACUNIT) and
       (TEngineRandomRoutines.P_Random and 1 <> 0) then
    begin
      LAng := LAng + ANG180;
      LThrust := LThrust * 4;
    end;
    LAng := LAng shr ANGLETOFINESHIFT;
    ATarget.momx := ATarget.momx + TEngineFixedRoutines.FixedMul(LThrust, TEngineTableRoutines.finecosine[LAng]);
    ATarget.momy := ATarget.momy + TEngineFixedRoutines.FixedMul(LThrust, TEngineTableRoutines.finesine[LAng]);
  end;

  //
  // player specific
  //
  if Assigned(LPlayer) then
  begin
    LSavedPercent := TInterGameRules.AutoArmorSave[Ord(LPlayer._class)] +
                    LPlayer.armorpoints[Ord(ARMOR_ARMOR)] +
                    LPlayer.armorpoints[Ord(ARMOR_SHIELD)] +
                    LPlayer.armorpoints[Ord(ARMOR_HELMET)] +
                    LPlayer.armorpoints[Ord(ARMOR_AMULET)];
    if LSavedPercent <> 0 then
    begin // armor absorbed some damage
      if LSavedPercent > 100 * FRACUNIT then
        LSavedPercent := 100 * FRACUNIT;
      for LI := 0 to Ord(NUMARMOR) - 1 do
      begin
        if LPlayer.armorpoints[LI] <> 0 then
        begin
          LPlayer.armorpoints[LI] :=
            LPlayer.armorpoints[LI] - TEngineFixedRoutines.FixedDiv(TEngineFixedRoutines.FixedMul(ADamage * FRACUNIT, TInterGameRules.ArmorIncrement[Ord(LPlayer._class)][LI]), 300 * FRACUNIT);
          if LPlayer.armorpoints[LI] < 2 * FRACUNIT then
            LPlayer.armorpoints[LI] := 0;
        end;
      end;
      LSaved := TEngineFixedRoutines.FixedDiv(TEngineFixedRoutines.FixedMul(ADamage * FRACUNIT, LSavedPercent), 100 * FRACUNIT);
      if LSaved > LSavedPercent * 2 then
        LSaved := LSavedPercent * 2;
      ADamage := ADamage - TEngineFixedRoutines.FixedInt(LSaved);
    end;
    if (ADamage >= LPlayer.health) and ((TGameSession.GameSkill = sk_baby) or (TGameSession.DeathMatch <> 0)) and (LPlayer.morphTics = 0) then
    begin // Try to use some inventory health
      TPlayerArtifactRoutines.P_AutoUseHealth(LPlayer, ADamage - LPlayer.health + 1);
    end;
    LPlayer.health := LPlayer.health - ADamage; // mirror mobj health here for Dave
    if LPlayer.health < 0 then
      LPlayer.health := 0;
    LPlayer.attacker := ASource;
    LPlayer.damagecount := LPlayer.damagecount + ADamage; // add damage after armor / invuln
    if LPlayer.damagecount > 100 then
      LPlayer.damagecount := 100; // teleport stomp does 10k points...
    if LPlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
    begin
{    if damage < 100 then
      I_Tactile(40, 10, 40 + damage * 2) // JVAL Force Feedback
    else
      I_Tactile(40, 10, 40 + 100 * 2); // JVAL Force Feedback
}
      TStatusBarRoutines.SB_PaletteFlash(false);
    end;
  end;

  //
  // do the damage
  //
  ATarget.health := ATarget.health - ADamage;
  if ATarget.health <= 0 then
  begin // Death
    if Assigned(AInflictor) then
    begin // check for special fire damage or ice damage deaths
      if AInflictor.flags2 and MF2_FIREDAMAGE <> 0 then
      begin
        if (Assigned(LPlayer)) and (LPlayer.morphTics = 0) then
        begin // Check for flame death
          if (ATarget.health > -50) and (ADamage > 25) then
          begin
            ATarget.flags2 := ATarget.flags2 or MF2_FIREDAMAGE;
          end;
        end
        else
        begin
          ATarget.flags2 := ATarget.flags2 or MF2_FIREDAMAGE;
        end;
      end
      else if AInflictor.flags2 and MF2_ICEDAMAGE <> 0 then
      begin
        ATarget.flags2 := ATarget.flags2 or MF2_ICEDAMAGE;
      end;
    end;
    if (Assigned(ASource)) and (ASource._type = Ord(MT_MINOTAUR)) then
    begin // Minotaur's kills go to his master
      LMaster := Pmobj_t(ASource.special1);
      if Assigned(LMaster) then
      begin
        // Make sure still alive and not a pointer to fighter head
        if (Assigned(LMaster.player)) and (Pplayer_t(LMaster.player).mo = LMaster) then
          ASource := LMaster;
      end;
    end;
    if (Assigned(ASource)) and
       (Assigned(ASource.player)) and
       (Pplayer_t(ASource.player).readyweapon = WP_FOURTH) then
    begin
      // Always extreme death from fourth weapon
      ATarget.health := -5000;
    end;
    TInterLocalRoutines.P_KillMobj(ASource, ATarget);
    TObituaryRoutines.P_Obituary(ATarget, AInflictor, ASource);
    exit;
  end;
  if (TEngineRandomRoutines.P_Random < ATarget.painchance) and
     (ATarget.flags and MF_SKULLFLY = 0) then
  begin
    if (Assigned(AInflictor)) and
       (AInflictor._type >= Ord(MT_LIGHTNING_FLOOR)) and
       (AInflictor._type <= Ord(MT_LIGHTNING_ZAP)) then
    begin
      if TEngineRandomRoutines.P_Random < 96 then
      begin
        ATarget.flags := ATarget.flags or MF_JUSTHIT; // fight back!
        TMobjBaseRoutines.P_SetMobjState(ATarget, statenum_t(ATarget.info.painstate));
      end
      else
      begin // 'electrocute' the target
        ATarget.frame := ATarget.frame or FF_FULLBRIGHT;
        if (ATarget.flags and MF_COUNTKILL <> 0) and
           (TEngineRandomRoutines.P_Random < 128) and
           (not TSoundRoutines.S_GetSoundPlayingInfo(ATarget, Ord(SFX_PUPPYBEAT))) then
        begin
          if (ATarget._type = Ord(MT_CENTAUR)) or
             (ATarget._type = Ord(MT_CENTAURLEADER)) or
             (ATarget._type = Ord(MT_ETTIN)) then
            TSoundRoutines.S_StartSound(ATarget, Ord(SFX_PUPPYBEAT));
        end;
      end;
    end
    else
    begin
      ATarget.flags := ATarget.flags or MF_JUSTHIT; // fight back!
      TMobjBaseRoutines.P_SetMobjState(ATarget, statenum_t(ATarget.info.painstate));
      if (Assigned(AInflictor)) and (AInflictor._type = Ord(MT_POISONCLOUD)) then
      begin
        if (ATarget.flags and MF_COUNTKILL <> 0) and
           (TEngineRandomRoutines.P_Random < 128) and
           (not TSoundRoutines.S_GetSoundPlayingInfo(ATarget, Ord(SFX_PUPPYBEAT))) then
        begin
          if (ATarget._type = Ord(MT_CENTAUR)) or
             (ATarget._type = Ord(MT_CENTAURLEADER)) or
             (ATarget._type = Ord(MT_ETTIN)) then
          begin
            TSoundRoutines.S_StartSound(ATarget, Ord(SFX_PUPPYBEAT));
          end;
        end;
      end;
    end;
  end;

  ATarget.reactiontime := 0; // we're awake now...

  if ((ATarget.threshold = 0) or (ATarget.flags4_ex and MF4_EX_NOTHRESHOLD <> 0)) and
     (Assigned(ASource)) and
     (ASource.flags2 and MF2_BOSS = 0) and
     (ASource.flags_ex and MF_EX_BOSS = 0) and
     (ASource.flags4_ex and MF4_EX_DMGIGNORED = 0) and
     (ATarget._type <> Ord(MT_BISHOP)) and
     (ATarget._type <> Ord(MT_MINOTAUR)) then
  begin
    // Target actor is not intent on another actor,
    // so make him chase after source
    if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
      LIgnore := TFriendRoutines.P_BothFriends(ATarget, ASource) or TCommonFriendActions.P_InfightingImmune(ATarget, ASource)
    else
      LIgnore := false;

    if (ATarget.flags2_ex and MF2_EX_DONTINFIGHTMONSTERS = 0) and not LIgnore then
    begin
      if ((ATarget._type = Ord(MT_CENTAUR)) and (ASource._type = Ord(MT_CENTAURLEADER))) or
         ((ATarget._type = Ord(MT_CENTAURLEADER)) and (ASource._type = Ord(MT_CENTAUR))) then
        exit;

      ATarget.target := ASource;
      ATarget.threshold := BASETHRESHOLD;
      if (ATarget.state = @TInfoRoutines.states[ATarget.info.spawnstate]) and (ATarget.info.seestate <> Ord(S_NULL)) then
        TMobjBaseRoutines.P_SetMobjState(ATarget, statenum_t(ATarget.info.seestate));
    end;
  end;
end;

//==============================================================================
//
// P_FallingDamage
//
//==============================================================================
class procedure TInterRoutines.P_FallingDamage(APlayer: Pplayer_t);
var
  LDamage: integer;
  LMom: integer;
  LDist: integer;
begin
  LMom := abs(APlayer.mo.momz);
  LDist := TEngineFixedRoutines.FixedMul(LMom, 16 * FRACUNIT div 23);

  if LMom >= 63 * FRACUNIT then
  begin // automatic death
    TInteractionRoutines.P_DamageMobj(APlayer.mo, nil, nil, 10000);
    exit;
  end;

  LDamage := TEngineFixedRoutines.FixedInt(TEngineFixedRoutines.FixedMul(LDist, LDist) div 10) - 24;
  if (APlayer.mo.momz > -39 * FRACUNIT) and (LDamage > APlayer.mo.health)  and (APlayer.mo.health <> 1) then
  begin // No-death threshold
    LDamage := APlayer.mo.health - 1;
  end;
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(SFX_PLAYER_LAND));
  TInteractionRoutines.P_DamageMobj(APlayer.mo, nil, nil, LDamage);
end;

//==============================================================================
//
// P_PoisonPlayer - Sets up all data concerning poisoning
//
//==============================================================================
class procedure TInterRoutines.P_PoisonPlayer(APlayer: Pplayer_t; APoisoner: Pmobj_t; APoison: integer);
begin
  if (APlayer.cheats and CF_GODMODE <> 0) or (APlayer.powers[Ord(pw_invulnerability)] <> 0) then
    exit;

  APlayer.poisoncount := APlayer.poisoncount + APoison;
  APlayer.poisoner := APoisoner;
  if APlayer.poisoncount > 100 then
    APlayer.poisoncount := 100;
end;

//==============================================================================
//
// P_PoisonDamage - Similar to P_DamageMobj
//
//==============================================================================
class procedure TInterRoutines.P_PoisonDamage(APlayer: Pplayer_t; ASource: Pmobj_t; ADamage: integer;
  APlayPainSound: boolean);
var
  LTarget: Pmobj_t;
  LInflictor: Pmobj_t;
begin
  LTarget := APlayer.mo;
  if LTarget.health <= 0 then
    exit;

  LInflictor := ASource;

  if ((LTarget.flags2 and MF2_INVULNERABLE <> 0) or (LTarget.flags_ex and MF_EX_INVULNERABLE <> 0)) and
     (ADamage < 10000) then // mobj is invulnerable
    exit;

  if (Assigned(APlayer)) and (TGameSession.GameSkill = sk_baby) then
    ADamage := TDelphiRoutines._SHR1(ADamage); // Take half damage in trainer mode

  if (ADamage < 1000) and
     ((APlayer.cheats and CF_GODMODE <> 0) or (APlayer.powers[Ord(pw_invulnerability)] <> 0)) then
    exit;

  if (ADamage >= APlayer.health) and
     ((TGameSession.GameSkill = sk_baby) or (TGameSession.DeathMatch <> 0)) and
     (APlayer.morphTics = 0) then // Try to use some inventory health
    TPlayerArtifactRoutines.P_AutoUseHealth(APlayer, ADamage - APlayer.health + 1);

  APlayer.health := APlayer.health - ADamage; // mirror mobj health here for Dave
  if APlayer.health < 0 then
    APlayer.health := 0;

  APlayer.attacker := ASource;

  //
  // do the damage
  //
  LTarget.health := LTarget.health - ADamage;
  if LTarget.health <= 0 then
  begin // Death
    LTarget.special1 := ADamage;
    if (Assigned(APlayer)) and (Assigned(LInflictor)) and (APlayer.morphTics = 0) then
    begin // Check for flame death
      if (LInflictor.flags2 and MF2_FIREDAMAGE <> 0) and
         (LTarget.health > -50) and
         (ADamage > 25) then
        LTarget.flags2 := LTarget.flags2 or MF2_FIREDAMAGE;

      if LInflictor.flags2 and MF2_ICEDAMAGE <> 0 then
        LTarget.flags2 := LTarget.flags2 or MF2_ICEDAMAGE;
    end;
    TInterLocalRoutines.P_KillMobj(ASource, LTarget);
    TObituaryRoutines.P_Obituary(LTarget, LInflictor, ASource);
    exit;
  end;
  if (TTickState.LevelTime and 63 = 0) and APlayPainSound then
    TMobjBaseRoutines.P_SetMobjState(LTarget, statenum_t(LTarget.info.painstate));
end;

//==============================================================================
//
// P_SetMessage
//
//==============================================================================
class procedure TInterRoutines.P_SetMessage(APlayer: Pplayer_t; const AMsg: string; AUltmsg: boolean = false);
begin
  if (APlayer.ultimateMessage or (TMenuRoutines.showMessages = 0)) and not AUltmsg then
    exit;

  APlayer.messageTics := MESSAGETICS;
  APlayer._message := ShortString(AMsg);
  if AUltmsg then
    APlayer.ultimateMessage := true;
  APlayer.yellowMessage := false;

end;

//==============================================================================
//
// P_SetYellowMessage
//
//==============================================================================
class procedure TInterRoutines.P_SetYellowMessage(APlayer: Pplayer_t; const AMsg: string; AUltmsg: boolean = false);
begin
  if (APlayer.ultimateMessage or (TMenuRoutines.showMessages = 0)) and not AUltmsg then
    exit;

  APlayer.messageTics := MESSAGETICS;
  APlayer._message := ShortString(AMsg);
  if AUltmsg then
    APlayer.ultimateMessage := true;

  APlayer.yellowMessage := true;
end;

//==============================================================================
//
// P_ClearMessage
//
//==============================================================================
class procedure TInterRoutines.P_ClearMessage(APlayer: Pplayer_t);
begin
  APlayer.messageTics := 0;
  APlayer._message := '';
  APlayer.ultimateMessage := false;
  APlayer.yellowMessage := false;
end;

//==============================================================================
//
// TInterGameRules.RepositionSpecial
//
//==============================================================================
class procedure TInterGameRules.RepositionSpecial(AThing: Pmobj_t);
begin
end;

//==============================================================================
//
// TInterGameRules.MaxPlayerHealth
//
//==============================================================================
class function TInterGameRules.MaxPlayerHealth(APlayer: Pplayer_t): integer;
begin
  result := TInterRoutines.P_MaxPlayerHealth(APlayer);
end;

//==============================================================================
//
// TInterGameRules.GiveBody
//
//==============================================================================
class function TInterGameRules.GiveBody(APlayer: Pplayer_t; ANum: integer): boolean;
begin
  result := false;
end;

end.

