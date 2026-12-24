//------------------------------------------------------------------------------
//
//  DelphiHexen is a source port of the game Hexen and it is
//  based on original Linux Doom as published by "id Software", on
//  Hexen source as published by "Raven" software and DelphiDoom
//  as published by Jim Valavanis.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit po_man;

{$I Doom32.inc}

interface

uses
  d_delphi,
  d_think,
  m_fixed,
  r_defs,
  tables;

type
  podoortype_t = (
    PODOOR_NONE,
    PODOOR_SLIDE,
    PODOOR_SWING
  );

const
{$IFDEF HEXEN}
  PO_ANCHOR_TYPE = 3000;
  PO_SPAWN_TYPE = 3001;
  PO_SPAWNCRUSH_TYPE = 3002;
{$ELSE}
  PO_ANCHOR_TYPE = 9300;
  PO_SPAWN_TYPE = 9301;
  PO_SPAWNCRUSH_TYPE = 9302;
{$ENDIF}

type
  polyevent_t = record
    thinker: thinker_t;
    polyobj: integer;
    speed: integer;
    dist: integer;
    angle: angle_t;
    xSpeed: fixed_t; // for sliding walls
    ySpeed: fixed_t;
  end;
  Ppolyevent_t = ^polyevent_t;

type
  polydoor_t = record
    thinker: thinker_t;
    polyobj: integer;
    speed: integer;
    dist: integer;
    totalDist: integer;
    direction: integer;
    xSpeed, ySpeed: fixed_t;
    tics: integer;
    waitTics: integer;
    _type: podoortype_t;
    close: boolean;
  end;
  Ppolydoor_t = ^polydoor_t;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TPolyobjRoutines = class sealed
  public
    class var
      PolyBlockMap: Ppolyblock_tPArray;
      po_NumPolyobjs: integer;
      polyobjs: Ppolyobj_tArray; // list of all poly-objects on the level
  public
    //==============================================================================
    //
    // PO_MovePolyobj
    //
    //==============================================================================
    /// <summary>
    ///   Moves polyobj number num by x and y map units: unlinks it from the blockmap, shifts the first vertex of each
    ///   seg and the line bounding boxes, then checks every seg for things in the way. If any thing blocks, the shift
    ///   is undone and False is returned; otherwise the start spot is updated, the polyobj is linked again and True
    ///   is returned. Raises I_Error for an unknown number.
    /// </summary>
    class function PO_MovePolyobj(ANum: integer; AX, AY: integer): boolean; static;

    //==============================================================================
    //
    // PO_MovePolyIntrpl
    //
    //==============================================================================
    /// <summary>
    ///   Interpolation helper: places the first vertex of every seg of po at its original point plus the current
    ///   interpolated offset po.x and po.y, then updates the bounding box of each linedef once. It does no collision
    ///   check.
    /// </summary>
    class procedure PO_MovePolyIntrpl(APo: Ppolyobj_t); static;

    //==============================================================================
    //
    // PO_RotatePolyobj
    //
    //==============================================================================
    /// <summary>
    ///   Rotates polyobj number num by angle around its start spot: unlinks it, rotates its segs, updates them and
    ///   checks that no thing blocks it. Returns False after restoring the previous position if blocked, True
    ///   otherwise. Raises I_Error for an unknown number.
    /// </summary>
    class function PO_RotatePolyobj(ANum: integer; AAngle: angle_t): boolean; static;

    //==============================================================================
    //
    // PO_RotatePolyIntrpl
    //
    //==============================================================================
    /// <summary>
    ///   Interpolation helper: recomputes the seg vertices of po from their original points rotated around the start
    ///   spot by the precise fixed point angle stored in po.angle, for drawing between two game tics. It does not
    ///   test collisions.
    /// </summary>
    class procedure PO_RotatePolyIntrpl(APo: Ppolyobj_t); static;

    //==============================================================================
    //
    // PO_SaveSegsIntrpl
    //
    //==============================================================================
    /// <summary>
    ///   Saves the first vertex and the angle of every non miniseg of po in its saveSegs array, so the real position
    ///   can be restored after the interpolated one was drawn.
    /// </summary>
    class procedure PO_SaveSegsIntrpl(APo: Ppolyobj_t); static;

    //==============================================================================
    //
    // PO_RestoreSegsIntrpl
    //
    //==============================================================================
    /// <summary>
    ///   Puts back the vertices and angles saved by PO_SaveSegsIntrpl into the segs of po and refreshes the linedef
    ///   bounding boxes once each, undoing the interpolated position after rendering.
    /// </summary>
    class procedure PO_RestoreSegsIntrpl(APo: Ppolyobj_t); static;

    //==============================================================================
    //
    // PO_Init
    //
    //==============================================================================
    /// <summary>
    ///   Called at level load with the THINGS lump number: allocates the polyobj table in level memory, spawns a
    ///   polyobj for every spawn thing (PO_SPAWN_TYPE, or PO_SPAWNCRUSH_TYPE for crushing ones), moves each to its
    ///   start spot using the anchor things, checks that every polyobj got an anchor (I_Error otherwise) and builds
    ///   the polyobj blockmap.
    /// </summary>
    class procedure PO_Init(ALump: integer); static;

    //==============================================================================
    //
    // PO_Busy
    //
    //==============================================================================
    /// <summary>
    ///   Returns True while polyobj number polyobj has a special thinker running (specialdata is not nil). Used to
    ///   know whether the polyobj is still moving or rotating. The number must be valid.
    /// </summary>
    class function PO_Busy(APolyobj: integer): boolean; static;

    //==============================================================================
    //
    // EVH_RotatePoly
    //
    //==============================================================================
    /// <summary>
    ///   Starts a rotation thinker (TH_RotatePoly) for the polyobj in args[0], with speed from args[1], rotation
    ///   angle from args[2] (255 makes it perpetual) and the given direction. Also starts the mirror polyobjs with
    ///   the reverse direction. Fails with False if the polyobj is already moving unless overriden is set. Starts the
    ///   door sound sequence in Hexen.
    /// </summary>
    class function EVH_RotatePoly(ALine: Pline_t; AArgs: PByteArray; ADirection: integer;
      AOverriden: boolean): boolean; static;

    //==============================================================================
    //
    // EVH_MovePoly
    //
    //==============================================================================
    /// <summary>
    ///   Starts a movement thinker (TH_MovePoly) for the polyobj in args[0] with speed args[1], angle args[2] and
    ///   distance args[3] (times eight when timesEight is set), splitting the speed into x and y parts. Mirror
    ///   polyobjs get the opposite angle. Returns False if already moving and not overriden.
    /// </summary>
    class function EVH_MovePoly(ALine: Pline_t; AArgs: PByteArray; ATimesEight: boolean;
      AOverriden: boolean): boolean; static;

    //==============================================================================
    //
    // EVH_OpenPolyDoor
    //
    //==============================================================================
    /// <summary>
    ///   Starts a polyobj door thinker (TH_PolyDoor) for the polyobj in args[0]: a sliding door moves along an angle
    ///   for a distance and waits, a swinging door rotates; the parameters are read from args depending on the type.
    ///   Mirror polyobjs are started as well. Returns False if the polyobj is already moving.
    /// </summary>
    class function EVH_OpenPolyDoor(ALine: Pline_t; AArgs: PByteArray; AType: podoortype_t): boolean; static;

    //==============================================================================
    //
    // TH_RotatePoly
    //
    //==============================================================================
    /// <summary>
    ///   Thinker function of a rotating polyobj: calls PO_RotatePolyobj each tic and, unless the rotation is
    ///   perpetual, reduces the remaining distance. When it is spent it clears specialdata, stops the sound, notifies
    ///   the ACS scripts with P_PolyobjFinished and removes itself; near the end it slows the speed.
    /// </summary>
    class procedure TH_RotatePoly(APe: Ppolyevent_t); static;

    //==============================================================================
    //
    // TH_MovePoly
    //
    //==============================================================================
    /// <summary>
    ///   Thinker function of a sliding polyobj: calls PO_MovePolyobj with the x and y speeds each tic and decreases
    ///   the remaining distance. At the end it clears specialdata, stops the sound, calls P_PolyobjFinished and
    ///   removes the thinker; the last step is shortened so it does not overshoot.
    /// </summary>
    class procedure TH_MovePoly(APe: Ppolyevent_t); static;

    //==============================================================================
    //
    // TH_PolyDoor
    //
    //==============================================================================
    /// <summary>
    ///   Thinker function of a polyobj door: waits while its tics counter runs, then slides or swings the polyobj.
    ///   When it reaches the end it waits and closes again; if blocked while closing it reopens, unless it is a
    ///   crusher, and when finished it clears specialdata, calls P_PolyobjFinished and removes itself.
    /// </summary>
    class procedure TH_PolyDoor(APd: Ppolydoor_t); static;
  end;

implementation

uses
  doomdata,
  i_system,
  DelphiDoom.MathCore.Types,
  p_mobj_h,
  p_tick,
  p_local,
  p_setup,
  p_acs,
  p_map,
  p_inter,
  p_maputl,
  p_udmf,
  r_main,
{$IFDEF HEXEN}
  s_sndseq,
{$ELSE}
  s_sound,
  sounddata,
{$ENDIF}
  w_wad,
  z_zone;

const
  PO_LINE_START = 1; // polyobj line start special
  PO_LINE_EXPLICIT = 5;

// MACROS ------------------------------------------------------------------

const
  PO_MAXPOLYSEGS = 64;

// PRIVATE DATA DEFINITIONS ------------------------------------------------
type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TPoManData = class sealed
  public
    class var
      PolySegCount: integer;
      PolyStartX: fixed_t;
      PolyStartY: fixed_t;
  end;

// CODE --------------------------------------------------------------------

