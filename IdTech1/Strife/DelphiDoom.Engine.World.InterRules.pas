{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Strife for items and damage (p_inter)     }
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
  sounddata,
  m_rnd,
  i_system,
  am_map,
  p_local,
  p_mobj_h,
  s_sound,
  d_player;

const
// a weapon is found with two clip loads,
// a big item has five clip loads
  maxammo: array[0..Ord(NUMAMMO) - 1] of integer = (250, 50, 25, 400, 100, 30, 16);
  clipammo: array[0..Ord(NUMAMMO) - 1] of integer = (10, 4, 2, 20, 4, 6, 4);

type
  /// <summary>
  ///   What Strife does in the item and damage code of p_inter (issue #185, step 2f-2). The routines that
  ///   are the same in the games are in IdTech1\Base\p_inter.pas; the ones that only this game has stay here
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface
  /// </remarks>
  TInterGameRules = class sealed
  public
    const
      /// <summary>P_GiveArmor accepts a negative armor type, that is given only to a player with no armor (Strife)</summary>
      AllowsNegativeArmor = True;
      /// <summary>P_GiveBody is the method GiveBody of the rules (Strife: the stamina and the medic of the Front)</summary>
      OwnsGiveBody = True;
      /// <summary>A dropped thing scatters on the floor with a random momentum from this engine version on (P_SpawnDroppedMobj)</summary>
      DroppedScatterVersion = VERSION207;

    /// <summary>The player touches a special thing (pickup); the body of P_TouchSpecialThing</summary>
    class procedure TouchSpecialThing(ASpecial: Pmobj_t; AToucher: Pmobj_t); static;
    /// <summary>Damages both enemies and players; the body of P_DamageMobj</summary>
    class procedure DamageMobj(ATarget, AInflictor, ASource: Pmobj_t; ADamage: integer); static;
    /// <summary>The highest health a player can be given by P_GiveBody</summary>
    class function MaxPlayerHealth(APlayer: Pplayer_t): integer; static;
    /// <summary>The game is in the compatibility mode: the dropped things do not fall</summary>
    class function NeedsCompatibility: boolean; static;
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
{$WRITEABLECONST ON}
    const
      p_maxhealth: integer = 200;
      p_soulspherehealth: integer = 100;
      p_megaspherehealth: integer = 200;
      p_medikithealth: integer = 25;
      p_stimpackhealth: integer = 10;
      p_bonushealth: integer = 1;
      p_maxarmor: integer = 200;
      p_greenarmorclass: integer = 1;
      p_bluearmorclass: integer = 2;
{$WRITEABLECONST OFF}
  public
    //==============================================================================
    //
    // P_GivePower
    //
    //==============================================================================
    /// <summary>
    ///   Grants a timed or permanent power to a player (targeter, shadow armor, iron feet, strength, map,
    ///   communicator); returns False if already owned.
    /// </summary>
    class function P_GivePower(APlayer: Pplayer_t; APower: integer): boolean; static;

    //==============================================================================
    //
    // P_GiveCard
    //
    //==============================================================================
    /// <summary>
    ///   Gives the player a key card and raises the bonus flash counter; returns False if the key was already owned.
    /// </summary>
    class function P_GiveCard(APlayer: Pplayer_t; ACard: card_t): boolean; static;

    //==============================================================================
    //
    // P_GiveAmmo
    //
    //==============================================================================
    /// <summary>
    ///   Adds ammo (in clip loads, 0 meaning half a clip, doubled on baby and nightmare) up to the maximum; returns
    ///   False if full or no ammo type.
    /// </summary>
    class function P_GiveAmmo(APlayer: Pplayer_t; AAmmo: ammotype_t; ANum: integer): boolean; static;

    //==============================================================================
    //
    // P_GiveWeapon
    //
    //==============================================================================
    /// <summary>
    ///   Gives a weapon with its sister weapon and some ammo, switches to it if better, and handles the net game rule
    ///   of leaving placed weapons; returns True if anything was gained.
    /// </summary>
    class function P_GiveWeapon(APlayer: Pplayer_t; AWeapon: weapontype_t; ADropped: boolean): boolean; static;

    //==============================================================================
    //
    // P_KillMobj
    //
    //==============================================================================
    /// <summary>
    ///   Kills a mobj: clears its shootable flags, credits kills and frags, drops a dead player's inventory in net
    ///   games and picks the death, gib or disintegration state.
    /// </summary>
    class procedure P_KillMobj(ASource: Pmobj_t; ATarget: Pmobj_t); static;
  end;


implementation

uses
  c_cmds,
  d_delphi,
  d_check,
  deh_main,
  info_h,
  info,
  hu_stuff,
  f_finale,
  m_fixed,
  d_items,
  g_game,
  p_friends,
  p_common,
  p_mobj,
  p_obituaries,
  p_pspr,
  DelphiDoom.Engine.World.PspriteRules,
  p_pspr_h,
  p_dialog,
  p_doors,
  p_floor,
  p_spec_h,
  p_spec,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_user,
  DelphiDoom.Engine.World.UserRules,
  ps_main, // JVAL: Script Events
  r_defs,
  r_main,
  udmf_spec,
  tables,
  p_inter,
  DelphiDoom.Engine.World.PickupGivers;

const
  BONUSADD = 6;

//==============================================================================
//
// GET STUFF
//
// P_GiveAmmo
// Num is the number of clip loads,
// not the individual count (0= 1/2 clip).
// Returns false if the ammo can't be picked up at all
//
//==============================================================================
class function TInterRoutines.P_GiveAmmo(APlayer: Pplayer_t; AAmmo: ammotype_t; ANum: integer): boolean;
var
  LOldammo: integer;
