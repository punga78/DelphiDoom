{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the player code Doom and Strife share (p_user)         }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.PlayerExtras;

{$I Doom32.inc}

interface

uses
  m_fixed,
  p_mobj_h,
  d_player;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TPlayerExtrasRoutines = class sealed
  public
    // issue #277: the former unit variable, a writable typed constant ({$J+} of Doom32.inc)
    const
      allowplayerbreath: Boolean = false;
  public
    /// <summary>The move factor of the mobj on the floor it stands on</summary>
    class function P_GetMoveFactor(const AMo: Pmobj_t): fixed_t; static;
    /// <summary>Action: the player breathes under water</summary>
    class procedure A_PlayerBreath(AP: Pplayer_t); static;
    /// <summary>Turns the player towards its target</summary>
    class procedure P_AngleTarget(APlayer: Pplayer_t); static;
    /// <summary>Turns the player towards a mobj for some tics</summary>
    class procedure P_PlayerFaceMobj(const APlayer: Pplayer_t; const AFace: Pmobj_t; const ATicks: integer); static;
  end;

implementation

uses
  tables,
  m_rnd,
  p_local,
  p_tick,
  p_maputl,
  p_spec_h,
  r_main,
  sounds,
  s_sound,
  doomdef;

//==============================================================================
//
// P_GetMoveFactor
//
//==============================================================================
class function TPlayerExtrasRoutines.P_GetMoveFactor(const AMo: Pmobj_t): fixed_t;
var
  LMomentum, LFriction: integer;
begin
  result := ORIG_FRICTION_FACTOR;

  // If the floor is icy or muddy, it's harder to get moving. This is where
  // the different friction factors are applied to 'trying to move'. In
  // p_mobj.c, the friction factors are applied as you coast and slow down.

  if (AMo.flags and (MF_NOGRAVITY or MF_NOCLIP) = 0) and
     (AMo.flags_ex and MF_EX_LOWGRAVITY = 0) then
  begin
    LFriction := AMo.friction;
    if LFriction = ORIG_FRICTION then            // normal floor

    else if LFriction > ORIG_FRICTION then       // ice
    begin
      result := AMo.movefactor;
      AMo.movefactor := ORIG_FRICTION_FACTOR;    // reset
    end
    else                                        // sludge
    begin

      // phares 3/11/98: you start off slowly, then increase as
      // you get better footing

      LMomentum := TMapUtilRoutines.P_AproxDistance(AMo.momx, AMo.momy);
      result := AMo.movefactor;
      if LMomentum > MORE_FRICTION_MOMENTUM shl 2 then
        result := result shl 3
      else if LMomentum > MORE_FRICTION_MOMENTUM shl 1 then
        result := result shl 2
      else if LMomentum > MORE_FRICTION_MOMENTUM then
        result := result shl 1;

      AMo.movefactor := ORIG_FRICTION_FACTOR;  // reset
    end;
  end;
end;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TPlayerExtrasData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      brsnd: integer = -1;
      brsnd2: integer = -1;
    class var
      rnd_breath: Integer;
  end;

//==============================================================================
//
// A_PlayerBreath
//
//==============================================================================
class procedure TPlayerExtrasRoutines.A_PlayerBreath(AP: Pplayer_t);
var
  LSndidx: integer;
begin
  if AP.health <= 0 then
    exit;

  if AP.playerstate = PST_DEAD then
    exit;

  if TTickState.LevelTime - AP.lastbreath < 3 * TICRATE + (TEngineRandomRoutines.C_Random(TPlayerExtrasData.rnd_breath) mod TICRATE) then
    exit;

  AP.lastbreath := TTickState.LevelTime;

  if TPlayerExtrasRoutines.allowplayerbreath then
  begin
    if AP.hardbreathtics > 0 then
    begin
      if TPlayerExtrasData.brsnd2 < 0 then
        TPlayerExtrasData.brsnd2 := TSoundsRoutines.S_GetSoundNumForName('player/breath2');
      LSndidx := TPlayerExtrasData.brsnd2;
    end
    else
    begin
      if TPlayerExtrasData.brsnd < 0 then
        TPlayerExtrasData.brsnd := TSoundsRoutines.S_GetSoundNumForName('player/breath');
      LSndidx := TPlayerExtrasData.brsnd;
    end;
    if LSndidx > 0 then
      TSoundRoutines.S_StartSound(AP.mo, LSndidx);
  end;
end;

//==============================================================================
//
// P_AngleTarget
//
//==============================================================================
class procedure TPlayerExtrasRoutines.P_AngleTarget(APlayer: Pplayer_t);
var
  LTicks: Cardinal;
  LAngle: angle_t;
  LDiff: angle_t;
begin
  if APlayer.angletargetticks <= 0 then
    exit;

  APlayer.cmd.angleturn := 0;
  LAngle := TRendererMain.R_PointToAngle2(APlayer.mo.x, APlayer.mo.y, APlayer.angletargetx, APlayer.angletargety);
  LDiff := APlayer.mo.angle - LAngle;

  LTicks := APlayer.angletargetticks;
  if LDiff > ANG180 then
  begin
    LDiff := ANGLE_MAX - LDiff;
    APlayer.mo.angle := APlayer.mo.angle + (LDiff div LTicks);
  end
  else
    APlayer.mo.angle := APlayer.mo.angle - (LDiff div LTicks);

  dec(APlayer.angletargetticks);
end;

//==============================================================================
//
// P_PlayerFaceMobj
//
//==============================================================================
class procedure TPlayerExtrasRoutines.P_PlayerFaceMobj(const APlayer: Pplayer_t; const AFace: Pmobj_t; const ATicks: integer);
begin
  APlayer.angletargetx := AFace.x;
  APlayer.angletargety := AFace.y;
  APlayer.angletargetticks := ATicks;
end;

end.