// ===== Higher Level Poly Interface code =====

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TPolyobjLocalRoutines = class sealed
  public
    class function GetPolyobj(APolyNum: integer): Ppolyobj_t; static;
    class function GetPolyobjMirror(APoly: integer; AMir: PInteger): integer; static;
    class procedure ThrustMobj(AMobj: Pmobj_t; ASeg: Pseg_t; APo: Ppolyobj_t); static;
    class procedure UpdateSegBBox(ASeg: Pseg_t); static;
    class procedure UnLinkPolyobj(APo: Ppolyobj_t); static;
    class procedure LinkPolyobj(APo: Ppolyobj_t); static;
    class function PO_CheckMobjBlocking(ASeg: Pseg_t; APo: Ppolyobj_t): boolean; static;
    class procedure RotatePt(AAn: angle_t; AX, AY: Pfixed_t; AStartSpotX, AStartSpotY: fixed_t); static;
    class procedure RotatePtFixed(AAn: angle_t; AX, AY: Pfixed_t; AStartSpotX, AStartSpotY: fixed_t); static;
    class procedure InitBlockMap; static;
    class procedure IterFindPolySegs(AX, AY: integer; ASegList: PPseg_t); static;
    class procedure SpawnPolyobj(AIndex: integer; ATag: integer; ACrush: boolean); static;
    class procedure TranslateToStartSpot(ATag: integer; AOriginX, AOriginY: integer); static;
  end;

//==============================================================================
//
// GetPolyobj
//
//==============================================================================
class function TPolyobjLocalRoutines.GetPolyobj(APolyNum: integer): Ppolyobj_t;
var
  LI: integer;
begin
  for LI := 0 to TPolyobjRoutines.po_NumPolyobjs - 1 do
  begin
    if TPolyobjRoutines.polyobjs[LI].tag = APolyNum then
    begin
      result := @TPolyobjRoutines.polyobjs[LI];
      exit;
    end;
  end;
  result := nil;
end;

//==============================================================================
//
// GetPolyobjMirror
//
//==============================================================================
class function TPolyobjLocalRoutines.GetPolyobjMirror(APoly: integer; AMir: PInteger): integer;
var
  LI: integer;
begin
  for LI := 0 to TPolyobjRoutines.po_NumPolyobjs - 1 do
  begin
    if TPolyobjRoutines.polyobjs[LI].tag = APoly then
    begin
      result := TPolyobjRoutines.polyobjs[LI].segs^.linedef.arg2; // JVAL SOS
      AMir^ := result;
      exit;
    end;
  end;
  result := 0;
  AMir^ := 0;
end;

// ===== Polyobj Event Code =====

//==============================================================================
//
// TH_RotatePoly
//
//==============================================================================
class procedure TPolyobjRoutines.TH_RotatePoly(APe: Ppolyevent_t);
var
  LAbsSpeed: integer;
  LPoly: Ppolyobj_t;
begin
  if PO_RotatePolyobj(APe.polyobj, APe.speed) then
  begin
    LAbsSpeed := abs(APe.speed);

    if APe.dist = -1 then
    begin // perpetual polyobj
      exit;
    end;

    APe.dist := APe.dist - LAbsSpeed;
    if APe.dist <= 0 then
    begin
      LPoly := TPolyobjLocalRoutines.GetPolyobj(APe.polyobj);
      if LPoly.specialdata = APe then
      begin
        LPoly.specialdata := nil;
      end;
{$IFDEF HEXEN}
      TSoundSequenceRoutines.S_StopSequence(Pmobj_t(@LPoly.startSpot));
{$ELSE}
      TSoundRoutines.S_StopSound(@LPoly.startSpot);
{$ENDIF}
      TAcsScriptRoutines.P_PolyobjFinished(LPoly.tag);
      TTickRoutines.P_RemoveThinker(@APe.thinker);
    end;
    if APe.dist < LAbsSpeed then
    begin
      if APe.speed < 0 then
        APe.speed := -APe.dist * APe.speed
      else
        APe.speed := APe.dist * APe.speed;
    end;
  end;
end;

//==============================================================================
//
// EVH_RotatePoly
//
//==============================================================================
class function TPolyobjRoutines.EVH_RotatePoly(ALine: Pline_t; AArgs: PByteArray; ADirection: integer;
  AOverriden: boolean): boolean;
var
  LMirror: integer;
  LPolyNum: integer;
  LPe: Ppolyevent_t;
  LPoly: Ppolyobj_t;
begin
  LPolyNum := AArgs[0];
  LPoly := TPolyobjLocalRoutines.GetPolyobj(LPolyNum);
  if Assigned(LPoly) then
  begin
    if (Assigned(LPoly.specialdata)) and not AOverriden then
    begin // poly is already moving
      result := false;
      exit;
    end;
  end
  else
    I_Error('EV_RotatePoly(): Invalid polyobj num: %d', [LPolyNum]);

  LPe := TZoneRoutines.Z_Malloc(SizeOf(polyevent_t), PU_LEVSPEC, nil);
  TTickRoutines.P_AddThinker(@LPe.thinker);
  LPe.thinker._function.acp1 := @TH_RotatePoly;
  LPe.polyobj := LPolyNum;
  if AArgs[2] <> 0 then
  begin
    if AArgs[2] = 255 then
      LPe.dist := -1
    else
      LPe.dist := AArgs[2] * (ANG90 div 64); // Angle
  end
  else
    LPe.dist := -2;
  LPe.speed := TDelphiRoutines._SHR(AArgs[1] * ADirection * (ANG90 div 64), 3);
  LPoly.specialdata := LPe;
{$IFDEF HEXEN}
  TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@LPoly.startSpot), Ord(SEQ_DOOR_STONE) + LPoly.seqType);
{$ELSE}
  TSoundRoutines.S_StartSound(@LPoly.startSpot, LPoly.seqType);
{$ENDIF}

  while TPolyobjLocalRoutines.GetPolyobjMirror(LPolyNum, @LMirror) <> 0 do
  begin
    LPoly := TPolyobjLocalRoutines.GetPolyobj(LMirror);
    if (Assigned(LPoly)) and (Assigned(LPoly.specialdata)) and not AOverriden then
    begin // mirroring poly is already in motion
      break;
    end;
    LPe := TZoneRoutines.Z_Malloc(SizeOf(polyevent_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@LPe.thinker);
    LPe.thinker._function.acp1 := @TH_RotatePoly;
    LPoly.specialdata := LPe;
    LPe.polyobj := LMirror;
    if AArgs[2] <> 0 then
    begin
      if AArgs[2] = 255 then
      begin
        LPe.dist := -1;
      end
      else
      begin
        LPe.dist := AArgs[2] * (ANG90 div 64); // Angle
      end;
    end
    else
    begin
      LPe.dist := -2;
    end;
    LPoly := TPolyobjLocalRoutines.GetPolyobj(LPolyNum);
    if Assigned(LPoly) then
    begin
      LPoly.specialdata := LPe;
    end
    else
    begin
      I_Error('EV_RotatePoly(): Invalid polyobj num: %d', [LPolyNum]);
    end;
    ADirection := -ADirection;
    LPe.speed := TDelphiRoutines._SHR(AArgs[1] * ADirection * (ANG90 div 64), 3);
    LPolyNum := LMirror;
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@LPoly.startSpot), Ord(SEQ_DOOR_STONE) + LPoly.seqType);
{$ELSE}
    TSoundRoutines.S_StartSound(@LPoly.startSpot, LPoly.seqType);
{$ENDIF}
  end;
  result := true;
end;

//==============================================================================
//
// TH_MovePoly
//
//==============================================================================
class procedure TPolyobjRoutines.TH_MovePoly(APe: Ppolyevent_t);
var
  LAbsSpeed: integer;
  LPoly: Ppolyobj_t;
begin
  if PO_MovePolyobj(APe.polyobj, APe.xSpeed, APe.ySpeed) then
  begin
    LAbsSpeed := abs(APe.speed);
    APe.dist := APe.dist - LAbsSpeed;
    if APe.dist <= 0 then
    begin
      LPoly := TPolyobjLocalRoutines.GetPolyobj(APe.polyobj);
      if LPoly.specialdata = APe then
      begin
        LPoly.specialdata := nil;
      end;
{$IFDEF HEXEN}
      TSoundSequenceRoutines.S_StopSequence(Pmobj_t(@LPoly.startSpot));
{$ELSE}
      TSoundRoutines.S_StopSound(@LPoly.startSpot);
{$ENDIF}
      TAcsScriptRoutines.P_PolyobjFinished(LPoly.tag);
      TTickRoutines.P_RemoveThinker(@APe.thinker);
    end;
    if APe.dist < LAbsSpeed then
    begin
      if APe.speed < 0 then
        APe.speed := -APe.dist * APe.speed
      else
        APe.speed := APe.dist * APe.speed;
      APe.xSpeed := TEngineFixedRoutines.FixedMul(APe.speed, TEngineTableRoutines.finecosine[APe.angle]);
      APe.ySpeed := TEngineFixedRoutines.FixedMul(APe.speed, TEngineTableRoutines.finesine[APe.angle]);
    end;
  end;
end;

//==============================================================================
//
// EVH_MovePoly
//
//==============================================================================
class function TPolyobjRoutines.EVH_MovePoly(ALine: Pline_t; AArgs: PByteArray; ATimesEight: boolean;
  AOverriden: boolean): boolean;
var
  LMirror: integer;
  LPolyNum: integer;
  LPe: Ppolyevent_t;
  LPoly: Ppolyobj_t;
  LAn: angle_t;
