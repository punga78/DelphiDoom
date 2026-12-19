{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Doom for items and damage (p_inter)       }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}

unit DelphiDoom.Engine.World.InterRules;

interface

uses
  doomdef,
  d_englsh,
  sounddata,
  doomstat,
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
  maxammo: array[0..Ord(NUMAMMO) - 1] of integer = (200, 50, 300, 50);
  clipammo: array[0..Ord(NUMAMMO) - 1] of integer = (10, 4, 20, 1);

type
  /// <summary>
  ///   What Doom does in the item and damage code of p_inter (issue #185, step 2f-2). The routines that
  ///   are the same in the games are in IdTech1\Base\p_inter.pas; the ones that only this game has stay here
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface
  /// </remarks>
  TInterGameRules = class sealed
  public
    const
      /// <summary>P_GiveArmor accepts a negative armor type, that is given only to a player with no armor (Strife)</summary>
      AllowsNegativeArmor = False;
      /// <summary>P_GiveBody is the method GiveBody of the rules (Strife: the stamina and the medic of the Front)</summary>
      OwnsGiveBody = False;
      /// <summary>A dropped thing scatters on the floor with a random momentum from this engine version on (P_SpawnDroppedMobj)</summary>
      DroppedScatterVersion = VERSION117;

    /// <summary>The player touches a special thing (pickup); the body of P_TouchSpecialThing</summary>
    class procedure TouchSpecialThing(special: Pmobj_t; toucher: Pmobj_t); static;
    /// <summary>Damages both enemies and players; the body of P_DamageMobj</summary>
    class procedure DamageMobj(target, inflictor, source: Pmobj_t; damage: integer); static;
    /// <summary>The highest health a player can be given by P_GiveBody</summary>
    class function MaxPlayerHealth(player: Pplayer_t): integer; static;
    /// <summary>The game is in the compatibility mode: the dropped things do not fall</summary>
    class function NeedsCompatibility: boolean; static;
    /// <summary>The body of P_GiveBody when OwnsGiveBody</summary>
    class function GiveBody(player: Pplayer_t; num: integer): boolean; static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TInterRoutines = class sealed
  public
    // Typed constants made writable by the {$J+} of Doom32.inc (issue #279): they stay in the initialized data as
    // the old variables, with no code at the start; DEH and the table export change and read them
    const
      p_maxhealth: integer = 200;
      p_maxsoulsphere: integer = 200;
      p_soulspherehealth: integer = 100;
      p_megaspherehealth: integer = 200;
      p_medikithealth: integer = 25;
      p_stimpackhealth: integer = 10;
      p_bonushealth: integer = 1;
      p_maxarmor: integer = 200;
      p_greenarmorclass: integer = 1;
      p_bluearmorclass: integer = 2;
  public
    //==============================================================================
    //
    // P_GivePower
    //
    //==============================================================================
    /// <summary>
    ///   Gives a power-up to the player (invulnerability, invisibility, radiation suit, strength, light amplification,
    ///   map and so on), setting its duration, and returns whether it was taken.
    /// </summary>
    class function P_GivePower(player: Pplayer_t; power: integer): boolean; static;
  end;


implementation

uses
  c_cmds,
  d_delphi,
  DelphiDoom.Engine.World.PhysicsExtension,
  info_h,
  info,
  m_fixed,
  d_items,
  g_game,
  p_friends,
  p_common,
  p_mobj,
  p_obituaries,
  p_3dfloors,
  p_pspr,
  DelphiDoom.Engine.World.PspriteRules,
  ps_main, // JVAL: Script Events
  r_defs,
  r_main,
  udmf_spec,
  tables,
  p_inter,
  DelphiDoom.Engine.World.PickupGivers;

const
  BONUSADD = 6;

//
// GET STUFF
//

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TInterLocalRoutines = class sealed
  public
    class function P_GiveAmmoAutoSwitch(player: Pplayer_t; ammo: ammotype_t; oldammo: integer): boolean; static;
    class function P_GiveAmmo(player: Pplayer_t; ammo: ammotype_t; num: integer): boolean; static;
    class function P_GiveWeapon(player: Pplayer_t; weapon: weapontype_t; dropped: boolean): boolean; static;
    class procedure P_GiveCard(player: Pplayer_t; card: card_t); static;
    class procedure P_KillMobj(source: Pmobj_t; target: Pmobj_t); static;
  end;

//==============================================================================
// P_GiveAmmoAutoSwitch
//
// P_GiveAmmo
// Num is the number of clip loads,
// not the individual count (0= 1/2 clip).
// Returns false if the ammo can't be picked up at all
//
// mbf21: take into account new weapon autoswitch flags
//
//==============================================================================
class function TInterLocalRoutines.P_GiveAmmoAutoSwitch(player: Pplayer_t; ammo: ammotype_t; oldammo: integer): boolean;
var
  i: integer;