begin
  if AAmmo = am_noammo then
  begin
    result := false;
    exit;
  end;

  if (Ord(AAmmo) < 0) or (Ord(AAmmo) > Ord(NUMAMMO)) then
    I_Error('P_GiveAmmo(): bad type %d', [Ord(AAmmo)]);

  if APlayer.ammo[Ord(AAmmo)] = APlayer.maxammo[Ord(AAmmo)] then
  begin
    result := false;
    exit;
  end;

  if ANum <> 0 then
    ANum := ANum * clipammo[Ord(AAmmo)]
  else
    ANum := clipammo[Ord(AAmmo)] div 2;

  if (TGameSession.GameSkill = sk_baby) or (TGameSession.GameSkill = sk_nightmare) then
  begin
    // give double ammo in trainer mode,
    // you'll need in nightmare
    ANum := ANum * 2
  end;

  LOldammo := APlayer.ammo[Ord(AAmmo)];
  APlayer.ammo[Ord(AAmmo)] := APlayer.ammo[Ord(AAmmo)] + ANum;

  if APlayer.ammo[Ord(AAmmo)] > APlayer.maxammo[Ord(AAmmo)] then
    APlayer.ammo[Ord(AAmmo)] := APlayer.maxammo[Ord(AAmmo)];

  // If non zero ammo,
  // don't change up weapons,
  // player was lower on purpose.
  if LOldammo <> 0 then
  begin
    result := true;
    exit;
  end;

  // We were down to zero,
  // so select a new weapon.
  // Preferences are not user selectable.

  // villsa [STRIFE] ammo update
  // where's the check for grenades? - haleyjd: verified no switch to grenades
  //   haleyjd 10/03/10: don't change to electric bow when picking up poison
  //   arrows.
  if Ord(APlayer.readyweapon) = 0 then
  begin
    case AAmmo of
      am_bullets:
        begin
          if APlayer.weaponowned[Ord(wp_rifle)] then
            APlayer.pendingweapon := wp_rifle;
         end;

      am_elecbolts:
        begin
          if APlayer.weaponowned[Ord(wp_elecbow)] then
            APlayer.pendingweapon := wp_elecbow;
         end;

      am_cell:
        begin
          if APlayer.weaponowned[Ord(wp_mauler)] then
            APlayer.pendingweapon := wp_mauler;
        end;

      am_missiles:
        begin
          if APlayer.weaponowned[Ord(wp_missile)] then
            APlayer.pendingweapon := wp_missile;
        end;

    end;
  end;

  result := true;
end;

//==============================================================================
//
// P_GiveWeapon
// The weapon name may have a MF_DROPPED flag ored in.
//
// villsa [STRIFE] some stuff has been changed/moved around
//
//==============================================================================
class function TInterRoutines.P_GiveWeapon(APlayer: Pplayer_t; AWeapon: weapontype_t; ADropped: boolean): boolean;
var
  LGaveammo: boolean;
  LGaveweapon: boolean;
  LAmmo: ammotype_t;
begin
  // villsa [STRIFE] new code for giving alternate version
  // of the weapon to player
  if APlayer.weaponowned[Ord(AWeapon)] then
    LGaveweapon := false
  else
  begin
    LGaveweapon := true;
    APlayer.weaponowned[Ord(AWeapon)] := true;

    // Alternate "sister" weapons that you also get as a bonus:
    case AWeapon of
      wp_elecbow:
        APlayer.weaponowned[Ord(wp_poisonbow)] := true;

      wp_hegrenade:
        APlayer.weaponowned[Ord(wp_wpgrenade)] := true;

      wp_mauler:
        APlayer.weaponowned[Ord(wp_torpedo)] := true;
    end;

    // check for the standard weapons only
    if (Ord(AWeapon) > Ord(APlayer.readyweapon)) and (Ord(AWeapon) <= Ord(wp_sigil)) then
      APlayer.pendingweapon := AWeapon;
  end;

  LAmmo := TItemsState.weaponinfo[Ord(AWeapon)].ammo;
  if TGameSession.NetGame and (TGameSession.DeathMatch <> 2) and not ADropped then
  begin
  // leave placed weapons forever on net games
    if not LGaveweapon then
    begin
      result := false;
      exit;
    end;

    APlayer.bonuscount := APlayer.bonuscount + BONUSADD;
    APlayer.weaponowned[Ord(AWeapon)] := true;

    if TGameSession.DeathMatch <> 0 then
      P_GiveAmmo(APlayer, LAmmo, 5)
    else
      P_GiveAmmo(APlayer, LAmmo, 2);
    APlayer.pendingweapon := AWeapon;

    if (APlayer = @TGameSession.Players[TGameSession.ConsolePlayer]) then
      TSoundRoutines.S_StartSound(nil, Ord(sfx_wpnup));
    result := false;
    exit;
  end;

  if LAmmo <> am_noammo then
  begin
  // give one clip with a dropped weapon,
  // two clips with a found weapon
    if ADropped then
      LGaveammo := P_GiveAmmo(APlayer, LAmmo, 1)
    else
      LGaveammo := P_GiveAmmo(APlayer, LAmmo, 2);
  end
  else
    LGaveammo := false;

  result := LGaveweapon or LGaveammo;
end;

//==============================================================================
//
// P_GiveBody
// Returns false if the body isn't needed at all
//
// villsa [STRIFE] a lot of changes have been added for stamina
//
//==============================================================================
class function TInterGameRules.GiveBody(APlayer: Pplayer_t; ANum: integer): boolean;
var
  LMaxhealth: integer;
  LHealing: integer;
  LMo: Pmobj_t;
begin
  LMaxhealth := TInfoRoutines.mobjinfo[Ord(MT_PLAYER)].spawnhealth + APlayer.stamina;

  if ANum >= 0 then // haleyjd 20100923: fixed to give proper amount of health
  begin
    // any healing to do?
    if APlayer.health >= LMaxhealth then
    begin
      result := false;
      exit;
    end;

    // give, and cap to maxhealth
    APlayer.health := APlayer.health + ANum;
    if APlayer.health > LMaxhealth then // JVAL: Changed '>=' with '>'
      APlayer.health := LMaxhealth;

    // Set mo->health for consistency.
    // haleyjd 20110225: Seems Strife can call this on a NULL player->mo
    // when giving items to players that are not in the game...
    LMo := APlayer.mo;
    if Assigned(LMo) then
      LMo.health := APlayer.health;
  end
  else
  begin
    // [STRIFE] handle healing from the Front's medic
    // The amount the player's health will be set to scales up with stamina
    // increases.
    // Ex 1: On the wimpiest skill level, -100 is sent in. This restores
    //       full health no matter what your stamina.
    //       (100*100)/100 = 100
    //       (200*100)/100 = 200
    // Ex 2: On the most stringent skill levels, -50 is sent in. This will
    //       restore at most half of your health.
    //       (100*50)/100 = 50
    //       (200*50)/100 = 100
    LHealing := (-ANum * LMaxhealth) div TInfoRoutines.mobjinfo[Ord(MT_PLAYER)].spawnhealth;

    // This is also the "threshold" of healing. You need less health than
    // the amount that will be restored in order to get any benefit.
    // So on the easiest skill you will always be fully healed.
    // On the hardest skill you must have less than 50 health, and will
    // only recover to 50 (assuming base stamina stat)
    if APlayer.health >= LHealing then
    begin
      result := false;
      exit;
    end;

    // Set health. BUG: Oddly, mo->health is NOT set here...
    // JVAL: player.mo health will be restored in G_RiftPlayer
    APlayer.health := LHealing;
    // JVAL: 20171217
    if TGameRoutines.G_PlayingEngineVersion >= VERSION204 then
    begin
      LMo := APlayer.mo;
      if Assigned(LMo) then
        LMo.health := APlayer.health;
    end;
  end;

  result := true;
