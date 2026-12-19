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

{$I Doom32.inc}

unit po_man;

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
    class function PO_MovePolyobj(num: integer; x, y: integer): boolean; static;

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
    class procedure PO_MovePolyIntrpl(po: Ppolyobj_t); static;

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
    class function PO_RotatePolyobj(num: integer; angle: angle_t): boolean; static;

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
    class procedure PO_RotatePolyIntrpl(po: Ppolyobj_t); static;

    //==============================================================================
    //
    // PO_SaveSegsIntrpl
    //
    //==============================================================================
    /// <summary>
    ///   Saves the first vertex and the angle of every non miniseg of po in its saveSegs array, so the real position
    ///   can be restored after the interpolated one was drawn.
    /// </summary>
    class procedure PO_SaveSegsIntrpl(po: Ppolyobj_t); static;

    //==============================================================================
    //
    // PO_RestoreSegsIntrpl
    //
    //==============================================================================
    /// <summary>
    ///   Puts back the vertices and angles saved by PO_SaveSegsIntrpl into the segs of po and refreshes the linedef
    ///   bounding boxes once each, undoing the interpolated position after rendering.
    /// </summary>
    class procedure PO_RestoreSegsIntrpl(po: Ppolyobj_t); static;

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
    class procedure PO_Init(lump: integer); static;

    //==============================================================================
    //
    // PO_Busy
    //
    //==============================================================================
    /// <summary>
    ///   Returns True while polyobj number polyobj has a special thinker running (specialdata is not nil). Used to
    ///   know whether the polyobj is still moving or rotating. The number must be valid.
    /// </summary>
    class function PO_Busy(polyobj: integer): boolean; static;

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
    class function EVH_RotatePoly(line: Pline_t; args: PByteArray; direction: integer;
      overriden: boolean): boolean; static;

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
    class function EVH_MovePoly(line: Pline_t; args: PByteArray; timesEight: boolean;
      overriden: boolean): boolean; static;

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
    class function EVH_OpenPolyDoor(line: Pline_t; args: PByteArray; _type: podoortype_t): boolean; static;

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
    class procedure TH_RotatePoly(pe: Ppolyevent_t); static;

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
    class procedure TH_MovePoly(pe: Ppolyevent_t); static;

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
    class procedure TH_PolyDoor(pd: Ppolydoor_t); static;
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
    class function GetPolyobj(polyNum: integer): Ppolyobj_t; static;
    class function GetPolyobjMirror(poly: integer; mir: PInteger): integer; static;
    class procedure ThrustMobj(mobj: Pmobj_t; seg: Pseg_t; po: Ppolyobj_t); static;
    class procedure UpdateSegBBox(seg: Pseg_t); static;
    class procedure UnLinkPolyobj(po: Ppolyobj_t); static;
    class procedure LinkPolyobj(po: Ppolyobj_t); static;
    class function PO_CheckMobjBlocking(seg: Pseg_t; po: Ppolyobj_t): boolean; static;
    class procedure RotatePt(an: angle_t; x, y: Pfixed_t; startSpotX, startSpotY: fixed_t); static;
    class procedure RotatePtFixed(an: angle_t; x, y: Pfixed_t; startSpotX, startSpotY: fixed_t); static;
    class procedure InitBlockMap; static;
    class procedure IterFindPolySegs(x, y: integer; segList: PPseg_t); static;
    class procedure SpawnPolyobj(index: integer; tag: integer; crush: boolean); static;
    class procedure TranslateToStartSpot(tag: integer; originX, originY: integer); static;
  end;

//==============================================================================
//
// GetPolyobj
//
//==============================================================================
class function TPolyobjLocalRoutines.GetPolyobj(polyNum: integer): Ppolyobj_t;
var
  i: integer;
begin
  for i := 0 to TPolyobjRoutines.po_NumPolyobjs - 1 do
  begin
    if TPolyobjRoutines.polyobjs[i].tag = polyNum then
    begin
      result := @TPolyobjRoutines.polyobjs[i];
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
class function TPolyobjLocalRoutines.GetPolyobjMirror(poly: integer; mir: PInteger): integer;
var
  i: integer;
begin
  for i := 0 to TPolyobjRoutines.po_NumPolyobjs - 1 do
  begin
    if TPolyobjRoutines.polyobjs[i].tag = poly then
    begin
      result := TPolyobjRoutines.polyobjs[i].segs^.linedef.arg2; // JVAL SOS
      mir^ := result;
      exit;
    end;
  end;
  result := 0;
  mir^ := 0;
end;

// ===== Polyobj Event Code =====

//==============================================================================
//
// TH_RotatePoly
//
//==============================================================================
class procedure TPolyobjRoutines.TH_RotatePoly(pe: Ppolyevent_t);
var
  absSpeed: integer;
  poly: Ppolyobj_t;
begin
  if PO_RotatePolyobj(pe.polyobj, pe.speed) then
  begin
    absSpeed := abs(pe.speed);

    if pe.dist = -1 then
    begin // perpetual polyobj
      exit;
    end;

    pe.dist := pe.dist - absSpeed;
    if pe.dist <= 0 then
    begin
      poly := TPolyobjLocalRoutines.GetPolyobj(pe.polyobj);
      if poly.specialdata = pe then
      begin
        poly.specialdata := nil;
      end;
{$IFDEF HEXEN}
      TSoundSequenceRoutines.S_StopSequence(Pmobj_t(@poly.startSpot));
{$ELSE}
      TSoundRoutines.S_StopSound(@poly.startSpot);
{$ENDIF}
      TAcsScriptRoutines.P_PolyobjFinished(poly.tag);
      TTickRoutines.P_RemoveThinker(@pe.thinker);
    end;
    if pe.dist < absSpeed then
    begin
      if pe.speed < 0 then
        pe.speed := -pe.dist * pe.speed
      else
        pe.speed := pe.dist * pe.speed;
    end;
  end;
end;

//==============================================================================
//
// EVH_RotatePoly
//
//==============================================================================
class function TPolyobjRoutines.EVH_RotatePoly(line: Pline_t; args: PByteArray; direction: integer;
  overriden: boolean): boolean;
var
  mirror: integer;
  polyNum: integer;
  pe: Ppolyevent_t;
  poly: Ppolyobj_t;
begin
  polyNum := args[0];
  poly := TPolyobjLocalRoutines.GetPolyobj(polyNum);
  if poly <> nil then
  begin
    if (poly.specialdata <> nil) and not overriden then
    begin // poly is already moving
      result := false;
      exit;
    end;
  end
  else
    I_Error('EV_RotatePoly(): Invalid polyobj num: %d', [polyNum]);

  pe := TZoneRoutines.Z_Malloc(SizeOf(polyevent_t), PU_LEVSPEC, nil);
  TTickRoutines.P_AddThinker(@pe.thinker);
  pe.thinker._function.acp1 := @TH_RotatePoly;
  pe.polyobj := polyNum;
  if args[2] <> 0 then
  begin
    if args[2] = 255 then
      pe.dist := -1
    else
      pe.dist := args[2] * (ANG90 div 64); // Angle
  end
  else
    pe.dist := -2;
  pe.speed := TDelphiRoutines._SHR(args[1] * direction * (ANG90 div 64), 3);
  poly.specialdata := pe;
{$IFDEF HEXEN}
  TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@poly.startSpot), Ord(SEQ_DOOR_STONE) + poly.seqType);
{$ELSE}
  TSoundRoutines.S_StartSound(@poly.startSpot, poly.seqType);
{$ENDIF}

  while TPolyobjLocalRoutines.GetPolyobjMirror(polyNum, @mirror) <> 0 do
  begin
    poly := TPolyobjLocalRoutines.GetPolyobj(mirror);
    if (poly <> nil) and (poly.specialdata <> nil) and not overriden then
    begin // mirroring poly is already in motion
      break;
    end;
    pe := TZoneRoutines.Z_Malloc(SizeOf(polyevent_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@pe.thinker);
    pe.thinker._function.acp1 := @TH_RotatePoly;
    poly.specialdata := pe;
    pe.polyobj := mirror;
    if args[2] <> 0 then
    begin
      if args[2] = 255 then
      begin
        pe.dist := -1;
      end
      else
      begin
        pe.dist := args[2] * (ANG90 div 64); // Angle
      end;
    end
    else
    begin
      pe.dist := -2;
    end;
    poly := TPolyobjLocalRoutines.GetPolyobj(polyNum);
    if poly <> nil then
    begin
      poly.specialdata := pe;
    end
    else
    begin
      I_Error('EV_RotatePoly(): Invalid polyobj num: %d', [polyNum]);
    end;
    direction := -direction;
    pe.speed := TDelphiRoutines._SHR(args[1] * direction * (ANG90 div 64), 3);
    polyNum := mirror;
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@poly.startSpot), Ord(SEQ_DOOR_STONE) + poly.seqType);
{$ELSE}
    TSoundRoutines.S_StartSound(@poly.startSpot, poly.seqType);
{$ENDIF}
  end;
  result := true;