begin
  if (TItemsState.weaponinfo[Ord(player.readyweapon)].mbf21bits and WPF_AUTOSWITCHFROM <> 0) and
    (TItemsState.weaponinfo[Ord(player.readyweapon)].ammo <> ammo) then
  begin
    for i := Ord(NUMWEAPONS) - 1 downto Ord(player.readyweapon) + 1 do
    begin
      if (player.weaponowned[i] <> 0) and
         (TItemsState.weaponinfo[i].mbf21bits and WPF_NOAUTOSWITCHTO = 0) and
         (TItemsState.weaponinfo[i].ammo = ammo) and
         (TItemsState.weaponinfo[i].ammopershot > oldammo) and
         (TItemsState.weaponinfo[i].ammopershot <= player.ammo[Ord(ammo)]) then
      begin
        player.pendingweapon := weapontype_t(i);
        break;
      end;
    end;
  end;

  result := true;
end;

//==============================================================================
//
// P_GiveAmmo
//
//==============================================================================
class function TInterLocalRoutines.P_GiveAmmo(player: Pplayer_t; ammo: ammotype_t; num: integer): boolean;
var
  oldammo: integer;
begin
  if ammo = am_noammo then
  begin
    result := false;
    exit;
  end;

  if (Ord(ammo) < 0) or (Ord(ammo) > Ord(NUMAMMO)) then
    I_Error('P_GiveAmmo(): bad type %d', [Ord(ammo)]);

  if player.ammo[Ord(ammo)] = player.maxammo[Ord(ammo)] then
  begin
    result := false;
    exit;
  end;

  if num <> 0 then
    num := num * clipammo[Ord(ammo)]
  else
    num := clipammo[Ord(ammo)] div 2;

  if (TGameSession.GameSkill = sk_baby) or (TGameSession.GameSkill = sk_nightmare) then
  begin
    // give double ammo in trainer mode,
    // you'll need in nightmare
    num := num * 2
  end;

  oldammo := player.ammo[Ord(ammo)];
  player.ammo[Ord(ammo)] := player.ammo[Ord(ammo)] + num;

  if player.ammo[Ord(ammo)] > player.maxammo[Ord(ammo)] then
    player.ammo[Ord(ammo)] := player.maxammo[Ord(ammo)];

  if TGameRoutines.G_PlayingEngineVersion > VERSION207 then
  begin
    result := P_GiveAmmoAutoSwitch(player, ammo, oldammo);
    exit;
  end;

  // If non zero ammo,
  // don't change up weapons,
  // player was lower on purpose.
  if oldammo <> 0 then
  begin
    result := true;
    exit;
  end;

  // We were down to zero,
  // so select a new weapon.
  // Preferences are not user selectable.
  case ammo of
    am_clip:
      begin
        if player.readyweapon = wp_fist then
        begin
          if player.weaponowned[Ord(wp_chaingun)] <> 0 then
            player.pendingweapon := wp_chaingun
          else
            player.pendingweapon := wp_pistol;
        end;
      end;
    am_shell:
      begin
        if (player.readyweapon = wp_fist) or
           (player.readyweapon = wp_pistol) then
        begin
          if player.weaponowned[Ord(wp_shotgun)] <> 0 then
            player.pendingweapon := wp_shotgun;
        end;
      end;
    am_cell:
      begin
        if (player.readyweapon = wp_fist) or
           (player.readyweapon = wp_pistol) then
        begin
          if player.weaponowned[Ord(wp_plasma)] <> 0 then
            player.pendingweapon := wp_plasma;
        end;
      end;
    am_misl:
      begin
        if player.readyweapon = wp_fist then
        begin
          if player.weaponowned[Ord(wp_missile)] <> 0 then
            player.pendingweapon := wp_missile;
        end
      end;
  end;

  result := true;
end;

//==============================================================================
//
// P_GiveWeapon
// The weapon name may have a MF_DROPPED flag ored in.
//
//==============================================================================
class function TInterLocalRoutines.P_GiveWeapon(player: Pplayer_t; weapon: weapontype_t; dropped: boolean): boolean;
var
  gaveammo: boolean;
  gaveweapon: boolean;
  ammo: ammotype_t;