end;

//==============================================================================
//
// P_GiveCard
//
// [STRIFE] Modified to use larger bonuscount
//
//==============================================================================
class function TInterRoutines.P_GiveCard(APlayer: Pplayer_t; ACard: card_t): boolean;
begin
  if APlayer.cards[Ord(ACard)] then
  begin
    result := false;
    exit;
  end;

  APlayer.bonuscount := BONUSADD * 2;
  APlayer.cards[Ord(ACard)] := true;

  result := true;
end;

//==============================================================================
//
// P_GivePower
//
// [STRIFE] Modifications for new powerups
//
//==============================================================================
class function TInterRoutines.P_GivePower(APlayer: Pplayer_t; APower: integer): boolean;
begin
  // haleyjd 09/14/10: [STRIFE] moved to top, exception for Shadow Armor
  if (APlayer.powers[APower] <> 0) and (APower <> Ord(pw_invisibility)) then
  begin
    result := false;  // already got it
    exit;
  end;

  // if giving pw_invisibility and player already has MVIS, no can do.
  if (APower = Ord(pw_invisibility)) and (APlayer.mo.flags and MF_MVIS <> 0) then
  begin
    result := false;
    exit;
  end;

  result := true;
  // villsa [STRIFE]
  if APower = Ord(pw_targeter) then
  begin
    APlayer.powers[APower] := TARGTICS;
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_targcenter), S_TRGT_00); // 10
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_targleft),   S_TRGT_01); // 11
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_targright),  S_TRGT_02); // 12

    APlayer.psprites[Ord(ps_targcenter)].sx := (160 * FRACUNIT);
    APlayer.psprites[Ord(ps_targleft)  ].sy := (100 * FRACUNIT);
    APlayer.psprites[Ord(ps_targcenter)].sy := (100 * FRACUNIT);
    APlayer.psprites[Ord(ps_targright) ].sy := (100 * FRACUNIT);
    exit;
  end;

  if APower = Ord(pw_invisibility) then
  begin
    // if player already had this power...
    if APlayer.powers[APower] <> 0 then
    begin
      // remove SHADOW, give MVIS.
      APlayer.mo.flags := APlayer.mo.flags and not MF_SHADOW;
      APlayer.mo.flags := APlayer.mo.flags or MF_MVIS;
    end
    else // give SHADOW
      APlayer.mo.flags := APlayer.mo.flags or MF_SHADOW;

    // set tics if giving shadow, or renew them if MVIS.
    APlayer.powers[APower] := INVISTICS;

    exit;
  end;

  if APower = Ord(pw_ironfeet) then
  begin
    APlayer.powers[APower] := IRONTICS;
    exit;
  end;

  if APower = Ord(pw_strength) then
  begin
    TInteractionRoutines.P_GiveBody(APlayer, 100);
    APlayer.powers[APower] := 1;
    exit;
  end;

  // villsa [STRIFE]
  if APower = Ord(pw_allmap) then
  begin
    // remember in mapstate
    if TGameSession.GameMap < 40 then
      APlayer.mapstate[TGameSession.GameMap] := true;

    APlayer.powers[APower] := 1;
    exit;
  end;

  // villsa [STRIFE]
  if APower = Ord(pw_communicator) then
  begin
    APlayer.powers[APower] := 1;
    exit;
  end;

  // default behavior:
  APlayer.powers[APower] := 1;
end;

//==============================================================================
//
// P_TouchSpecialThing
//
//==============================================================================
class procedure TInterGameRules.TouchSpecialThing(ASpecial: Pmobj_t; AToucher: Pmobj_t);
var
  LPlayer: Pplayer_t;
  LI: integer;
  LDelta: fixed_t;
  LSound: integer;
  LPickupmsg: string;