end;

//==============================================================================
//
// TH_MovePoly
//
//==============================================================================
class procedure TPolyobjRoutines.TH_MovePoly(pe: Ppolyevent_t);
var
  absSpeed: integer;
  poly: Ppolyobj_t;
begin
  if PO_MovePolyobj(pe.polyobj, pe.xSpeed, pe.ySpeed) then
  begin
    absSpeed := abs(pe.speed);
    pe.dist := pe.dist - absSpeed;
    if pe.dist <= 0 then
    begin
      poly := TPolyobjLocalRoutines.GetPolyobj(pe.polyobj);
      if poly.specialdata = pe then
      begin
        poly.specialdata := nil;
      end;
{$IFDEF HEXEN}
      TSoundSequenceRoutines.S_StopSequence(Pmobj_t(@poly.startSpot));
{$ELSE}
      TSoundRoutines.S_StopSound(@poly.startSpot);
{$ENDIF}
      TAcsScriptRoutines.P_PolyobjFinished(poly.tag);
      TTickRoutines.P_RemoveThinker(@pe.thinker);
    end;
    if pe.dist < absSpeed then
    begin
      if pe.speed < 0 then
        pe.speed := -pe.dist * pe.speed
      else
        pe.speed := pe.dist * pe.speed;
      pe.xSpeed := TEngineFixedRoutines.FixedMul(pe.speed, TEngineTableRoutines.finecosine[pe.angle]);
      pe.ySpeed := TEngineFixedRoutines.FixedMul(pe.speed, TEngineTableRoutines.finesine[pe.angle]);
    end;
  end;
end;

//==============================================================================
//
// EVH_MovePoly
//
//==============================================================================
class function TPolyobjRoutines.EVH_MovePoly(line: Pline_t; args: PByteArray; timesEight: boolean;
  overriden: boolean): boolean;
var
  mirror: integer;
  polyNum: integer;
  pe: Ppolyevent_t;
  poly: Ppolyobj_t;
  an: angle_t;
begin
  polyNum := args[0];
  poly := TPolyobjLocalRoutines.GetPolyobj(polyNum);
  if poly <> nil then
  begin
    if (poly.specialdata <> nil) and not overriden then
    begin // poly is already moving
      result := false;
      exit;
    end;
  end
  else
    I_Error('EV_MovePoly(): Invalid polyobj num: %d', [polyNum]);
  pe := TZoneRoutines.Z_Malloc(SizeOf(polyevent_t), PU_LEVSPEC, nil);
  TTickRoutines.P_AddThinker(@pe.thinker);
  pe.thinker._function.acp1 := @TH_MovePoly;
  pe.polyobj := polyNum;
  if timesEight then
    pe.dist := args[3] * 8 * FRACUNIT
  else
    pe.dist := args[3] * FRACUNIT; // Distance
  pe.speed := args[1] * (FRACUNIT div 8);
  poly.specialdata := pe;

  an := args[2] * (ANG90 div 64);

  pe.angle := an shr ANGLETOFINESHIFT;
  pe.xSpeed := TEngineFixedRoutines.FixedMul(pe.speed, TEngineTableRoutines.finecosine[pe.angle]);
  pe.ySpeed := TEngineFixedRoutines.FixedMul(pe.speed, TEngineTableRoutines.finesine[pe.angle]);
{$IFDEF HEXEN}
  TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@poly.startSpot), Ord(SEQ_DOOR_STONE) + poly.seqType);
{$ELSE}
  TSoundRoutines.S_StartSound(@poly.startSpot, poly.seqType);
{$ENDIF}

  while TPolyobjLocalRoutines.GetPolyobjMirror(polyNum, @mirror) <> 0 do
  begin
    poly := TPolyobjLocalRoutines.GetPolyobj(mirror);
    if (poly <> nil) and (poly.specialdata <> nil) and not overriden then
    begin // mirroring poly is already in motion
      break;
    end;
    pe := TZoneRoutines.Z_Malloc(SizeOf(polyevent_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@pe.thinker);
    pe.thinker._function.acp1 := @TH_MovePoly;
    pe.polyobj := mirror;
    poly.specialdata := pe;
    if timesEight then
      pe.dist := args[3] * 8 * FRACUNIT
    else
      pe.dist := args[3] * FRACUNIT; // Distance
    pe.speed := args[1] * (FRACUNIT div 8);
    an := an + ANG180; // reverse the angle
    pe.angle := an shr ANGLETOFINESHIFT;
    pe.xSpeed := TEngineFixedRoutines.FixedMul(pe.speed, TEngineTableRoutines.finecosine[pe.angle]);
    pe.ySpeed := TEngineFixedRoutines.FixedMul(pe.speed, TEngineTableRoutines.finesine[pe.angle]);
    polyNum := mirror;
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@poly.startSpot), Ord(SEQ_DOOR_STONE) + poly.seqType);
{$ELSE}
    TSoundRoutines.S_StartSound(@poly.startSpot, poly.seqType);
{$ENDIF}
  end;
  result := true;
end;

//==============================================================================
//
// TH_PolyDoor
//
//==============================================================================
class procedure TPolyobjRoutines.TH_PolyDoor(pd: Ppolydoor_t);
var
  absSpeed: integer;
  poly: Ppolyobj_t;
begin
  if pd.tics <> 0 then
  begin
    dec(pd.tics);
    if pd.tics = 0 then
    begin
      poly := TPolyobjLocalRoutines.GetPolyobj(pd.polyobj);
{$IFDEF HEXEN}
      TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@poly.startSpot), Ord(SEQ_DOOR_STONE) + poly.seqType);
{$ELSE}
      TSoundRoutines.S_StartSound(@poly.startSpot, poly.seqType);
{$ENDIF}
    end;
    exit;
  end;

  case pd._type of
    PODOOR_SLIDE:
      begin
        if PO_MovePolyobj(pd.polyobj, pd.xSpeed, pd.ySpeed) then
        begin
          absSpeed := abs(pd.speed);
          pd.dist := pd.dist - absSpeed;
          if pd.dist <= 0 then
          begin
            poly := TPolyobjLocalRoutines.GetPolyobj(pd.polyobj);
{$IFDEF HEXEN}
            TSoundSequenceRoutines.S_StopSequence(Pmobj_t(@poly.startSpot));
{$ELSE}
            TSoundRoutines.S_StopSound(@poly.startSpot);
{$ENDIF}
            if not pd.close then
            begin
              pd.dist := pd.totalDist;
              pd.close := true;
              pd.tics := pd.waitTics;
              pd.direction := (ANGLE_MAX shr ANGLETOFINESHIFT) - pd.direction;
              pd.xSpeed := -pd.xSpeed;
              pd.ySpeed := -pd.ySpeed;
            end
            else
            begin
              if poly.specialdata = pd then
                poly.specialdata := nil;
              TAcsScriptRoutines.P_PolyobjFinished(poly.tag);
              TTickRoutines.P_RemoveThinker(@pd.thinker);
            end;
          end;
        end
        else
        begin
          poly := TPolyobjLocalRoutines.GetPolyobj(pd.polyobj);
          if poly.crush or not pd.close then
          begin // continue moving if the poly is a crusher, or is opening
            exit;
          end
          else
          begin // open back up
            pd.dist := pd.totalDist - pd.dist;
            pd.direction := (ANGLE_MAX shr ANGLETOFINESHIFT) - pd.direction;
            pd.xSpeed := -pd.xSpeed;
            pd.ySpeed := -pd.ySpeed;
            pd.close := false;
{$IFDEF HEXEN}
            TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@poly.startSpot), Ord(SEQ_DOOR_STONE) + poly.seqType);
{$ELSE}
            TSoundRoutines.S_StartSound(@poly.startSpot, poly.seqType);
{$ENDIF}
          end;
        end;
      end;
    PODOOR_SWING:
      begin
        if PO_RotatePolyobj(pd.polyobj, pd.speed) then
        begin
          absSpeed := abs(pd.speed);
          if pd.dist = -1 then
          begin // perpetual polyobj
            exit;
          end;
          pd.dist := pd.dist - absSpeed;
          if pd.dist <= 0 then
          begin
            poly := TPolyobjLocalRoutines.GetPolyobj(pd.polyobj);
{$IFDEF HEXEN}
            TSoundSequenceRoutines.S_StopSequence(Pmobj_t(@poly.startSpot));
{$ELSE}
            TSoundRoutines.S_StopSound(@poly.startSpot);
{$ENDIF}
            if not pd.close then
            begin
              pd.dist := pd.totalDist;
              pd.close := true;
              pd.tics := pd.waitTics;
              pd.speed := -pd.speed;
            end
            else
            begin
              if poly.specialdata = pd then
                poly.specialdata := nil;
              TAcsScriptRoutines.P_PolyobjFinished(poly.tag);
              TTickRoutines.P_RemoveThinker(@pd.thinker);
            end;
          end;
        end
        else
        begin
          poly := TPolyobjLocalRoutines.GetPolyobj(pd.polyobj);
          if poly.crush or not pd.close then
          begin // continue moving if the poly is a crusher, or is opening
            exit;
          end
          else
          begin // open back up and rewait
            pd.dist := pd.totalDist - pd.dist;
            pd.speed := -pd.speed;
            pd.close := false;
{$IFDEF HEXEN}
            TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@poly.startSpot), Ord(SEQ_DOOR_STONE) + poly.seqType);
{$ELSE}
            TSoundRoutines.S_StartSound(@poly.startSpot, poly.seqType);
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
class function TPolyobjRoutines.EVH_OpenPolyDoor(line: Pline_t; args: PByteArray; _type: podoortype_t): boolean;
var
  mirror: integer;
  polyNum: integer;
  pd: Ppolydoor_t;
  poly: Ppolyobj_t;
  an: angle_t;
