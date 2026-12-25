{******************************************************************************}
{                                                                              }
{  DelphiDoom: Radix game - the bounces of the things in the engine            }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2024 by Jim Valavanis (original DelphiDoom, Rad-X)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of the bounces of P_XYMovement and P_ZMovement (p_mobj.pas of Rad-X)   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.RadixBounce;

{$I Doom32.inc}

interface

uses
  m_fixed,
  p_mobj_h;

type
  /// <summary>
  ///   The bounces of the things of Rad-X where the movement of the engine (TMobjGameRules.ZHitFloor,
  ///   ZHitCeiling, BlockedMove) asks the extension of the game: the decisions are the ones of
  ///   TRadixBounceRules, here the mobj is read and written. The fields that Rad-X added to the
  ///   mobj_t are custom parameters (A_LimitBounceControl: the count of bounces, and its presence is
  ///   MF3_EX_LIMITBOUNCECONTROL; A_WallBounceFactor: the factor, and its presence is
  ///   MF3_EX_WALLBOUNCEFACTOR)
  /// </summary>
  /// <remarks>Class of static methods: the path of every thing at every tic, no virtual call</remarks>
  TRadixBounceEngine = class sealed
  public
    /// <summary>
    ///   P_ZMovement, the thing is at or under the floor: the bounce on the floor. False when the
    ///   missile has exploded (a sky floor) and the movement is over. ABouncing tells that the thing
    ///   bounced
    /// </summary>
    class function FloorBounce(AMo: Pmobj_t; var ABouncing: Boolean): Boolean; static;
    /// <summary>
    ///   P_ZMovement, the thing is above the ceiling: the bounce on the ceiling, or the end of a
    ///   missile. False when the missile has exploded
    /// </summary>
    class function CeilingBounce(AMo: Pmobj_t; var ABouncing: Boolean): Boolean; static;
    /// <summary>
    ///   P_XYMovement, a thing with WALLBOUNCE (not a player) was blocked: it bounces on the line
    ///   (unless it is a wall that can be shot, or the thing is within the opening of a line with
    ///   two sides) or, with no line, scales its momentum and turns it. A missile that did not
    ///   bounce flies along the floor or the ceiling, is removed against a sky, or explodes.
    ///   Always true (all is done, also the explosion of the missile, as against a wall in
    ///   TMobjGameRules.BlockedMove); ARemoved is true when the missile has been removed and the
    ///   movement is over
    /// </summary>
    class function WallBounce(AMo: Pmobj_t; var AXmove, AYmove: fixed_t; var ARemoved: Boolean): Boolean; static;
  end;

implementation

uses
  d_delphi,
  doomdata,
  info_h,
  p_bouncing,
  p_local,
  p_map,
  p_mobj,
  p_params,
  p_setup,
  r_defs,
  r_main,
  r_sky,
  radix_codepointers,
  radix_walls,
  DelphiDoom.Engine.World.RadixSteps,
  DelphiDoom.Radix.Physics.Bounce;

type
  /// <summary>The helpers of this unit, as static methods (issue #266)</summary>
  TWorldRadixBounceLocalRoutines = class sealed
  public
    class procedure LoadState(AMo: Pmobj_t; var AState: TRadixBounceState); static;
    class procedure StoreState(AMo: Pmobj_t; const AState: TRadixBounceState); static;
  end;

class procedure TWorldRadixBounceLocalRoutines.LoadState(AMo: Pmobj_t; var AState: TRadixBounceState);
var
  LParameter: Pmobjcustomparam_t;
begin
  AState.Missile := AMo.flags and MF_MISSILE <> 0;
  AState.FloorBounce := AMo.flags3_ex and MF3_EX_FLOORBOUNCE <> 0;
  AState.CeilingBounce := AMo.flags3_ex and MF3_EX_CEILINGBOUNCE <> 0;
  AState.WallBounce := AMo.flags3_ex and MF3_EX_WALLBOUNCE <> 0;
  LParameter := TMobjParamRoutines.P_GetMobjCustomParam(AMo, S_PARAM_BOUNCECNT);
  AState.Limited := Assigned(LParameter);
  if AState.Limited then
    AState.Count := LParameter.value
  else
    AState.Count := 0;
  AState.MomentumZ := AMo.momz;
  AState.ReactionTime := AMo.reactiontime;
