{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Doom for the player (p_user)              }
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
  m_fixed,
  tables,
  p_mobj_h,
  d_player,
  d_ticcmd;

type
  /// <summary>
  ///   What Doom does in the player code of p_user (issue #185, step 2f-1). The routines that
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
      GuardsNilMobj = True;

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
    /// <summary>The death of the player (only when OwnsDeathThink)</summary>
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

implementation

uses
  d_delphi,
  m_rnd,
  d_event,
  info_h,
  info,
{$IFDEF DEBUG}
  i_io,
{$ENDIF}
  g_game,
  p_common,
  p_genlin,
  p_playertrace,
  p_friends,
  p_mobj,
  p_tick,
  p_pspr,
  p_local,
  p_setup,    // JVAL: 3d Floors
  p_slopes,   // JVAL: Slopes
  p_3dfloors, // JVAL: Slopes
  p_spec_h,
  p_spec,
  p_map,
  p_maputl,
  r_main,
  r_defs,
  sounds,
  s_sound,
  doomdef,
  doomstat,
  p_user,
  DelphiDoom.Engine.World.PlayerExtras,
  DelphiDoom.Engine.World.PlayerThinker,
  DelphiDoom.Engine.World.PlayerColormap;


//==============================================================================
//
// TUserGameRules.ThrustMove
//
//==============================================================================
class function TUserGameRules.ThrustMove(const APlayer: Pplayer_t; const AMove: fixed_t): fixed_t;
begin
  result := AMove;
end;

//==============================================================================
//
// TUserGameRules.FlyBobs
//
//==============================================================================
class function TUserGameRules.FlyBobs(const APlayer: Pplayer_t): boolean;
begin
  result := false;
end;

//==============================================================================
//
// TUserGameRules.IsMorphed
//
//==============================================================================
class function TUserGameRules.IsMorphed(const APlayer: Pplayer_t): boolean;
begin
  result := false;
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
  TPlayerThinkRoutines.onground := APlayer.mo.z <= APlayer.mo.floorz;

  if not TPlayerThinkRoutines.onground then
    if TGameRoutines.G_PlayingEngineVersion > VERSION120 then
      TPlayerThinkRoutines.onground := APlayer.mo.flags2_ex and MF2_EX_ONMOBJ <> 0;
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
  LMovefactor: fixed_t;
begin
  // villsa [STRIFE] allows player to climb over things by jumping
  // haleyjd 20110205: air control thrust should be 256, not cmd.forwardmove
  if (TGameRoutines.G_PlayingEngineVersion >= VERSION121) and not TPlayerThinkRoutines.onground and (APlayer.cheats and CF_LOWGRAVITY = 0) and (ACmd.forwardmove <> 0) then
  begin
    TPlayerThinkRoutines.P_Thrust(APlayer, APlayer.mo.angle, 256);
  end
  else
  begin
    LMovefactor := ORIG_FRICTION_FACTOR;

    if APlayer.cheats and CF_LOWGRAVITY = 0 then
      if TGameRoutines.G_PlayingEngineVersion >= VERSION120 then
        if Psubsector_t(APlayer.mo.subsector).sector.special and FRICTION_MASK <> 0 then
          LMovefactor := TPlayerExtrasRoutines.P_GetMoveFactor(APlayer.mo); //movefactor * 2;

    // JVAL: 20211101 - Crouch
    if ACmd_crouch > 0 then
      LMovefactor := TEngineFixedRoutines.FixedMul(TEngineFixedRoutines.FixedDiv(CROUCH_FRICTION_FACTOR, ORIG_FRICTION_FACTOR), LMovefactor);

    if (APlayer.cheats and CF_LOWGRAVITY <> 0) or
      ((ACmd.forwardmove <> 0) and
       (TPlayerThinkRoutines.onground or ((ACmd_jump > 0) and (APlayer.mo.momx = 0) and (APlayer.mo.momy = 0)))) then
      TPlayerThinkRoutines.P_Thrust(APlayer, APlayer.mo.angle, ACmd.forwardmove * LMovefactor);

    if (APlayer.cheats and CF_LOWGRAVITY <> 0) or
      ((ACmd.sidemove <> 0) and
       (TPlayerThinkRoutines.onground or ((ACmd_jump > 0) and (APlayer.mo.momx = 0) and (APlayer.mo.momy = 0)))) then
      TPlayerThinkRoutines.P_Thrust(APlayer, APlayer.mo.angle - ANG90, ACmd.sidemove * LMovefactor);
  end;

  if TGameRoutines.G_PlayingEngineVersion >= VERSION115 then
  begin
    // JVAL: Adjust speed while flying
    if (APlayer.cheats and CF_LOWGRAVITY <> 0) and (APlayer.mo.z > APlayer.mo.floorz) then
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
    end
    else if (TGameRoutines.G_PlayingEngineVersion >= VERSION205) and (APlayer.mo.flags2_ex and MF2_EX_ONMOBJ <> 0) then
    begin
      if (ACmd.forwardmove = 0) and (ACmd.sidemove = 0) then
      begin
        APlayer.mo.momx := APlayer.mo.momx * 15 div 16;
        APlayer.mo.momy := APlayer.mo.momy * 15 div 16;
      end;
    end;
  end;

  if ((ACmd.forwardmove <> 0) or (ACmd.sidemove <> 0)) and
     (APlayer.mo.state = @TInfoRoutines.states[Ord(S_PLAY)]) then
    TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_PLAY_RUN1);