begin
  LPolyNum := AArgs[0];
  LPoly := TPolyobjLocalRoutines.GetPolyobj(LPolyNum);
  if Assigned(LPoly) then
  begin
    if (Assigned(LPoly.specialdata)) and not AOverriden then
    begin // poly is already moving
      result := false;
      exit;
    end;
  end
  else
    I_Error('EV_MovePoly(): Invalid polyobj num: %d', [LPolyNum]);
  LPe := TZoneRoutines.Z_Malloc(SizeOf(polyevent_t), PU_LEVSPEC, nil);
  TTickRoutines.P_AddThinker(@LPe.thinker);
  LPe.thinker._function.acp1 := @TH_MovePoly;
  LPe.polyobj := LPolyNum;
  if ATimesEight then
    LPe.dist := AArgs[3] * 8 * FRACUNIT
  else
    LPe.dist := AArgs[3] * FRACUNIT; // Distance
  LPe.speed := AArgs[1] * (FRACUNIT div 8);
  LPoly.specialdata := LPe;

  LAn := AArgs[2] * (ANG90 div 64);

  LPe.angle := LAn shr ANGLETOFINESHIFT;
  LPe.xSpeed := TEngineFixedRoutines.FixedMul(LPe.speed, TEngineTableRoutines.finecosine[LPe.angle]);
  LPe.ySpeed := TEngineFixedRoutines.FixedMul(LPe.speed, TEngineTableRoutines.finesine[LPe.angle]);
{$IFDEF HEXEN}
  TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@LPoly.startSpot), Ord(SEQ_DOOR_STONE) + LPoly.seqType);
{$ELSE}
  TSoundRoutines.S_StartSound(@LPoly.startSpot, LPoly.seqType);
{$ENDIF}

  while TPolyobjLocalRoutines.GetPolyobjMirror(LPolyNum, @LMirror) <> 0 do
  begin
    LPoly := TPolyobjLocalRoutines.GetPolyobj(LMirror);
    if (Assigned(LPoly)) and (Assigned(LPoly.specialdata)) and not AOverriden then
    begin // mirroring poly is already in motion
      break;
    end;
    LPe := TZoneRoutines.Z_Malloc(SizeOf(polyevent_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@LPe.thinker);
    LPe.thinker._function.acp1 := @TH_MovePoly;
    LPe.polyobj := LMirror;
    LPoly.specialdata := LPe;
    if ATimesEight then
      LPe.dist := AArgs[3] * 8 * FRACUNIT
    else
      LPe.dist := AArgs[3] * FRACUNIT; // Distance
    LPe.speed := AArgs[1] * (FRACUNIT div 8);
    LAn := LAn + ANG180; // reverse the angle
    LPe.angle := LAn shr ANGLETOFINESHIFT;
    LPe.xSpeed := TEngineFixedRoutines.FixedMul(LPe.speed, TEngineTableRoutines.finecosine[LPe.angle]);
    LPe.ySpeed := TEngineFixedRoutines.FixedMul(LPe.speed, TEngineTableRoutines.finesine[LPe.angle]);
    LPolyNum := LMirror;
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@LPoly.startSpot), Ord(SEQ_DOOR_STONE) + LPoly.seqType);
{$ELSE}
    TSoundRoutines.S_StartSound(@LPoly.startSpot, LPoly.seqType);
{$ENDIF}
  end;
  result := true;
end;

//==============================================================================
//
// TH_PolyDoor
//
//==============================================================================
class procedure TPolyobjRoutines.TH_PolyDoor(APd: Ppolydoor_t);
var
  LAbsSpeed: integer;
  LPoly: Ppolyobj_t;
begin
  if APd.tics <> 0 then
  begin
    dec(APd.tics);
    if APd.tics = 0 then
    begin
      LPoly := TPolyobjLocalRoutines.GetPolyobj(APd.polyobj);
{$IFDEF HEXEN}
      TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@LPoly.startSpot), Ord(SEQ_DOOR_STONE) + LPoly.seqType);
{$ELSE}
      TSoundRoutines.S_StartSound(@LPoly.startSpot, LPoly.seqType);
{$ENDIF}
    end;
    exit;
  end;

  case APd._type of
    PODOOR_SLIDE:
      begin
        if PO_MovePolyobj(APd.polyobj, APd.xSpeed, APd.ySpeed) then
        begin
          LAbsSpeed := abs(APd.speed);
          APd.dist := APd.dist - LAbsSpeed;
          if APd.dist <= 0 then
          begin
            LPoly := TPolyobjLocalRoutines.GetPolyobj(APd.polyobj);
{$IFDEF HEXEN}
            TSoundSequenceRoutines.S_StopSequence(Pmobj_t(@LPoly.startSpot));
{$ELSE}
            TSoundRoutines.S_StopSound(@LPoly.startSpot);
{$ENDIF}
            if not APd.close then
            begin
              APd.dist := APd.totalDist;
              APd.close := true;
              APd.tics := APd.waitTics;
              APd.direction := (ANGLE_MAX shr ANGLETOFINESHIFT) - APd.direction;
              APd.xSpeed := -APd.xSpeed;
              APd.ySpeed := -APd.ySpeed;
            end
            else
            begin
              if LPoly.specialdata = APd then
                LPoly.specialdata := nil;
              TAcsScriptRoutines.P_PolyobjFinished(LPoly.tag);
              TTickRoutines.P_RemoveThinker(@APd.thinker);
            end;
          end;
        end
        else
        begin
          LPoly := TPolyobjLocalRoutines.GetPolyobj(APd.polyobj);
          if LPoly.crush or not APd.close then
          begin // continue moving if the poly is a crusher, or is opening
            exit;
          end
          else
          begin // open back up
            APd.dist := APd.totalDist - APd.dist;
            APd.direction := (ANGLE_MAX shr ANGLETOFINESHIFT) - APd.direction;
            APd.xSpeed := -APd.xSpeed;
            APd.ySpeed := -APd.ySpeed;
            APd.close := false;
{$IFDEF HEXEN}
            TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@LPoly.startSpot), Ord(SEQ_DOOR_STONE) + LPoly.seqType);
{$ELSE}
            TSoundRoutines.S_StartSound(@LPoly.startSpot, LPoly.seqType);
{$ENDIF}
          end;
        end;
      end;
    PODOOR_SWING:
      begin
        if PO_RotatePolyobj(APd.polyobj, APd.speed) then
        begin
          LAbsSpeed := abs(APd.speed);
          if APd.dist = -1 then
          begin // perpetual polyobj
            exit;
          end;
          APd.dist := APd.dist - LAbsSpeed;
          if APd.dist <= 0 then
          begin
            LPoly := TPolyobjLocalRoutines.GetPolyobj(APd.polyobj);
{$IFDEF HEXEN}
            TSoundSequenceRoutines.S_StopSequence(Pmobj_t(@LPoly.startSpot));
{$ELSE}
            TSoundRoutines.S_StopSound(@LPoly.startSpot);
{$ENDIF}
            if not APd.close then
            begin
              APd.dist := APd.totalDist;
              APd.close := true;
              APd.tics := APd.waitTics;
              APd.speed := -APd.speed;
            end
            else
            begin
              if LPoly.specialdata = APd then
                LPoly.specialdata := nil;
              TAcsScriptRoutines.P_PolyobjFinished(LPoly.tag);
              TTickRoutines.P_RemoveThinker(@APd.thinker);
            end;
          end;
        end
        else
        begin
          LPoly := TPolyobjLocalRoutines.GetPolyobj(APd.polyobj);
          if LPoly.crush or not APd.close then
          begin // continue moving if the poly is a crusher, or is opening
            exit;
          end
          else
          begin // open back up and rewait
            APd.dist := APd.totalDist - APd.dist;
            APd.speed := -APd.speed;
            APd.close := false;
{$IFDEF HEXEN}
            TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@LPoly.startSpot), Ord(SEQ_DOOR_STONE) + LPoly.seqType);
{$ELSE}
            TSoundRoutines.S_StartSound(@LPoly.startSpot, LPoly.seqType);
{$ENDIF}
          end;
        end;
      end;
  end;
end;

//==============================================================================
//
// EVH_OpenPolyDoor
//
//==============================================================================
class function TPolyobjRoutines.EVH_OpenPolyDoor(ALine: Pline_t; AArgs: PByteArray; AType: podoortype_t): boolean;
var
  LMirror: integer;
  LPolyNum: integer;
  LPd: Ppolydoor_t;
  LPoly: Ppolyobj_t;
  LAn: angle_t;
