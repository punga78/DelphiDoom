{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Strife for the player (p_user)            }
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
  ///   What Strife does in the player code of p_user (issue #185, step 2f-1). The routines that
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
      SlopesFloorMargin = 0;
      /// <summary>P_DeathThink is a method of the rules (Hexen: the skull and the ice chunk, the poison, the palette, the reborn state)</summary>
      OwnsDeathThink = False;
      /// <summary>The jump and the crouch work out of the new engine too (Strife); the other games run them only in it</summary>
      JumpsAlways = True;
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

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TUserRoutines = class sealed // stile-ok: S05 nome storico condiviso con il progetto originale
  public
    //==============================================================================
    //
    // P_UseInventoryItem
    //
    //==============================================================================
    /// <summary>
    ///   Uses an inventory item of the player: applies its effect, removes one from the inventory, shows a 'You used'
    ///   message and plays a sound; returns False if unusable or the player is burning.
    /// </summary>
    class function P_UseInventoryItem(APlayer: Pplayer_t; AItem: integer): boolean; static;

    //==============================================================================
    //
    // P_DropInventoryItem
    //
    //==============================================================================
    /// <summary>
    ///   Drops an inventory item in front of the player as a pickup (coin stacks are dropped as 50, 25 or 10 coins),
    ///   removing it from inventory only if there is room.
    /// </summary>
    class procedure P_DropInventoryItem(APlayer: Pplayer_t; ASprite: integer); static;

    //==============================================================================
    //
    // P_RemoveInventoryItem
    //
    //==============================================================================
    /// <summary>
    ///   Removes the given amount from an inventory slot, closing the gap when the slot empties, and returns the item's
    ///   name.
    /// </summary>
    class function P_RemoveInventoryItem(APlayer: Pplayer_t; ASlot: integer; AAmount: integer): string; static;

    //==============================================================================
    //
    // P_ItemBehavior
    //
    //==============================================================================
    /// <summary>
    ///   Applies the effect of a Strife inventory item (armor, shadow armor, mask, scanner, medical kits, teleport
    ///   beacon, targeter); returns False if it cannot be used now.
    /// </summary>
    class function P_ItemBehavior(APlayer: Pplayer_t; AItem: integer): boolean; static;
  end;


implementation

uses
  d_delphi,
  deh_main,
  d_main,
  m_rnd,
  d_event,
  d_items,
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
  p_pspr_h,
  p_inter,
  DelphiDoom.Engine.World.InterRules,
  DelphiDoom.Engine.World.PickupGivers,
  p_local,
  p_setup,    // JVAL: 3d Floors
  p_slopes,   // JVAL: Slopes
  p_3dfloors, // JVAL: Slopes
  p_spec_h,
  p_spec,
  p_map,
  p_maputl,
  p_dialog,
  r_main,
  r_defs,
  sounddata,
  sounds,
  s_sound,
  doomdef,
  p_user,
  DelphiDoom.Engine.World.PlayerExtras,
  DelphiDoom.Engine.World.PlayerThinker;


//==============================================================================
//
// P_RemoveInventoryItem
// villsa [STRIFE] new function
//
//==============================================================================
class function TUserRoutines.P_RemoveInventoryItem(APlayer: Pplayer_t; ASlot: integer; AAmount: integer): string;
var
  L_type: integer;
  LJ: integer;
begin
  APlayer.inventory[ASlot].amount := APlayer.inventory[ASlot].amount - AAmount;
  APlayer.st_update := true;

  L_type := APlayer.inventory[ASlot]._type;

  if APlayer.inventory[ASlot].amount = 0 then
  begin
      // shift everything above it down
      // see P_TakeDialogItem for notes on possible bugs

    for LJ := ASlot + 1 to APlayer.numinventory do
      APlayer.inventory[LJ - 1] := APlayer.inventory[LJ];

    // blank the topmost slot
    // BUG: This will overwrite the aforementioned fields if
    // numinventory is equal to the number of slots!
    // STRIFE-TODO: Overflow emulation?
    // JVAL: fix this
    if APlayer.numinventory < NUMINVENTORY then
    begin
      APlayer.inventory[APlayer.numinventory]._type := TInfoRoutines.nummobjtypes;
      APlayer.inventory[APlayer.numinventory].sprite := -1;
      APlayer.inventory[APlayer.numinventory].amount := 0;
    end;
    dec(APlayer.numinventory);

    // update cursor position
    if APlayer.inventorycursor >= APlayer.numinventory then
      if APlayer.inventorycursor > 0 then
        dec(APlayer.inventorycursor);
  end;

  result := string(TInfoRoutines.mobjinfo[L_type].name2);
