{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Doom for items and damage (p_inter)       }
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
    class function P_GivePower(APlayer: Pplayer_t; APower: integer): boolean; static;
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
    class function P_GiveAmmoAutoSwitch(APlayer: Pplayer_t; AAmmo: ammotype_t; AOldammo: integer): boolean; static;
    class function P_GiveAmmo(APlayer: Pplayer_t; AAmmo: ammotype_t; ANum: integer): boolean; static;
    class function P_GiveWeapon(APlayer: Pplayer_t; AWeapon: weapontype_t; ADropped: boolean): boolean; static;
    class procedure P_GiveCard(APlayer: Pplayer_t; ACard: card_t); static;
    class procedure P_KillMobj(ASource: Pmobj_t; ATarget: Pmobj_t); static;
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
class function TInterLocalRoutines.P_GiveAmmoAutoSwitch(APlayer: Pplayer_t; AAmmo: ammotype_t; AOldammo: integer): boolean;
var
  LI: integer;
begin
  if (TItemsState.weaponinfo[Ord(APlayer.readyweapon)].mbf21bits and WPF_AUTOSWITCHFROM <> 0) and
    (TItemsState.weaponinfo[Ord(APlayer.readyweapon)].ammo <> AAmmo) then
  begin
    for LI := Ord(NUMWEAPONS) - 1 downto Ord(APlayer.readyweapon) + 1 do
    begin
      if (APlayer.weaponowned[LI] <> 0) and
         (TItemsState.weaponinfo[LI].mbf21bits and WPF_NOAUTOSWITCHTO = 0) and
         (TItemsState.weaponinfo[LI].ammo = AAmmo) and
         (TItemsState.weaponinfo[LI].ammopershot > AOldammo) and
         (TItemsState.weaponinfo[LI].ammopershot <= APlayer.ammo[Ord(AAmmo)]) then
      begin
        APlayer.pendingweapon := weapontype_t(LI);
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
class function TInterLocalRoutines.P_GiveAmmo(APlayer: Pplayer_t; AAmmo: ammotype_t; ANum: integer): boolean;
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

  if TGameRoutines.G_PlayingEngineVersion > VERSION207 then
  begin
    result := P_GiveAmmoAutoSwitch(APlayer, AAmmo, LOldammo);
    exit;
  end;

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
  case AAmmo of
    am_clip:
      begin
        if APlayer.readyweapon = wp_fist then
        begin
          if APlayer.weaponowned[Ord(wp_chaingun)] <> 0 then
            APlayer.pendingweapon := wp_chaingun
          else
            APlayer.pendingweapon := wp_pistol;
        end;
      end;
    am_shell:
      begin
        if (APlayer.readyweapon = wp_fist) or
           (APlayer.readyweapon = wp_pistol) then
        begin
          if APlayer.weaponowned[Ord(wp_shotgun)] <> 0 then
            APlayer.pendingweapon := wp_shotgun;
        end;
      end;
    am_cell:
      begin
        if (APlayer.readyweapon = wp_fist) or
           (APlayer.readyweapon = wp_pistol) then
        begin
          if APlayer.weaponowned[Ord(wp_plasma)] <> 0 then
            APlayer.pendingweapon := wp_plasma;
        end;
      end;
    am_misl:
      begin
        if APlayer.readyweapon = wp_fist then
        begin
          if APlayer.weaponowned[Ord(wp_missile)] <> 0 then
            APlayer.pendingweapon := wp_missile;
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
class function TInterLocalRoutines.P_GiveWeapon(APlayer: Pplayer_t; AWeapon: weapontype_t; ADropped: boolean): boolean;
var
  LGaveammo: boolean;
  LGaveweapon: boolean;
  LAmmo: ammotype_t;