begin
  LPolyNum := AArgs[0];
  LPoly := TPolyobjLocalRoutines.GetPolyobj(LPolyNum);
  if Assigned(LPoly) then
  begin
    if Assigned(LPoly.specialdata) then
    begin // poly is already moving
      result := false;
      exit;
    end;
  end
  else
    I_Error('EV_OpenPolyDoor(): Invalid polyobj num: %d', [LPolyNum]);

  LPd := TZoneRoutines.Z_Malloc(SizeOf(polydoor_t), PU_LEVSPEC, nil);
  TDelphiRoutines.memset(LPd, 0, SizeOf(polydoor_t));
  TTickRoutines.P_AddThinker(@LPd.thinker);
  LPd.thinker._function.acp1 := @TH_PolyDoor;
  LPd._type := AType;
  LPd.polyobj := LPolyNum;
  LAn := 0; // JVAL: Avoid compiler warning
  if AType = PODOOR_SLIDE then
  begin
    LPd.waitTics := AArgs[4];
    LPd.speed := AArgs[1] * (FRACUNIT div 8);
    LPd.totalDist := AArgs[3] * FRACUNIT; // Distance
    LPd.dist := LPd.totalDist;
    LAn := AArgs[2] * (ANG90 div 64);
    LPd.direction := LAn shr ANGLETOFINESHIFT;
    LPd.xSpeed := TEngineFixedRoutines.FixedMul(LPd.speed, TEngineTableRoutines.finecosine[LPd.direction]);
    LPd.ySpeed := TEngineFixedRoutines.FixedMul(LPd.speed, TEngineTableRoutines.finesine[LPd.direction]);
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@LPoly.startSpot), Ord(SEQ_DOOR_STONE) + LPoly.seqType);
{$ELSE}
    TSoundRoutines.S_StartSound(@LPoly.startSpot, LPoly.seqType);
{$ENDIF}
  end
  else if AType = PODOOR_SWING then
  begin
    LPd.waitTics := AArgs[3];
    // ADD:  PODOOR_SWINGL, PODOOR_SWINGR
    if AArgs[4] = 0 then
      LPd.direction := 1
    else
      LPd.direction := -1;
    LPd.speed := TDelphiRoutines._SHR3(AArgs[1] * LPd.direction * (ANG90 div 64));
    LPd.totalDist := AArgs[2] * (ANG90 div 64);
    LPd.dist := LPd.totalDist;
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@LPoly.startSpot), Ord(SEQ_DOOR_STONE) + LPoly.seqType);
{$ELSE}
    TSoundRoutines.S_StartSound(@LPoly.startSpot, LPoly.seqType);
{$ENDIF}
  end;

  LPoly.specialdata := LPd;

  while TPolyobjLocalRoutines.GetPolyobjMirror(LPolyNum, @LMirror) <> 0 do
  begin
    LPoly := TPolyobjLocalRoutines.GetPolyobj(LMirror);
    if (Assigned(LPoly)) and (Assigned(LPoly.specialdata)) then
    begin // mirroring poly is already in motion
      break;
    end;
    LPd := TZoneRoutines.Z_Malloc(SizeOf(polydoor_t), PU_LEVSPEC, nil);
    TDelphiRoutines.memset(LPd, 0, SizeOf(polydoor_t));
    TTickRoutines.P_AddThinker(@LPd.thinker);
    LPd.thinker._function.acp1 := @TH_PolyDoor;
    LPd.polyobj := LMirror;
    LPd._type := AType;
    LPoly.specialdata := LPd;
    if AType = PODOOR_SLIDE then
    begin
      LPd.waitTics := AArgs[4];
      LPd.speed := AArgs[1] * (FRACUNIT div 8);
      LPd.totalDist := AArgs[3] * FRACUNIT; // Distance
      LPd.dist := LPd.totalDist;
      LAn := LAn + ANG180; // reverse the angle
      LPd.direction := LAn shr ANGLETOFINESHIFT;
      LPd.xSpeed := TEngineFixedRoutines.FixedMul(LPd.speed, TEngineTableRoutines.finecosine[LPd.direction]);
      LPd.ySpeed := TEngineFixedRoutines.FixedMul(LPd.speed, TEngineTableRoutines.finesine[LPd.direction]);
{$IFDEF HEXEN}
      TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@LPoly.startSpot), Ord(SEQ_DOOR_STONE) + LPoly.seqType);
{$ELSE}
      TSoundRoutines.S_StartSound(@LPoly.startSpot, LPoly.seqType);
{$ENDIF}
    end
    else if AType = PODOOR_SWING then
    begin
      LPd.waitTics := AArgs[3];
      // ADD:  same as above
      if AArgs[4] = 0 then
        LPd.direction := -1
      else
        LPd.direction := 1;
      LPd.speed := TDelphiRoutines._SHR(AArgs[1] * LPd.direction * (ANG90 div 64), 3);
      LPd.totalDist := AArgs[2] * (ANG90 div 64);
      LPd.dist := LPd.totalDist;
{$IFDEF HEXEN}
      TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@LPoly.startSpot), Ord(SEQ_DOOR_STONE) + LPoly.seqType);
{$ELSE}
      TSoundRoutines.S_StartSound(@LPoly.startSpot, LPoly.seqType);
{$ENDIF}
    end;
    LPolyNum := LMirror;
  end;
  result := true;
end;

//==============================================================================
//
// ThrustMobj
//
//==============================================================================
class procedure TPolyobjLocalRoutines.ThrustMobj(AMobj: Pmobj_t; ASeg: Pseg_t; APo: Ppolyobj_t);
var
  LThrustAngle: integer;
  LThrustX: integer;
  LThrustY: integer;
  LPe: Ppolyevent_t;
  LForce: integer;
begin
  if (AMobj.flags and MF_SHOOTABLE = 0) and (not Assigned(AMobj.player)) then
    exit;

  LThrustAngle := (ASeg.angle - ANG90) shr ANGLETOFINESHIFT;

  LPe := APo.specialdata;
  if Assigned(LPe) then
  begin
    if @LPe.thinker._function.acp1 = @TPolyobjRoutines.TH_RotatePoly then
      LForce := TDelphiRoutines._SHR(LPe.speed, 8)
    else
      LForce := TDelphiRoutines._SHR(LPe.speed, 3);
    if LForce < FRACUNIT then
      LForce := FRACUNIT
    else if LForce > 4 * FRACUNIT then
      LForce := 4 * FRACUNIT;
  end
  else
    LForce := FRACUNIT;

  LThrustX := TEngineFixedRoutines.FixedMul(LForce, TEngineTableRoutines.finecosine[LThrustAngle]);
  LThrustY := TEngineFixedRoutines.FixedMul(LForce, TEngineTableRoutines.finesine[LThrustAngle]);
  AMobj.momx := AMobj.momx + LThrustX;
  AMobj.momy := AMobj.momy + LThrustY;
  if APo.crush then
  begin
    if not TMapBaseRoutines.P_CheckPosition(AMobj, AMobj.x + LThrustX, AMobj.y + LThrustY) then
      TInteractionRoutines.P_DamageMobj(AMobj, nil, nil, 3);
  end;
end;

//==============================================================================
//
// UpdateSegBBox
//
//==============================================================================
class procedure TPolyobjLocalRoutines.UpdateSegBBox(ASeg: Pseg_t);
var
  LLine: Pline_t;
begin
  LLine := ASeg.linedef;

  if ASeg.v1.x < ASeg.v2.x then
  begin
    LLine.bbox[BOX_LEFT] := ASeg.v1.x;
    LLine.bbox[BOX_RIGHT] := ASeg.v2.x;
  end
  else
  begin
    LLine.bbox[BOX_LEFT] := ASeg.v2.x;
    LLine.bbox[BOX_RIGHT] := ASeg.v1.x;
  end;
  if ASeg.v1.y < ASeg.v2.y then
  begin
    LLine.bbox[BOX_BOTTOM] := ASeg.v1.y;
    LLine.bbox[BOX_TOP] := ASeg.v2.y;
  end
  else
  begin
    LLine.bbox[BOX_BOTTOM] := ASeg.v2.y;
    LLine.bbox[BOX_TOP] := ASeg.v1.y;
  end;

  // Update the line's slopetype
  LLine.dx := LLine.v2.x - LLine.v1.x;
  LLine.dy := LLine.v2.y - LLine.v1.y;
  if LLine.dx = 0 then
    LLine.slopetype := ST_VERTICAL
  else if LLine.dy = 0 then
    LLine.slopetype := ST_HORIZONTAL
  else
  begin
    if TEngineFixedRoutines.FixedDiv(LLine.dy, LLine.dx) > 0 then
      LLine.slopetype := ST_POSITIVE
    else
      LLine.slopetype := ST_NEGATIVE;
  end;
end;

//==============================================================================
//
// UnLinkPolyobj
//
//==============================================================================
class procedure TPolyobjLocalRoutines.UnLinkPolyobj(APo: Ppolyobj_t);
var
  LLink: Ppolyblock_t;
  LI, LJ: integer;
  LIndex: integer;
begin
  // remove the polyobj from each blockmap section
  LJ := APo.bbox[BOX_BOTTOM];
  while LJ <= APo.bbox[BOX_TOP] do
  begin
    LIndex := LJ * TSetupBaseRoutines.bmapwidth;
    LI := APo.bbox[BOX_LEFT];
    while LI <= APo.bbox[BOX_RIGHT] do
    begin
      if (LI >= 0) and (LI < TSetupBaseRoutines.bmapwidth) and (LJ >= 0) and (LJ < TSetupBaseRoutines.bmapheight) then
      begin
        LLink := TPolyobjRoutines.PolyBlockMap[LIndex + LI];
        while (Assigned(LLink)) and (LLink.polyobj <> APo) do
          LLink := LLink.next;
        if not Assigned(LLink) then
        begin // polyobj not located in the link cell
          inc(LI);
          continue;
        end;
        LLink.polyobj := nil;
      end;
      inc(LI);
    end;
    inc(LJ);
  end;
end;

//==============================================================================
//
// LinkPolyobj
//
//==============================================================================
class procedure TPolyobjLocalRoutines.LinkPolyobj(APo: Ppolyobj_t);
var
  LLeftX, LRightX: integer;
  LTopY, LBottomY: integer;
  LTempSeg: PPseg_t;
  LLink: PPpolyblock_t;
  LTempLink: Ppolyblock_t;
  LI, LJ: integer;
begin
  // calculate the polyobj bbox
  LTempSeg := APo.segs;
  LRightX := LTempSeg^.v1.x;
  LLeftX := LRightX;
  LTopY := LTempSeg^.v1.y;
  LBottomY := LTopY;

  for LI := 0 to APo.numsegs - 1 do
  begin
    if not LTempSeg^.miniseg then
    begin
      if LTempSeg^.v1.x > LRightX then
        LRightX := LTempSeg^.v1.x;
      if LTempSeg^.v1.x < LLeftX then
        LLeftX := LTempSeg^.v1.x;
      if LTempSeg^.v1.y > LTopY then
        LTopY := LTempSeg^.v1.y;
      if LTempSeg^.v1.y < LBottomY then
        LBottomY := LTempSeg^.v1.y;
    end;
    inc(LTempSeg);
  end;
  if TSetupBaseRoutines.internalblockmapformat then
  begin
    APo.bbox[BOX_RIGHT] := TEngineMapBlockRoutines.MapBlockIntX(int64(LRightX) - int64(TSetupBaseRoutines.bmaporgx));
    APo.bbox[BOX_LEFT] := TEngineMapBlockRoutines.MapBlockIntX(int64(LLeftX) - int64(TSetupBaseRoutines.bmaporgx));
    APo.bbox[BOX_TOP] := TEngineMapBlockRoutines.MapBlockIntY(int64(LTopY) - int64(TSetupBaseRoutines.bmaporgy));
    APo.bbox[BOX_BOTTOM] := TEngineMapBlockRoutines.MapBlockIntY(int64(LBottomY) - int64(TSetupBaseRoutines.bmaporgy));
  end
  else
  begin
    APo.bbox[BOX_RIGHT] := TEngineMapBlockRoutines.MapBlockInt(LRightX - TSetupBaseRoutines.bmaporgx);
    APo.bbox[BOX_LEFT] := TEngineMapBlockRoutines.MapBlockInt(LLeftX - TSetupBaseRoutines.bmaporgx);
    APo.bbox[BOX_TOP] := TEngineMapBlockRoutines.MapBlockInt(LTopY - TSetupBaseRoutines.bmaporgy);
    APo.bbox[BOX_BOTTOM] := TEngineMapBlockRoutines.MapBlockInt(LBottomY - TSetupBaseRoutines.bmaporgy);
  end;
  // add the polyobj to each blockmap section
  LJ := APo.bbox[BOX_BOTTOM] * TSetupBaseRoutines.bmapwidth;
  while LJ <= APo.bbox[BOX_TOP] * TSetupBaseRoutines.bmapwidth do
  begin
    LI := APo.bbox[BOX_LEFT];
    while LI <= APo.bbox[BOX_RIGHT] do
    begin
      if (LI >= 0) and (LI < TSetupBaseRoutines.bmapwidth) and (LJ >= 0) and (LJ < TSetupBaseRoutines.bmapheight * TSetupBaseRoutines.bmapwidth) then
      begin
        LLink := @TPolyobjRoutines.PolyBlockMap[LJ + LI];
        if not Assigned(LLink^) then
        begin // Create a new link at the current block cell
          LLink^ := TZoneRoutines.Z_Malloc(SizeOf(polyblock_t), PU_LEVEL, nil);
          LLink^.next := nil;
          LLink^.prev := nil;
          LLink^.polyobj := APo;
        end
        else
        begin
          LTempLink := LLink^;
          while (Assigned(LTempLink.next)) and (Assigned(LTempLink.polyobj)) do
            LTempLink := LTempLink.next;

          if not Assigned(LTempLink.polyobj) then
          begin
            LTempLink.polyobj := APo;
          end
          else
          begin
            LTempLink.next := TZoneRoutines.Z_Malloc(SizeOf(polyblock_t), PU_LEVEL, nil);
            LTempLink.next.next := nil;
            LTempLink.next.prev := LTempLink;
            LTempLink.next.polyobj := APo;
          end;
        end;
      end;
      inc(LI);
      // else, don't link the polyobj, since it's off the map
    end;
    LJ := LJ + TSetupBaseRoutines.bmapwidth;
  end;