end;

class procedure TWorldRadixBounceLocalRoutines.StoreState(AMo: Pmobj_t; const AState: TRadixBounceState);
begin
  AMo.flags3_ex := AMo.flags3_ex and not MF3_EX_BOUNCE;
  if AState.FloorBounce then
    AMo.flags3_ex := AMo.flags3_ex or MF3_EX_FLOORBOUNCE;
  if AState.CeilingBounce then
    AMo.flags3_ex := AMo.flags3_ex or MF3_EX_CEILINGBOUNCE;
  if AState.WallBounce then
    AMo.flags3_ex := AMo.flags3_ex or MF3_EX_WALLBOUNCE;
  if AState.Limited then
    TMobjParamRoutines.P_SetMobjCustomParam(AMo, S_PARAM_BOUNCECNT, AState.Count);
  AMo.momz := AState.MomentumZ;
  AMo.reactiontime := AState.ReactionTime;
end;

class function TRadixBounceEngine.FloorBounce(AMo: Pmobj_t; var ABouncing: Boolean): Boolean;
var
  LState: TRadixBounceState;
begin
  // the thing at rest on the floor asks every tic: only a thing that bounces on floors has anything to do
  if AMo.flags3_ex and MF3_EX_FLOORBOUNCE = 0 then
  begin
    Result := True;
    Exit;
  end;
  TWorldRadixBounceLocalRoutines.LoadState(AMo, LState);
  LState.Bouncing := ABouncing;
  Result := TRadixBounceRules.FloorImpact(LState,
    Psubsector_t(AMo.subsector).sector.floorpic = TRendererSky.skyflatnum, TMobjBaseRoutines.P_GetThingFloorType(AMo) <> FLOOR_SOLID);
  ABouncing := LState.Bouncing;
  TWorldRadixBounceLocalRoutines.StoreState(AMo, LState);
  if not Result then
    TMobjBaseRoutines.P_ExplodeMissile(AMo);
end;

class function TRadixBounceEngine.CeilingBounce(AMo: Pmobj_t; var ABouncing: Boolean): Boolean;
var
  LState: TRadixBounceState;
begin
  if AMo.momz <= 0 then
  begin
    Result := True;
    Exit;
  end;
  // no bounce on ceilings: a missile explodes, the rest stops (no need to look for the count)
  if AMo.flags3_ex and MF3_EX_CEILINGBOUNCE = 0 then
  begin
    Result := AMo.flags and MF_MISSILE = 0;
    if Result then
    begin
      AMo.momz := 0;
      ABouncing := True;
    end
    else
      TMobjBaseRoutines.P_ExplodeMissile(AMo);
    Exit;
  end;
  TWorldRadixBounceLocalRoutines.LoadState(AMo, LState);
  LState.Bouncing := ABouncing;
  Result := TRadixBounceRules.CeilingImpact(LState, Psubsector_t(AMo.subsector).sector.ceilingpic = TRendererSky.skyflatnum);
  ABouncing := LState.Bouncing;
  if Result then
    TWorldRadixBounceLocalRoutines.StoreState(AMo, LState)
  else
    TMobjBaseRoutines.P_ExplodeMissile(AMo);
end;

class function TRadixBounceEngine.WallBounce(AMo: Pmobj_t; var AXmove, AYmove: fixed_t; var ARemoved: Boolean): Boolean;
var
  LState: TRadixBounceState;
  LLine: Pline_t;
  LFront, LBack: Psector_t;
  LSolid, LBounced: Boolean;
  LOpeningBottom, LOpeningTop: fixed_t;
  LParameter: Pmobjcustomparam_t;
  LSector: Psector_t;