begin
  LDelta := ASpecial.z - AToucher.z;

  if (LDelta > AToucher.height) or (LDelta < - 8 * FRACUNIT) then
  // out of reach
    exit;

  LSound := Ord(sfx_itemup);
  LPlayer := AToucher.player;

  // Dead thing touching.
  // Can happen with a sliding player corpse.
  if AToucher.health <= 0 then
    exit;

  // villsa [STRIFE] damage toucher if special is spectral
  // haleyjd 09/21/10: corrected to test for SPECTRE thingtypes specifically
  if (ASpecial._type = Ord(MT_SPECTRE_A)) or
     (ASpecial._type = Ord(MT_SPECTRE_B)) or
     (ASpecial._type = Ord(MT_SPECTRE_C)) or
     (ASpecial._type = Ord(MT_SPECTRE_D)) or
     (ASpecial._type = Ord(MT_SPECTRE_E)) or
     (ASpecial._type = Ord(MT_ENTITY)) or
     (ASpecial._type = Ord(MT_SUBENTITY)) then
  begin
    TInteractionRoutines.P_DamageMobj(AToucher, nil, nil, 5);
    exit;
  end;

  // villsa [STRIFE]
  LPickupmsg := '';

  // Identify by sprite.
  // villsa [STRIFE] new items
  case ASpecial.sprite of
    // bullets
    Ord(SPR_BLIT): // haleyjd: fixed missing MF_DROPPED check
      begin
        if not TInterRoutines.P_GiveAmmo(LPlayer, am_bullets, TDelphiRoutines.intval(ASpecial.flags and MF_DROPPED = 0)) then
          exit;
      end;

    // box of bullets
    Ord(SPR_BBOX):
      begin
        if not TInterRoutines.P_GiveAmmo(LPlayer, am_bullets, 5) then
          exit;
      end;

    // missile
    Ord(SPR_MSSL):
      begin
        if not TInterRoutines.P_GiveAmmo(LPlayer, am_missiles, 1) then
          exit;
      end;

    // box of missiles
    Ord(SPR_ROKT):
      begin
        if not TInterRoutines.P_GiveAmmo(LPlayer, am_missiles, 5) then
          exit;
      end;

    // battery
    Ord(SPR_BRY1):
      begin
        if not TInterRoutines.P_GiveAmmo(LPlayer, am_cell, 1) then
          exit;
      end;

    // cell pack
    Ord(SPR_CPAC):
      begin
        if not TInterRoutines.P_GiveAmmo(LPlayer, am_cell, 5) then
          exit;
      end;

    // poison bolts
    Ord(SPR_PQRL):
      begin
        if not TInterRoutines.P_GiveAmmo(LPlayer, am_poisonbolts, 5) then
          exit;
      end;

    // electric bolts
    Ord(SPR_XQRL):
      begin
        if not TInterRoutines.P_GiveAmmo(LPlayer, am_elecbolts, 5) then
          exit;
      end;

    // he grenades
    Ord(SPR_GRN1):
      begin
        if not TInterRoutines.P_GiveAmmo(LPlayer, am_hegrenades, 1) then
          exit;
      end;

    // wp grenades
    Ord(SPR_GRN2):
      begin
        if not TInterRoutines.P_GiveAmmo(LPlayer, am_wpgrenades, 1) then
          exit;
      end;

    // rifle
    Ord(SPR_RIFL):
      begin
        if not TInterRoutines.P_GiveWeapon(LPlayer, wp_rifle, ASpecial.flags and MF_DROPPED <> 0) then
          exit;
        LSound := Ord(sfx_wpnup); // haleyjd: SHK-CHK!
      end;

    // flame thrower
    Ord(SPR_FLAM):
      begin
        if not TInterRoutines.P_GiveWeapon(LPlayer, wp_flame, false) then
          exit;
        // haleyjd: gives extra ammo.
        TInterRoutines.P_GiveAmmo(LPlayer, am_cell, 3);
        LSound := Ord(sfx_wpnup); // haleyjd: SHK-CHK!
      end;

    // missile launcher
    Ord(SPR_MMSL):
      begin
        if TInterRoutines.P_GiveWeapon(LPlayer, wp_missile, false) then
          exit;
        LSound := Ord(sfx_wpnup); // haleyjd: SHK-CHK!
      end;

    // grenade launcher
    Ord(SPR_GRND):
      begin
        if TInterRoutines.P_GiveWeapon(LPlayer, wp_hegrenade, ASpecial.flags and MF_DROPPED <> 0) then
          exit;
        LSound := Ord(sfx_wpnup); // haleyjd: SHK-CHK!
      end;

    // mauler
    Ord(SPR_TRPD):
      begin
        if not TInterRoutines.P_GiveWeapon(LPlayer, wp_mauler, false) then
          exit;
        LSound := Ord(sfx_wpnup); // haleyjd: SHK-CHK!
      end;

    // electric bolt crossbow
    Ord(SPR_CBOW):
      begin
        if not TInterRoutines.P_GiveWeapon(LPlayer, wp_elecbow, ASpecial.flags and MF_DROPPED <> 0) then
          exit;
        LSound := Ord(sfx_wpnup); // haleyjd: SHK-CHK!
      end;

    // haleyjd 09/21/10: missed case: THE SIGIL!
    Ord(SPR_SIGL):
      begin
        if not TInterRoutines.P_GiveWeapon(LPlayer, wp_sigil, ASpecial.flags and MF_DROPPED <> 0) then
        begin
          LPlayer.sigiltype := ASpecial.frame;
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          exit;
        end;

        if TGameSession.NetGame then
          LPlayer.sigiltype := 4;

        LPlayer.pendingweapon := wp_sigil;
        LPlayer.st_update := true;
        if TGameSession.DeathMatch <> 0 then
        begin
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          exit;
        end;
        LSound := Ord(sfx_wpnup);
      end;

    // backpack
    Ord(SPR_BKPK):
      begin
        if not LPlayer.backpack then
        begin
          for LI := 0 to Ord(NUMAMMO) - 1 do
            LPlayer.maxammo[LI] := LPlayer.maxammo[LI] * 2;
          LPlayer.backpack := true;
        end;
        for LI := 0 to Ord(NUMAMMO) - 1 do
          TInterRoutines.P_GiveAmmo(LPlayer, ammotype_t(LI), 1);
      end;

    // 1 Gold
    Ord(SPR_COIN):
      begin
        TDialogRoutines.P_GiveInventoryItem(LPlayer, Ord(SPR_COIN), MT_MONY_1);
      end;

    // 10 Gold
    Ord(SPR_CRED):
      begin
        for LI := 0 to 9 do
          TDialogRoutines.P_GiveInventoryItem(LPlayer, Ord(SPR_COIN), MT_MONY_1);
      end;

    // 25 Gold
    Ord(SPR_SACK):
      begin
        // haleyjd 09/21/10: missed code: if a SPR_SACK object has negative
        // health, it will give that much gold - STRIFE-TODO: verify
        if ASpecial.health < 0 then
        begin
          for LI := 1 to -ASpecial.health do
            TDialogRoutines.P_GiveInventoryItem(LPlayer, Ord(SPR_COIN), MT_MONY_1);
        end
        else
        begin
          for LI := 0 to 24 do
            TDialogRoutines.P_GiveInventoryItem(LPlayer, Ord(SPR_COIN), MT_MONY_1);
        end;
      end;

    // 50 Gold
    Ord(SPR_CHST):
      begin
        for LI := 0 to 49 do
          TDialogRoutines.P_GiveInventoryItem(LPlayer, Ord(SPR_COIN), MT_MONY_1);
      end;

    // Leather Armor
    Ord(SPR_ARM1):
      begin
        if not P_GiveArmor(LPlayer, -2) then
          if not TDialogRoutines.P_GiveInventoryItem(LPlayer, ASpecial.sprite, mobjtype_t(ASpecial._type)) then
            LPickupmsg := '!';
      end;

    // Metal Armor
    Ord(SPR_ARM2):
      begin
        if not P_GiveArmor(LPlayer, -1) then
          if not TDialogRoutines.P_GiveInventoryItem(LPlayer, ASpecial.sprite, mobjtype_t(ASpecial._type)) then
            LPickupmsg := '!';
      end;

    // All-map powerup
    Ord(SPR_PMAP):
      begin
        if not TInterRoutines.P_GivePower(LPlayer, Ord(pw_allmap)) then
          exit;
        LSound := Ord(sfx_yeah);
      end;

    // The Comm Unit - because you need Blackbird whining in your ear the
    // whole time and telling you how lost she is :P
    Ord(SPR_COMM):
      begin
        if not TInterRoutines.P_GivePower(LPlayer, Ord(pw_communicator)) then
          exit;
        LSound := Ord(sfx_yeah);
      end;

    // haleyjd 09/21/10: missed case - Shadow Armor; though, I do not know why
    // this has a case distinct from generic inventory items... Maybe it started
    // out as an auto-use-if-possible item much like regular armor...
    Ord(SPR_SHD1):
      begin
        if not TDialogRoutines.P_GiveInventoryItem(LPlayer, Ord(SPR_SHD1), mobjtype_t(ASpecial._type)) then
          LPickupmsg := '!';
      end;

    // villsa [STRIFE] check default items
    //Ord(SPR_TOKN):
    else
      begin
        if (ASpecial._type >= Ord(MT_KEY_BASE)) and (ASpecial._type <= Ord(MT_NEWKEY5)) then
        begin
          // haleyjd 09/21/10: Strife player still picks up keys that
          // he has already found. (break, not return)
          TInterRoutines.P_GiveCard(LPlayer, card_t(ASpecial._type - Ord(MT_KEY_BASE)));
        end
        else
        begin
          if not TDialogRoutines.P_GiveInventoryItem(LPlayer, ASpecial.sprite, mobjtype_t(ASpecial._type)) then
            LPickupmsg := '!';
        end;
      end;
  end;

  // villsa [STRIFE] set message
  if LPickupmsg = '' then
  begin
    if ASpecial.info.name2 <> '' then
      LPickupmsg := 'You picked up the ' + ASpecial.info.name2 + '.'
    else
      LPickupmsg := 'You picked up the item.';
  end
  // use the first character to indicate that the player is full on items
  else if LPickupmsg = '!' then
  begin
    LPlayer._message := 'You cannot hold any more.';
    exit;
  end;

  if ASpecial.flags and MF_GIVEQUEST <> 0 then
  begin
    // [STRIFE]: Award quest flag based on the thing's speed. Quest 8 was
    // apparently at some point given by the Broken Power Coupling, which is
    // why they don't want to award it if you have Quest 6 (which is
    // acquired by destroying the Front's working power coupling). BUT, the
    // broken coupling object's speed is NOT 8... it is 512*FRACUNIT. For
    // strict portability beyond the x86, we need to AND the operand by 31.
    if (ASpecial.info.speed <> 8) or (LPlayer.questflags and QF_QUEST6 = 0) then
      LPlayer.questflags := LPlayer.questflags or TDelphiRoutines._SHLW(1, (ASpecial.info.speed - 1) and 31);
  end;

  if ASpecial.special <> 0 then
  begin
    TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
    ASpecial.special := 0;
  end;

  TMobjBaseRoutines.P_RemoveMobj(ASpecial);
  LPlayer.bonuscount := LPlayer.bonuscount + BONUSADD;
  LPlayer._message := ShortString(LPickupmsg);
  if LPlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
    TSoundRoutines.S_StartSound(nil, LSound);