end;

//==============================================================================
//
// PO_CheckMobjBlocking
//
//==============================================================================
class function TPolyobjLocalRoutines.PO_CheckMobjBlocking(ASeg: Pseg_t; APo: Ppolyobj_t): boolean;
var
  LMobj: Pmobj_t;
  LI, LJ, LK: integer;
  LLeft, LRight, LTop, LBottom: integer;
  LTmbbox: array[0..3] of fixed_t;
  LLd: Pline_t;
  LBlocked: boolean;
  LLink: Pblocklinkitem_t;
  LR: fixed_t;
begin

  LLd := ASeg.linedef;

  if TSetupBaseRoutines.internalblockmapformat then
  begin
    LTop := TEngineMapBlockRoutines.MapBlockIntY(int64(LLd.bbox[BOX_TOP]) - int64(TSetupBaseRoutines.bmaporgy) + MAXRADIUS);
    LBottom := TEngineMapBlockRoutines.MapBlockIntY(int64(LLd.bbox[BOX_BOTTOM]) - int64(TSetupBaseRoutines.bmaporgy) - MAXRADIUS);
    LLeft := TEngineMapBlockRoutines.MapBlockIntX(int64(LLd.bbox[BOX_LEFT]) - int64(TSetupBaseRoutines.bmaporgx) - MAXRADIUS);
    LRight := TEngineMapBlockRoutines.MapBlockIntX(int64(LLd.bbox[BOX_RIGHT]) - int64(TSetupBaseRoutines.bmaporgx) + MAXRADIUS);
  end
  else
  begin
    LTop := TEngineMapBlockRoutines.MapBlockInt(LLd.bbox[BOX_TOP] - TSetupBaseRoutines.bmaporgy + MAXRADIUS);
    LBottom := TEngineMapBlockRoutines.MapBlockInt(LLd.bbox[BOX_BOTTOM] - TSetupBaseRoutines.bmaporgy - MAXRADIUS);
    LLeft := TEngineMapBlockRoutines.MapBlockInt(LLd.bbox[BOX_LEFT] - TSetupBaseRoutines.bmaporgx - MAXRADIUS);
    LRight := TEngineMapBlockRoutines.MapBlockInt(LLd.bbox[BOX_RIGHT] - TSetupBaseRoutines.bmaporgx + MAXRADIUS);
  end;

  LBlocked := false;

  if LBottom < 0 then
    LBottom := 0;
  if LBottom >= TSetupBaseRoutines.bmapheight then
    LBottom := TSetupBaseRoutines.bmapheight - 1;
  if LTop < 0 then
    LTop := 0;
  if LTop >= TSetupBaseRoutines.bmapheight then
    LTop := TSetupBaseRoutines.bmapheight- 1;
  if LLeft < 0 then
    LLeft := 0;
  if LLeft >= TSetupBaseRoutines.bmapwidth then
    LLeft := TSetupBaseRoutines.bmapwidth - 1;
  if LRight < 0 then
    LRight := 0;
  if LRight >= TSetupBaseRoutines.bmapwidth then
    LRight := TSetupBaseRoutines.bmapwidth - 1;

  LJ := LBottom * TSetupBaseRoutines.bmapwidth;
  while LJ <= LTop * TSetupBaseRoutines.bmapwidth do
  begin
    LI := LLeft;
    while LI <= LRight do
    begin
      LLink := @TSetupBaseRoutines.blocklinks[LJ + LI];
      for LK := 0 to LLink.size - 1 do
      begin
        LMobj := LLink.links[LK];
        if (LMobj.flags and MF_SOLID <> 0) or (Assigned(LMobj.player)) then
        begin
          LR := LMobj.radius;
          LTmbbox[BOX_TOP] := LMobj.y + LR;
          LTmbbox[BOX_BOTTOM] := LMobj.y - LR;
          LTmbbox[BOX_LEFT] := LMobj.x - LR;
          LTmbbox[BOX_RIGHT] := LMobj.x + LR;

          if (LTmbbox[BOX_RIGHT] <= LLd.bbox[BOX_LEFT]) or
             (LTmbbox[BOX_LEFT] >= LLd.bbox[BOX_RIGHT]) or
             (LTmbbox[BOX_TOP] <= LLd.bbox[BOX_BOTTOM]) or
             (LTmbbox[BOX_BOTTOM] >= LLd.bbox[BOX_TOP]) then
          begin
            continue;
          end;
          if TMapUtilRoutines.P_BoxOnLineSide(@LTmbbox, LLd) <> -1 then
          begin
            continue;
          end;
          ThrustMobj(LMobj, ASeg, APo);
          LBlocked := true;
        end;
      end;
      inc(LI);
    end;
    LJ := LJ + TSetupBaseRoutines.bmapwidth;
  end;
  result := LBlocked;
end;

//==============================================================================
//
// PO_MovePolyobj
//
//==============================================================================
class function TPolyobjRoutines.PO_MovePolyobj(ANum: integer; AX, AY: integer): boolean;
var
  LCount: integer;
  LSegList: PPseg_t;    // JVAL SOS
  LVeryTempSeg: PPseg_t;// JVAL SOS
  LPo: Ppolyobj_t;
  LPrevPts: Pvertex_t;
  LBlocked: boolean;
  LL: Pline_t;
begin
  LPo := TPolyobjLocalRoutines.GetPolyobj(ANum);
  if not Assigned(LPo) then
    I_Error('PO_MovePolyobj(): Invalid polyobj number: %d', [ANum]);

  TPolyobjLocalRoutines.UnLinkPolyobj(LPo);

  LSegList := LPo.segs;
  LPrevPts := @LPo.prevPts[0];
  LBlocked := false;

  inc(TRendererMain.validcount);
  LCount := LPo.numsegs;
  while LCount > 0 do
  begin
    if not LSegList^.miniseg then
    begin
      LL := LSegList^.linedef;
      if LL.validcount <> TRendererMain.validcount then
      begin
        LL.bbox[BOX_TOP] := LL.bbox[BOX_TOP] + AY;
        LL.bbox[BOX_BOTTOM] := LL.bbox[BOX_BOTTOM] + AY;
        LL.bbox[BOX_LEFT] := LL.bbox[BOX_LEFT] + AX;
        LL.bbox[BOX_RIGHT] := LL.bbox[BOX_RIGHT] + AX;
        LL.validcount := TRendererMain.validcount;
      end;
      LVeryTempSeg := LPo.segs;
      while LVeryTempSeg <> LSegList do
      begin
        if LVeryTempSeg^.v1 = LSegList^.v1 then
          break;
        inc(LVeryTempSeg);
      end;
      if LVeryTempSeg = LSegList then
      begin
        LSegList^.v1.x := LSegList^.v1.x + AX;
        LSegList^.v1.y := LSegList^.v1.y + AY;
      end;
      LPrevPts^.x := LPrevPts^.x + AX; // previous points are unique for each seg
      LPrevPts^.y := LPrevPts^.y + AY;
    end;
    inc(LSegList);
    inc(LPrevPts);
    dec(LCount);
  end;
  LSegList := LPo.segs;
  LCount := LPo.numsegs;
  while LCount > 0 do
  begin
    if not LSegList^.miniseg then
    begin
      if TPolyobjLocalRoutines.PO_CheckMobjBlocking(LSegList^, LPo) then
      begin
        LBlocked := true;
      end;
    end;
    inc(LSegList);
    dec(LCount);
  end;
  if LBlocked then
  begin
    LCount := LPo.numsegs;
    LSegList := LPo.segs;
    LPrevPts := @LPo.prevPts[0];
    inc(TRendererMain.validcount);
    while LCount > 0 do
    begin
      if not LSegList^.miniseg then
      begin
        LL := LSegList^.linedef;
        if LL.validcount <> TRendererMain.validcount then
        begin
          LL.bbox[BOX_TOP] := LL.bbox[BOX_TOP] - AY;
          LL.bbox[BOX_BOTTOM] := LL.bbox[BOX_BOTTOM] - AY;
          LL.bbox[BOX_LEFT] := LL.bbox[BOX_LEFT] - AX;
          LL.bbox[BOX_RIGHT] := LL.bbox[BOX_RIGHT] - AX;
          LL.validcount := TRendererMain.validcount;
        end;
        LVeryTempSeg := LPo.segs;
        while LVeryTempSeg <> LSegList do
        begin
          if not LVeryTempSeg^.miniseg then
            if LVeryTempSeg^.v1 = LSegList^.v1 then
              break;
          inc(LVeryTempSeg);
        end;
        if LVeryTempSeg = LSegList then
        begin
          LSegList^.v1.x := LSegList^.v1.x - AX;
          LSegList^.v1.y := LSegList^.v1.y - AY;
        end;
        LPrevPts^.x := LPrevPts^.x - AX;
        LPrevPts^.y := LPrevPts^.y - AY;
      end;
      inc(LSegList);
      inc(LPrevPts);
      dec(LCount);
    end;
    TPolyobjLocalRoutines.LinkPolyobj(LPo);
    result := false;
    exit;
  end;
  LPo.prevx := LPo.startSpot.x;
  LPo.prevy := LPo.startSpot.y;
  LPo.startSpot.x := LPo.startSpot.x + AX;
  LPo.startSpot.y := LPo.startSpot.y + AY;
  TPolyobjLocalRoutines.LinkPolyobj(LPo);
  result := true;