begin
  ammo := TItemsState.weaponinfo[Ord(weapon)].ammo;
  if TGameSession.NetGame and (TGameSession.DeathMatch <> 2) and not dropped then
  begin
  // leave placed weapons forever on net games
    if player.weaponowned[Ord(weapon)] <> 0 then
    begin
      result := false;
      exit;
    end;

    player.bonuscount := player.bonuscount + BONUSADD;
    player.weaponowned[Ord(weapon)] := 1;

    if TGameSession.DeathMatch <> 0 then
      P_GiveAmmo(player, ammo, 5)
    else
      P_GiveAmmo(player, ammo, 2);
    player.pendingweapon := weapon;

    if (player = @TGameSession.Players[TGameSession.ConsolePlayer]) then
      TSoundRoutines.S_StartSound(nil, Ord(sfx_wpnup));
    result := false;
    exit;
  end;

  if ammo <> am_noammo then
  begin
  // give one clip with a dropped weapon,
  // two clips with a found weapon
    if dropped then
      gaveammo := P_GiveAmmo(player, ammo, 1)
    else
      gaveammo := P_GiveAmmo(player, ammo, 2);
  end
  else
    gaveammo := false;

  if player.weaponowned[Ord(weapon)] <> 0 then
    gaveweapon := false
  else
  begin
    gaveweapon := true;
    player.weaponowned[Ord(weapon)] := 1;
    player.pendingweapon := weapon;
  end;

  result := gaveweapon or gaveammo;
end;

//==============================================================================
//
// P_GiveCard
//
//==============================================================================
class procedure TInterLocalRoutines.P_GiveCard(player: Pplayer_t; card: card_t);
begin
  if player.cards[Ord(card)] then
    exit;

  player.bonuscount := BONUSADD;
  player.cards[Ord(card)] := true;
end;

//==============================================================================
//
// P_GivePower
//
//==============================================================================
class function TInterRoutines.P_GivePower(player: Pplayer_t; power: integer): boolean;
begin
  if power = Ord(pw_invulnerability) then
  begin
    player.powers[power] := INVULNTICS;
    result := true;
    exit;
  end;

  if power = Ord(pw_invisibility) then
  begin
    player.powers[power] := INVISTICS;
    player.mo.flags := player.mo.flags or MF_SHADOW;
    result := true;
    exit;
  end;

  if power = Ord(pw_infrared) then
  begin
    player.powers[power] := INFRATICS;
    result := true;
    exit;
  end;

  if power = Ord(pw_ironfeet) then
  begin
    player.powers[power] := IRONTICS;
    result := true;
    exit;
  end;

  if power = Ord(pw_strength) then
  begin
    TInteractionRoutines.P_GiveBody(player, 100);
    player.powers[power] := 1;
    result := true;
    exit;
  end;

  if player.powers[power] <> 0 then
    result := false // already got it
  else
  begin
    player.powers[power] := 1;
    result := true;
  end;
end;

//==============================================================================
//
// P_TouchSpecialThing
//
//==============================================================================
class procedure TInterGameRules.TouchSpecialThing(special: Pmobj_t; toucher: Pmobj_t);
var
  player: Pplayer_t;
  i: integer;
  delta: fixed_t;
  sound: integer;
// JVAL: To display correct message about the number of cells taken
  oldshells: integer;
  pickedshells: integer;
  pmsg: string;
  oldhealth: integer;