begin
  ARemoved := False;
  Result := True;
  LLine := TMapCheck.BounceLine;
  if Assigned(LLine) then
  begin
    LSolid := (LLine.flags and ML_BLOCKING <> 0) or (LLine.sidenum[1] = -1) or (LLine.sidenum[0] = -1);
    LOpeningBottom := 0;
    LOpeningTop := 0;
    if not LSolid then
    begin
      LFront := TSetupBaseRoutines.sides[LLine.sidenum[0]].sector;
      LBack := TSetupBaseRoutines.sides[LLine.sidenum[1]].sector;
      LOpeningTop := LFront.ceilingheight;
      if LBack.ceilingheight < LOpeningTop then
        LOpeningTop := LBack.ceilingheight;
      LOpeningBottom := LFront.floorheight;
      if LBack.floorheight > LOpeningBottom then
        LOpeningBottom := LBack.floorheight;
    end;
    LBounced := TRadixBounceRules.BouncesOnLine(LSolid, TRadixWallsRoutines.RX_ShootableLine(TDelphiRoutines.pDiff(LLine, @TSetupBaseRoutines.lines[0], SizeOf(line_t))),
      AMo.z, LOpeningBottom, LOpeningTop);
    if LBounced then
      TBouncingRoutines.P_WallBounceMobj(AMo, LLine);
  end
  else if TRadixStepEngine.FailedInAir then
    // a step of the missile left the air of the sector: no wall to bounce on (tmfailfromptinair of Rad-X)
    LBounced := False
  else
  begin
    // not a line: scale the momentum, then turn it on the axis that is blocked
    LBounced := True;
    LParameter := TMobjParamRoutines.P_GetMobjCustomParam(AMo, S_PARAM_WALLBOUNCEFACTOR);
    if Assigned(LParameter) then
    begin
      AMo.momx := TRadixBounceRules.SlowDown(AMo.momx, True, LParameter.value);
      AMo.momy := TRadixBounceRules.SlowDown(AMo.momy, True, LParameter.value);
    end
    else
    begin
      AMo.momx := TRadixBounceRules.SlowDown(AMo.momx, False, 0);
      AMo.momy := TRadixBounceRules.SlowDown(AMo.momy, False, 0);
    end;
    TRadixBounceRules.Mirror(AMo.momx, AMo.momy, TMapBaseRoutines.P_TryMove(AMo, AMo.x - AXmove, AYmove + AMo.y));
    AMo.angle := TRendererMain.R_PointToAngle2(0, 0, -AMo.momx, -AMo.momy);
  end;

  // read after the movement: P_WallBounceMobj and P_TryMove ran
  TWorldRadixBounceLocalRoutines.LoadState(AMo, LState);
  if LBounced then
  begin
    TRadixBounceRules.Resolve(LState);
    TWorldRadixBounceLocalRoutines.StoreState(AMo, LState);
    AXmove := 0;
    AYmove := 0;
  end
  else if LState.Missile then
  begin
    LSector := Psubsector_t(AMo.subsector).sector;
    case TRadixBounceRules.MissileSkim(LState.FloorBounce, LState.CeilingBounce, AMo.z <= AMo.floorz,
      AMo.z >= AMo.ceilingz, LSector.floorpic = TRendererSky.skyflatnum, LSector.ceilingpic = TRendererSky.skyflatnum) of
      TRadixMissileSkim.Explode:
        // as the missile of the engine against a wall (TMobjGameRules.BlockedMove): not against a sky
        if (Assigned(TMapCheck.CeilingLine)) and (Assigned(TMapCheck.CeilingLine.backsector)) and
           (TMapCheck.CeilingLine.backsector.ceilingpic = TRendererSky.skyflatnum) and
           (AMo.z > TMapCheck.CeilingLine.backsector.ceilingheight) then
        begin
          TMobjBaseRoutines.P_RemoveMobj(AMo);
          ARemoved := True;
        end
        else
          TMobjBaseRoutines.P_ExplodeMissile(AMo);
      TRadixMissileSkim.Remove:
        begin
          TMobjBaseRoutines.P_RemoveMobj(AMo);
          ARemoved := True;
        end;
      TRadixMissileSkim.Up:
        AMo.momz := AMo.info.speed;
      TRadixMissileSkim.Down:
        AMo.momz := -AMo.info.speed;
    end;
  end;
end;

end.