end;

//==============================================================================
//
// PO_MovePolyIntrpl
//
//==============================================================================
class procedure TPolyobjRoutines.PO_MovePolyIntrpl(APo: Ppolyobj_t);
var
  LCount: integer;
  LSegList: PPseg_t;
  LOriginalPts: Pvertex_t;
begin
  LSegList := APo.segs;
  LOriginalPts := @APo.originalPts[0];

  LCount := APo.numsegs;
  while LCount > 0 do
  begin
    if not LSegList^.miniseg then
    begin
      LSegList^.v1.x := LOriginalPts.x + APo.x;
      LSegList^.v1.y := LOriginalPts.y + APo.y;
    end;
    inc(LSegList);
    inc(LOriginalPts);
    dec(LCount);
  end;

  LSegList := APo.segs;
  inc(TRendererMain.validcount);

  LCount := APo.numsegs;
  while LCount > 0 do
  begin
    if not LSegList^.miniseg then
    begin
      if LSegList^.linedef.validcount <> TRendererMain.validcount then
      begin
        TPolyobjLocalRoutines.UpdateSegBBox(LSegList^);
        LSegList^.linedef.validcount := TRendererMain.validcount;
      end;
    end;
    inc(LSegList);
    dec(LCount);
  end;
end;

//==============================================================================
//
// RotatePt
//
//==============================================================================
class procedure TPolyobjLocalRoutines.RotatePt(AAn: angle_t; AX, AY: Pfixed_t; AStartSpotX, AStartSpotY: fixed_t);
var
  LTrX, LTrY: fixed_t;
  LGxt, LGyt: fixed_t;
begin
  LTrX := AX^;
  LTrY := AY^;

  LGxt := TEngineFixedRoutines.FixedMul(LTrX, TEngineTableRoutines.finecosine[AAn]);
  LGyt := TEngineFixedRoutines.FixedMul(LTrY, TEngineTableRoutines.finesine[AAn]);
  AX^ := (LGxt - LGyt) + AStartSpotX;

  LGxt := TEngineFixedRoutines.FixedMul(LTrX, TEngineTableRoutines.finesine[AAn]);
  LGyt := TEngineFixedRoutines.FixedMul(LTrY, TEngineTableRoutines.finecosine[AAn]);
  AY^ := (LGyt + LGxt) + AStartSpotY;
end;

//==============================================================================
//
// RotatePtFixed
//
//==============================================================================
class procedure TPolyobjLocalRoutines.RotatePtFixed(AAn: angle_t; AX, AY: Pfixed_t; AStartSpotX, AStartSpotY: fixed_t);
var
  LTrX, LTrY: fixed_t;
  LGxt, LGyt: fixed_t;
begin
  LTrX := AX^;
  LTrY := AY^;

  LGxt := TEngineFixedRoutines.FixedMul(LTrX, TEngineTableRoutines.fixedcosine[AAn]);
  LGyt := TEngineFixedRoutines.FixedMul(LTrY, TEngineTableRoutines.fixedsine[AAn]);
  AX^ := (LGxt - LGyt) + AStartSpotX;

  LGxt := TEngineFixedRoutines.FixedMul(LTrX, TEngineTableRoutines.fixedsine[AAn]);
  LGyt := TEngineFixedRoutines.FixedMul(LTrY, TEngineTableRoutines.fixedcosine[AAn]);
  AY^ := (LGyt + LGxt) + AStartSpotY;
end;

//==============================================================================
//
// PO_RotatePolyobj
//
//==============================================================================
class function TPolyobjRoutines.PO_RotatePolyobj(ANum: integer; AAngle: angle_t): boolean;
var
  LCount: integer;
  LSegList: PPseg_t;
  LOriginalPts: Pvertex_t;
  LPrevPts: Pvertex_t;
  LAn: angle_t;
  LPo: Ppolyobj_t;
  LBlocked: boolean;
begin
  LPo := TPolyobjLocalRoutines.GetPolyobj(ANum);
  if not Assigned(LPo) then
    I_Error('PO_RotatePolyobj(): Invalid polyobj number: %d', [ANum]);

  LAn := (LPo.angle + AAngle) shr ANGLETOFINESHIFT;

  TPolyobjLocalRoutines.UnLinkPolyobj(LPo);

  LSegList := LPo.segs;
  LOriginalPts := @LPo.originalPts[0];
  LPrevPts := @LPo.prevPts[0];

  LCount := LPo.numsegs;
  while LCount > 0 do
  begin
    if not LSegList^.miniseg then
    begin
      LPrevPts.x := LSegList^.v1.x;
      LPrevPts.y := LSegList^.v1.y;
      LSegList^.v1.x := LOriginalPts.x;
      LSegList^.v1.y := LOriginalPts.y;
      TPolyobjLocalRoutines.RotatePt(LAn, @LSegList^.v1.x, @LSegList^.v1.y, LPo.startSpot.x, LPo.startSpot.y);
    end;
    inc(LSegList);
    inc(LOriginalPts);
    inc(LPrevPts);
    dec(LCount);
  end;

  LSegList := LPo.segs;
  LBlocked := false;
  inc(TRendererMain.validcount);

  LCount := LPo.numsegs;
  while LCount > 0 do
  begin
    if not LSegList^.miniseg then
    begin
      if TPolyobjLocalRoutines.PO_CheckMobjBlocking(LSegList^, LPo) then
        LBlocked := true;

      if LSegList^.linedef.validcount <> TRendererMain.validcount then
      begin
        TPolyobjLocalRoutines.UpdateSegBBox(LSegList^);
        LSegList^.linedef.validcount := TRendererMain.validcount;
      end;
      LSegList^.angle := LSegList^.angle + AAngle;
    end;
    inc(LSegList);
    dec(LCount);
  end;

  if LBlocked then
  begin
    LSegList := LPo.segs;
    LPrevPts := @LPo.prevPts[0];
    LCount := LPo.numsegs;
    while LCount > 0 do
    begin
      if not LSegList^.miniseg then
      begin
        LSegList^.v1.x := LPrevPts.x;
        LSegList^.v1.y := LPrevPts.y;
      end;
      inc(LSegList);
      inc(LPrevPts);
      dec(LCount);
    end;
    LSegList := LPo.segs;
    inc(TRendererMain.validcount);
    LCount := LPo.numsegs;
    while LCount > 0 do
    begin
      if not LSegList^.miniseg then
      begin
        if LSegList^.linedef.validcount <> TRendererMain.validcount then
        begin
          TPolyobjLocalRoutines.UpdateSegBBox(LSegList^);
          LSegList^.linedef.validcount := TRendererMain.validcount;
        end;
        LSegList^.angle := LSegList^.angle - AAngle;
      end;
      inc(LSegList);
      dec(LCount);
    end;
    TPolyobjLocalRoutines.LinkPolyobj(LPo);
    result := false;
    exit;
  end;

  LPo.prevangle := LPo.angle;
  LPo.angle := LPo.angle + AAngle;
  TPolyobjLocalRoutines.LinkPolyobj(LPo);
  result := true;
end;

//==============================================================================
//
// PO_RotatePolyIntrpl
//
//==============================================================================
class procedure TPolyobjRoutines.PO_RotatePolyIntrpl(APo: Ppolyobj_t);
var
  LCount: integer;
  LSegList: PPseg_t;
  LOriginalPts: Pvertex_t;
  LAn: angle_t;
begin
  // More precise rotation angle for interpolation
  LAn := APo.angle div FRACUNIT;

  LSegList := APo.segs;
  LOriginalPts := @APo.originalPts[0];

  LCount := APo.numsegs;
  while LCount > 0 do
  begin
    if not LSegList^.miniseg then
    begin
      LSegList^.v1.x := LOriginalPts.x;
      LSegList^.v1.y := LOriginalPts.y;
      TPolyobjLocalRoutines.RotatePtFixed(LAn, @LSegList^.v1.x, @LSegList^.v1.y, APo.startSpot.x, APo.startSpot.y);
    end;
    inc(LSegList);
    inc(LOriginalPts);
    dec(LCount);
  end;

  LSegList := APo.segs;
  inc(TRendererMain.validcount);

  LCount := APo.numsegs;
  while LCount > 0 do
  begin
    if not LSegList^.miniseg then
    begin
      if LSegList^.linedef.validcount <> TRendererMain.validcount then
      begin
        TPolyobjLocalRoutines.UpdateSegBBox(LSegList^);
        LSegList^.linedef.validcount := TRendererMain.validcount;
      end;
      LSegList^.angle := TRendererMain.R_PointToAngle2(LSegList^.v1.x, LSegList^.v1.y, LSegList^.v2.x, LSegList^.v2.y);
    end;
    inc(LSegList);
    dec(LCount);
  end;
end;