begin
  polyNum := args[0];
  poly := TPolyobjLocalRoutines.GetPolyobj(polyNum);
  if poly <> nil then
  begin
    if poly.specialdata <> nil then
    begin // poly is already moving
      result := false;
      exit;
    end;
  end
  else
    I_Error('EV_OpenPolyDoor(): Invalid polyobj num: %d', [polyNum]);

  pd := TZoneRoutines.Z_Malloc(SizeOf(polydoor_t), PU_LEVSPEC, nil);
  TDelphiRoutines.memset(pd, 0, SizeOf(polydoor_t));
  TTickRoutines.P_AddThinker(@pd.thinker);
  pd.thinker._function.acp1 := @TH_PolyDoor;
  pd._type := _type;
  pd.polyobj := polyNum;
  an := 0; // JVAL: Avoid compiler warning
  if _type = PODOOR_SLIDE then
  begin
    pd.waitTics := args[4];
    pd.speed := args[1] * (FRACUNIT div 8);
    pd.totalDist := args[3] * FRACUNIT; // Distance
    pd.dist := pd.totalDist;
    an := args[2] * (ANG90 div 64);
    pd.direction := an shr ANGLETOFINESHIFT;
    pd.xSpeed := TEngineFixedRoutines.FixedMul(pd.speed, TEngineTableRoutines.finecosine[pd.direction]);
    pd.ySpeed := TEngineFixedRoutines.FixedMul(pd.speed, TEngineTableRoutines.finesine[pd.direction]);
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@poly.startSpot), Ord(SEQ_DOOR_STONE) + poly.seqType);
{$ELSE}
    TSoundRoutines.S_StartSound(@poly.startSpot, poly.seqType);
{$ENDIF}
  end
  else if _type = PODOOR_SWING then
  begin
    pd.waitTics := args[3];
    // ADD:  PODOOR_SWINGL, PODOOR_SWINGR
    if args[4] = 0 then
      pd.direction := 1
    else
      pd.direction := -1;
    pd.speed := TDelphiRoutines._SHR3(args[1] * pd.direction * (ANG90 div 64));
    pd.totalDist := args[2] * (ANG90 div 64);
    pd.dist := pd.totalDist;
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@poly.startSpot), Ord(SEQ_DOOR_STONE) + poly.seqType);
{$ELSE}
    TSoundRoutines.S_StartSound(@poly.startSpot, poly.seqType);
{$ENDIF}
  end;

  poly.specialdata := pd;

  while TPolyobjLocalRoutines.GetPolyobjMirror(polyNum, @mirror) <> 0 do
  begin
    poly := TPolyobjLocalRoutines.GetPolyobj(mirror);
    if (poly <> nil) and (poly.specialdata <> nil) then
    begin // mirroring poly is already in motion
      break;
    end;
    pd := TZoneRoutines.Z_Malloc(SizeOf(polydoor_t), PU_LEVSPEC, nil);
    TDelphiRoutines.memset(pd, 0, SizeOf(polydoor_t));
    TTickRoutines.P_AddThinker(@pd.thinker);
    pd.thinker._function.acp1 := @TH_PolyDoor;
    pd.polyobj := mirror;
    pd._type := _type;
    poly.specialdata := pd;
    if _type = PODOOR_SLIDE then
    begin
      pd.waitTics := args[4];
      pd.speed := args[1] * (FRACUNIT div 8);
      pd.totalDist := args[3] * FRACUNIT; // Distance
      pd.dist := pd.totalDist;
      an := an + ANG180; // reverse the angle
      pd.direction := an shr ANGLETOFINESHIFT;
      pd.xSpeed := TEngineFixedRoutines.FixedMul(pd.speed, TEngineTableRoutines.finecosine[pd.direction]);
      pd.ySpeed := TEngineFixedRoutines.FixedMul(pd.speed, TEngineTableRoutines.finesine[pd.direction]);
{$IFDEF HEXEN}
      TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@poly.startSpot), Ord(SEQ_DOOR_STONE) + poly.seqType);
{$ELSE}
      TSoundRoutines.S_StartSound(@poly.startSpot, poly.seqType);
{$ENDIF}
    end
    else if _type = PODOOR_SWING then
    begin
      pd.waitTics := args[3];
      // ADD:  same as above
      if args[4] = 0 then
        pd.direction := -1
      else
        pd.direction := 1;
      pd.speed := TDelphiRoutines._SHR(args[1] * pd.direction * (ANG90 div 64), 3);
      pd.totalDist := args[2] * (ANG90 div 64);
      pd.dist := pd.totalDist;
{$IFDEF HEXEN}
      TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@poly.startSpot), Ord(SEQ_DOOR_STONE) + poly.seqType);
{$ELSE}
      TSoundRoutines.S_StartSound(@poly.startSpot, poly.seqType);
{$ENDIF}
    end;
    polyNum := mirror;
  end;
  result := true;
end;

//==============================================================================
//
// ThrustMobj
//
//==============================================================================
class procedure TPolyobjLocalRoutines.ThrustMobj(mobj: Pmobj_t; seg: Pseg_t; po: Ppolyobj_t);
var
  thrustAngle: integer;
  thrustX: integer;
  thrustY: integer;
  pe: Ppolyevent_t;
  force: integer;
begin
  if (mobj.flags and MF_SHOOTABLE = 0) and (mobj.player = nil) then
    exit;

  thrustAngle := (seg.angle - ANG90) shr ANGLETOFINESHIFT;

  pe := po.specialdata;
  if pe <> nil then
  begin
    if @pe.thinker._function.acp1 = @TPolyobjRoutines.TH_RotatePoly then
      force := TDelphiRoutines._SHR(pe.speed, 8)
    else
      force := TDelphiRoutines._SHR(pe.speed, 3);
    if force < FRACUNIT then
      force := FRACUNIT
    else if force > 4 * FRACUNIT then
      force := 4 * FRACUNIT;
  end
  else
    force := FRACUNIT;

  thrustX := TEngineFixedRoutines.FixedMul(force, TEngineTableRoutines.finecosine[thrustAngle]);
  thrustY := TEngineFixedRoutines.FixedMul(force, TEngineTableRoutines.finesine[thrustAngle]);
  mobj.momx := mobj.momx + thrustX;
  mobj.momy := mobj.momy + thrustY;
  if po.crush then
  begin
    if not TMapBaseRoutines.P_CheckPosition(mobj, mobj.x + thrustX, mobj.y + thrustY) then
      TInteractionRoutines.P_DamageMobj(mobj, nil, nil, 3);
  end;