end;

//==============================================================================
//
// TUserGameRules.LookUpDown
//
//==============================================================================
class function TUserGameRules.LookUpDown(const ACmd: Pticcmd_t): integer;
begin
  result := ACmd.lookupdown;
end;

//==============================================================================
//
// TUserGameRules.AimsAtTarget
//
//==============================================================================
class function TUserGameRules.AimsAtTarget(const APlayer: Pplayer_t): boolean;
begin
  result := APlayer.angletargetticks > 0;
end;

//==============================================================================
//
// TUserGameRules.AfterMove
//
//==============================================================================
class procedure TUserGameRules.AfterMove(const APlayer: Pplayer_t; const ACmd: Pticcmd_t);
begin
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
  TPlayerExtrasRoutines.P_AngleTarget(APlayer);
end;

//==============================================================================
//
// TUserGameRules.AfterSector
//
//==============================================================================
class procedure TUserGameRules.AfterSector(const APlayer: Pplayer_t; const ACmd: Pticcmd_t);
begin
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

    if (LNewweapon = wp_fist) and
       (APlayer.weaponowned[Ord(wp_chainsaw)] <> 0) and (not (
       (APlayer.readyweapon = wp_chainsaw) and (APlayer.powers[Ord(pw_strength)] <> 0))) then
    begin
      LNewweapon := wp_chainsaw;
      // JVAL: If readyweapon is already the chainsaw return to fist
      // Only if we don't have old compatibility mode suspended
      if not TGameRoutines.G_NeedsCompatibilityMode then
        if APlayer.readyweapon = wp_chainsaw then
          LNewweapon := wp_fist;
    end;

    if (TGameStatState.gamemode = commercial) and
       (LNewweapon = wp_shotgun) and
       (APlayer.weaponowned[Ord(wp_supershotgun)] <> 0) and
       (APlayer.readyweapon <> wp_supershotgun) then
      LNewweapon := wp_supershotgun;

    if (APlayer.weaponowned[Ord(LNewweapon)] <> 0) and
       (LNewweapon <> APlayer.readyweapon) then
      // Do not go to plasma or BFG in shareware,
      //  even if cheated.
      if ((LNewweapon <> wp_plasma) and (LNewweapon <> wp_bfg)) or
         (TGameStatState.gamemode <> shareware) then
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
end;

//==============================================================================
//
// TUserGameRules.CountDown
//
//==============================================================================
class procedure TUserGameRules.CountDown(const APlayer: Pplayer_t);
begin
  // Strength counts up to diminish fade.
  if APlayer.powers[Ord(pw_strength)] <> 0 then
    APlayer.powers[Ord(pw_strength)] := APlayer.powers[Ord(pw_strength)] + 1;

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

  if APlayer.powers[Ord(pw_ironfeet)] <> 0 then
    APlayer.powers[Ord(pw_ironfeet)] := APlayer.powers[Ord(pw_ironfeet)] - 1;

  if APlayer.damagecount <> 0 then
    APlayer.damagecount := APlayer.damagecount - 1;

  if APlayer.hardbreathtics > 0 then
    APlayer.hardbreathtics := APlayer.hardbreathtics - 1;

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
  if TGameRoutines.G_PlayingEngineVersion >= VERSION119 then
    TPlayerExtrasRoutines.A_PlayerBreath(APlayer);
end;

end.