end;

//==============================================================================
// P_KillMobj
//
// KillMobj
//
//==============================================================================
class procedure TInterRoutines.P_KillMobj(ASource: Pmobj_t; ATarget: Pmobj_t);
var
  LItem: integer;
  LGibhealth: integer;
  LPlrkilledmsg: string;
  LAmount, LR: integer;
  LMo, LLoot: Pmobj_t;
  LJunk: line_t;
  LP: Pplayer_t;
  LI: integer;
  LZpos: integer;
begin
  ATarget.flags := ATarget.flags and not (MF_SHOOTABLE or MF_FLOAT or MF_BOUNCE);
  if ATarget.flags3_ex and MF3_EX_SETGRAVITYONDEATH <> 0 then
    ATarget.flags := ATarget.flags and not MF_NOGRAVITY;

  ATarget.flags3_ex := ATarget.flags3_ex and not MF3_EX_BOUNCE;

  ATarget.flags := ATarget.flags or (MF_CORPSE or MF_DROPOFF);
  ATarget.height := FRACUNIT;  // villsa [STRIFE] set to fracunit instead of >>= 2

  TUdmfSpecRoutines.P_ExecuteActorSpecial(ATarget.special, @ATarget.args, ATarget);

  if (Assigned(ASource)) and (Assigned(ASource.player)) then
  begin
    // count for intermission
    LP := ASource.player;
    if ATarget.flags and MF_COUNTKILL <> 0 then
      LP.killcount := LP.killcount + 1;

    if Assigned(ATarget.player) then
    begin
      LP.frags[TDelphiRoutines.pDiff(ATarget.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] :=
        LP.frags[TDelphiRoutines.pDiff(ATarget.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] + 1;
      if TGameSession.NetGame then
      begin
        TDelphiRoutines.sprintf(LPlrkilledmsg, TDehMainRoutines.DEH_GetString('%s killed %s'),
          [THudRoutines.player_names[LP.allegiance], THudRoutines.player_names[Pplayer_t(ATarget.player).allegiance]]);
        TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(LPlrkilledmsg);
      end;
    end;
  end
  else if not TGameSession.NetGame and (ATarget.flags and MF_COUNTKILL <> 0) then
  begin
    // count all monster deaths,
    // even those caused by other monsters
    TGameSession.Players[0].killcount := TGameSession.Players[0].killcount + 1;
  end;

  LP := ATarget.player;
  if Assigned(LP) then
  begin
    // count environment kills against you
    if not Assigned(ASource) then
      LP.frags[TDelphiRoutines.pDiff(ATarget.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] :=
        LP.frags[TDelphiRoutines.pDiff(ATarget.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] + 1;

    if (TGameSession.GameMap = 29) and not TGameSession.NetGame then
    begin
      // haleyjd 09/13/10: [STRIFE] Give player the bad ending.
      TFinaleRoutines.F_StartFinale();
      exit;
    end;

    // villsa [STRIFE] spit out inventory items when killed
    if TGameSession.NetGame then
    begin
      while true do
      begin
        if LP.inventory[0].amount <= 0 then
          break;

        LItem := LP.inventory[0]._type;
        if LItem = Ord(MT_MONY_1) then
        begin
          LLoot := TMobjBaseRoutines.P_SpawnMobj(ATarget.x, ATarget.y, ATarget.z + (24 * FRACUNIT), Ord(MT_MONY_25));

          // [STRIFE] TODO - what the hell is it doing here?
          LLoot.health := -LP.inventory[0].amount;
          LAmount := LP.inventory[0].amount;
        end
        else
        begin
          LLoot := TMobjBaseRoutines.P_SpawnMobj(ATarget.x, ATarget.y, ATarget.z + (24 * FRACUNIT), LItem);
          LAmount := 1;
        end;

        TUserRoutines.P_RemoveInventoryItem(LP, 0, LAmount);
        LR := TEngineRandomRoutines.P_Random;
        LLoot.momx := LLoot.momx + ((LR and 7) - (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT;
        LLoot.momy := LLoot.momy + ((TEngineRandomRoutines.P_Random and 7) + 1) * FRACUNIT;
        LLoot.flags := LLoot.flags or MF_DROPPED;
      end;
    end;

    ATarget.flags := ATarget.flags and not MF_SOLID;
    LP.playerstate := PST_DEAD;
    LP.mo.momz := 5 * FRACUNIT;  // [STRIFE]: small hop!

    // JVAL
    // Save the attacker coordinates
    if Assigned(LP.attacker) then
    begin
      LP.attackerx := LP.attacker.x;
      LP.attackery := LP.attacker.y;
    end;

    TPspriteRoutines.P_DropWeapon(LP);

    if (LP = @TGameSession.Players[TGameSession.ConsolePlayer]) and (TAutomapRoutines.amstate = am_only) then
    begin
      // don't die in auto map,
      // switch view prior to dying
      TAutomapRoutines.amstate := am_inactive;
      TAutomapRoutines.AM_Stop;
    end;

  end;

  // villsa [STRIFE] some modifications to setting states
  if ATarget.state <> @TInfoRoutines.states[Ord(S_BURN_23)] then
  begin
    if ATarget.health = -6666 then
      TMobjBaseRoutines.P_SetMobjState(ATarget, S_DISR_00)  // 373
    else
    begin
      LGibhealth := ATarget.info.gibhealth;
      if LGibhealth >= 0 then
        LGibhealth := -ATarget.info.spawnhealth;

      if (ATarget.health < LGibhealth) and (ATarget.info.xdeathstate <> 0) then
        TMobjBaseRoutines.P_SetMobjState(ATarget, statenum_t(ATarget.info.xdeathstate))
      else
        TMobjBaseRoutines.P_SetMobjState(ATarget, statenum_t(ATarget.info.deathstate));
    end;
  end;
  if Assigned(ATarget.player) then    // JVAL: Script Events
    TScriptMainRoutines.PS_EventPlayerDied(TDelphiRoutines.pDiff(@TGameSession.Players[0], ATarget.player, SizeOf(player_t)), ASource);
  TScriptMainRoutines.PS_EventActorDied(ATarget, ASource); // JVAL: Script Events

  // Drop stuff.
  // This determines the kind of object spawned
  // during the death frame of a thing.
  // villsa [STRIFE] get item from dialog target
// JVAL: Check if dropitem is set to drop a custom item.
  if ATarget.flags2_ex and MF2_EX_CUSTOMDROPITEM <> 0 then
  begin
    LItem := ATarget.dropitem;

// JVAL: 20200301 - Fix P_SpawnDroppedMobj() bug
    if LItem <= 0 then
      Exit;
  end
  else
  begin
    LItem := TDialogRoutines.P_DialogFind(mobjtype_t(ATarget._type), ATarget.miscdata).dropitem;

    // JVAL: Check if dropitem is set, to drop a custom item.
    if LItem = 0 then
      if ATarget.info.dropitem > 0 then
        LItem := ATarget.info.dropitem;

    if LItem = 0 then
    begin
      // villsa [STRIFE] drop default items
      case ATarget._type of
        Ord(MT_GUARD5):
          begin
            if TWadCheckRoutines.teaser = 1 then
              LItem := Ord(MT_KEY_TRAVEL);
          end;
        Ord(MT_ORACLE):
          begin
            LItem := Ord(MT_MEAT);
          end;

        Ord(MT_PROGRAMMER):
          begin
            LItem := Ord(MT_SIGIL_A);
          end;

        Ord(MT_PRIEST):
          begin
            LItem := Ord(MT_JUNK);
          end;

        Ord(MT_BISHOP):
          begin
            LItem := Ord(MT_AMINIBOX);
          end;

        Ord(MT_PGUARD),
        Ord(MT_CRUSADER):
          begin
            LItem := Ord(MT_ACELL);
          end;

        Ord(MT_RLEADER):
          begin
            LItem := Ord(MT_AAMMOBOX);
          end;

        Ord(MT_GUARD1),
        Ord(MT_REBEL1),
        Ord(MT_SHADOWGUARD):
          begin
            LItem := Ord(MT_ACLIP);
          end;

        Ord(MT_SPECTRE_B):
          begin
            LItem := Ord(MT_SIGIL_B);
          end;

        Ord(MT_SPECTRE_C):
          begin
            LItem := Ord(MT_SIGIL_C);
          end;

        Ord(MT_SPECTRE_D):
          begin
            LItem := Ord(MT_SIGIL_D);
          end;

        Ord(MT_SPECTRE_E):
          begin
            LItem := Ord(MT_SIGIL_E);
          end;

        Ord(MT_COUPLING):
          begin
            LJunk.tag := 225;
            TDoorRoutines.EV_DoDoor(@LJunk, vld_close);

            LJunk.tag := 44;
            TFloorRoutines.EV_DoFloor(@LJunk, lowerFloor);

            TDialogRoutines.P_GiveVoiceObjective('VOC13', 'LOG13', 0);

            LItem := Ord(MT_COUPLING_BROKEN);
            TGameSession.Players[0].questflags := TGameSession.Players[0].questflags or TDelphiRoutines._SHLW(1, TInfoRoutines.mobjinfo[Ord(MT_COUPLING)].speed - 1);
          end;

        else
          exit;

      end;
    end;
  end;

  // handle special case for scripted target's dropped item
  case LItem of
    Ord(MT_TOKEN_SHOPCLOSE):
      begin
        LJunk.tag := 222;
        TDoorRoutines.EV_DoDoor(@LJunk, vld_close);
        TEnemyBaseRoutines.P_NoiseAlert(TGameSession.Players[0].mo, TGameSession.Players[0].mo);

        if TGameSession.DeathMatch <> 0 then
        begin
          LPlrkilledmsg := TDehMainRoutines.DEH_GetString('You''re dead!  You set off the alarm.');
          TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(LPlrkilledmsg);
        end;

        exit;
      end;

    Ord(MT_TOKEN_PRISON_PASS):
      begin
        LJunk.tag := 223;
        TDoorRoutines.EV_DoDoor(@LJunk, vld_open);
        exit;
      end;

    Ord(MT_TOKEN_DOOR3):
      begin
        LJunk.tag := 224;
        TDoorRoutines.EV_DoDoor(@LJunk, vld_open);
        exit;
      end;

    Ord(MT_SIGIL_A),
    Ord(MT_SIGIL_B),
    Ord(MT_SIGIL_C),
    Ord(MT_SIGIL_D),
    Ord(MT_SIGIL_E):
      begin
        for LI := 0 to MAXPLAYERS - 1 do
        begin
          if not P_GiveWeapon(@TGameSession.Players[LI], wp_sigil, false) then
          begin
            inc(TGameSession.Players[LI].sigiltype);
            if TGameSession.Players[LI].sigiltype > 4 then
              TGameSession.Players[LI].sigiltype := 4;
          end;

          // haleyjd 20110225: fixed these two assignments which Watcom munged
          // up in the assembly by pre-incrementing the pointer into players[]
          TGameSession.Players[LI].st_update := true;
          TGameSession.Players[LI].pendingweapon := wp_sigil;
        end;
        exit;
      end;

    Ord(MT_TOKEN_ALARM):
      begin
        TEnemyBaseRoutines.P_NoiseAlert(TGameSession.Players[0].mo, TGameSession.Players[0].mo);

        if TGameSession.DeathMatch <> 0 then
        begin
          LPlrkilledmsg := TDehMainRoutines.DEH_GetString('You Fool!  You''ve set off the alarm');
          TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(LPlrkilledmsg);
          exit;
        end;
      end;

  end;

  // villsa [STRIFE] toss out item
  if (TGameSession.DeathMatch = 0) or (TInfoRoutines.mobjinfo[LItem].flags and MF_NOTDMATCH = 0) then
  begin
    if ATarget.flags4_ex and MF4_EX_ABSOLUTEDROPITEMPOS <> 0 then
      LZpos := ATarget.z
    else
      LZpos := ATarget.z + 24 * FRACUNIT;

    LMo := TMobjBaseRoutines.P_SpawnMobj(ATarget.x, ATarget.y, LZpos, LItem);
    LR := TEngineRandomRoutines.P_Random;
    LMo.momx := LMo.momx + ((LR and 7) - (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT;
    LR := TEngineRandomRoutines.P_Random;
    LMo.momy := LMo.momy + ((LR and 7) - (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT;
    LMo.flags := LMo.flags or (MF_SPECIAL or MF_DROPPED);   // special versions of items
  end;
end;

//==============================================================================
//
// P_DamageMobj
// Damages both enemies and players
// "inflictor" is the thing that caused the damage
//  creature or missile, can be NULL (slime, etc)
// "source" is the thing to target after taking damage
//  creature or NULL
// Source and inflictor are the same for melee attacks.
// Source can be NULL for slime, barrel explosions
// and other environmental stuff.
//
// [STRIFE] Extensive changes for spectrals, fire damage, disintegration, and
//  a plethora of mobjtype-specific hacks.
//
//==============================================================================
class procedure TInterGameRules.DamageMobj(ATarget, AInflictor, ASource: Pmobj_t; ADamage: integer);
var
  LAng: angle_t;
  LSaved: integer;
  LTp, LPlayer: Pplayer_t;
  LThrust: fixed_t;
  LMass: integer;
  LIgnore: boolean;
begin
  if ATarget.flags and MF_SHOOTABLE = 0 then
  begin
  // 19/9/2009 JVAL: Display a warning message for debugging
    I_DevWarning('P_DamageMobj(): Trying to damage unshootable mobj "%s"'#13#10, [ATarget.info.name]);
//    target.tics := -1;
    exit; // shouldn't happen...
  end;

  // JVAL: Invulnerable monsters
  if ATarget.flags_ex and MF_EX_INVULNERABLE <> 0 then
    exit;

  if ATarget.flags2_ex and MF2_EX_NODAMAGE <> 0 then
    exit;

  if ATarget.health <= 0 then
    exit;

  if not TInteractionRoutines.P_DamageFlagFilter(ATarget, AInflictor, ADamage) then
    exit;

  LPlayer := ATarget.player;
  if (Assigned(LPlayer)) and (TGameSession.GameSkill = sk_baby) then
    ADamage := ADamage div 2; // take half damage in trainer mode

  if (Assigned(AInflictor)) and (ATarget.flags_ex and MF_EX_FIRERESIST <> 0) then
  begin
    if ADamage > 1 then
      ADamage := ADamage div 2;
  end;

  // Some close combat weapons should not
  // inflict thrust and push the victim out of reach,
  // thus kick away unless using the chainsaw.
  if (Assigned(AInflictor)) and (ATarget.flags and MF_NOCLIP = 0) and
    ((not Assigned(ASource)) or (not Assigned(ASource.player)) or (Pplayer_t(ASource.player).readyweapon <> wp_flame)) then
  begin
    LAng := TRendererMain.R_PointToAngle2(AInflictor.x, AInflictor.y, ATarget.x, ATarget.y);

    LMass := ATarget.mass;
    if LMass = 0 then
    begin
      I_DevWarning('P_DamageMobj(): Target (%s) mass is zero'#13#10, [ATarget.info.name]);
      LThrust := 0;
    end
    else
      LThrust := (ADamage * $2000 * 100) div LMass;

    // make fall forwards sometimes
    if (ADamage < 40) and (ADamage > ATarget.health) and
       (ATarget.z - AInflictor.z > 64 * FRACUNIT) and (TEngineRandomRoutines.P_Random and 1 <> 0) then
    begin
      LAng := LAng + ANG180;
      LThrust := LThrust * 4;
    end;

{$IFDEF FPC}
    LAng := TDelphiRoutines._SHRW(LAng, ANGLETOFINESHIFT);
{$ELSE}
    LAng := LAng shr ANGLETOFINESHIFT;
{$ENDIF}
    ATarget.momx := ATarget.momx + TEngineFixedRoutines.FixedMul(LThrust, TEngineTableRoutines.finecosine[LAng]);
    ATarget.momy := ATarget.momy + TEngineFixedRoutines.FixedMul(LThrust, TEngineTableRoutines.finesine[LAng]);
  end;

  // player specific
  if Assigned(LPlayer) then
  begin
    // end of game hell hack
    if (Psubsector_t(ATarget.subsector).sector.special = 11) and (ADamage >= ATarget.health) then
      ADamage := ATarget.health - 1;

    // Below certain threshold,
    // ignore damage in GOD mode
    // villsa [STRIFE] removed pw_invulnerability check
    if (ADamage < 1000) and
       (LPlayer.cheats and CF_GODMODE <> 0) then
      exit;

      // villsa [STRIFE] flame attacks don't damage player if wearing envirosuit
      if (LPlayer.powers[Ord(pw_ironfeet)] <> 0) and (Assigned(AInflictor)) then
      begin
        if (AInflictor._type = Ord(MT_SFIREBALL)) or
           (AInflictor._type = Ord(MT_C_FLAME)) or
           (AInflictor._type = Ord(MT_PFLAME)) then
          ADamage := 0;
      end;

    if LPlayer.armortype <> 0 then
    begin
      if LPlayer.armortype = 1 then
        LSaved := ADamage div 3
      else
        LSaved := ADamage div 2;

      if LPlayer.armorpoints <= LSaved then
      begin
        // armor is used up
        LSaved := LPlayer.armorpoints;
        LPlayer.armortype := 0;

        // villsa [STRIFE]
        TUserRoutines.P_UseInventoryItem(LPlayer, Ord(SPR_ARM1));
        TUserRoutines.P_UseInventoryItem(LPlayer, Ord(SPR_ARM2));
      end;
      LPlayer.armorpoints := LPlayer.armorpoints - LSaved;
      ADamage := ADamage - LSaved;
    end;
    LPlayer.health := LPlayer.health - ADamage;  // mirror mobj health here for Dave

    LPlayer.attacker := ASource;
    LPlayer.damagecount := LPlayer.damagecount + ADamage;  // add damage after armor / invuln

    if LPlayer.damagecount > 100 then
      LPlayer.damagecount := 100;  // teleport stomp does 10k points...

    LPlayer.hardbreathtics := LPlayer.damagecount * 10;
  end;

  // do the damage
  ATarget.health := ATarget.health - ADamage;

  // villsa [STRIFE] auto use medkits
  if Assigned(LPlayer) then
    if LPlayer.health < 50 then
      if (TGameSession.DeathMatch <> 0) or (LPlayer.cheats and CF_AUTOHEALTH <> 0) then
      begin
        while (LPlayer.health < 50) and (TUserRoutines.P_UseInventoryItem(LPlayer, Ord(SPR_MDKT))) do
        begin
        end;
        while (LPlayer.health < 50) and (TUserRoutines.P_UseInventoryItem(LPlayer, Ord(SPR_STMP))) do
        begin
        end;
      end;

  if ATarget.health <= 0 then
  begin
    // villsa [STRIFE] grenades hurt... OUCH
    if (Assigned(AInflictor)) and (AInflictor._type = Ord(MT_HEGRENADE)) then
      ATarget.health := -ATarget.info.spawnhealth
    else if ATarget.flags and MF_NOBLOOD = 0 then
    begin
      // villsa [STRIFE] disintegration death
      if Assigned(AInflictor) then
        if (AInflictor._type = Ord(MT_STRIFEPUFF3)) or
           (AInflictor._type = Ord(MT_L_LASER)) or
           (AInflictor._type = Ord(MT_TORPEDO)) or
           (AInflictor._type = Ord(MT_TORPEDOSPREAD)) then
        begin
          TSoundRoutines.S_StartSound(ATarget, Ord(sfx_dsrptr));
          ATarget.health := -6666;
        end;
    end;

    // villsa [STRIFE] flame death stuff
    if (ATarget.flags and MF_NOBLOOD = 0) and
       (Assigned(AInflictor)) and (
                (AInflictor._type = Ord(MT_SFIREBALL)) or
                (AInflictor._type = Ord(MT_C_FLAME)) or
                (AInflictor._type = Ord(MT_PFLAME)) ) then
    begin
      ATarget.flags := ATarget.flags and not (MF_SHOOTABLE or MF_FLOAT or MF_SHADOW or MF_MVIS);
      LTp := ATarget.player;
      if Assigned(LTp) then
      begin
        LTp.cheats := LTp.cheats or CF_ONFIRE;
        LTp.powers[Ord(pw_communicator)] := 0;
        LTp.readyweapon := wp_fist;
        TPspriteRoutines.P_SetPsprite(LTp, Ord(ps_weapon), S_WAVE_00); // 02
        TPspriteRoutines.P_SetPsprite(LTp, Ord(ps_flash), S_NULL);
      end;

      TMobjBaseRoutines.P_SetMobjState(ATarget, S_BURN_00);  // 349
      TSoundRoutines.S_StartSound(ATarget, Ord(sfx_burnme));

      exit;
    end;

    TInterRoutines.P_KillMobj(ASource, ATarget);
    TObituaryRoutines.P_Obituary(ATarget, AInflictor, ASource);
    exit;
  end;

  // villsa [STRIFE] set crash state
  if (ATarget.health <= 6) and (ATarget.info.crashstate <> 0) then
  begin
    TMobjBaseRoutines.P_SetMobjState(ATarget, statenum_t(ATarget.info.crashstate));
    exit;
  end;

  if ADamage <> 0 then
    if TEngineRandomRoutines.P_Random < ATarget.painchance then
    begin
      ATarget.flags := ATarget.flags or MF_JUSTHIT; // fight back!
      TMobjBaseRoutines.P_SetMobjState(ATarget, statenum_t(ATarget.info.painstate));
    end;

  ATarget.reactiontime := 0; // we're awake now...

  if Assigned(ASource) then
    if (ATarget._type <> Ord(MT_PROGRAMMER)) and
       ((ATarget.threshold = 0) or (ATarget.flags4_ex and MF4_EX_NOTHRESHOLD <> 0)) and
       (ASource <> ATarget) and
       (ASource.flags4_ex and MF4_EX_DMGIGNORED = 0) and
       ((ASource.flags and MF_ALLY) <> (ATarget.flags and MF_ALLY)) then
    begin
      // if not intent on another player,
      // chase after this one
      if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
        LIgnore := TFriendRoutines.P_BothFriends(ATarget, ASource) or TCommonFriendActions.P_InfightingImmune(ATarget, ASource)
      else
        LIgnore := false;

      if (ATarget.flags2_ex and MF2_EX_DONTINFIGHTMONSTERS = 0) and not LIgnore then
      begin
        ATarget.target := ASource;
        ATarget.threshold := BASETHRESHOLD;
        if (ATarget.state = @TInfoRoutines.states[ATarget.info.spawnstate]) and
           (ATarget.info.seestate <> Ord(S_NULL)) then
          TMobjBaseRoutines.P_SetMobjState(ATarget, statenum_t(ATarget.info.seestate));
      end;
    end;

end;

//==============================================================================
//
// TInterGameRules.MaxPlayerHealth
//
//==============================================================================
class function TInterGameRules.MaxPlayerHealth(APlayer: Pplayer_t): integer;
begin
  result := TInfoRoutines.mobjinfo[Ord(MT_PLAYER)].spawnhealth + APlayer.stamina;
end;

//==============================================================================
//
// TInterGameRules.NeedsCompatibility
//
//==============================================================================
class function TInterGameRules.NeedsCompatibility: boolean;
begin
  result := TGameRoutines.G_NeedsCompatibilityMode;
end;

end.