end;

//==============================================================================
//
// UpdateSegBBox
//
//==============================================================================
class procedure TPolyobjLocalRoutines.UpdateSegBBox(seg: Pseg_t);
var
  line: Pline_t;
begin
  line := seg.linedef;

  if seg.v1.x < seg.v2.x then
  begin
    line.bbox[BOX_LEFT] := seg.v1.x;
    line.bbox[BOX_RIGHT] := seg.v2.x;
  end
  else
  begin
    line.bbox[BOX_LEFT] := seg.v2.x;
    line.bbox[BOX_RIGHT] := seg.v1.x;
  end;
  if seg.v1.y < seg.v2.y then
  begin
    line.bbox[BOX_BOTTOM] := seg.v1.y;
    line.bbox[BOX_TOP] := seg.v2.y;
  end
  else
  begin
    line.bbox[BOX_BOTTOM] := seg.v2.y;
    line.bbox[BOX_TOP] := seg.v1.y;
  end;

  // Update the line's slopetype
  line.dx := line.v2.x - line.v1.x;
  line.dy := line.v2.y - line.v1.y;
  if line.dx = 0 then
    line.slopetype := ST_VERTICAL
  else if line.dy = 0 then
    line.slopetype := ST_HORIZONTAL
  else
  begin
    if TEngineFixedRoutines.FixedDiv(line.dy, line.dx) > 0 then
      line.slopetype := ST_POSITIVE
    else
      line.slopetype := ST_NEGATIVE;
  end;
end;

//==============================================================================
//
// UnLinkPolyobj
//
//==============================================================================
class procedure TPolyobjLocalRoutines.UnLinkPolyobj(po: Ppolyobj_t);
var
  link: Ppolyblock_t;
  i, j: integer;
  index: integer;
begin
  // remove the polyobj from each blockmap section
  j := po.bbox[BOX_BOTTOM];
  while j <= po.bbox[BOX_TOP] do
  begin
    index := j * TSetupBaseRoutines.bmapwidth;
    i := po.bbox[BOX_LEFT];
    while i <= po.bbox[BOX_RIGHT] do
    begin
      if (i >= 0) and (i < TSetupBaseRoutines.bmapwidth) and (j >= 0) and (j < TSetupBaseRoutines.bmapheight) then
      begin
        link := TPolyobjRoutines.PolyBlockMap[index + i];
        while (link <> nil) and (link.polyobj <> po) do
          link := link.next;
        if link = nil then
        begin // polyobj not located in the link cell
          inc(i);
          continue;
        end;
        link.polyobj := nil;
      end;
      inc(i);
    end;
    inc(j);
  end;
end;

//==============================================================================
//
// LinkPolyobj
//
//==============================================================================
class procedure TPolyobjLocalRoutines.LinkPolyobj(po: Ppolyobj_t);
var
  leftX, rightX: integer;
  topY, bottomY: integer;
  tempSeg: PPseg_t;
  link: PPpolyblock_t;
  tempLink: Ppolyblock_t;
  i, j: integer;
begin
  // calculate the polyobj bbox
  tempSeg := po.segs;
  rightX := tempSeg^.v1.x;
  leftX := rightX;
  topY := tempSeg^.v1.y;
  bottomY := topY;

  for i := 0 to po.numsegs - 1 do
  begin
    if not tempSeg^.miniseg then
    begin
      if tempSeg^.v1.x > rightX then
        rightX := tempSeg^.v1.x;
      if tempSeg^.v1.x < leftX then
        leftX := tempSeg^.v1.x;
      if tempSeg^.v1.y > topY then
        topY := tempSeg^.v1.y;
      if tempSeg^.v1.y < bottomY then
        bottomY := tempSeg^.v1.y;
    end;
    inc(tempSeg);
  end;
  if TSetupBaseRoutines.internalblockmapformat then
  begin
    po.bbox[BOX_RIGHT] := TEngineMapBlockRoutines.MapBlockIntX(int64(rightX) - int64(TSetupBaseRoutines.bmaporgx));
    po.bbox[BOX_LEFT] := TEngineMapBlockRoutines.MapBlockIntX(int64(leftX) - int64(TSetupBaseRoutines.bmaporgx));
    po.bbox[BOX_TOP] := TEngineMapBlockRoutines.MapBlockIntY(int64(topY) - int64(TSetupBaseRoutines.bmaporgy));
    po.bbox[BOX_BOTTOM] := TEngineMapBlockRoutines.MapBlockIntY(int64(bottomY) - int64(TSetupBaseRoutines.bmaporgy));
  end
  else
  begin
    po.bbox[BOX_RIGHT] := TEngineMapBlockRoutines.MapBlockInt(rightX - TSetupBaseRoutines.bmaporgx);
    po.bbox[BOX_LEFT] := TEngineMapBlockRoutines.MapBlockInt(leftX - TSetupBaseRoutines.bmaporgx);
    po.bbox[BOX_TOP] := TEngineMapBlockRoutines.MapBlockInt(topY - TSetupBaseRoutines.bmaporgy);
    po.bbox[BOX_BOTTOM] := TEngineMapBlockRoutines.MapBlockInt(bottomY - TSetupBaseRoutines.bmaporgy);
  end;
  // add the polyobj to each blockmap section
  j := po.bbox[BOX_BOTTOM] * TSetupBaseRoutines.bmapwidth;
  while j <= po.bbox[BOX_TOP] * TSetupBaseRoutines.bmapwidth do
  begin
    i := po.bbox[BOX_LEFT];
    while i <= po.bbox[BOX_RIGHT] do
    begin
      if (i >= 0) and (i < TSetupBaseRoutines.bmapwidth) and (j >= 0) and (j < TSetupBaseRoutines.bmapheight * TSetupBaseRoutines.bmapwidth) then
      begin
        link := @TPolyobjRoutines.PolyBlockMap[j + i];
        if link^ = nil then
        begin // Create a new link at the current block cell
          link^ := TZoneRoutines.Z_Malloc(SizeOf(polyblock_t), PU_LEVEL, nil);
          link^.next := nil;
          link^.prev := nil;
          link^.polyobj := po;
        end
        else
        begin
          tempLink := link^;
          while (tempLink.next <> nil) and (tempLink.polyobj <> nil) do
            tempLink := tempLink.next;

          if tempLink.polyobj = nil then
          begin
            tempLink.polyobj := po;
          end
          else
          begin
            tempLink.next := TZoneRoutines.Z_Malloc(SizeOf(polyblock_t), PU_LEVEL, nil);
            tempLink.next.next := nil;
            tempLink.next.prev := tempLink;
            tempLink.next.polyobj := po;
          end;
        end;
      end;
      inc(i);
      // else, don't link the polyobj, since it's off the map
    end;
    j := j + TSetupBaseRoutines.bmapwidth;
  end;
end;

//==============================================================================
//
// PO_CheckMobjBlocking
//
//==============================================================================
class function TPolyobjLocalRoutines.PO_CheckMobjBlocking(seg: Pseg_t; po: Ppolyobj_t): boolean;
var
  mobj: Pmobj_t;
  i, j, k: integer;
  left, right, top, bottom: integer;
  tmbbox: array[0..3] of fixed_t;
  ld: Pline_t;
  blocked: boolean;
  link: Pblocklinkitem_t;
  r: fixed_t;