begin
  LAmmo := TItemsState.weaponinfo[Ord(AWeapon)].ammo;
  if TGameSession.NetGame and (TGameSession.DeathMatch <> 2) and not ADropped then
  begin
  // leave placed weapons forever on net games
    if APlayer.weaponowned[Ord(AWeapon)] <> 0 then
    begin
      result := false;
      exit;
    end;

    APlayer.bonuscount := APlayer.bonuscount + BONUSADD;
    APlayer.weaponowned[Ord(AWeapon)] := 1;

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

  if APlayer.weaponowned[Ord(AWeapon)] <> 0 then
    LGaveweapon := false
  else
  begin
    LGaveweapon := true;
    APlayer.weaponowned[Ord(AWeapon)] := 1;
    APlayer.pendingweapon := AWeapon;
  end;

  result := LGaveweapon or LGaveammo;
end;

//==============================================================================
//
// P_GiveCard
//
//==============================================================================
class procedure TInterLocalRoutines.P_GiveCard(APlayer: Pplayer_t; ACard: card_t);
begin
  if APlayer.cards[Ord(ACard)] then
    exit;

  APlayer.bonuscount := BONUSADD;
  APlayer.cards[Ord(ACard)] := true;
end;

//==============================================================================
//
// P_GivePower
//
//==============================================================================
class function TInterRoutines.P_GivePower(APlayer: Pplayer_t; APower: integer): boolean;
begin
  if APower = Ord(pw_invulnerability) then
  begin
    APlayer.powers[APower] := INVULNTICS;
    result := true;
    exit;
  end;

  if APower = Ord(pw_invisibility) then
  begin
    APlayer.powers[APower] := INVISTICS;
    APlayer.mo.flags := APlayer.mo.flags or MF_SHADOW;
    result := true;
    exit;
  end;

  if APower = Ord(pw_infrared) then
  begin
    APlayer.powers[APower] := INFRATICS;
    result := true;
    exit;
  end;

  if APower = Ord(pw_ironfeet) then
  begin
    APlayer.powers[APower] := IRONTICS;
    result := true;
    exit;
  end;

  if APower = Ord(pw_strength) then
  begin
    TInteractionRoutines.P_GiveBody(APlayer, 100);
    APlayer.powers[APower] := 1;
    result := true;
    exit;
  end;

  if APlayer.powers[APower] <> 0 then
    result := false // already got it
  else
  begin
    APlayer.powers[APower] := 1;
    result := true;
  end;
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
// JVAL: To display correct message about the number of cells taken
  LOldshells: integer;
  LPickedshells: integer;
  LPmsg: string;
  LOldhealth: integer;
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

  // Identify by sprite.
  case ASpecial.sprite of
  // armor
    Ord(SPR_ARM1):
      begin
        if not P_GiveArmor(LPlayer, TInterRoutines.p_greenarmorclass) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTARMOR);
      end;

    Ord(SPR_ARM2):
      begin
        if not P_GiveArmor(LPlayer, TInterRoutines.p_bluearmorclass) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTMEGA);
      end;

  // bonus items
    Ord(SPR_BON1):
      begin
        LPlayer.health := LPlayer.health + TInterRoutines.p_bonushealth; // can go over 100%
        if LPlayer.health > TInterRoutines.p_maxhealth then
          LPlayer.health := TInterRoutines.p_maxhealth;
        LPlayer.mo.health := LPlayer.health;
        LPlayer._message := ShortString(TDoomTexts.GOTHTHBONUS);
      end;

    Ord(SPR_BON2):
      begin
        LPlayer.armorpoints := LPlayer.armorpoints + 1; // can go over 100%
        if LPlayer.armorpoints > TInterRoutines.p_maxarmor then
          LPlayer.armorpoints := TInterRoutines.p_maxarmor;
        if LPlayer.armortype = 0 then
          LPlayer.armortype := 1;
        LPlayer._message := ShortString(TDoomTexts.GOTARMBONUS);
      end;

    Ord(SPR_SOUL):
      begin
        LPlayer.health := LPlayer.health + TInterRoutines.p_soulspherehealth;
        if LPlayer.health > TInterRoutines.p_maxsoulsphere then
          LPlayer.health := TInterRoutines.p_maxsoulsphere;
        LPlayer.mo.health := LPlayer.health;
        LPlayer._message := ShortString(TDoomTexts.GOTSUPER);
        if not TGameDefState.oldsharewareversion then
          LSound := Ord(sfx_getpow);
      end;

    Ord(SPR_MEGA):
      begin
        if TGameStatState.gamemode <> commercial then
          exit;
        LPlayer.health := 200;
        LPlayer.mo.health := LPlayer.health;
        P_GiveArmor(LPlayer, TInterRoutines.p_bluearmorclass);
        LPlayer._message := ShortString(TDoomTexts.GOTMSPHERE);
        if not TGameDefState.oldsharewareversion then
          LSound := Ord(sfx_getpow);
      end;

  // cards
  // leave cards for everyone
    Ord(SPR_BKEY):
      begin
        if not LPlayer.cards[Ord(it_bluecard)] then
          LPlayer._message := ShortString(TDoomTexts.GOTBLUECARD);
        TInterLocalRoutines.P_GiveCard(LPlayer, it_bluecard);
        if TGameSession.NetGame then
        begin
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          exit;
        end;
      end;

    Ord(SPR_YKEY):
      begin
        if not LPlayer.cards[Ord(it_yellowcard)] then
          LPlayer._message := ShortString(TDoomTexts.GOTYELWCARD);
        TInterLocalRoutines.P_GiveCard(LPlayer, it_yellowcard);
        if TGameSession.NetGame then
        begin
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          exit;
        end;
      end;

    Ord(SPR_RKEY):
      begin
        if not LPlayer.cards[Ord(it_redcard)] then
          LPlayer._message := ShortString(TDoomTexts.GOTREDCARD);
        TInterLocalRoutines.P_GiveCard(LPlayer, it_redcard);
        if TGameSession.NetGame then
        begin
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          exit;
        end;
      end;

    Ord(SPR_BSKU):
      begin
        if not LPlayer.cards[Ord(it_blueskull)] then
          LPlayer._message := ShortString(TDoomTexts.GOTBLUESKUL);
        TInterLocalRoutines.P_GiveCard(LPlayer, it_blueskull);
        if TGameSession.NetGame then
        begin
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          exit;
        end;
      end;

    Ord(SPR_YSKU):
      begin
        if not LPlayer.cards[Ord(it_yellowskull)] then
          LPlayer._message := ShortString(TDoomTexts.GOTYELWSKUL);
        TInterLocalRoutines.P_GiveCard(LPlayer, it_yellowskull);
        if TGameSession.NetGame then
        begin
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          exit;
        end;
      end;

    Ord(SPR_RSKU):
      begin
        if not LPlayer.cards[Ord(it_redskull)] then
          LPlayer._message := ShortString(TDoomTexts.GOTREDSKULL);
        TInterLocalRoutines.P_GiveCard(LPlayer, it_redskull);
        if TGameSession.NetGame then
        begin
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          exit;
        end;
      end;

  // medikits, heals
    Ord(SPR_STIM):
      begin
        if not TInteractionRoutines.P_GiveBody(LPlayer, TInterRoutines.p_stimpackhealth) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTSTIM);
      end;

    Ord(SPR_MEDI):
      begin
        LOldhealth := LPlayer.health;
        if not TInteractionRoutines.P_GiveBody(LPlayer, TInterRoutines.p_medikithealth) then
          exit;

        // JVAL 20171210 Fix the https://doomwiki.org/wiki/Picked_up_a_medikit_that_you_REALLY_need! bug
        if (TGameRoutines.G_PlayingEngineVersion >= VERSION204) and (Assigned(LPlayer.mo)) then
        begin
          if LOldhealth < LPlayer.mo.info.spawnhealth div 4 then
            LPlayer._message := TDoomTexts.GOTMEDINEED
          else
            LPlayer._message := ShortString(TDoomTexts.GOTMEDIKIT);
        end
        else
        begin
          if LPlayer.health < TInterRoutines.p_medikithealth then
            LPlayer._message := TDoomTexts.GOTMEDINEED
          else
            LPlayer._message := ShortString(TDoomTexts.GOTMEDIKIT);
        end;
      end;

  // power ups
    Ord(SPR_PINV):
      begin
        if not TInterRoutines.P_GivePower(LPlayer, Ord(pw_invulnerability)) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTINVUL);
        if not TGameDefState.oldsharewareversion then
          LSound := Ord(sfx_getpow);
      end;

    Ord(SPR_PSTR):
      begin
        if not TInterRoutines.P_GivePower(LPlayer, Ord(pw_strength)) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTBERSERK);
        if LPlayer.readyweapon <> wp_fist then
          LPlayer.pendingweapon := wp_fist;
        if not TGameDefState.oldsharewareversion then
          LSound := Ord(sfx_getpow);
      end;

    Ord(SPR_PINS):
      begin
        if not TInterRoutines.P_GivePower(LPlayer, Ord(pw_invisibility)) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTINVIS);
        if not TGameDefState.oldsharewareversion then
          LSound := Ord(sfx_getpow);
      end;

    Ord(SPR_SUIT):
      begin
        if not TInterRoutines.P_GivePower(LPlayer, Ord(pw_ironfeet)) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTSUIT);
        if not TGameDefState.oldsharewareversion then
          LSound := Ord(sfx_getpow);
      end;

    Ord(SPR_PMAP):
      begin
        if not TInterRoutines.P_GivePower(LPlayer, Ord(pw_allmap)) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTMAP);
        if not TGameDefState.oldsharewareversion then
          LSound := Ord(sfx_getpow);
      end;

    Ord(SPR_PVIS):
      begin
        if not TInterRoutines.P_GivePower(LPlayer, Ord(pw_infrared)) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTVISOR);
        if not TGameDefState.oldsharewareversion then
          LSound := Ord(sfx_getpow);
      end;

  // ammo
    Ord(SPR_CLIP):
      begin
        if ASpecial.flags and MF_DROPPED <> 0 then
        begin
          if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_clip, 0) then
            exit;
        end
        else
        begin
          if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_clip, 1) then
            exit;
        end;
        LPlayer._message := ShortString(TDoomTexts.GOTCLIP);
      end;

    Ord(SPR_AMMO):
      begin
        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_clip, 5) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTCLIPBOX);
      end;

    Ord(SPR_ROCK):
      begin
        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_misl, 1) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTROCKET);
      end;

    Ord(SPR_BROK):
      begin
        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_misl, 5) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTROCKBOX);
      end;

    Ord(SPR_CELL):
      begin
        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_cell, 1) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTCELL);
      end;

    Ord(SPR_CELP):
      begin
        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_cell, 5) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTCELLBOX);
      end;

    Ord(SPR_SHEL):
      begin
      // JVAL: 7/12/2007 display exact number of picked-up shells.
        LOldshells := LPlayer.ammo[Ord(am_shell)];

        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_shell, 1) then
          exit;

        LPickedshells := LPlayer.ammo[Ord(am_shell)] - LOldshells;
        if LPickedshells > 0 then
        begin
          case LPickedshells of
            4: LPlayer._message := TDoomTexts.GOTSHELLS;
            1: LPlayer._message := TDoomTexts.GOTONESHELL;
          else
            begin
              TDelphiRoutines.sprintf(LPmsg, TDoomTexts.GOTMANYSHELLS, [LPickedshells]);
              LPlayer._message := ShortString(LPmsg);
            end;
          end;
        end;
      end;

    Ord(SPR_SBOX):
      begin
        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_shell, 5) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTSHELLBOX);
      end;

    Ord(SPR_BPAK):
      begin
        if not LPlayer.backpack then
        begin
          for LI := 0 to Ord(NUMAMMO) - 1 do
            LPlayer.maxammo[LI] := LPlayer.maxammo[LI] * 2;
          LPlayer.backpack := true;
        end;
        for LI := 0 to Ord(NUMAMMO) - 1 do
          TInterLocalRoutines.P_GiveAmmo(LPlayer, ammotype_t(LI), 1);
        LPlayer._message := ShortString(TDoomTexts.GOTBACKPACK);
      end;

  // weapons
    Ord(SPR_BFUG):
      begin
        if not TInterLocalRoutines.P_GiveWeapon(LPlayer, wp_bfg, false) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTBFG9000);
        LSound := Ord(sfx_wpnup);
      end;

    Ord(SPR_MGUN):
      begin
        if not TInterLocalRoutines.P_GiveWeapon(LPlayer, wp_chaingun, ASpecial.flags and MF_DROPPED <> 0) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTCHAINGUN);
        LSound := Ord(sfx_wpnup);
      end;

    Ord(SPR_CSAW):
      begin
        if not TInterLocalRoutines.P_GiveWeapon(LPlayer, wp_chainsaw, false) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTCHAINSAW);
        LSound := Ord(sfx_wpnup);
      end;

    Ord(SPR_LAUN):
      begin
        if not TInterLocalRoutines.P_GiveWeapon(LPlayer, wp_missile, false) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTLAUNCHER);
        LSound := Ord(sfx_wpnup);
      end;

    Ord(SPR_PLAS):
      begin
        if not TInterLocalRoutines.P_GiveWeapon(LPlayer, wp_plasma, false) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTPLASMA);
        LSound := Ord(sfx_wpnup);
      end;

    Ord(SPR_SHOT):
      begin
        if not TInterLocalRoutines.P_GiveWeapon(LPlayer, wp_shotgun, ASpecial.flags and MF_DROPPED <> 0) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTSHOTGUN);
        LSound := Ord(sfx_wpnup);
      end;

    Ord(SPR_SGN2):
      begin
        if not TInterLocalRoutines.P_GiveWeapon(LPlayer, wp_supershotgun, ASpecial.flags and MF_DROPPED <> 0) then
          exit;
        LPlayer._message := ShortString(TDoomTexts.GOTSHOTGUN2);
        LSound := Ord(sfx_wpnup);
      end;

  else
    I_Error('P_TouchSpecialThing(): Unknown gettable thing');
  end;

  if ASpecial.flags and MF_COUNTITEM <> 0 then
    LPlayer.itemcount := LPlayer.itemcount + 1;

  if ASpecial.special <> 0 then
  begin
    TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
    ASpecial.special := 0;
  end;

  TMobjBaseRoutines.P_RemoveMobj(ASpecial);
  LPlayer.bonuscount := LPlayer.bonuscount + BONUSADD;
  if LPlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
    TSoundRoutines.S_StartSound(nil, LSound);