end;

//==============================================================================
//
// P_DropInventoryItem
// villsa [STRIFE] new function
//
//==============================================================================
class procedure TUserRoutines.P_DropInventoryItem(APlayer: Pplayer_t; ASprite: integer);
var
  LInvslot: integer;
  LItem: Pinventory_t;
  L_type: integer;
  LAmount: integer;
  LAngle: angle_t;
  LDist: fixed_t;
  LMo, LMobjitem: Pmobj_t;
  LX, LY, LZ: fixed_t;
  LR: integer;
begin
  LInvslot := 0;
  LAmount := 1;

  while (LInvslot < APlayer.numinventory) and (ASprite <> APlayer.inventory[LInvslot].sprite) do
    inc(LInvslot);

  LItem := @APlayer.inventory[LInvslot];
  L_type := LItem._type;

  if LItem.amount > 0 then
  begin
    if LItem._type = Ord(MT_MONY_1) then
    begin
      if LItem.amount >= 50 then
      begin
        L_type := Ord(MT_MONY_50);
        LAmount := 50;
      end
      else if LItem.amount >= 25 then
      begin
        L_type := Ord(MT_MONY_25);
        LAmount := 25;
      end
      else if LItem.amount >= 10 then
      begin
        L_type := Ord(MT_MONY_10);
        LAmount := 10;
      end;
    end;

    if L_type >= TInfoRoutines.nummobjtypes then
      exit;

    LAngle := APlayer.mo.angle;
    LR := TEngineRandomRoutines.P_Random;
    LAngle := (LAngle + TDelphiRoutines._SHLW(LR - TEngineRandomRoutines.P_Random, 18)) div ANGLETOFINEUNIT;

    if (LAngle < 7618) and (LAngle >= 6718) then
      LAngle := 7618
    else if (LAngle < 5570) and (LAngle >= 4670) then
      LAngle := 5570
    else if (LAngle < 3522) and (LAngle >= 2622) then
      LAngle := 3522
    else if (LAngle < 1474) and (LAngle >= 574) then
      LAngle := 1474;

    LMo := APlayer.mo;
    LDist := TInfoRoutines.mobjinfo[L_type].radius + LMo.info.radius + (4 * FRACUNIT);

    LX := LMo.x + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAngle], LDist);
    LY := LMo.y + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAngle], LDist);
    LZ := LMo.z + (10 * FRACUNIT);
    LMobjitem := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, L_type);
    LMobjitem.flags := LMobjitem.flags or (MF_SPECIAL or MF_DROPPED);

    if TMapBaseRoutines.P_CheckPosition(LMobjitem, LX, LY) then
    begin
      LMobjitem.angle := LAngle * ANGLETOFINEUNIT;
      LMobjitem.momx := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAngle], (5 * FRACUNIT)) + LMo.momx;
      LMobjitem.momy := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAngle], (5 * FRACUNIT)) + LMo.momy;
      LMobjitem.momz := FRACUNIT;

      P_RemoveInventoryItem(APlayer, LInvslot, LAmount);
    end
    else
      TMobjBaseRoutines.P_RemoveMobj(LMobjitem);
  end;
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TUserLocalRoutines = class sealed
  public
    class function P_SpawnTeleportBeacon(APlayer: Pplayer_t): boolean; static;
  end;

//==============================================================================
//
// P_SpawnTeleportBeacon
//
// villsa [STRIFE] new function
// haleyjd 20140918: bug fixed to propagate allegiance properly.
//
//==============================================================================
class function TUserLocalRoutines.P_SpawnTeleportBeacon(APlayer: Pplayer_t): boolean;
var
  LAngle: angle_t;
  LR: integer;
  LMo, LBeacon: Pmobj_t;
  LX, LY, LZ, LDist: fixed_t;