begin

  ld := seg.linedef;

  if TSetupBaseRoutines.internalblockmapformat then
  begin
    top := TEngineMapBlockRoutines.MapBlockIntY(int64(ld.bbox[BOX_TOP]) - int64(TSetupBaseRoutines.bmaporgy) + MAXRADIUS);
    bottom := TEngineMapBlockRoutines.MapBlockIntY(int64(ld.bbox[BOX_BOTTOM]) - int64(TSetupBaseRoutines.bmaporgy) - MAXRADIUS);
    left := TEngineMapBlockRoutines.MapBlockIntX(int64(ld.bbox[BOX_LEFT]) - int64(TSetupBaseRoutines.bmaporgx) - MAXRADIUS);
    right := TEngineMapBlockRoutines.MapBlockIntX(int64(ld.bbox[BOX_RIGHT]) - int64(TSetupBaseRoutines.bmaporgx) + MAXRADIUS);
  end
  else
  begin
    top := TEngineMapBlockRoutines.MapBlockInt(ld.bbox[BOX_TOP] - TSetupBaseRoutines.bmaporgy + MAXRADIUS);
    bottom := TEngineMapBlockRoutines.MapBlockInt(ld.bbox[BOX_BOTTOM] - TSetupBaseRoutines.bmaporgy - MAXRADIUS);
    left := TEngineMapBlockRoutines.MapBlockInt(ld.bbox[BOX_LEFT] - TSetupBaseRoutines.bmaporgx - MAXRADIUS);
    right := TEngineMapBlockRoutines.MapBlockInt(ld.bbox[BOX_RIGHT] - TSetupBaseRoutines.bmaporgx + MAXRADIUS);
  end;

  blocked := false;

  if bottom < 0 then
    bottom := 0;
  if bottom >= TSetupBaseRoutines.bmapheight then
    bottom := TSetupBaseRoutines.bmapheight - 1;
  if top < 0 then
    top := 0;
  if top >= TSetupBaseRoutines.bmapheight then
    top := TSetupBaseRoutines.bmapheight- 1;
  if left < 0 then
    left := 0;
  if left >= TSetupBaseRoutines.bmapwidth then
    left := TSetupBaseRoutines.bmapwidth - 1;
  if right < 0 then
    right := 0;
  if right >= TSetupBaseRoutines.bmapwidth then
    right := TSetupBaseRoutines.bmapwidth - 1;

  j := bottom * TSetupBaseRoutines.bmapwidth;
  while j <= top * TSetupBaseRoutines.bmapwidth do
  begin
    i := left;
    while i <= right do
    begin
      link := @TSetupBaseRoutines.blocklinks[j + i];
      for k := 0 to link.size - 1 do
      begin
        mobj := link.links[k];
        if (mobj.flags and MF_SOLID <> 0) or (mobj.player <> nil) then
        begin
          r := mobj.radius;
          tmbbox[BOX_TOP] := mobj.y + r;
          tmbbox[BOX_BOTTOM] := mobj.y - r;
          tmbbox[BOX_LEFT] := mobj.x - r;
          tmbbox[BOX_RIGHT] := mobj.x + r;

          if (tmbbox[BOX_RIGHT] <= ld.bbox[BOX_LEFT]) or
             (tmbbox[BOX_LEFT] >= ld.bbox[BOX_RIGHT]) or
             (tmbbox[BOX_TOP] <= ld.bbox[BOX_BOTTOM]) or
             (tmbbox[BOX_BOTTOM] >= ld.bbox[BOX_TOP]) then
          begin
            continue;
          end;
          if TMapUtilRoutines.P_BoxOnLineSide(@tmbbox, ld) <> -1 then
          begin
            continue;
          end;
          ThrustMobj(mobj, seg, po);
          blocked := true;
        end;
      end;
      inc(i);
    end;
    j := j + TSetupBaseRoutines.bmapwidth;
  end;
  result := blocked;
end;

//==============================================================================
//
// PO_MovePolyobj
//
//==============================================================================
class function TPolyobjRoutines.PO_MovePolyobj(num: integer; x, y: integer): boolean;
var
  count: integer;
  segList: PPseg_t;    // JVAL SOS
  veryTempSeg: PPseg_t;// JVAL SOS
  po: Ppolyobj_t;
  prevPts: Pvertex_t;
  blocked: boolean;
  l: Pline_t;
begin
  po := TPolyobjLocalRoutines.GetPolyobj(num);
  if po = nil then
    I_Error('PO_MovePolyobj(): Invalid polyobj number: %d', [num]);

  TPolyobjLocalRoutines.UnLinkPolyobj(po);

  segList := po.segs;
  prevPts := @po.prevPts[0];
  blocked := false;

  inc(TRendererMain.validcount);
  count := po.numsegs;
  while count > 0 do
  begin
    if not segList^.miniseg then
    begin
      l := segList^.linedef;
      if l.validcount <> TRendererMain.validcount then
      begin
        l.bbox[BOX_TOP] := l.bbox[BOX_TOP] + y;
        l.bbox[BOX_BOTTOM] := l.bbox[BOX_BOTTOM] + y;
        l.bbox[BOX_LEFT] := l.bbox[BOX_LEFT] + x;
        l.bbox[BOX_RIGHT] := l.bbox[BOX_RIGHT] + x;
        l.validcount := TRendererMain.validcount;
      end;
      veryTempSeg := po.segs;
      while veryTempSeg <> segList do
      begin
        if veryTempSeg^.v1 = segList^.v1 then
          break;
        inc(veryTempSeg);
      end;
      if veryTempSeg = segList then
      begin
        segList^.v1.x := segList^.v1.x + x;
        segList^.v1.y := segList^.v1.y + y;
      end;
      prevPts^.x := prevPts^.x + x; // previous points are unique for each seg
      prevPts^.y := prevPts^.y + y;
    end;
    inc(segList);
    inc(prevPts);
    dec(count);
  end;
  segList := po.segs;
  count := po.numsegs;
  while count > 0 do
  begin
    if not segList^.miniseg then
    begin
      if TPolyobjLocalRoutines.PO_CheckMobjBlocking(segList^, po) then
      begin
        blocked := true;
      end;
    end;
    inc(segList);
    dec(count);
  end;
  if blocked then
  begin
    count := po.numsegs;
    segList := po.segs;
    prevPts := @po.prevPts[0];
    inc(TRendererMain.validcount);
    while count > 0 do
    begin
      if not segList^.miniseg then
      begin
        l := segList^.linedef;
        if l.validcount <> TRendererMain.validcount then
        begin
          l.bbox[BOX_TOP] := l.bbox[BOX_TOP] - y;
          l.bbox[BOX_BOTTOM] := l.bbox[BOX_BOTTOM] - y;
          l.bbox[BOX_LEFT] := l.bbox[BOX_LEFT] - x;
          l.bbox[BOX_RIGHT] := l.bbox[BOX_RIGHT] - x;
          l.validcount := TRendererMain.validcount;
        end;
        veryTempSeg := po.segs;
        while veryTempSeg <> segList do
        begin
          if not veryTempSeg^.miniseg then
            if veryTempSeg^.v1 = segList^.v1 then
              break;
          inc(veryTempSeg);
        end;
        if veryTempSeg = segList then
        begin
          segList^.v1.x := segList^.v1.x - x;
          segList^.v1.y := segList^.v1.y - y;
        end;
        prevPts^.x := prevPts^.x - x;
        prevPts^.y := prevPts^.y - y;
      end;
      inc(segList);
      inc(prevPts);
      dec(count);
    end;
    TPolyobjLocalRoutines.LinkPolyobj(po);
    result := false;
    exit;
  end;
  po.prevx := po.startSpot.x;
  po.prevy := po.startSpot.y;
  po.startSpot.x := po.startSpot.x + x;
  po.startSpot.y := po.startSpot.y + y;
  TPolyobjLocalRoutines.LinkPolyobj(po);
  result := true;
end;

//==============================================================================
//
// PO_MovePolyIntrpl
//
//==============================================================================
class procedure TPolyobjRoutines.PO_MovePolyIntrpl(po: Ppolyobj_t);
var
  count: integer;
  segList: PPseg_t;
  originalPts: Pvertex_t;
begin
  segList := po.segs;
  originalPts := @po.originalPts[0];

  count := po.numsegs;
  while count > 0 do
  begin
    if not segList^.miniseg then
    begin
      segList^.v1.x := originalPts.x + po.x;
      segList^.v1.y := originalPts.y + po.y;
    end;
    inc(segList);
    inc(originalPts);
    dec(count);
  end;

  segList := po.segs;
  inc(TRendererMain.validcount);

  count := po.numsegs;
  while count > 0 do
  begin
    if not segList^.miniseg then
    begin
      if segList^.linedef.validcount <> TRendererMain.validcount then
      begin
        TPolyobjLocalRoutines.UpdateSegBBox(segList^);
        segList^.linedef.validcount := TRendererMain.validcount;
      end;
    end;
    inc(segList);
    dec(count);
  end;