//==============================================================================
//
// PO_SaveSegsIntrpl
//
//==============================================================================
class procedure TPolyobjRoutines.PO_SaveSegsIntrpl(APo: Ppolyobj_t);
var
  LCount: integer;
  LSegList: PPseg_t;
  LSavesegs: Psaveseg_t;
begin
  LSegList := APo.segs;
  LSavesegs := @APo.saveSegs[0];

  LCount := APo.numsegs;
  while LCount > 0 do
  begin
    if not LSegList^.miniseg then
    begin
      LSavesegs.v1.x := LSegList^.v1.x;
      LSavesegs.v1.y := LSegList^.v1.y;
      LSavesegs.angle := LSegList^.angle;
    end;
    inc(LSegList);
    inc(LSavesegs);
    dec(LCount);
  end;
end;

//==============================================================================
//
// PO_RestoreSegsIntrpl
//
//==============================================================================
class procedure TPolyobjRoutines.PO_RestoreSegsIntrpl(APo: Ppolyobj_t);
var
  LCount: integer;
  LSegList: PPseg_t;
  LSavesegs: Psaveseg_t;
begin
  LSegList := APo.segs;
  LSavesegs := @APo.saveSegs[0];

  LCount := APo.numsegs;
  while LCount > 0 do
  begin
    if not LSegList^.miniseg then
    begin
      LSegList^.v1.x := LSavesegs.v1.x;
      LSegList^.v1.y := LSavesegs.v1.y;
      LSegList^.angle := LSavesegs.angle;
    end;
    inc(LSegList);
    inc(LSavesegs);
    dec(LCount);
  end;

  LSegList := APo.segs;
  inc(TRendererMain.validcount);

  LCount := APo.numsegs;
  while LCount > 0 do
  begin
    if not LSegList^.miniseg then
    begin
      if LSegList^.linedef.validcount <> TRendererMain.validcount then
      begin
        TPolyobjLocalRoutines.UpdateSegBBox(LSegList^);
        LSegList^.linedef.validcount := TRendererMain.validcount;
      end;
    end;
    inc(LSegList);
    dec(LCount);
  end;
end;

//==============================================================================
//
// InitBlockMap
//
//==============================================================================
class procedure TPolyobjLocalRoutines.InitBlockMap;
var
  LI, LJ: integer;
  LSegList: PPseg_t;
  LLeftX, LRightX: integer;
  LTopY, LBottomY: integer;
  LV1: Pvertex_t;
begin
  TPolyobjRoutines.PolyBlockMap := TZoneRoutines.Z_Malloc(TSetupBaseRoutines.bmapwidth * TSetupBaseRoutines.bmapheight * SizeOf(Ppolyblock_t), PU_LEVEL, nil);
  TDelphiRoutines.memset(TPolyobjRoutines.PolyBlockMap, 0, TSetupBaseRoutines.bmapwidth * TSetupBaseRoutines.bmapheight * SizeOf(Ppolyblock_t));

  for LI := 0 to TPolyobjRoutines.po_NumPolyobjs - 1 do
  begin
    LinkPolyobj(@TPolyobjRoutines.polyobjs[LI]);

    // calculate a rough area
    // right now, working like shit...gotta fix this...
    LSegList := TPolyobjRoutines.polyobjs[LI].segs;
    LLeftX := LSegList^.v1.x;
    LRightX := LLeftX;
    LTopY := LSegList^.v1.y;
    LBottomY := LTopY;
    LJ := 0;
    while LJ < TPolyobjRoutines.polyobjs[LI].numsegs do
    begin
      if not LSegList^.miniseg then
      begin
        LV1 := LSegList^.v1;
        if LV1.x < LLeftX then
          LLeftX := LV1.x;
        if LV1.x > LRightX then
          LRightX := LV1.x;
        if LV1.y < LBottomY then
          LBottomY := LV1.y;
        if LV1.y > LTopY then
          LTopY := LV1.y;
      end;
      inc(LSegList);
      inc(LJ);
    end;
  end;
end;

//==============================================================================
//
// IterFindPolySegs
//
//              Passing NULL for segList will cause IterFindPolySegs to
//      count the number of segs in the polyobj
//
//==============================================================================
class procedure TPolyobjLocalRoutines.IterFindPolySegs(AX, AY: integer; ASegList: PPseg_t);
var
  LI: integer;
begin
  if (AX = TPoManData.PolyStartX) and (AY = TPoManData.PolyStartY) then
    exit;

  for LI := 0 to TSetupBaseRoutines.numsegs - 1 do
  begin
    if TSetupBaseRoutines.segs[LI].miniseg then
      continue;
    if (TSetupBaseRoutines.segs[LI].v1.x = AX) and (TSetupBaseRoutines.segs[LI].v1.y = AY) then
    begin
      if not Assigned(ASegList) then
        inc(TPoManData.PolySegCount)
      else
      begin
        ASegList^ := @TSetupBaseRoutines.segs[LI];
        inc(ASegList);
      end;
      IterFindPolySegs(TSetupBaseRoutines.segs[LI].v2.x, TSetupBaseRoutines.segs[LI].v2.y, ASegList);
      exit;
    end;
  end;
  I_Error('IterFindPolySegs(): Non-closed Polyobj located.');
end;

//==============================================================================
//
// SpawnPolyobj
//
//==============================================================================
class procedure TPolyobjLocalRoutines.SpawnPolyobj(AIndex: integer; ATag: integer; ACrush: boolean);
var
  LI, LJ: integer;
  LPsIndex, LPsIndexOld: integer;
  LPolySegList: array[0..PO_MAXPOLYSEGS - 1] of Pseg_t;
  LPolsegs: PPseg_t;
begin
  for LI := 0 to TSetupBaseRoutines.numsegs - 1 do
  begin
    if not TSetupBaseRoutines.segs[LI].miniseg then
      if (TSetupBaseRoutines.segs[LI].linedef.special = UDMF_SPECIAL_START + PO_LINE_START) and
         (TSetupBaseRoutines.segs[LI].linedef.arg1 = ATag) then
      begin
        if Assigned(TPolyobjRoutines.polyobjs[AIndex].segs) then
          I_Error('SpawnPolyobj(): Polyobj %d already spawned.', [ATag]);
        TSetupBaseRoutines.segs[LI].linedef.special := 0;
        TSetupBaseRoutines.segs[LI].linedef.arg1 := 0;
        TPoManData.PolySegCount := 1;
        TPoManData.PolyStartX := TSetupBaseRoutines.segs[LI].v1.x;
        TPoManData.PolyStartY := TSetupBaseRoutines.segs[LI].v1.y;
        IterFindPolySegs(TSetupBaseRoutines.segs[LI].v2.x, TSetupBaseRoutines.segs[LI].v2.y, nil);

        TPolyobjRoutines.polyobjs[AIndex].numsegs := TPoManData.PolySegCount;
        TPolyobjRoutines.polyobjs[AIndex].segs := TZoneRoutines.Z_Malloc(TPoManData.PolySegCount * SizeOf(Pseg_t), PU_LEVEL, nil);
        TPolyobjRoutines.polyobjs[AIndex].segs^ := @TSetupBaseRoutines.segs[LI]; // insert the first seg
        LPolsegs := TPolyobjRoutines.polyobjs[AIndex].segs;
        inc(LPolsegs);
        IterFindPolySegs(TSetupBaseRoutines.segs[LI].v2.x, TSetupBaseRoutines.segs[LI].v2.y, LPolsegs);
        TPolyobjRoutines.polyobjs[AIndex].crush := ACrush;
        TPolyobjRoutines.polyobjs[AIndex].tag := ATag;
        TPolyobjRoutines.polyobjs[AIndex].seqType := TSetupBaseRoutines.segs[LI].linedef.arg3;
        if (TPolyobjRoutines.polyobjs[AIndex].seqType
{$IFDEF HEXEN}< 0
{$ELSE}<= 0
{$ENDIF}) or
           (TPolyobjRoutines.polyobjs[AIndex].seqType >=
{$IFDEF HEXEN}Ord(SEQTYPE_NUMSEQ)
{$ELSE}TSoundDataState.numsfx
{$ENDIF}) then
{$IFNDEF HEXEN}
          if TSetupBaseRoutines.segs[LI].linedef.frontsector.seqType > 0 then
            TPolyobjRoutines.polyobjs[AIndex].seqType := TSetupBaseRoutines.segs[LI].linedef.frontsector.seqType
          else
{$ENDIF}
          TPolyobjRoutines.polyobjs[AIndex].seqType := 0;
        break;
      end;
  end;
  if not Assigned(TPolyobjRoutines.polyobjs[AIndex].segs) then
  begin // didn't find a polyobj through PO_LINE_START
    LPsIndex := 0;
    TPolyobjRoutines.polyobjs[AIndex].numsegs := 0;
    for LJ := 1 to PO_MAXPOLYSEGS - 1 do
    begin
      LPsIndexOld := LPsIndex;
      for LI := 0 to TSetupBaseRoutines.numsegs - 1 do
      begin
        if (TSetupBaseRoutines.segs[LI].linedef.special = UDMF_SPECIAL_START + PO_LINE_EXPLICIT) and
           (TSetupBaseRoutines.segs[LI].linedef.arg1 = ATag) then
        begin
          if TSetupBaseRoutines.segs[LI].linedef.arg2 = 0 then
            I_Error('SpawnPolyobj(): Explicit line missing order number (probably %d) in poly %d.',
              [LJ + 1, ATag]);
          if TSetupBaseRoutines.segs[LI].linedef.arg2 = LJ then
          begin
            LPolySegList[LPsIndex] := @TSetupBaseRoutines.segs[LI];
            inc(TPolyobjRoutines.polyobjs[AIndex].numsegs);
            inc(LPsIndex);
            if LPsIndex > PO_MAXPOLYSEGS then
              I_Error('SpawnPolyobj(): psIndex > PO_MAXPOLYSEGS');
          end;
        end;
      end;
      // Clear out any specials for these segs...we cannot clear them out
      //   in the above loop, since we aren't guaranteed one seg per
      //    linedef.
      for LI := 0 to TSetupBaseRoutines.numsegs - 1 do
      begin
        if (TSetupBaseRoutines.segs[LI].linedef.special = UDMF_SPECIAL_START + PO_LINE_EXPLICIT) and
           (TSetupBaseRoutines.segs[LI].linedef.arg1 = ATag) and
           (TSetupBaseRoutines.segs[LI].linedef.arg2 = LJ) then
        begin
          TSetupBaseRoutines.segs[LI].linedef.special := 0;
          TSetupBaseRoutines.segs[LI].linedef.arg1 := 0;
        end;
      end;
      if LPsIndex = LPsIndexOld then
      begin // Check if an explicit line order has been skipped
        // A line has been skipped if there are any more explicit
        // lines with the current tag value
        for LI := 0 to TSetupBaseRoutines.numsegs - 1 do
        begin
          if (TSetupBaseRoutines.segs[LI].linedef.special = UDMF_SPECIAL_START + PO_LINE_EXPLICIT) and
             (TSetupBaseRoutines.segs[LI].linedef.arg1 = ATag) then
            I_Error('SpawnPolyobj(): Missing explicit line %d for poly %d',
              [LJ, ATag]);
        end;
      end;
    end;
    if TPolyobjRoutines.polyobjs[AIndex].numsegs <> 0 then
    begin
      TPoManData.PolySegCount := TPolyobjRoutines.polyobjs[AIndex].numsegs; // PolySegCount used globally
      TPolyobjRoutines.polyobjs[AIndex].crush := ACrush;
      TPolyobjRoutines.polyobjs[AIndex].tag := ATag;
      TPolyobjRoutines.polyobjs[AIndex].segs := TZoneRoutines.Z_Malloc(TPolyobjRoutines.polyobjs[AIndex].numsegs * SizeOf(Pseg_t), PU_LEVEL, nil);
      for LI := 0 to TPolyobjRoutines.polyobjs[AIndex].numsegs - 1 do
        Pseg_tPArray(TPolyobjRoutines.polyobjs[AIndex].segs)[LI] := LPolySegList[LI];
      TPolyobjRoutines.polyobjs[AIndex].seqType := TPolyobjRoutines.polyobjs[AIndex].segs^.linedef.arg4;
{$IFNDEF HEXEN}
      if TPolyobjRoutines.polyobjs[AIndex].seqType <= 0 then
        if TPolyobjRoutines.polyobjs[AIndex].segs^.linedef.frontsector.seqType > 0 then
          TPolyobjRoutines.polyobjs[AIndex].seqType := TPolyobjRoutines.polyobjs[AIndex].segs^.linedef.frontsector.seqType;
{$ENDIF}
    end;
    // Next, change the polyobjs first line to point to a mirror
    //    if it exists
    TPolyobjRoutines.polyobjs[AIndex].segs^.linedef.arg2 := TPolyobjRoutines.polyobjs[AIndex].segs^.linedef.arg3;
  end;