begin
  LAngle := APlayer.mo.angle;
  LR := TEngineRandomRoutines.P_Random();
  LAngle := (LAngle + TDelphiRoutines._SHLW(LR - TEngineRandomRoutines.P_Random, 18)) div ANGLETOFINEUNIT;

  if (LAngle < 7618) and (LAngle >= 6718) then
    LAngle := 7618
  else if (LAngle < 5570) and (LAngle >= 4670) then
    LAngle := 5570
  else if (LAngle < 3522) and (LAngle >= 2622) then
    LAngle := 3522
  else if (LAngle < 1474) and (LAngle >= 574) then
    LAngle := 1474;

  LMo := APlayer.mo;
  LDist := TInfoRoutines.mobjinfo[Ord(MT_BEACON)].radius + LMo.info.radius + (4 * FRACUNIT);

  LX := LMo.x + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAngle], LDist);
  LY := LMo.y + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAngle], LDist);
  LZ := LMo.z + (10 * FRACUNIT);
  LBeacon := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_BEACON));

  if TMapBaseRoutines.P_CheckPosition(LBeacon, LX, LY) then
  begin
    LBeacon.target := LMo;
    LBeacon.miscdata := byte(APlayer.allegiance);
    LBeacon.angle := LAngle * ANGLETOFINEUNIT;
    LBeacon.momx := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAngle], (5 * FRACUNIT));
    LBeacon.momy := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAngle], (5 * FRACUNIT));
    LBeacon.momz := FRACUNIT;
    TMobjBaseRoutines.P_SetMobjState(LBeacon, statenum_t(LBeacon.info.seestate));
    result := true;
  end
  else
  begin
    TMobjBaseRoutines.P_RemoveMobj(LBeacon);
    result := false;
  end;
end;

//==============================================================================
//
// P_UseInventoryItem
// villsa [STRIFE] new function
//
//==============================================================================
class function TUserRoutines.P_UseInventoryItem(APlayer: Pplayer_t; AItem: integer): boolean;
var
  LI: integer;
  LName: string;
begin

  if APlayer.cheats and CF_ONFIRE <> 0 then
  begin
    result := false;
    exit;
  end;

  for LI := 0 to APlayer.numinventory - 1 do
  begin
    if AItem <> APlayer.inventory[LI].sprite then
      continue;

    if not P_ItemBehavior(APlayer, AItem) then
    begin
      result := false;
      exit;
    end;

    LName := P_RemoveInventoryItem(APlayer, LI, 1);
    if LName = '' then
      LName := 'Item';

    APlayer._message := ShortString('You used the ' + LName);

    if APlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
      TSoundRoutines.S_StartSound(nil, Ord(sfx_itemup));

    result := true;
    exit;
  end;

  result := false;
end;

//==============================================================================
//
// P_ItemBehavior
// villsa [STRIFE] new function
//
//==============================================================================
class function TUserRoutines.P_ItemBehavior(APlayer: Pplayer_t; AItem: integer): boolean;
begin
  case AItem of
    Ord(SPR_ARM1):  // 136
      begin
        result := P_GiveArmor(APlayer, 2);
        exit;
      end;

    Ord(SPR_ARM2):  // 137
      begin
        result := P_GiveArmor(APlayer, 1);
        exit;
      end;

    Ord(SPR_SHD1):  // 186
      begin
        result := TInterRoutines.P_GivePower(APlayer, Ord(pw_invisibility));
        exit;
      end;

    Ord(SPR_MASK):  // 187
      begin
        result := TInterRoutines.P_GivePower(APlayer, Ord(pw_ironfeet));
        exit;
      end;

    Ord(SPR_PMUP):  // 191
      begin
        if APlayer.powers[Ord(pw_allmap)] = 0 then
        begin
          APlayer._message := ShortString(TDehMainRoutines.DEH_GetString('The scanner won''t work without a map!'));
          result := false;
          exit;
        end;
        APlayer.powers[Ord(pw_allmap)] := PMUPTICS;
        result := true; // haleyjd 20110228: repaired
        exit;
      end;

    Ord(SPR_STMP):  // 180
      begin
        result := TInteractionRoutines.P_GiveBody(APlayer, 10);
        exit;
      end;

    Ord(SPR_MDKT):  // 181
      begin
        result := TInteractionRoutines.P_GiveBody(APlayer, 25);
        exit;
      end;

    Ord(SPR_FULL):  // 130
      begin
        result := TInteractionRoutines.P_GiveBody(APlayer, 200);
        exit;
      end;

    Ord(SPR_BEAC):  // 135
      begin
        result := TUserLocalRoutines.P_SpawnTeleportBeacon(APlayer);
        exit;
      end;

    Ord(SPR_TARG):  // 108
      begin
        result := TInterRoutines.P_GivePower(APlayer, Ord(pw_targeter));
        exit;
      end;
  end;

  result := false;
end;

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
  if APlayer.mo.flags and MF_FEETCLIPPED <> 0 then
    APlayer.viewz := APlayer.viewz - 13 * FRACUNIT;
end;