end;

//==============================================================================
//
// RotatePt
//
//==============================================================================
class procedure TPolyobjLocalRoutines.RotatePt(an: angle_t; x, y: Pfixed_t; startSpotX, startSpotY: fixed_t);
var
  tr_x, tr_y: fixed_t;
  gxt, gyt: fixed_t;
begin
  tr_x := x^;
  tr_y := y^;

  gxt := TEngineFixedRoutines.FixedMul(tr_x, TEngineTableRoutines.finecosine[an]);
  gyt := TEngineFixedRoutines.FixedMul(tr_y, TEngineTableRoutines.finesine[an]);
  x^ := (gxt - gyt) + startSpotX;

  gxt := TEngineFixedRoutines.FixedMul(tr_x, TEngineTableRoutines.finesine[an]);
  gyt := TEngineFixedRoutines.FixedMul(tr_y, TEngineTableRoutines.finecosine[an]);
  y^ := (gyt + gxt) + startSpotY;
end;

//==============================================================================
//
// RotatePtFixed
//
//==============================================================================
class procedure TPolyobjLocalRoutines.RotatePtFixed(an: angle_t; x, y: Pfixed_t; startSpotX, startSpotY: fixed_t);
var
  tr_x, tr_y: fixed_t;
  gxt, gyt: fixed_t;
begin
  tr_x := x^;
  tr_y := y^;

  gxt := TEngineFixedRoutines.FixedMul(tr_x, TEngineTableRoutines.fixedcosine[an]);
  gyt := TEngineFixedRoutines.FixedMul(tr_y, TEngineTableRoutines.fixedsine[an]);
  x^ := (gxt - gyt) + startSpotX;

  gxt := TEngineFixedRoutines.FixedMul(tr_x, TEngineTableRoutines.fixedsine[an]);
  gyt := TEngineFixedRoutines.FixedMul(tr_y, TEngineTableRoutines.fixedcosine[an]);
  y^ := (gyt + gxt) + startSpotY;
end;

//==============================================================================
//
// PO_RotatePolyobj
//
//==============================================================================
class function TPolyobjRoutines.PO_RotatePolyobj(num: integer; angle: angle_t): boolean;
var
  count: integer;
  segList: PPseg_t;
  originalPts: Pvertex_t;
  prevPts: Pvertex_t;
  an: angle_t;
  po: Ppolyobj_t;
  blocked: boolean;
begin
  po := TPolyobjLocalRoutines.GetPolyobj(num);
  if po = nil then
    I_Error('PO_RotatePolyobj(): Invalid polyobj number: %d', [num]);

  an := (po.angle + angle) shr ANGLETOFINESHIFT;

  TPolyobjLocalRoutines.UnLinkPolyobj(po);

  segList := po.segs;
  originalPts := @po.originalPts[0];
  prevPts := @po.prevPts[0];

  count := po.numsegs;
  while count > 0 do
  begin
    if not segList^.miniseg then
    begin
      prevPts.x := segList^.v1.x;
      prevPts.y := segList^.v1.y;
      segList^.v1.x := originalPts.x;
      segList^.v1.y := originalPts.y;
      TPolyobjLocalRoutines.RotatePt(an, @segList^.v1.x, @segList^.v1.y, po.startSpot.x, po.startSpot.y);
    end;
    inc(segList);
    inc(originalPts);
    inc(prevPts);
    dec(count);
  end;

  segList := po.segs;
  blocked := false;
  inc(TRendererMain.validcount);

  count := po.numsegs;
  while count > 0 do
  begin
    if not segList^.miniseg then
    begin
      if TPolyobjLocalRoutines.PO_CheckMobjBlocking(segList^, po) then
        blocked := true;

      if segList^.linedef.validcount <> TRendererMain.validcount then
      begin
        TPolyobjLocalRoutines.UpdateSegBBox(segList^);
        segList^.linedef.validcount := TRendererMain.validcount;
      end;
      segList^.angle := segList^.angle + angle;
    end;
    inc(segList);
    dec(count);
  end;

  if blocked then
  begin
    segList := po.segs;
    prevPts := @po.prevPts[0];
    count := po.numsegs;
    while count > 0 do
    begin
      if not segList^.miniseg then
      begin
        segList^.v1.x := prevPts.x;
        segList^.v1.y := prevPts.y;
      end;
      inc(segList);
      inc(prevPts);
      dec(count);
    end;
    segList := po.segs;
    inc(TRendererMain.validcount);
    count := po.numsegs;
    while count > 0 do
    begin
      if not segList^.miniseg then
      begin
        if segList^.linedef.validcount <> TRendererMain.validcount then
        begin
          TPolyobjLocalRoutines.UpdateSegBBox(segList^);
          segList^.linedef.validcount := TRendererMain.validcount;
        end;
        segList^.angle := segList^.angle - angle;
      end;
      inc(segList);
      dec(count);
    end;
    TPolyobjLocalRoutines.LinkPolyobj(po);
    result := false;
    exit;
  end;

  po.prevangle := po.angle;
  po.angle := po.angle + angle;
  TPolyobjLocalRoutines.LinkPolyobj(po);
  result := true;
end;

//==============================================================================
//
// PO_RotatePolyIntrpl
//
//==============================================================================
class procedure TPolyobjRoutines.PO_RotatePolyIntrpl(po: Ppolyobj_t);
var
  count: integer;
  segList: PPseg_t;
  originalPts: Pvertex_t;
  an: angle_t;
begin
  // More precise rotation angle for interpolation
  an := po.angle div FRACUNIT;

  segList := po.segs;
  originalPts := @po.originalPts[0];

  count := po.numsegs;
  while count > 0 do
  begin
    if not segList^.miniseg then
    begin
      segList^.v1.x := originalPts.x;
      segList^.v1.y := originalPts.y;
      TPolyobjLocalRoutines.RotatePtFixed(an, @segList^.v1.x, @segList^.v1.y, po.startSpot.x, po.startSpot.y);
    end;
    inc(segList);
    inc(originalPts);
    dec(count);
  end;

  segList := po.segs;
  inc(TRendererMain.validcount);

  count := po.numsegs;
  while count > 0 do
  begin
    if not segList^.miniseg then
    begin
      if segList^.linedef.validcount <> TRendererMain.validcount then
      begin
        TPolyobjLocalRoutines.UpdateSegBBox(segList^);
        segList^.linedef.validcount := TRendererMain.validcount;
      end;
      segList^.angle := TRendererMain.R_PointToAngle2(segList^.v1.x, segList^.v1.y, segList^.v2.x, segList^.v2.y);
    end;
    inc(segList);
    dec(count);
  end;
end;

//==============================================================================
//
// PO_SaveSegsIntrpl
//
//==============================================================================
class procedure TPolyobjRoutines.PO_SaveSegsIntrpl(po: Ppolyobj_t);
var
  count: integer;
  segList: PPseg_t;
  savesegs: Psaveseg_t;
begin
  segList := po.segs;
  savesegs := @po.saveSegs[0];

  count := po.numsegs;
  while count > 0 do
  begin
    if not segList^.miniseg then
    begin
      savesegs.v1.x := segList^.v1.x;
      savesegs.v1.y := segList^.v1.y;
      savesegs.angle := segList^.angle;
    end;
    inc(segList);
    inc(savesegs);
    dec(count);
  end;
end;

//==============================================================================
//
// PO_RestoreSegsIntrpl
//
//==============================================================================
class procedure TPolyobjRoutines.PO_RestoreSegsIntrpl(po: Ppolyobj_t);
var
  count: integer;
  segList: PPseg_t;
  savesegs: Psaveseg_t;
begin
  segList := po.segs;
  savesegs := @po.saveSegs[0];

  count := po.numsegs;
  while count > 0 do
  begin
    if not segList^.miniseg then
    begin
      segList^.v1.x := savesegs.v1.x;
      segList^.v1.y := savesegs.v1.y;
      segList^.angle := savesegs.angle;
    end;
    inc(segList);
    inc(savesegs);
    dec(count);
  end;

  segList := po.segs;
  inc(TRendererMain.validcount);

  count := po.numsegs;
  while count > 0 do
  begin
    if not segList^.miniseg then
    begin
      if segList^.linedef.validcount <> TRendererMain.validcount then
      begin
        TPolyobjLocalRoutines.UpdateSegBBox(segList^);
        segList^.linedef.validcount := TRendererMain.validcount;
      end;
    end;
    inc(segList);
    dec(count);
  end;