begin
  delta := special.z - toucher.z;

  if (delta > toucher.height) or (delta < - 8 * FRACUNIT) then
  // out of reach
    exit;

  sound := Ord(sfx_itemup);
  player := toucher.player;

  // Dead thing touching.
  // Can happen with a sliding player corpse.
  if toucher.health <= 0 then
    exit;

  // Identify by sprite.
  case special.sprite of
  // armor
    Ord(SPR_ARM1):
      begin
        if not P_GiveArmor(player, TInterRoutines.p_greenarmorclass) then
          exit;
        player._message := ShortString(TDoomTexts.GOTARMOR);
      end;

    Ord(SPR_ARM2):
      begin
        if not P_GiveArmor(player, TInterRoutines.p_bluearmorclass) then
          exit;
        player._message := ShortString(TDoomTexts.GOTMEGA);
      end;

  // bonus items
    Ord(SPR_BON1):
      begin
        player.health := player.health + TInterRoutines.p_bonushealth; // can go over 100%
        if player.health > TInterRoutines.p_maxhealth then
          player.health := TInterRoutines.p_maxhealth;
        player.mo.health := player.health;
        player._message := ShortString(TDoomTexts.GOTHTHBONUS);
      end;

    Ord(SPR_BON2):
      begin
        player.armorpoints := player.armorpoints + 1; // can go over 100%
        if player.armorpoints > TInterRoutines.p_maxarmor then
          player.armorpoints := TInterRoutines.p_maxarmor;
        if player.armortype = 0 then
          player.armortype := 1;
        player._message := ShortString(TDoomTexts.GOTARMBONUS);
      end;

    Ord(SPR_SOUL):
      begin
        player.health := player.health + TInterRoutines.p_soulspherehealth;
        if player.health > TInterRoutines.p_maxsoulsphere then
          player.health := TInterRoutines.p_maxsoulsphere;
        player.mo.health := player.health;
        player._message := ShortString(TDoomTexts.GOTSUPER);
        if not TGameDefState.oldsharewareversion then
          sound := Ord(sfx_getpow);
      end;

    Ord(SPR_MEGA):
      begin
        if TGameStatState.gamemode <> commercial then
          exit;
        player.health := 200;
        player.mo.health := player.health;
        P_GiveArmor(player, TInterRoutines.p_bluearmorclass);
        player._message := ShortString(TDoomTexts.GOTMSPHERE);
        if not TGameDefState.oldsharewareversion then
          sound := Ord(sfx_getpow);
      end;

  // cards
  // leave cards for everyone
    Ord(SPR_BKEY):
      begin
        if not player.cards[Ord(it_bluecard)] then
          player._message := ShortString(TDoomTexts.GOTBLUECARD);
        TInterLocalRoutines.P_GiveCard(player, it_bluecard);
        if TGameSession.NetGame then
        begin
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          exit;
        end;
      end;

    Ord(SPR_YKEY):
      begin
        if not player.cards[Ord(it_yellowcard)] then
          player._message := ShortString(TDoomTexts.GOTYELWCARD);
        TInterLocalRoutines.P_GiveCard(player, it_yellowcard);
        if TGameSession.NetGame then
        begin
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          exit;
        end;
      end;

    Ord(SPR_RKEY):
      begin
        if not player.cards[Ord(it_redcard)] then
          player._message := ShortString(TDoomTexts.GOTREDCARD);
        TInterLocalRoutines.P_GiveCard(player, it_redcard);
        if TGameSession.NetGame then
        begin
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          exit;
        end;
      end;

    Ord(SPR_BSKU):
      begin
        if not player.cards[Ord(it_blueskull)] then
          player._message := ShortString(TDoomTexts.GOTBLUESKUL);
        TInterLocalRoutines.P_GiveCard(player, it_blueskull);
        if TGameSession.NetGame then
        begin
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          exit;
        end;
      end;

    Ord(SPR_YSKU):
      begin
        if not player.cards[Ord(it_yellowskull)] then
          player._message := ShortString(TDoomTexts.GOTYELWSKUL);
        TInterLocalRoutines.P_GiveCard(player, it_yellowskull);
        if TGameSession.NetGame then
        begin
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          exit;
        end;
      end;

    Ord(SPR_RSKU):
      begin
        if not player.cards[Ord(it_redskull)] then
          player._message := ShortString(TDoomTexts.GOTREDSKULL);
        TInterLocalRoutines.P_GiveCard(player, it_redskull);
        if TGameSession.NetGame then
        begin
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          exit;
        end;
      end;

  // medikits, heals
    Ord(SPR_STIM):
      begin
        if not TInteractionRoutines.P_GiveBody(player, TInterRoutines.p_stimpackhealth) then
          exit;
        player._message := ShortString(TDoomTexts.GOTSTIM);
      end;

    Ord(SPR_MEDI):
      begin
        oldhealth := player.health;
        if not TInteractionRoutines.P_GiveBody(player, TInterRoutines.p_medikithealth) then
          exit;

        // JVAL 20171210 Fix the https://doomwiki.org/wiki/Picked_up_a_medikit_that_you_REALLY_need! bug
        if (TGameRoutines.G_PlayingEngineVersion >= VERSION204) and (player.mo <> nil) then
        begin
          if oldhealth < player.mo.info.spawnhealth div 4 then
            player._message := TDoomTexts.GOTMEDINEED
          else
            player._message := ShortString(TDoomTexts.GOTMEDIKIT);
        end
        else
        begin
          if player.health < TInterRoutines.p_medikithealth then
            player._message := TDoomTexts.GOTMEDINEED
          else
            player._message := ShortString(TDoomTexts.GOTMEDIKIT);
        end;
      end;

  // power ups
    Ord(SPR_PINV):
      begin
        if not TInterRoutines.P_GivePower(player, Ord(pw_invulnerability)) then
          exit;
        player._message := ShortString(TDoomTexts.GOTINVUL);
        if not TGameDefState.oldsharewareversion then
          sound := Ord(sfx_getpow);
      end;

    Ord(SPR_PSTR):
      begin
        if not TInterRoutines.P_GivePower(player, Ord(pw_strength)) then
          exit;
        player._message := ShortString(TDoomTexts.GOTBERSERK);
        if player.readyweapon <> wp_fist then
          player.pendingweapon := wp_fist;
        if not TGameDefState.oldsharewareversion then
          sound := Ord(sfx_getpow);
      end;

    Ord(SPR_PINS):
      begin
        if not TInterRoutines.P_GivePower(player, Ord(pw_invisibility)) then
          exit;
        player._message := ShortString(TDoomTexts.GOTINVIS);
        if not TGameDefState.oldsharewareversion then
          sound := Ord(sfx_getpow);
      end;

    Ord(SPR_SUIT):
      begin
        if not TInterRoutines.P_GivePower(player, Ord(pw_ironfeet)) then
          exit;
        player._message := ShortString(TDoomTexts.GOTSUIT);
        if not TGameDefState.oldsharewareversion then
          sound := Ord(sfx_getpow);
      end;

    Ord(SPR_PMAP):
      begin
        if not TInterRoutines.P_GivePower(player, Ord(pw_allmap)) then
          exit;
        player._message := ShortString(TDoomTexts.GOTMAP);
        if not TGameDefState.oldsharewareversion then
          sound := Ord(sfx_getpow);
      end;

    Ord(SPR_PVIS):
      begin
        if not TInterRoutines.P_GivePower(player, Ord(pw_infrared)) then
          exit;
        player._message := ShortString(TDoomTexts.GOTVISOR);
        if not TGameDefState.oldsharewareversion then
          sound := Ord(sfx_getpow);
      end;

  // ammo
    Ord(SPR_CLIP):
      begin
        if special.flags and MF_DROPPED <> 0 then
        begin
          if not TInterLocalRoutines.P_GiveAmmo(player, am_clip, 0) then
            exit;
        end
        else
        begin
          if not TInterLocalRoutines.P_GiveAmmo(player, am_clip, 1) then
            exit;
        end;
        player._message := ShortString(TDoomTexts.GOTCLIP);
      end;

    Ord(SPR_AMMO):
      begin
        if not TInterLocalRoutines.P_GiveAmmo(player, am_clip, 5) then
          exit;
        player._message := ShortString(TDoomTexts.GOTCLIPBOX);
      end;

    Ord(SPR_ROCK):
      begin
        if not TInterLocalRoutines.P_GiveAmmo(player, am_misl, 1) then
          exit;
        player._message := ShortString(TDoomTexts.GOTROCKET);
      end;

    Ord(SPR_BROK):
      begin
        if not TInterLocalRoutines.P_GiveAmmo(player, am_misl, 5) then
          exit;
        player._message := ShortString(TDoomTexts.GOTROCKBOX);
      end;

    Ord(SPR_CELL):
      begin
        if not TInterLocalRoutines.P_GiveAmmo(player, am_cell, 1) then
          exit;
        player._message := ShortString(TDoomTexts.GOTCELL);
      end;

    Ord(SPR_CELP):
      begin
        if not TInterLocalRoutines.P_GiveAmmo(player, am_cell, 5) then
          exit;
        player._message := ShortString(TDoomTexts.GOTCELLBOX);
      end;

    Ord(SPR_SHEL):
      begin
      // JVAL: 7/12/2007 display exact number of picked-up shells.
        oldshells := player.ammo[Ord(am_shell)];

        if not TInterLocalRoutines.P_GiveAmmo(player, am_shell, 1) then
          exit;

        pickedshells := player.ammo[Ord(am_shell)] - oldshells;
        if pickedshells > 0 then
        begin
          case pickedshells of
            4: player._message := TDoomTexts.GOTSHELLS;
            1: player._message := TDoomTexts.GOTONESHELL;
          else
            begin
              TDelphiRoutines.sprintf(pmsg, TDoomTexts.GOTMANYSHELLS, [pickedshells]);
              player._message := ShortString(pmsg);
            end;
          end;
        end;
      end;

    Ord(SPR_SBOX):
      begin
        if not TInterLocalRoutines.P_GiveAmmo(player, am_shell, 5) then
          exit;
        player._message := ShortString(TDoomTexts.GOTSHELLBOX);
      end;

    Ord(SPR_BPAK):
      begin
        if not player.backpack then
        begin
          for i := 0 to Ord(NUMAMMO) - 1 do
            player.maxammo[i] := player.maxammo[i] * 2;
          player.backpack := true;
        end;
        for i := 0 to Ord(NUMAMMO) - 1 do
          TInterLocalRoutines.P_GiveAmmo(player, ammotype_t(i), 1);
        player._message := ShortString(TDoomTexts.GOTBACKPACK);
      end;

  // weapons
    Ord(SPR_BFUG):
      begin
        if not TInterLocalRoutines.P_GiveWeapon(player, wp_bfg, false) then
          exit;
        player._message := ShortString(TDoomTexts.GOTBFG9000);
        sound := Ord(sfx_wpnup);
      end;

    Ord(SPR_MGUN):
      begin
        if not TInterLocalRoutines.P_GiveWeapon(player, wp_chaingun, special.flags and MF_DROPPED <> 0) then
          exit;
        player._message := ShortString(TDoomTexts.GOTCHAINGUN);
        sound := Ord(sfx_wpnup);
      end;

    Ord(SPR_CSAW):
      begin
        if not TInterLocalRoutines.P_GiveWeapon(player, wp_chainsaw, false) then
          exit;
        player._message := ShortString(TDoomTexts.GOTCHAINSAW);
        sound := Ord(sfx_wpnup);
      end;

    Ord(SPR_LAUN):
      begin
        if not TInterLocalRoutines.P_GiveWeapon(player, wp_missile, false) then
          exit;
        player._message := ShortString(TDoomTexts.GOTLAUNCHER);
        sound := Ord(sfx_wpnup);
      end;

    Ord(SPR_PLAS):
      begin
        if not TInterLocalRoutines.P_GiveWeapon(player, wp_plasma, false) then
          exit;
        player._message := ShortString(TDoomTexts.GOTPLASMA);
        sound := Ord(sfx_wpnup);
      end;

    Ord(SPR_SHOT):
      begin
        if not TInterLocalRoutines.P_GiveWeapon(player, wp_shotgun, special.flags and MF_DROPPED <> 0) then
          exit;
        player._message := ShortString(TDoomTexts.GOTSHOTGUN);
        sound := Ord(sfx_wpnup);
      end;

    Ord(SPR_SGN2):
      begin
        if not TInterLocalRoutines.P_GiveWeapon(player, wp_supershotgun, special.flags and MF_DROPPED <> 0) then
          exit;
        player._message := ShortString(TDoomTexts.GOTSHOTGUN2);
        sound := Ord(sfx_wpnup);
      end;

  else
    I_Error('P_TouchSpecialThing(): Unknown gettable thing');
  end;

  if special.flags and MF_COUNTITEM <> 0 then
    player.itemcount := player.itemcount + 1;

  if special.special <> 0 then
  begin
    TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
    special.special := 0;
  end;

  TMobjBaseRoutines.P_RemoveMobj(special);
  player.bonuscount := player.bonuscount + BONUSADD;
  if player = @TGameSession.Players[TGameSession.ConsolePlayer] then
    TSoundRoutines.S_StartSound(nil, sound);