//==============================================================================
//
// TUserGameRules.ClampViewZ
//
//==============================================================================
class procedure TUserGameRules.ClampViewZ(const APlayer: Pplayer_t);
begin
  if APlayer.viewz < APlayer.mo.floorz then
    APlayer.viewz := APlayer.mo.floorz;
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
  if not TPlayerThinkRoutines.onground and (APlayer.cheats and CF_LOWGRAVITY = 0) and (ACmd.forwardmove <> 0) then
  begin
    TPlayerThinkRoutines.P_Thrust(APlayer, APlayer.mo.angle, 256);
  end
  else
  begin
    LMovefactor := ORIG_FRICTION_FACTOR;

    if APlayer.cheats and CF_LOWGRAVITY = 0 then
      if Psubsector_t(APlayer.mo.subsector).sector.special and FRICTION_MASK <> 0 then
        LMovefactor := TPlayerExtrasRoutines.P_GetMoveFactor(APlayer.mo);

    if (APlayer.cheats and CF_LOWGRAVITY <> 0) or
      ((ACmd.forwardmove <> 0) and
       (TPlayerThinkRoutines.onground or ((ACmd_jump > 0) and (APlayer.mo.momx = 0) and (APlayer.mo.momy = 0)))) then
      TPlayerThinkRoutines.P_Thrust(APlayer, APlayer.mo.angle, ACmd.forwardmove * LMovefactor);

    if (APlayer.cheats and CF_LOWGRAVITY <> 0) or
      ((ACmd.sidemove <> 0) and
       (TPlayerThinkRoutines.onground or ((ACmd_jump > 0) and (APlayer.mo.momx = 0) and (APlayer.mo.momy = 0)))) then
      TPlayerThinkRoutines.P_Thrust(APlayer, APlayer.mo.angle - ANG90, ACmd.sidemove * LMovefactor);
  end;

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
  end;

  if ((ACmd.forwardmove <> 0) or (ACmd.sidemove <> 0)) and
     (APlayer.mo.state = @TInfoRoutines.states[Ord(S_PLAY_00)]) then
    TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_PLAY_01);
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
  if not TGameRoutines.G_NeedsCompatibilityMode then
    TPlayerExtrasRoutines.A_PlayerBreath(APlayer);

  // villsa [STRIFE] handle inventory input
  if ACmd.buttons2 and (BT2_HEALTH or BT2_INVUSE or BT2_INVDROP) <> 0 then
  begin
    if not APlayer.inventorydown then
    begin
      if ACmd.buttons2 and BT2_HEALTH <> 0 then
        TUserRoutines.P_UseInventoryItem(APlayer, Ord(SPR_FULL))
      else if ACmd.buttons2 and BT2_INVUSE <> 0 then
        TUserRoutines.P_UseInventoryItem(APlayer, ACmd.inventory)
      else if ACmd.buttons2 and BT2_INVDROP <> 0 then
        TUserRoutines.P_DropInventoryItem(APlayer, ACmd.inventory);

      APlayer.inventorydown := true;
    end
    else
      APlayer.inventorydown := false;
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

    // villsa [STRIFE] select poison bow
    if LNewweapon = wp_elecbow then
      if APlayer.weaponowned[Ord(wp_poisonbow)] and (APlayer.readyweapon = wp_elecbow) then
        if APlayer.ammo[Ord(TItemsState.weaponinfo[Ord(wp_poisonbow)].ammo)] > 0 then
          LNewweapon := wp_poisonbow;

    // villsa [STRIFE] select wp grenade launcher
    if LNewweapon = wp_hegrenade then
      if APlayer.weaponowned[Ord(wp_wpgrenade)] and (APlayer.readyweapon = wp_hegrenade) then
        if APlayer.ammo[Ord(TItemsState.weaponinfo[Ord(wp_wpgrenade)].ammo)] > 0 then
          LNewweapon := wp_wpgrenade;

    // villsa [STRIFE] select torpedo
    if LNewweapon = wp_mauler then
      if APlayer.weaponowned[Ord(wp_torpedo)] and (APlayer.readyweapon = wp_mauler) then
        // haleyjd 20140924: bug fix - using wrong enum value am_cell
        // caused this to check the missile launcher for rocket ammo
        if APlayer.ammo[Ord(TItemsState.weaponinfo[Ord(wp_torpedo)].ammo)] >= 30 then
          LNewweapon := wp_torpedo;

    if APlayer.weaponowned[Ord(LNewweapon)] and (LNewweapon <> APlayer.readyweapon) then
    begin
      // villsa [STRIFE] check weapon if in demo mode or not
      if TItemsState.weaponinfo[Ord(LNewweapon)].availabledemo or not TMainRoutines.isdemoversion then
      begin
        if APlayer.ammo[Ord(TItemsState.weaponinfo[Ord(LNewweapon)].ammo)] > 0 then
          APlayer.pendingweapon := LNewweapon
        else
        begin
          // decide between electric bow or poison arrow
          if (LNewweapon = wp_elecbow) and
             (APlayer.ammo[Ord(am_poisonbolts)] > 0) and
             (APlayer.readyweapon <> wp_poisonbow) then
            APlayer.pendingweapon := wp_poisonbow
          // decide between hp grenade launcher or wp grenade launcher
          else if (LNewweapon = wp_hegrenade) and
                  (APlayer.ammo[Ord(am_wpgrenades)] > 0) and
                  (APlayer.readyweapon <> wp_wpgrenade) then
            APlayer.pendingweapon := wp_wpgrenade
                  // villsa [STRIFE] - no check for mauler/torpedo??
        end;
      end;
    end;
  end;