end;

//==============================================================================
//
// InitBlockMap
//
//==============================================================================
class procedure TPolyobjLocalRoutines.InitBlockMap;
var
  i, j: integer;
  segList: PPseg_t;
  leftX, rightX: integer;
  topY, bottomY: integer;
  v1: Pvertex_t;
begin
  TPolyobjRoutines.PolyBlockMap := TZoneRoutines.Z_Malloc(TSetupBaseRoutines.bmapwidth * TSetupBaseRoutines.bmapheight * SizeOf(Ppolyblock_t), PU_LEVEL, nil);
  TDelphiRoutines.memset(TPolyobjRoutines.PolyBlockMap, 0, TSetupBaseRoutines.bmapwidth * TSetupBaseRoutines.bmapheight * SizeOf(Ppolyblock_t));

  for i := 0 to TPolyobjRoutines.po_NumPolyobjs - 1 do
  begin
    LinkPolyobj(@TPolyobjRoutines.polyobjs[i]);

    // calculate a rough area
    // right now, working like shit...gotta fix this...
    segList := TPolyobjRoutines.polyobjs[i].segs;
    leftX := segList^.v1.x;
    rightX := leftX;
    topY := segList^.v1.y;
    bottomY := topY;
    j := 0;
    while j < TPolyobjRoutines.polyobjs[i].numsegs do
    begin
      if not segList^.miniseg then
      begin
        v1 := segList^.v1;
        if v1.x < leftX then
          leftX := v1.x;
        if v1.x > rightX then
          rightX := v1.x;
        if v1.y < bottomY then
          bottomY := v1.y;
        if v1.y > topY then
          topY := v1.y;
      end;
      inc(segList);
      inc(j);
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
class procedure TPolyobjLocalRoutines.IterFindPolySegs(x, y: integer; segList: PPseg_t);
var
  i: integer;
begin
  if (x = TPoManData.PolyStartX) and (y = TPoManData.PolyStartY) then
    exit;

  for i := 0 to TSetupBaseRoutines.numsegs - 1 do
  begin
    if TSetupBaseRoutines.segs[i].miniseg then
      continue;
    if (TSetupBaseRoutines.segs[i].v1.x = x) and (TSetupBaseRoutines.segs[i].v1.y = y) then
    begin
      if segList = nil then
        inc(TPoManData.PolySegCount)
      else
      begin
        segList^ := @TSetupBaseRoutines.segs[i];
        inc(segList);
      end;
      IterFindPolySegs(TSetupBaseRoutines.segs[i].v2.x, TSetupBaseRoutines.segs[i].v2.y, segList);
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
class procedure TPolyobjLocalRoutines.SpawnPolyobj(index: integer; tag: integer; crush: boolean);
var
  i, j: integer;
  psIndex, psIndexOld: integer;
  polySegList: array[0..PO_MAXPOLYSEGS - 1] of Pseg_t;
  polsegs: PPseg_t;
begin
  for i := 0 to TSetupBaseRoutines.numsegs - 1 do
  begin
    if not TSetupBaseRoutines.segs[i].miniseg then
      if (TSetupBaseRoutines.segs[i].linedef.special = UDMF_SPECIAL_START + PO_LINE_START) and
         (TSetupBaseRoutines.segs[i].linedef.arg1 = tag) then
      begin
        if TPolyobjRoutines.polyobjs[index].segs <> nil then
          I_Error('SpawnPolyobj(): Polyobj %d already spawned.', [tag]);
        TSetupBaseRoutines.segs[i].linedef.special := 0;
        TSetupBaseRoutines.segs[i].linedef.arg1 := 0;
        TPoManData.PolySegCount := 1;
        TPoManData.PolyStartX := TSetupBaseRoutines.segs[i].v1.x;
        TPoManData.PolyStartY := TSetupBaseRoutines.segs[i].v1.y;
        IterFindPolySegs(TSetupBaseRoutines.segs[i].v2.x, TSetupBaseRoutines.segs[i].v2.y, nil);

        TPolyobjRoutines.polyobjs[index].numsegs := TPoManData.PolySegCount;
        TPolyobjRoutines.polyobjs[index].segs := TZoneRoutines.Z_Malloc(TPoManData.PolySegCount * SizeOf(Pseg_t), PU_LEVEL, nil);
        TPolyobjRoutines.polyobjs[index].segs^ := @TSetupBaseRoutines.segs[i]; // insert the first seg
        polsegs := TPolyobjRoutines.polyobjs[index].segs;
        inc(polsegs);
        IterFindPolySegs(TSetupBaseRoutines.segs[i].v2.x, TSetupBaseRoutines.segs[i].v2.y, polsegs);
        TPolyobjRoutines.polyobjs[index].crush := crush;
        TPolyobjRoutines.polyobjs[index].tag := tag;
        TPolyobjRoutines.polyobjs[index].seqType := TSetupBaseRoutines.segs[i].linedef.arg3;
        if (TPolyobjRoutines.polyobjs[index].seqType
{$IFDEF HEXEN}< 0
{$ELSE}<= 0
{$ENDIF}) or
           (TPolyobjRoutines.polyobjs[index].seqType >=
{$IFDEF HEXEN}Ord(SEQTYPE_NUMSEQ)
{$ELSE}TSoundDataState.numsfx
{$ENDIF}) then
{$IFNDEF HEXEN}
          if TSetupBaseRoutines.segs[i].linedef.frontsector.seqType > 0 then
            TPolyobjRoutines.polyobjs[index].seqType := TSetupBaseRoutines.segs[i].linedef.frontsector.seqType
          else
{$ENDIF}
          TPolyobjRoutines.polyobjs[index].seqType := 0;
        break;
      end;
  end;
  if TPolyobjRoutines.polyobjs[index].segs = nil then
  begin // didn't find a polyobj through PO_LINE_START
    psIndex := 0;
    TPolyobjRoutines.polyobjs[index].numsegs := 0;
    for j := 1 to PO_MAXPOLYSEGS - 1 do
    begin
      psIndexOld := psIndex;
      for i := 0 to TSetupBaseRoutines.numsegs - 1 do
      begin
        if (TSetupBaseRoutines.segs[i].linedef.special = UDMF_SPECIAL_START + PO_LINE_EXPLICIT) and
           (TSetupBaseRoutines.segs[i].linedef.arg1 = tag) then
        begin
          if TSetupBaseRoutines.segs[i].linedef.arg2 = 0 then
            I_Error('SpawnPolyobj(): Explicit line missing order number (probably %d) in poly %d.',
              [j + 1, tag]);
          if TSetupBaseRoutines.segs[i].linedef.arg2 = j then
          begin
            polySegList[psIndex] := @TSetupBaseRoutines.segs[i];
            inc(TPolyobjRoutines.polyobjs[index].numsegs);
            inc(psIndex);
            if psIndex > PO_MAXPOLYSEGS then
              I_Error('SpawnPolyobj(): psIndex > PO_MAXPOLYSEGS');
          end;
        end;
      end;
      // Clear out any specials for these segs...we cannot clear them out
      //   in the above loop, since we aren't guaranteed one seg per
      //    linedef.
      for i := 0 to TSetupBaseRoutines.numsegs - 1 do
      begin
        if (TSetupBaseRoutines.segs[i].linedef.special = UDMF_SPECIAL_START + PO_LINE_EXPLICIT) and
           (TSetupBaseRoutines.segs[i].linedef.arg1 = tag) and
           (TSetupBaseRoutines.segs[i].linedef.arg2 = j) then
        begin
          TSetupBaseRoutines.segs[i].linedef.special := 0;
          TSetupBaseRoutines.segs[i].linedef.arg1 := 0;
        end;
      end;
      if psIndex = psIndexOld then
      begin // Check if an explicit line order has been skipped
        // A line has been skipped if there are any more explicit
        // lines with the current tag value
        for i := 0 to TSetupBaseRoutines.numsegs - 1 do
        begin
          if (TSetupBaseRoutines.segs[i].linedef.special = UDMF_SPECIAL_START + PO_LINE_EXPLICIT) and
             (TSetupBaseRoutines.segs[i].linedef.arg1 = tag) then
            I_Error('SpawnPolyobj(): Missing explicit line %d for poly %d',
              [j, tag]);
        end;
      end;
    end;
    if TPolyobjRoutines.polyobjs[index].numsegs <> 0 then
    begin
      TPoManData.PolySegCount := TPolyobjRoutines.polyobjs[index].numsegs; // PolySegCount used globally
      TPolyobjRoutines.polyobjs[index].crush := crush;
      TPolyobjRoutines.polyobjs[index].tag := tag;
      TPolyobjRoutines.polyobjs[index].segs := TZoneRoutines.Z_Malloc(TPolyobjRoutines.polyobjs[index].numsegs * SizeOf(Pseg_t), PU_LEVEL, nil);
      for i := 0 to TPolyobjRoutines.polyobjs[index].numsegs - 1 do
        Pseg_tPArray(TPolyobjRoutines.polyobjs[index].segs)[i] := polySegList[i];
      TPolyobjRoutines.polyobjs[index].seqType := TPolyobjRoutines.polyobjs[index].segs^.linedef.arg4;
{$IFNDEF HEXEN}
      if TPolyobjRoutines.polyobjs[index].seqType <= 0 then
        if TPolyobjRoutines.polyobjs[index].segs^.linedef.frontsector.seqType > 0 then
          TPolyobjRoutines.polyobjs[index].seqType := TPolyobjRoutines.polyobjs[index].segs^.linedef.frontsector.seqType;
{$ENDIF}
    end;
    // Next, change the polyobjs first line to point to a mirror
    //    if it exists
    TPolyobjRoutines.polyobjs[index].segs^.linedef.arg2 := TPolyobjRoutines.polyobjs[index].segs^.linedef.arg3;
  end;