end;

//==============================================================================
//
// P_KillMobj
//
//==============================================================================
class procedure TInterLocalRoutines.P_KillMobj(ASource: Pmobj_t; ATarget: Pmobj_t);
var
  LItem: integer;
  LGibhealth: integer;
  LZpos: integer;
begin
  ATarget.flags := ATarget.flags and not (MF_SHOOTABLE or MF_FLOAT or MF_SKULLFLY);
  ATarget.flags3_ex := ATarget.flags3_ex and not MF3_EX_BOUNCE;

  if (ATarget._type <> Ord(MT_SKULL)) and (ATarget.flags3_ex and MF3_EX_NOGRAVITYDEATH = 0) then
    ATarget.flags := ATarget.flags and not MF_NOGRAVITY;

  ATarget.flags := ATarget.flags or (MF_CORPSE or MF_DROPOFF);
  ATarget.flags2_ex := ATarget.flags2_ex and not MF2_EX_PASSMOBJ;
  ATarget.height := ATarget.height div 4;

  TUdmfSpecRoutines.P_ExecuteActorSpecial(ATarget.special, @ATarget.args, ATarget);

  if (Assigned(ASource)) and (Assigned(ASource.player)) then
  begin
    // count for intermission
    if ATarget.flags and MF_COUNTKILL <> 0 then
      Pplayer_t(ASource.player).killcount := Pplayer_t(ASource.player).killcount + 1;

    if Assigned(ATarget.player) then
      Pplayer_t(ASource.player).frags[TDelphiRoutines.pDiff(ATarget.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] :=
        Pplayer_t(ASource.player).frags[TDelphiRoutines.pDiff(ATarget.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] + 1;
  end
  else if not TGameSession.NetGame and (ATarget.flags and MF_COUNTKILL <> 0) then
  begin
    // count all monster deaths,
    // even those caused by other monsters
    TGameSession.Players[0].killcount := TGameSession.Players[0].killcount + 1;
  end;

  if Assigned(ATarget.player) then
  begin
    // count environment kills against you
    if not Assigned(ASource) then
      Pplayer_t(ATarget.player).frags[TDelphiRoutines.pDiff(ATarget.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] :=
        Pplayer_t(ATarget.player).frags[TDelphiRoutines.pDiff(ATarget.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] + 1;

    ATarget.flags := ATarget.flags and not MF_SOLID;
    Pplayer_t(ATarget.player).playerstate := PST_DEAD;

    // JVAL
    // Save the attacker coordinates
    if Assigned(Pplayer_t(ATarget.player).attacker) then
    begin
      Pplayer_t(ATarget.player).attackerx := Pplayer_t(ATarget.player).attacker.x;
      Pplayer_t(ATarget.player).attackery := Pplayer_t(ATarget.player).attacker.y;
    end;

    TPspriteRoutines.P_DropWeapon(ATarget.player);

    if (ATarget.player = @TGameSession.Players[TGameSession.ConsolePlayer]) and (TAutomapRoutines.amstate = am_only) then
    begin
      // don't die in auto map,
      // switch view prior to dying
      TAutomapRoutines.amstate := am_inactive;
      TAutomapRoutines.AM_Stop;
    end;

  end;

  LGibhealth := ATarget.info.gibhealth;
  if LGibhealth >= 0 then
    LGibhealth := -ATarget.info.spawnhealth;

  if (ATarget.health < LGibhealth) and (ATarget.info.xdeathstate <> 0) then
    TMobjBaseRoutines.P_SetMobjState(ATarget, statenum_t(ATarget.info.xdeathstate))
  else
    TMobjBaseRoutines.P_SetMobjState(ATarget, statenum_t(ATarget.info.deathstate));
  ATarget.tics := ATarget.tics - (TEngineRandomRoutines.P_Random and 3);

  if ATarget.tics < 1 then
    ATarget.tics := 1;

  if Assigned(ATarget.player) then    // JVAL: Script Events
    TScriptMainRoutines.PS_EventPlayerDied(TDelphiRoutines.pDiff(@TGameSession.Players[0], ATarget.player, SizeOf(player_t)), ASource);
  TScriptMainRoutines.PS_EventActorDied(ATarget, ASource); // JVAL: Script Events

  // Drop stuff.
  // This determines the kind of object spawned
  // during the death frame of a thing.

  if ATarget.info.dropitem > 0 then
    LItem := ATarget.info.dropitem
  else
  begin
    // JVAL: Support for Chex Quest
    // Note: We allow the dropitems to custom defined actors
    if TGameStatState.customgame in [cg_chex, cg_chex2] then
      LItem := 0
    else
    begin
      case ATarget._type of
        Ord(MT_WOLFSS),
        Ord(MT_POSSESSED):
          LItem := Ord(MT_CLIP);
        Ord(MT_SHOTGUY):
          LItem := Ord(MT_SHOTGUN);
        Ord(MT_CHAINGUY):
          LItem := Ord(MT_CHAINGUN);
        else
          LItem := 0;
      end;
    end;
  end;

// JVAL: Check if dropitem is set to drop a custom item.
  if ATarget.flags2_ex and MF2_EX_CUSTOMDROPITEM <> 0 then
    LItem := ATarget.dropitem;

// JVAL: 20200301 - Fix P_SpawnDroppedMobj() bug
  if LItem <= 0 then
    Exit;

  if ATarget.flags4_ex and MF4_EX_ABSOLUTEDROPITEMPOS <> 0 then
    P_SpawnDroppedMobj(ATarget.x, ATarget.y, ATarget.z, LItem)
  else if Psubsector_t(ATarget.subsector).sector.midsec >= 0 then // JVAL: 3d Floors
  begin
    LZpos := T3dFloorRoutines.P_3dFloorHeight(ATarget);
    P_SpawnDroppedMobj(ATarget.x, ATarget.y, LZpos, LItem)
  end
  else
    P_SpawnDroppedMobj(ATarget.x, ATarget.y, ONFLOORZ, LItem);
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
class procedure TInterGameRules.DamageMobj(ATarget, AInflictor, ASource: Pmobj_t; ADamage: integer);
var
  LAng: angle_t;
  LSaved: integer;
  LPlayer: Pplayer_t;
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

  if ATarget.flags and MF_SKULLFLY <> 0 then
  begin
    ATarget.momx := 0;
    ATarget.momy := 0;
    ATarget.momz := 0;
  end;

  if not TInteractionRoutines.P_DamageFlagFilter(ATarget, AInflictor, ADamage) then
    exit;

  LPlayer := ATarget.player;
  if Assigned(LPlayer) then
  begin
    // a game with its own scale of the damage to a player replaces the trainer mode (Radix)
    if TPhysicsExtension.Enabled then
      ADamage := TPhysicsExtension.PlayerDamage(ATarget, AInflictor, ADamage)
    else if TGameSession.GameSkill = sk_baby then
      ADamage := TDelphiRoutines._SHR1(ADamage); // take half damage in trainer mode
  end;

  if (Assigned(AInflictor)) and (ATarget.flags_ex and MF_EX_FIRERESIST <> 0) then
  begin
    if ADamage > 1 then
      ADamage := TDelphiRoutines._SHR1(ADamage);
  end;

  // Some close combat weapons should not
  // inflict thrust and push the victim out of reach,
  // thus kick away unless using the chainsaw.
  if (Assigned(AInflictor)) and (ATarget.flags and MF_NOCLIP = 0) and
    ((not Assigned(ASource)) or (not Assigned(ASource.player)) or (Pplayer_t(ASource.player).readyweapon <> wp_chainsaw)) then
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
    // ignore damage in GOD mode, or with INVUL power.
    if (ADamage < 1000) and
       ((LPlayer.cheats and CF_GODMODE <> 0) or (LPlayer.powers[Ord(pw_invulnerability)] <> 0)) then
      exit;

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
      end;
      LPlayer.armorpoints := LPlayer.armorpoints - LSaved;
      ADamage := ADamage - LSaved;
    end;
    LPlayer.health := LPlayer.health - ADamage;  // mirror mobj health here for Dave
    if LPlayer.health < 0 then
      LPlayer.health := 0;

    LPlayer.attacker := ASource;
    LPlayer.damagecount := LPlayer.damagecount + ADamage;  // add damage after armor / invuln

    if LPlayer.damagecount > 100 then
      LPlayer.damagecount := 100;  // teleport stomp does 10k points...

    LPlayer.hardbreathtics := LPlayer.damagecount * 10;
  end;

  // do the damage
  ATarget.health := ATarget.health - ADamage;
  if ATarget.health <= 0 then
  begin
    TInterLocalRoutines.P_KillMobj(ASource, ATarget);
    TObituaryRoutines.P_Obituary(ATarget, AInflictor, ASource);
    exit;
  end;

  if (TEngineRandomRoutines.P_Random < ATarget.painchance) and
     ((ATarget.flags and MF_SKULLFLY) = 0) then
  begin
    ATarget.flags := ATarget.flags or MF_JUSTHIT; // fight back!
    TMobjBaseRoutines.P_SetMobjState(ATarget, statenum_t(ATarget.info.painstate));
  end;

  ATarget.reactiontime := 0; // we're awake now...

  if ((ATarget.threshold = 0) or (ATarget.flags4_ex and MF4_EX_NOTHRESHOLD <> 0)) and
     (Assigned(ASource)) and (ASource <> ATarget) and (ASource.flags4_ex and MF4_EX_DMGIGNORED = 0) then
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
class function TInterGameRules.GiveBody(APlayer: Pplayer_t; ANum: integer): boolean;
begin
  result := false;
end;

end.