end;

//==============================================================================
//
// P_KillMobj
//
//==============================================================================
class procedure TInterLocalRoutines.P_KillMobj(source: Pmobj_t; target: Pmobj_t);
var
  item: integer;
  gibhealth: integer;
  zpos: integer;
begin
  target.flags := target.flags and not (MF_SHOOTABLE or MF_FLOAT or MF_SKULLFLY);
  target.flags3_ex := target.flags3_ex and not MF3_EX_BOUNCE;

  if (target._type <> Ord(MT_SKULL)) and (target.flags3_ex and MF3_EX_NOGRAVITYDEATH = 0) then
    target.flags := target.flags and not MF_NOGRAVITY;

  target.flags := target.flags or (MF_CORPSE or MF_DROPOFF);
  target.flags2_ex := target.flags2_ex and not MF2_EX_PASSMOBJ;
  target.height := target.height div 4;

  TUdmfSpecRoutines.P_ExecuteActorSpecial(target.special, @target.args, target);

  if (source <> nil) and (source.player <> nil) then
  begin
    // count for intermission
    if target.flags and MF_COUNTKILL <> 0 then
      Pplayer_t(source.player).killcount := Pplayer_t(source.player).killcount + 1;

    if target.player <> nil then
      Pplayer_t(source.player).frags[TDelphiRoutines.pDiff(target.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] :=
        Pplayer_t(source.player).frags[TDelphiRoutines.pDiff(target.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] + 1;
  end
  else if not TGameSession.NetGame and (target.flags and MF_COUNTKILL <> 0) then
  begin
    // count all monster deaths,
    // even those caused by other monsters
    TGameSession.Players[0].killcount := TGameSession.Players[0].killcount + 1;
  end;

  if target.player <> nil then
  begin
    // count environment kills against you
    if source = nil then
      Pplayer_t(target.player).frags[TDelphiRoutines.pDiff(target.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] :=
        Pplayer_t(target.player).frags[TDelphiRoutines.pDiff(target.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] + 1;

    target.flags := target.flags and not MF_SOLID;
    Pplayer_t(target.player).playerstate := PST_DEAD;

    // JVAL
    // Save the attacker coordinates
    if Pplayer_t(target.player).attacker <> nil then
    begin
      Pplayer_t(target.player).attackerx := Pplayer_t(target.player).attacker.x;
      Pplayer_t(target.player).attackery := Pplayer_t(target.player).attacker.y;
    end;

    TPspriteRoutines.P_DropWeapon(target.player);

    if (target.player = @TGameSession.Players[TGameSession.ConsolePlayer]) and (TAutomapRoutines.amstate = am_only) then
    begin
      // don't die in auto map,
      // switch view prior to dying
      TAutomapRoutines.amstate := am_inactive;
      TAutomapRoutines.AM_Stop;
    end;

  end;

  gibhealth := target.info.gibhealth;
  if gibhealth >= 0 then
    gibhealth := -target.info.spawnhealth;

  if (target.health < gibhealth) and (target.info.xdeathstate <> 0) then
    TMobjBaseRoutines.P_SetMobjState(target, statenum_t(target.info.xdeathstate))
  else
    TMobjBaseRoutines.P_SetMobjState(target, statenum_t(target.info.deathstate));
  target.tics := target.tics - (TEngineRandomRoutines.P_Random and 3);

  if target.tics < 1 then
    target.tics := 1;

  if target.player <> nil then    // JVAL: Script Events
    TScriptMainRoutines.PS_EventPlayerDied(TDelphiRoutines.pDiff(@TGameSession.Players[0], target.player, SizeOf(player_t)), source);
  TScriptMainRoutines.PS_EventActorDied(target, source); // JVAL: Script Events

  // Drop stuff.
  // This determines the kind of object spawned
  // during the death frame of a thing.

  if target.info.dropitem > 0 then
    item := target.info.dropitem
  else
  begin
    // JVAL: Support for Chex Quest
    // Note: We allow the dropitems to custom defined actors
    if TGameStatState.customgame in [cg_chex, cg_chex2] then
      item := 0
    else
    begin
      case target._type of
        Ord(MT_WOLFSS),
        Ord(MT_POSSESSED):
          item := Ord(MT_CLIP);
        Ord(MT_SHOTGUY):
          item := Ord(MT_SHOTGUN);
        Ord(MT_CHAINGUY):
          item := Ord(MT_CHAINGUN);
        else
          item := 0;
      end;
    end;
  end;

// JVAL: Check if dropitem is set to drop a custom item.
  if target.flags2_ex and MF2_EX_CUSTOMDROPITEM <> 0 then
    item := target.dropitem;

// JVAL: 20200301 - Fix P_SpawnDroppedMobj() bug
  if item <= 0 then
    Exit;

  if target.flags4_ex and MF4_EX_ABSOLUTEDROPITEMPOS <> 0 then
    P_SpawnDroppedMobj(target.x, target.y, target.z, item)
  else if Psubsector_t(target.subsector).sector.midsec >= 0 then // JVAL: 3d Floors
  begin
    zpos := T3dFloorRoutines.P_3dFloorHeight(target);
    P_SpawnDroppedMobj(target.x, target.y, zpos, item)
  end
  else
    P_SpawnDroppedMobj(target.x, target.y, ONFLOORZ, item);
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
//==============================================================================
class procedure TInterGameRules.DamageMobj(target, inflictor, source: Pmobj_t; damage: integer);
var
  ang: angle_t;
  saved: integer;
  player: Pplayer_t;
  thrust: fixed_t;
  mass: integer;
  ignore: boolean;
begin
  if target.flags and MF_SHOOTABLE = 0 then
  begin
  // 19/9/2009 JVAL: Display a warning message for debugging
    I_DevWarning('P_DamageMobj(): Trying to damage unshootable mobj "%s"'#13#10, [target.info.name]);
//    target.tics := -1;
    exit; // shouldn't happen...
  end;

  // JVAL: Invulnerable monsters
  if target.flags_ex and MF_EX_INVULNERABLE <> 0 then
    exit;

  if target.flags2_ex and MF2_EX_NODAMAGE <> 0 then
    exit;

  if target.health <= 0 then
    exit;

  if target.flags and MF_SKULLFLY <> 0 then
  begin
    target.momx := 0;
    target.momy := 0;
    target.momz := 0;
  end;

  if not TInteractionRoutines.P_DamageFlagFilter(target, inflictor, damage) then
    exit;

  player := target.player;
  if player <> nil then
  begin
    // a game with its own scale of the damage to a player replaces the trainer mode (Radix)
    if TPhysicsExtension.Enabled then
      damage := TPhysicsExtension.PlayerDamage(target, inflictor, damage)
    else if TGameSession.GameSkill = sk_baby then
      damage := TDelphiRoutines._SHR1(damage); // take half damage in trainer mode
  end;

  if (inflictor <> nil) and (target.flags_ex and MF_EX_FIRERESIST <> 0) then
  begin
    if damage > 1 then
      damage := TDelphiRoutines._SHR1(damage);
  end;

  // Some close combat weapons should not
  // inflict thrust and push the victim out of reach,
  // thus kick away unless using the chainsaw.
  if (inflictor <> nil) and (target.flags and MF_NOCLIP = 0) and
    ((source = nil) or (source.player = nil) or (Pplayer_t(source.player).readyweapon <> wp_chainsaw)) then
  begin
    ang := TRendererMain.R_PointToAngle2(inflictor.x, inflictor.y, target.x, target.y);

    mass := target.mass;
    if mass = 0 then
    begin
      I_DevWarning('P_DamageMobj(): Target (%s) mass is zero'#13#10, [target.info.name]);
      thrust := 0;
    end
    else
      thrust := (damage * $2000 * 100) div mass;

    // make fall forwards sometimes
    if (damage < 40) and (damage > target.health) and
       (target.z - inflictor.z > 64 * FRACUNIT) and (TEngineRandomRoutines.P_Random and 1 <> 0) then
    begin
      ang := ang + ANG180;
      thrust := thrust * 4;
    end;

{$IFDEF FPC}
    ang := TDelphiRoutines._SHRW(ang, ANGLETOFINESHIFT);
{$ELSE}
    ang := ang shr ANGLETOFINESHIFT;
{$ENDIF}
    target.momx := target.momx + TEngineFixedRoutines.FixedMul(thrust, TEngineTableRoutines.finecosine[ang]);
    target.momy := target.momy + TEngineFixedRoutines.FixedMul(thrust, TEngineTableRoutines.finesine[ang]);
  end;

  // player specific
  if player <> nil then
  begin
    // end of game hell hack
    if (Psubsector_t(target.subsector).sector.special = 11) and (damage >= target.health) then
      damage := target.health - 1;

    // Below certain threshold,
    // ignore damage in GOD mode, or with INVUL power.
    if (damage < 1000) and
       ((player.cheats and CF_GODMODE <> 0) or (player.powers[Ord(pw_invulnerability)] <> 0)) then
      exit;

    if player.armortype <> 0 then
    begin
      if player.armortype = 1 then
        saved := damage div 3
      else
        saved := damage div 2;

      if player.armorpoints <= saved then
      begin
        // armor is used up
        saved := player.armorpoints;
        player.armortype := 0;
      end;
      player.armorpoints := player.armorpoints - saved;
      damage := damage - saved;
    end;
    player.health := player.health - damage;  // mirror mobj health here for Dave
    if player.health < 0 then
      player.health := 0;

    player.attacker := source;
    player.damagecount := player.damagecount + damage;  // add damage after armor / invuln

    if player.damagecount > 100 then
      player.damagecount := 100;  // teleport stomp does 10k points...

    player.hardbreathtics := player.damagecount * 10;
  end;

  // do the damage
  target.health := target.health - damage;
  if target.health <= 0 then
  begin
    TInterLocalRoutines.P_KillMobj(source, target);
    TObituaryRoutines.P_Obituary(target, inflictor, source);
    exit;
  end;

  if (TEngineRandomRoutines.P_Random < target.painchance) and
     ((target.flags and MF_SKULLFLY) = 0) then
  begin
    target.flags := target.flags or MF_JUSTHIT; // fight back!
    TMobjBaseRoutines.P_SetMobjState(target, statenum_t(target.info.painstate));
  end;

  target.reactiontime := 0; // we're awake now...

  if ((target.threshold = 0) or (target.flags4_ex and MF4_EX_NOTHRESHOLD <> 0)) and
     (source <> nil) and (source <> target) and (source.flags4_ex and MF4_EX_DMGIGNORED = 0) then
  begin
    // if not intent on another player,
    // chase after this one
    if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
      ignore := TFriendRoutines.P_BothFriends(target, source) or TCommonFriendActions.P_InfightingImmune(target, source)
    else
      ignore := false;

    if (target.flags2_ex and MF2_EX_DONTINFIGHTMONSTERS = 0) and not ignore then
    begin
      target.target := source;
      target.threshold := BASETHRESHOLD;
      if (target.state = @TInfoRoutines.states[target.info.spawnstate]) and
         (target.info.seestate <> Ord(S_NULL)) then
        TMobjBaseRoutines.P_SetMobjState(target, statenum_t(target.info.seestate));
    end;
  end;
end;

//==============================================================================
//
// TInterGameRules.MaxPlayerHealth
//
//==============================================================================
class function TInterGameRules.MaxPlayerHealth(player: Pplayer_t): integer;
begin
  result := TInfoRoutines.mobjinfo[Ord(MT_PLAYER)].spawnhealth;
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

//==============================================================================
//
// TInterGameRules.GiveBody
//
//==============================================================================
class function TInterGameRules.GiveBody(player: Pplayer_t; num: integer): boolean;
begin
  result := false;
end;

end.