end;

//==============================================================================
//
// TUserGameRules.BeforeUseLines
//
//==============================================================================
class procedure TUserGameRules.BeforeUseLines(const APlayer: Pplayer_t);
begin
  TDialogRoutines.P_DialogStart(APlayer);  // villsa [STRIFE]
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
  // JVAL
  if APlayer.hardbreathtics > 0 then
    APlayer.hardbreathtics := APlayer.hardbreathtics - 1;

  // Strength counts up to diminish fade.
  if APlayer.powers[Ord(pw_strength)] <> 0 then
    inc(APlayer.powers[Ord(pw_strength)]);

  // villsa [STRIFE] targeter powerup
  if APlayer.powers[Ord(pw_targeter)] > 0 then
  begin
    dec(APlayer.powers[Ord(pw_targeter)]);
    if APlayer.powers[Ord(pw_targeter)] = 1 then
    begin
      TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_targcenter), S_NULL);
      TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_targleft),   S_NULL);
      TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_targright),  S_NULL);
    end
    else if APlayer.powers[Ord(pw_targeter)] - 1 < 5 * TICRATE then
    begin
      if APlayer.powers[Ord(pw_targeter)] and 32 <> 0 then
      begin
        TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_targright), S_NULL);
        TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_targleft),  S_TRGT_01);   // 11
      end
      else if APlayer.powers[Ord(pw_targeter)] and 16 <> 0 then // haleyjd 20110205: missing else
      begin
        TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_targright), S_TRGT_02);  // 12
        TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_targleft),  S_NULL);
      end;
    end;
  end;

  if APlayer.powers[Ord(pw_invisibility)] > 0 then
  begin
    dec(APlayer.powers[Ord(pw_invisibility)]);
    // villsa [STRIFE] remove mvis flag as well
    if APlayer.powers[Ord(pw_invisibility)] = 0 then
      APlayer.mo.flags := APlayer.mo.flags and not (MF_SHADOW or MF_MVIS);
  end;

  if APlayer.powers[Ord(pw_ironfeet)] > 0 then
  begin
    dec(APlayer.powers[Ord(pw_ironfeet)]);

    // villsa [STRIFE] gasmask sound
    if TTickState.LevelTime and $3f = 0 then
      TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_mask));
  end;

  if APlayer.powers[Ord(pw_allmap)] > 1 then
    dec(APlayer.powers[Ord(pw_allmap)]);

  // haleyjd 08/30/10: [STRIFE]
  // Nukage count keeps track of exposure to hazardous conditions over time.
  // After accumulating 16 total seconds or more of exposure, you will take
  // 5 damage roughly once per second until the count drops back under 560
  // tics.
  if APlayer.nukagecount > 0 then
  begin
    dec(APlayer.nukagecount);
    if TTickState.LevelTime and $1f = 0 then
      if APlayer.nukagecount > 16 * TICRATE then
        TInteractionRoutines.P_DamageMobj(APlayer.mo, nil, nil, 5);
  end;

  if APlayer.damagecount > 0 then
    dec(APlayer.damagecount);

  if APlayer.bonuscount > 0 then
    dec(APlayer.bonuscount);
end;

//==============================================================================
//
// TUserGameRules.Colormap
//
//==============================================================================
class procedure TUserGameRules.Colormap(const APlayer: Pplayer_t);
begin
  // villsa [STRIFE] checks for extralight
  if APlayer.extralight >= 0 then
  begin
    if APlayer.cheats and CF_ONFIRE <> 0 then
      APlayer.fixedcolormap := 1
    else
      APlayer.fixedcolormap := 0;
  end
  else // Sigil shock:
    APlayer.fixedcolormap := INVERSECOLORMAP;
end;

//==============================================================================
//
// TUserGameRules.AtEnd
//
//==============================================================================
class procedure TUserGameRules.AtEnd(const APlayer: Pplayer_t);
begin
end;

end.