end;

//==============================================================================
//
// TranslateToStartSpot
//
//==============================================================================
class procedure TPolyobjLocalRoutines.TranslateToStartSpot(tag: integer; originX, originY: integer);
var
  tempSeg: PPseg_t;
  veryTempSeg: PPseg_t;
  tempPt: Pvertex_t;
  sub: Psubsector_t;
  po: Ppolyobj_t;
  deltaX, deltaY: integer;
  avg: vertex_t; // used to find a polyobj's center, and hence subsector
  i: integer;
  l: Pline_t;
  v1: Pvertex_t;
begin
  po := nil;
  for i := 0 to TPolyobjRoutines.po_NumPolyobjs - 1 do
  begin
    if TPolyobjRoutines.polyobjs[i].tag = tag then
    begin
      po := @TPolyobjRoutines.polyobjs[i];
      break;
    end;
  end;
  if po = nil then
  begin // didn't match the tag with a polyobj tag
    I_Error('TranslateToStartSpot(): Unable to match polyobj tag: %d', [tag]);
  end;
  if po.segs = nil then
  begin
    I_Error('TranslateToStartSpot(): Anchor point located without a StartSpot point: %d', [tag]);
  end;
  po.originalPts := TZoneRoutines.Z_Malloc(po.numsegs * SizeOf(vertex_t), PU_LEVEL, nil);
  po.prevPts := TZoneRoutines.Z_Malloc(po.numsegs * SizeOf(vertex_t), PU_LEVEL, nil);
  po.saveSegs := TZoneRoutines.Z_Malloc(po.numsegs * SizeOf(saveseg_t), PU_LEVEL, nil);
  deltaX := originX - po.startSpot.x;
  deltaY := originY - po.startSpot.y;

  tempSeg := po.segs;
  tempPt := @po.originalPts[0];
  avg.x := 0;
  avg.y := 0;

  inc(TRendererMain.validcount);
  for i := 0 to po.numsegs - 1 do
  begin
    if not tempSeg^.miniseg then
    begin
      l := tempSeg^.linedef;
      if l.validcount <> TRendererMain.validcount then
      begin
        l.bbox[BOX_TOP] := l.bbox[BOX_TOP] - deltaY;
        l.bbox[BOX_BOTTOM] := l.bbox[BOX_BOTTOM] - deltaY;
        l.bbox[BOX_LEFT] := l.bbox[BOX_LEFT] - deltaX;
        l.bbox[BOX_RIGHT] := l.bbox[BOX_RIGHT] - deltaX;
        l.validcount := TRendererMain.validcount;
      end;
      veryTempSeg := po.segs;
      while veryTempSeg <> tempSeg do
      begin
        if not veryTempSeg^.miniseg then
          if veryTempSeg^.v1 = tempSeg^.v1 then
            break;
        inc(veryTempSeg);
      end;
      v1 := tempSeg^.v1;
      if veryTempSeg = tempSeg then
      begin // the point hasn't been translated, yet
        v1.x := v1.x - deltaX;
        v1.y := v1.y - deltaY;
      end;
      avg.x := avg.x + TEngineFixedRoutines.FixedInt(v1.x);
      avg.y := avg.y + TEngineFixedRoutines.FixedInt(v1.y);
      // the original Pts are based off the startSpot Pt, and are
      // unique to each seg, not each linedef
      tempPt.x := v1.x - po.startSpot.x;
      tempPt.y := v1.y - po.startSpot.y;
    end;
    inc(tempSeg);
    inc(tempPt);
  end;
  avg.x := avg.x div po.numsegs;
  avg.y := avg.y div po.numsegs;
  sub := TRendererMain.R_PointInSubsector(avg.x * FRACUNIT, avg.y * FRACUNIT);
  if sub.poly <> nil then
    I_Error('PO_TranslateToStartSpot(): Multiple polyobjs in a single subsector.');
  sub.poly := po;
end;

//==============================================================================
//
// PO_Init
//
//==============================================================================
class procedure TPolyobjRoutines.PO_Init(lump: integer);
var
  data: PByteArray;
  i: integer;
  mt: Pmapthing_t;
  numthings: integer;
  polyIndex: integer;
begin
  TPolyobjRoutines.polyobjs := TZoneRoutines.Z_Malloc(TPolyobjRoutines.po_NumPolyobjs * SizeOf(polyobj_t), PU_LEVEL, nil);
  TDelphiRoutines.memset(TPolyobjRoutines.polyobjs, 0, TPolyobjRoutines.po_NumPolyobjs * SizeOf(polyobj_t));

  data := TWadRoutines.W_CacheLumpNum(lump, PU_STATIC);
  numthings := TWadRoutines.W_LumpLength(lump) div SizeOf(mapthing_t);
  mt := Pmapthing_t(data);
  polyIndex := 0; // index polyobj number
  // Find the startSpot points, and spawn each polyobj
  for i := 0 to numthings - 1 do
  begin
    // 3001 := no crush, 3002 := crushing
    if (mt._type = PO_SPAWN_TYPE) or (mt._type = PO_SPAWNCRUSH_TYPE) then
    begin // Polyobj StartSpot Pt.
      TPolyobjRoutines.polyobjs[polyIndex].startSpot.x := mt.x * FRACUNIT;
      TPolyobjRoutines.polyobjs[polyIndex].startSpot.y := mt.y * FRACUNIT;
      TPolyobjLocalRoutines.SpawnPolyobj(polyIndex, mt.angle, (mt._type = PO_SPAWNCRUSH_TYPE));
      inc(polyIndex);
    end;
    inc(mt);
  end;
  mt := Pmapthing_t(data);
  for i := 0 to numthings - 1 do
  begin
    if mt._type = PO_ANCHOR_TYPE then // Polyobj Anchor Pt.
      TPolyobjLocalRoutines.TranslateToStartSpot(mt.angle, mt.x * FRACUNIT, mt.y * FRACUNIT);
    inc(mt);
  end;
  TZoneRoutines.Z_Free(data);
  // check for a startspot without an anchor point
  for i := 0 to TPolyobjRoutines.po_NumPolyobjs - 1 do
  begin
    if TPolyobjRoutines.polyobjs[i].originalPts = nil then
      I_Error('PO_Init(): StartSpot located without an Anchor point: %d', [TPolyobjRoutines.polyobjs[i].tag]);
  end;
  TPolyobjLocalRoutines.InitBlockMap;
end;

//==============================================================================
//
// PO_Busy
//
//==============================================================================
class function TPolyobjRoutines.PO_Busy(polyobj: integer): boolean;
var
  poly: Ppolyobj_t;
begin
  poly := TPolyobjLocalRoutines.GetPolyobj(polyobj);
  result := poly.specialdata <> nil;
end;

end.