end;

//==============================================================================
//
// TranslateToStartSpot
//
//==============================================================================
class procedure TPolyobjLocalRoutines.TranslateToStartSpot(ATag: integer; AOriginX, AOriginY: integer);
var
  LTempSeg: PPseg_t;
  LVeryTempSeg: PPseg_t;
  LTempPt: Pvertex_t;
  LSub: Psubsector_t;
  LPo: Ppolyobj_t;
  LDeltaX, LDeltaY: integer;
  LAvg: vertex_t; // used to find a polyobj's center, and hence subsector
  LI: integer;
  LL: Pline_t;
  LV1: Pvertex_t;
begin
  LPo := nil;
  for LI := 0 to TPolyobjRoutines.po_NumPolyobjs - 1 do
  begin
    if TPolyobjRoutines.polyobjs[LI].tag = ATag then
    begin
      LPo := @TPolyobjRoutines.polyobjs[LI];
      break;
    end;
  end;
  if not Assigned(LPo) then
  begin // didn't match the tag with a polyobj tag
    I_Error('TranslateToStartSpot(): Unable to match polyobj tag: %d', [ATag]);
  end;
  if not Assigned(LPo.segs) then
  begin
    I_Error('TranslateToStartSpot(): Anchor point located without a StartSpot point: %d', [ATag]);
  end;
  LPo.originalPts := TZoneRoutines.Z_Malloc(LPo.numsegs * SizeOf(vertex_t), PU_LEVEL, nil);
  LPo.prevPts := TZoneRoutines.Z_Malloc(LPo.numsegs * SizeOf(vertex_t), PU_LEVEL, nil);
  LPo.saveSegs := TZoneRoutines.Z_Malloc(LPo.numsegs * SizeOf(saveseg_t), PU_LEVEL, nil);
  LDeltaX := AOriginX - LPo.startSpot.x;
  LDeltaY := AOriginY - LPo.startSpot.y;

  LTempSeg := LPo.segs;
  LTempPt := @LPo.originalPts[0];
  LAvg.x := 0;
  LAvg.y := 0;

  inc(TRendererMain.validcount);
  for LI := 0 to LPo.numsegs - 1 do
  begin
    if not LTempSeg^.miniseg then
    begin
      LL := LTempSeg^.linedef;
      if LL.validcount <> TRendererMain.validcount then
      begin
        LL.bbox[BOX_TOP] := LL.bbox[BOX_TOP] - LDeltaY;
        LL.bbox[BOX_BOTTOM] := LL.bbox[BOX_BOTTOM] - LDeltaY;
        LL.bbox[BOX_LEFT] := LL.bbox[BOX_LEFT] - LDeltaX;
        LL.bbox[BOX_RIGHT] := LL.bbox[BOX_RIGHT] - LDeltaX;
        LL.validcount := TRendererMain.validcount;
      end;
      LVeryTempSeg := LPo.segs;
      while LVeryTempSeg <> LTempSeg do
      begin
        if not LVeryTempSeg^.miniseg then
          if LVeryTempSeg^.v1 = LTempSeg^.v1 then
            break;
        inc(LVeryTempSeg);
      end;
      LV1 := LTempSeg^.v1;
      if LVeryTempSeg = LTempSeg then
      begin // the point hasn't been translated, yet
        LV1.x := LV1.x - LDeltaX;
        LV1.y := LV1.y - LDeltaY;
      end;
      LAvg.x := LAvg.x + TEngineFixedRoutines.FixedInt(LV1.x);
      LAvg.y := LAvg.y + TEngineFixedRoutines.FixedInt(LV1.y);
      // the original Pts are based off the startSpot Pt, and are
      // unique to each seg, not each linedef
      LTempPt.x := LV1.x - LPo.startSpot.x;
      LTempPt.y := LV1.y - LPo.startSpot.y;
    end;
    inc(LTempSeg);
    inc(LTempPt);
  end;
  LAvg.x := LAvg.x div LPo.numsegs;
  LAvg.y := LAvg.y div LPo.numsegs;
  LSub := TRendererMain.R_PointInSubsector(LAvg.x * FRACUNIT, LAvg.y * FRACUNIT);
  if Assigned(LSub.poly) then
    I_Error('PO_TranslateToStartSpot(): Multiple polyobjs in a single subsector.');
  LSub.poly := LPo;
end;

//==============================================================================
//
// PO_Init
//
//==============================================================================
class procedure TPolyobjRoutines.PO_Init(ALump: integer);
var
  LData: PByteArray;
  LI: integer;
  LMt: Pmapthing_t;
  LNumthings: integer;
  LPolyIndex: integer;
begin
  TPolyobjRoutines.polyobjs := TZoneRoutines.Z_Malloc(TPolyobjRoutines.po_NumPolyobjs * SizeOf(polyobj_t), PU_LEVEL, nil);
  TDelphiRoutines.memset(TPolyobjRoutines.polyobjs, 0, TPolyobjRoutines.po_NumPolyobjs * SizeOf(polyobj_t));

  LData := TWadRoutines.W_CacheLumpNum(ALump, PU_STATIC);
  LNumthings := TWadRoutines.W_LumpLength(ALump) div SizeOf(mapthing_t);
  LMt := Pmapthing_t(LData);
  LPolyIndex := 0; // index polyobj number
  // Find the startSpot points, and spawn each polyobj
  for LI := 0 to LNumthings - 1 do
  begin
    // 3001 := no crush, 3002 := crushing
    if (LMt._type = PO_SPAWN_TYPE) or (LMt._type = PO_SPAWNCRUSH_TYPE) then
    begin // Polyobj StartSpot Pt.
      TPolyobjRoutines.polyobjs[LPolyIndex].startSpot.x := LMt.x * FRACUNIT;
      TPolyobjRoutines.polyobjs[LPolyIndex].startSpot.y := LMt.y * FRACUNIT;
      TPolyobjLocalRoutines.SpawnPolyobj(LPolyIndex, LMt.angle, (LMt._type = PO_SPAWNCRUSH_TYPE));
      inc(LPolyIndex);
    end;
    inc(LMt);
  end;
  LMt := Pmapthing_t(LData);
  for LI := 0 to LNumthings - 1 do
  begin
    if LMt._type = PO_ANCHOR_TYPE then // Polyobj Anchor Pt.
      TPolyobjLocalRoutines.TranslateToStartSpot(LMt.angle, LMt.x * FRACUNIT, LMt.y * FRACUNIT);
    inc(LMt);
  end;
  TZoneRoutines.Z_Free(LData);
  // check for a startspot without an anchor point
  for LI := 0 to TPolyobjRoutines.po_NumPolyobjs - 1 do
  begin
    if not Assigned(TPolyobjRoutines.polyobjs[LI].originalPts) then
      I_Error('PO_Init(): StartSpot located without an Anchor point: %d', [TPolyobjRoutines.polyobjs[LI].tag]);
  end;
  TPolyobjLocalRoutines.InitBlockMap;
end;

//==============================================================================
//
// PO_Busy
//
//==============================================================================
class function TPolyobjRoutines.PO_Busy(APolyobj: integer): boolean;
var
  LPoly: Ppolyobj_t;
begin
  LPoly := TPolyobjLocalRoutines.GetPolyobj(APolyobj);
  result := Assigned(LPoly.specialdata);
end;

end.
