//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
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
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Generalized linedef type handlers
//  Floors, Ceilings, Doors, Locked Doors, Lifts, Stairs, Crushers
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_genlin;

{$I Doom32.inc}

interface

uses
  r_defs;

//jff 3/14/98 add bits and shifts for generalized sector types

const
  DAMAGE_MASK    = $60;
  DAMAGE_SHIFT   = 5;
  SECRET_MASK    = $80;
  SECRET_SHIFT   = 7;
  FRICTION_MASK  = $100;
  FRICTION_SHIFT = 8;
  PUSH_MASK      = $200;
  PUSH_SHIFT     = 9;

// reserved by BOOM spec - not implemented?
// bit 10: suppress all sounds within the sector
// bit 11: disable any sounds due to floor or ceiling motion by the sector

const
// mbf21
  DEATH_MASK = $1000; // bit 12
  KILL_MONSTERS_MASK = $2000; // bit 13

const
//jff 02/04/98 Define masks, shifts, for fields in
// generalized linedef types

  CGENFLOORBASE        = $6000;
  CGENCEILINGBASE      = $4000;
  CGENDOORBASE         = $3C00;
  CGENLOCKEDBASE       = $3800;
  CGENLIFTBASE         = $3400;
  CGENSTAIRSBASE       = $3000;
  CGENCRUSHERBASE      = $2F80;

  TriggerType         = $0007;
  TriggerTypeShift    = 0;

// define masks and shifts for the floor type fields

  gen_FloorCrush          = $1000;
  gen_FloorChange         = $0C00;
  gen_FloorTarget         = $0380;
  gen_FloorDirection      = $0040;
  gen_FloorModel          = $0020;
  gen_FloorSpeed          = $0018;

  FloorCrushShift         = 12;
  FloorChangeShift        = 10;
  FloorTargetShift         = 7;
  FloorDirectionShift      = 6;
  FloorModelShift          = 5;
  FloorSpeedShift          = 3;

// define masks and shifts for the ceiling type fields

  CeilingCrush        = $1000;
  CeilingChange       = $0C00;
  CeilingTarget       = $0380;
  CeilingDirection    = $0040;
  CeilingModel        = $0020;
  CeilingSpeed        = $0018;

  CeilingCrushShift       = 12;
  CeilingChangeShift      = 10;
  CeilingTargetShift       = 7;
  CeilingDirectionShift    = 6;
  CeilingModelShift        = 5;
  CeilingSpeedShift        = 3;

// define masks and shifts for the lift type fields

  LiftTarget          = $0300;
  LiftDelay           = $00C0;
  LiftMonster         = $0020;
  LiftSpeed           = $0018;

  LiftTargetShift          = 8;
  LiftDelayShift           = 6;
  LiftMonsterShift         = 5;
  LiftSpeedShift           = 3;

// define masks and shifts for the stairs type fields

  StairIgnore         = $0200;
  StairDirection      = $0100;
  StairStep           = $00c0;
  StairMonster        = $0020;
  StairSpeed          = $0018;

  StairIgnoreShift         = 9;
  StairDirectionShift      = 8;
  StairStepShift           = 6;
  StairMonsterShift        = 5;
  StairSpeedShift          = 3;

// define masks and shifts for the crusher type fields

  CrusherSilent       = $0040;
  CrusherMonster      = $0020;
  CrusherSpeed        = $0018;

  CrusherSilentShift       = 6;
  CrusherMonsterShift      = 5;
  CrusherSpeedShift        = 3;

// define masks and shifts for the door type fields

  DoorDelay           = $0300;
  DoorMonster         = $0080;
  DoorKind            = $0060;
  DoorSpeed           = $0018;

  DoorDelayShift           = 8;
  DoorMonsterShift         = 7;
  DoorKindShift            = 5;
  DoorSpeedShift           = 3;

// define masks and shifts for the locked door type fields

  LockedNKeys         = $0200;
  LockedKey           = $01c0;
  LockedKind          = $0020;
  LockedSpeed         = $0018;

  LockedNKeysShift         = 9;
  LockedKeyShift           = 6;
  LockedKindShift          = 5;
  LockedSpeedShift         = 3;

// define names for the TriggerType field of the general linedefs

type
  triggertype_e = (
    WalkOnce,
    WalkMany,
    SwitchOnce,
    SwitchMany,
    GunOnce,
    GunMany,
    PushOnce,
    PushMany
  );

// define names for the Speed field of the general linedefs

  motionspeed_e = (
    SpeedSlow,
    SpeedNormal,
    SpeedFast,
    SpeedTurbo
  );

// define names for the Target field of the general floor

  floortarget_e = (
    FtoHnF,
    FtoLnF,
    FtoNnF,
    FtoLnC,
    FtoC,
    FbyST,
    Fby24,
    Fby32
  );

// define names for the Changer Type field of the general floor

  floorchange_e = (
    FNoChg,
    FChgZero,
    FChgTxt,
    FChgTyp
  );

// define names for the Change Model field of the general floor

  floormodel_t = (
    FTriggerModel,
    FNumericModel
  );

// define names for the Target field of the general ceiling

  ceilingtarget_e = (
    CtoHnC,
    CtoLnC,
    CtoNnC,
    CtoHnF,
    CtoF,
    CbyST,
    Cby24,
    Cby32
  );

// define names for the Changer Type field of the general ceiling

  ceilingchange_e = (
    CNoChg,
    CChgZero,
    CChgTxt,
    CChgTyp
  );

// define names for the Change Model field of the general ceiling

  ceilingmodel_t = (
    CTriggerModel,
    CNumericModel
  );

// define names for the Target field of the general lift

  lifttarget_e = (
    F2LnF,
    F2NnF,
    F2LnC,
    LnF2HnF
  );

// define names for the door Kind field of the general ceiling

  doorkind_e = (
    OdCDoor,
    ODoor,
    CdODoor,
    CDoor
  );

// define names for the locked door Kind field of the general ceiling

  keykind_e = (
    AnyKey,
    RCard,
    BCard,
    YCard,
    RSkull,
    BSkull,
    YSkull,
    AllKeys
  );

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TGenLineRoutines = class sealed
  public
    /// <summary>Starts a generalized floor from the special of the line</summary>
    class function EV_DoGenFloor(ALine: Pline_t): integer; static;
    /// <summary>Starts a generalized ceiling from the special of the line</summary>
    class function EV_DoGenCeiling(ALine: Pline_t): integer; static;
    /// <summary>Opens a generalized door from the special of the line</summary>
    class function EV_DoGenDoor(ALine: Pline_t): integer; static;
    /// <summary>Opens a generalized locked door from the special of the line</summary>
    class function EV_DoGenLockedDoor(ALine: Pline_t): integer; static;
    /// <summary>Starts a generalized lift from the special of the line</summary>
    class function EV_DoGenLift(ALine: Pline_t): integer; static;
    /// <summary>Builds generalized stairs from the special of the line</summary>
    class function EV_DoGenStairs(ALine: Pline_t): integer; static;
    /// <summary>Starts a generalized crusher from the special of the line</summary>
    class function EV_DoGenCrusher(ALine: Pline_t): integer; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  m_fixed,
  m_rnd,
  p_ceilng,
  p_doors,
  p_floor,
  p_plats,
  p_setup,
  DelphiDoom.Engine.World.SectorSearch,
  p_spec_h,
  p_spec,
  p_tick,
  sounddata,
  s_sound,
  z_zone,
  DelphiDoom.Thinkers.Door.Types,
  DelphiDoom.Engine.Door.Kinds,
  DelphiDoom.Engine.Generalized.Rules;

//////////////////////////////////////////////////////////
//
// Generalized Linedef Type handlers
//
//////////////////////////////////////////////////////////
//
// EV_DoGenFloor
//
// Handle generalized floor types
//
// Passed the line activating the generalized floor function
// Returns true if a thinker is created
//
// jff 02/04/98 Added this routine (and file) to handle generalized
// floor movers using bit fields in the line special type.
//
//==============================================================================
class function TGenLineRoutines.EV_DoGenFloor(ALine: Pline_t): integer;
var
  LSecnum: integer;
  LManual: boolean;
  LSec: Psector_t;
  LFloor: Pfloormove_t;
  LValue: integer;
  LCrsh: integer;
  LChgT: integer;
  LTarg: integer;
  LDirn: integer;
  LChgM: integer;
  LSped: integer;
  LTrig: integer;
label
  manual_floor;
begin
  LValue := word(ALine.special) - CGENFLOORBASE;

  // parse the bit fields in the line's special type
  LCrsh := (LValue and gen_FloorCrush) shr FloorCrushShift;
  LChgT := (LValue and gen_FloorChange) shr FloorChangeShift;
  LTarg := (LValue and gen_FloorTarget) shr FloorTargetShift;
  LDirn := (LValue and gen_FloorDirection) shr FloorDirectionShift;
  LChgM := (LValue and gen_FloorModel) shr FloorModelShift;
  LSped := (LValue and gen_FloorSpeed) shr FloorSpeedShift;
  LTrig := (LValue and TriggerType) shr TriggerTypeShift;

  result := 0;

  // check if a manual trigger, if so do just the sector on the backside
  LManual := false;
  if (LTrig = Ord(PushOnce)) or (LTrig = Ord(PushMany)) then
  begin
    LSec := ALine.backsector;
    if not Assigned(LSec) then
      exit;
    LSecnum := TDelphiRoutines.pDiff(LSec, TSetupBaseRoutines.sectors, SizeOf(sector_t));
    LManual := true;
    goto manual_floor;
  end;

  LSecnum := -1;
  // if not manual do all sectors tagged the same as the line
  while TSpecBaseRoutines.P_FindSectorFromLineTag2(ALine, LSecnum) >= 0 do
  begin
    LSec := @TSetupBaseRoutines.sectors[LSecnum];

manual_floor:
    // Do not start another function if floor already moving
    if TSectorSearchRoutines.P_SectorActive(floor_special, LSec) then
    begin
      if not LManual then
        continue
      else
        exit;
    end;

    // new floor thinker
    result := 1;
    LFloor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@LFloor.thinker);
    LSec.floordata := LFloor;
    LFloor.thinker._function.acp1 := @TFloorRoutines.T_MoveFloor;
    LFloor.crush := LCrsh <> 0;
    if LDirn <> 0 then
      LFloor.direction := 1
    else
      LFloor.direction := -1;
    LFloor.sector := LSec;
    LFloor.texture := LSec.floorpic;
    LFloor.newspecial := LSec.special;
    //jff 3/14/98 transfer old special field too
    LFloor.oldspecial := LSec.oldspecial;
    LFloor._type := genFloor;

    // set the speed of motion
    case LSped of
      Ord(SpeedSlow):
        LFloor.speed := FLOORSPEED;
      Ord(SpeedNormal):
        LFloor.speed := FLOORSPEED * 2;
      Ord(SpeedFast):
        LFloor.speed := FLOORSPEED * 4;
      Ord(SpeedTurbo):
        LFloor.speed := FLOORSPEED * 8;
    end;

    // set the destination height
    case LTarg of
      Ord(FtoHnF):
        LFloor.floordestheight := TSpecBaseRoutines.P_FindHighestFloorSurrounding(LSec);
      Ord(FtoLnF):
        LFloor.floordestheight := TSpecBaseRoutines.P_FindLowestFloorSurrounding(LSec);
      Ord(FtoNnF):
        begin
          if LDirn <> 0 then
            LFloor.floordestheight := TSpecBaseRoutines.P_FindNextHighestFloor(LSec, LSec.floorheight)
          else
            LFloor.floordestheight := TSectorSearchRoutines.P_FindNextLowestFloor(LSec, LSec.floorheight);
        end;
      Ord(FtoLnC):
        LFloor.floordestheight := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(LSec);
      Ord(FtoC):
        LFloor.floordestheight := LSec.ceilingheight;
      Ord(FbyST):
        begin
          LFloor.floordestheight := TEngineFixedRoutines.FixedInt(LFloor.sector.floorheight) +
              LFloor.direction * TEngineFixedRoutines.FixedInt(TSectorSearchRoutines.P_FindShortestTextureAround(LSecnum));
          if LFloor.floordestheight > 32000 then  //jff 3/13/98 prevent overflow
            LFloor.floordestheight := 32000;    // wraparound in floor height
          if LFloor.floordestheight < -32000 then
            LFloor.floordestheight := -32000;
          LFloor.floordestheight := LFloor.floordestheight * FRACUNIT;
        end;
      Ord(Fby24):
        LFloor.floordestheight := LFloor.sector.floorheight + LFloor.direction * 24 * FRACUNIT;
      Ord(Fby32):
        LFloor.floordestheight := LFloor.sector.floorheight + LFloor.direction * 32 * FRACUNIT;
    end;

    // set texture/type change properties
    if LChgT <> 0 then   // if a texture change is indicated
    begin
      if LChgM <> 0 then // if a numeric model change
      begin
        //jff 5/23/98 find model with ceiling at target height if target
        //is a ceiling type
        if (LTarg = Ord(FtoLnC)) or (LTarg = Ord(FtoC)) then
          LSec := TSectorSearchRoutines.P_FindModelCeilingSector(LFloor.floordestheight, LSecnum)
        else
          LSec := TSectorSearchRoutines.P_FindModelFloorSector(LFloor.floordestheight, LSecnum);
        if Assigned(LSec) then
        begin
          LFloor.texture := LSec.floorpic;
          case LChgT of
            Ord(FChgZero):  // zero type
              begin
                LFloor.newspecial := 0;
                //jff 3/14/98 change old field too
                LFloor.oldspecial := 0;
                LFloor._type := genFloorChg0;
              end;
            Ord(FChgTyp):   // copy type
              begin
                LFloor.newspecial := LSec.special;
                //jff 3/14/98 change old field too
                LFloor.oldspecial := LSec.oldspecial;
                LFloor._type := genFloorChgT;
              end;
            Ord(FChgTxt):   // leave type be
              LFloor._type := genFloorChg;
          end;
        end;
      end
      else     // else if a trigger model change
      begin
        LFloor.texture := ALine.frontsector.floorpic;
        case LChgT of
          Ord(FChgZero):    // zero type
            begin
              LFloor.newspecial := 0;
              //jff 3/14/98 change old field too
              LFloor.oldspecial := 0;
              LFloor._type := genFloorChg0;
            end;
          Ord(FChgTyp):     // copy type
            begin
              LFloor.newspecial := ALine.frontsector.special;
              //jff 3/14/98 change old field too
              LFloor.oldspecial := ALine.frontsector.oldspecial;
              LFloor._type := genFloorChgT;
            end;
          Ord(FChgTxt):     // leave type be
            LFloor._type := genFloorChg;
        end;
      end;
    end;
    if LManual then
      exit;
  end;
end;

//==============================================================================
//
// EV_DoGenCeiling
//
// Handle generalized ceiling types
//
// Passed the linedef activating the ceiling function
// Returns true if a thinker created
//
// jff 02/04/98 Added this routine (and file) to handle generalized
// floor movers using bit fields in the line special type.
//
//==============================================================================
class function TGenLineRoutines.EV_DoGenCeiling(ALine: Pline_t): integer;
var
  LSecnum: integer;
  LManual: boolean;
  LSec: Psector_t;
  LTargheight: fixed_t;
  LCeiling: Pceiling_t;
  LValue: integer;
  LCrsh: integer;
  LChgT: integer;
  LTarg: integer;
  LDirn: integer;
  LChgM: integer;
  LSped: integer;
  LTrig: integer;
label
  manual_ceiling;
begin
  LValue := word(ALine.special) - CGENCEILINGBASE;

  // parse the bit fields in the line's special type
  LCrsh := (LValue and CeilingCrush) shr CeilingCrushShift;
  LChgT := (LValue and CeilingChange) shr CeilingChangeShift;
  LTarg := (LValue and CeilingTarget) shr CeilingTargetShift;
  LDirn := (LValue and CeilingDirection) shr CeilingDirectionShift;
  LChgM := (LValue and CeilingModel) shr CeilingModelShift;
  LSped := (LValue and CeilingSpeed) shr CeilingSpeedShift;
  LTrig := (LValue and TriggerType) shr TriggerTypeShift;

  result := 0;

  // check if a manual trigger, if so do just the sector on the backside
  LManual := false;
  if (LTrig = Ord(PushOnce)) or (LTrig = Ord(PushMany)) then
  begin
    LSec := ALine.backsector;
    if not Assigned(LSec) then
      exit;
    LSecnum := TDelphiRoutines.pDiff(LSec, TSetupBaseRoutines.sectors, SizeOf(sector_t));
    LManual := true;
    goto manual_ceiling;
  end;

  LSecnum := -1;
  // if not manual do all sectors tagged the same as the line
  while TSpecBaseRoutines.P_FindSectorFromLineTag2(ALine, LSecnum) >= 0 do
  begin
    LSec := @TSetupBaseRoutines.sectors[LSecnum];

manual_ceiling:
    // Do not start another function if ceiling already moving
    if TSectorSearchRoutines.P_SectorActive(ceiling_special, LSec) then //jff 2/22/98
    begin
      if not LManual then
        continue
      else
        exit;
    end;

    // new ceiling thinker
    result := 1;
    LCeiling := TZoneRoutines.Z_Malloc(SizeOf(ceiling_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker (@LCeiling.thinker);
    LSec.ceilingdata := LCeiling; //jff 2/22/98
    LCeiling.thinker._function.acp1 := @TCeilingRoutines.T_MoveCeiling;
    LCeiling.crush := LCrsh <> 0;
    if LDirn <> 0 then
      LCeiling.direction := 1
    else
      LCeiling.direction := -1;
    LCeiling.sector := LSec;
    LCeiling.texture := LSec.ceilingpic;
    LCeiling.newspecial := LSec.special;
    //jff 3/14/98 change old field too
    LCeiling.oldspecial := LSec.oldspecial;
    LCeiling.tag := LSec.tag;
    LCeiling._type := genCeiling;

    // set speed of motion
    case LSped of
      Ord(SpeedSlow):
        LCeiling.speed := CEILSPEED;
      Ord(SpeedNormal):
        LCeiling.speed := CEILSPEED * 2;
      Ord(SpeedFast):
        LCeiling.speed := CEILSPEED * 4;
      Ord(SpeedTurbo):
        LCeiling.speed := CEILSPEED * 8;
    end;

    // set destination target height
    LTargheight := LSec.ceilingheight;
    case LTarg of
      Ord(CtoHnC):
        LTargheight := TSpecBaseRoutines.P_FindHighestCeilingSurrounding(LSec);
      Ord(CtoLnC):
        LTargheight := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(LSec);
      Ord(CtoNnC):
        begin
          if LDirn <> 0 then
            LTargheight := TSectorSearchRoutines.P_FindNextHighestCeiling(LSec,LSec.ceilingheight)
          else
            LTargheight := TSectorSearchRoutines.P_FindNextLowestCeiling(LSec,LSec.ceilingheight);
        end;
      Ord(CtoHnF):
        LTargheight := TSpecBaseRoutines.P_FindHighestFloorSurrounding(LSec);
      Ord(CtoF):
        LTargheight := LSec.floorheight;
      Ord(CbyST):
        begin
          LTargheight :=  TEngineFixedRoutines.FixedInt(LCeiling.sector.ceilingheight) +
            LCeiling.direction * TEngineFixedRoutines.FixedInt(TSectorSearchRoutines.P_FindShortestUpperAround(LSecnum));
          if LTargheight > 32000 then  //jff 3/13/98 prevent overflow
            LTargheight := 32000;    // wraparound in ceiling height
          if LTargheight < -32000 then
            LTargheight := -32000;
          LTargheight := LTargheight * FRACUNIT;
        end;
      Ord(Cby24):
        LTargheight := LCeiling.sector.ceilingheight + LCeiling.direction * 24 * FRACUNIT;
      Ord(Cby32):
        LTargheight := LCeiling.sector.ceilingheight + LCeiling.direction * 32 * FRACUNIT;
    end;
    // proff 6/17/98: Visual C doesn't like the other form
    if LDirn <> 0 then
      LCeiling.topheight := LTargheight
    else
      LCeiling.bottomheight := LTargheight;

    // set texture/type change properties
    if LChgT <> 0 then     // if a texture change is indicated
    begin
      if LChgM <> 0 then   // if a numeric model change
      begin
        //jff 5/23/98 find model with floor at target height if target
        //is a floor type
        if (LTarg = Ord(CtoHnF)) or (LTarg = Ord(CtoF)) then
          LSec := TSectorSearchRoutines.P_FindModelFloorSector(LTargheight, LSecnum)
        else
          LSec := TSectorSearchRoutines.P_FindModelCeilingSector(LTargheight, LSecnum);
        if Assigned(LSec) then
        begin
          LCeiling.texture := LSec.ceilingpic;
          case LChgT of
            Ord(CChgZero):  // type is zeroed
              begin
                LCeiling.newspecial := 0;
                //jff 3/14/98 change old field too
                LCeiling.oldspecial := 0;
                LCeiling._type := genCeilingChg0;
              end;
            Ord(CChgTyp):   // type is copied
              begin
                LCeiling.newspecial := LSec.special;
                //jff 3/14/98 change old field too
                LCeiling.oldspecial := LSec.oldspecial;
                LCeiling._type := genCeilingChgT;
              end;
            Ord(CChgTxt):   // type is left alone
              LCeiling._type := genCeilingChg;
          end;
        end;
      end
      else        // else if a trigger model change
      begin
        LCeiling.texture := ALine.frontsector.ceilingpic;
        case LChgT of
          Ord(CChgZero):    // type is zeroed
            begin
              LCeiling.newspecial := 0;
              //jff 3/14/98 change old field too
              LCeiling.oldspecial := 0;
              LCeiling._type := genCeilingChg0;
            end;
          Ord(CChgTyp):     // type is copied
            begin
              LCeiling.newspecial := ALine.frontsector.special;
              //jff 3/14/98 change old field too
              LCeiling.oldspecial := ALine.frontsector.oldspecial;
              LCeiling._type := genCeilingChgT;
            end;
          Ord(CChgTxt):     // type is left alone
            LCeiling._type := genCeilingChg;
        end;
      end;
    end;
    TCeilingRoutines.P_AddActiveCeiling(LCeiling);  // add this ceiling to the active list
    if LManual then
      exit;
  end;
end;

//==============================================================================
//
// EV_DoGenLift
//
// Handle generalized lift types
//
// Passed the linedef activating the lift
// Returns true if a thinker is created
//
//==============================================================================
class function TGenLineRoutines.EV_DoGenLift(ALine: Pline_t): integer;
var
  LSecnum: integer;
  LManual: boolean;
  LSec: Psector_t;
  LPlat: Pplat_t;
  LValue: integer;
  LTarg: integer;
  LDely: integer;
  LSped: integer;
  LTrig: integer;
label
  manual_lift;
begin
  LValue := word(ALine.special) - CGENLIFTBASE;

  // parse the bit fields in the line's special type
  LTarg := (LValue and LiftTarget) shr LiftTargetShift;
  LDely := (LValue and LiftDelay) shr LiftDelayShift;
  LSped := (LValue and LiftSpeed) shr LiftSpeedShift;
  LTrig := (LValue and TriggerType) shr TriggerTypeShift;

  LSecnum := -1;
  result := 0;

  // Activate all <type> plats that are in_stasis

  if LTarg = Ord(LnF2HnF) then
    TPlatRoutines.P_ActivateInStasis(ALine.tag);

  // check if a manual trigger, if so do just the sector on the backside
  LManual := false;
  if (LTrig = Ord(PushOnce)) or (LTrig = Ord(PushMany)) then
  begin
    LSec := ALine.backsector;
    if not Assigned(LSec) then
      exit;
    LSecnum := TDelphiRoutines.pDiff(LSec, TSetupBaseRoutines.sectors, SizeOf(sector_t));
    LManual := true;
    goto manual_lift;
  end;

  // if not manual do all sectors tagged the same as the line
  while TSpecBaseRoutines.P_FindSectorFromLineTag2(ALine, LSecnum) >= 0 do
  begin
    LSec := @TSetupBaseRoutines.sectors[LSecnum];

manual_lift:
    // Do not start another function if floor already moving
    if TSectorSearchRoutines.P_SectorActive(floor_special, LSec) then
    begin
      if not LManual then
        continue
      else
        exit;
    end;

    // Setup the plat thinker
    result := 1;
    LPlat := TZoneRoutines.Z_Malloc(SizeOf(plat_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@LPlat.thinker);

    LPlat.sector := LSec;
    LPlat.sector.floordata := LPlat;
    LPlat.thinker._function.acp1 := @TPlatRoutines.T_PlatRaise;
    LPlat.crush := false;
    LPlat.tag := ALine.tag;

    LPlat._type := genLift;
    LPlat.high := LSec.floorheight;
    LPlat.status := down;

    // setup the target destination height
    case LTarg of
      Ord(F2LnF):
        begin
          LPlat.low := TSpecBaseRoutines.P_FindLowestFloorSurrounding(LSec);
          if LPlat.low > LSec.floorheight then
            LPlat.low := LSec.floorheight;
        end;
      Ord(F2NnF):
          LPlat.low := TSectorSearchRoutines.P_FindNextLowestFloor(LSec, LSec.floorheight);
      Ord(F2LnC):
        begin
          LPlat.low := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(LSec);
          if LPlat.low > LSec.floorheight then
            LPlat.low := LSec.floorheight;
        end;
      Ord(LnF2HnF):
        begin
          LPlat._type := genPerpetual;
          LPlat.low := TSpecBaseRoutines.P_FindLowestFloorSurrounding(LSec);
          if LPlat.low > LSec.floorheight then
            LPlat.low := LSec.floorheight;
          LPlat.high := TSpecBaseRoutines.P_FindHighestFloorSurrounding(LSec);
          if LPlat.high < LSec.floorheight then
            LPlat.high := LSec.floorheight;
          LPlat.status := plat_e(TEngineRandomRoutines.N_Random and 1);
        end;
    end;

    // setup the speed of motion
    case LSped of
      Ord(SpeedSlow):
        LPlat.speed := PLATSPEED * 2;
      Ord(SpeedNormal):
        LPlat.speed := PLATSPEED * 4;
      Ord(SpeedFast):
        LPlat.speed := PLATSPEED * 8;
      Ord(SpeedTurbo):
        LPlat.speed := PLATSPEED * 16;
    end;

    // setup the delay time before the floor returns
    case LDely of
      0:
        LPlat.wait := 1 * TICRATE;
      1:
        LPlat.wait := PLATWAIT * TICRATE;
      2:
        LPlat.wait := 5 * TICRATE;
      3:
        LPlat.wait := 10 * TICRATE;
    end;

    TSoundRoutines.S_StartSound(@LSec.soundorg, Ord(sfx_pstart));
    TPlatRoutines.P_AddActivePlat(LPlat); // add this plat to the list of active plats

    if LManual then
      exit;
  end;
end;

//==============================================================================
//
// EV_DoGenStairs
//
// Handle generalized stair building
//
// Passed the linedef activating the stairs
// Returns true if a thinker is created
//
//==============================================================================
class function TGenLineRoutines.EV_DoGenStairs(ALine: Pline_t): integer;
var
  LSecnum: integer;
  LOsecnum: integer; //jff 3/4/98 preserve loop index
  LHeight: integer;
  LI: integer;
  LNewsecnum: integer;
  LTexture: integer;
  LOk: integer;
  LManual: boolean;
  LSec: Psector_t;
  LTsec: Psector_t;
  LFloor: Pfloormove_t;
  LStairsize: fixed_t;
  LSpeed: fixed_t;
  LValue: integer;
  LIgno: integer;
  LDirn: integer;
  LStep: integer;
  LSped: integer;
  LTrig: integer;
label
  manual_stair;
begin
  LValue := word(ALine.special) - CGENSTAIRSBASE;

  // parse the bit fields in the line's special type
  LIgno := (LValue and StairIgnore) shr StairIgnoreShift;
  LDirn := (LValue and StairDirection) shr StairDirectionShift;
  LStep := (LValue and StairStep) shr StairStepShift;
  LSped := (LValue and StairSpeed) shr StairSpeedShift;
  LTrig := (LValue and TriggerType) shr TriggerTypeShift;

  result := 0;

  // check if a manual trigger, if so do just the sector on the backside
  LManual := false;
  if (LTrig = Ord(PushOnce)) or (LTrig = Ord(PushMany)) then
  begin
    LSec := ALine.backsector;
    if not Assigned(LSec) then
      exit;
    LSecnum := TDelphiRoutines.pDiff(LSec, TSetupBaseRoutines.sectors, SizeOf(sector_t));
    LManual := true;
    goto manual_stair;
  end;

  LSecnum := -1;
  // if not manual do all sectors tagged the same as the line
  while TSpecBaseRoutines.P_FindSectorFromLineTag2(ALine, LSecnum) >= 0 do
  begin
    LSec := @TSetupBaseRoutines.sectors[LSecnum];

manual_stair:
    //Do not start another function if floor already moving
    //jff 2/26/98 add special lockout condition to wait for entire
    //staircase to build before retriggering
    if TSectorSearchRoutines.P_SectorActive(floor_special, LSec) or (LSec.stairlock <> 0) then
    begin
      if not LManual then
        continue
      else
        exit;
    end;

    // new floor thinker
    result := 1;
    LFloor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@LFloor.thinker);
    LSec.floordata := LFloor;
    LFloor.thinker._function.acp1 := @TFloorRoutines.T_MoveFloor;
    if LDirn <> 0 then
      LFloor.direction := 1
    else
      LFloor.direction := -1;
    LFloor.sector := LSec;

    // setup speed of stair building
    case LSped of
      Ord(SpeedNormal): LFloor.speed := FLOORSPEED div 2;
      Ord(SpeedFast): LFloor.speed := FLOORSPEED * 2;
      Ord(SpeedTurbo): LFloor.speed := FLOORSPEED * 4;
    else
      LFloor.speed := FLOORSPEED div 4;
    end;

    // setup stepsize for stairs
    case LStep of
      1: LStairsize := 8 * FRACUNIT;
      2: LStairsize := 16 * FRACUNIT;
      3: LStairsize := 24 * FRACUNIT;
    else
      LStairsize := 4 * FRACUNIT;
    end;

    LSpeed := LFloor.speed;
    LHeight := LSec.floorheight + LFloor.direction * LStairsize;
    LFloor.floordestheight := LHeight;
    LTexture := LSec.floorpic;
    LFloor.crush := false;
    LFloor._type := genBuildStair; // jff 3/31/98 do not leave uninited

    LSec.stairlock := -2;         // jff 2/26/98 set up lock on current sector
    LSec.nextsec := -1;
    LSec.prevsec := -1;

    LOsecnum := LSecnum;            //jff 3/4/98 preserve loop index
    // Find next sector to raise
    // 1.     Find 2-sided line with same sector side[0]
    // 2.     Other side is the next sector to raise
    repeat
      LOk := 0;
      for LI := 0 to LSec.linecount - 1 do
      begin
        if not Assigned(LSec.lines[LI].backsector) then
          continue;

        LTsec := LSec.lines[LI].frontsector;
        LNewsecnum := TDelphiRoutines.pDiff(LTsec, TSetupBaseRoutines.sectors, SizeOf(sector_t));

        if LSecnum <> LNewsecnum then
          continue;

        LTsec := LSec.lines[LI].backsector;
        LNewsecnum := TDelphiRoutines.pDiff(LTsec, TSetupBaseRoutines.sectors, SizeOf(sector_t));

        if (LIgno = 0) and (LTsec.floorpic <> LTexture) then
          continue;

        if TGeneralizedRoutines.GenStairsStepBeforeLockout then // jff 6/19/98 prevent double stepsize
          LHeight := LHeight + LFloor.direction * LStairsize;

        //jff 2/26/98 special lockout condition for retriggering
        if TSectorSearchRoutines.P_SectorActive(floor_special, LTsec) or (LTsec.stairlock <> 0) then
          continue;

        if not TGeneralizedRoutines.GenStairsStepBeforeLockout then // jff 6/19/98 increase height AFTER continue
          LHeight := LHeight + LFloor.direction * LStairsize;

        // jff 2/26/98
        // link the stair chain in both directions
        // lock the stair sector until building complete
        LSec.nextsec := LNewsecnum; // link step to next
        LTsec.prevsec := LSecnum;   // link next back
        LTsec.nextsec := -1;       // set next forward link as end
        LTsec.stairlock := -2;     // lock the step

        LSec := LTsec;
        LSecnum := LNewsecnum;
        LFloor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);

        TTickRoutines.P_AddThinker(@LFloor.thinker);

        LSec.floordata := LFloor;
        LFloor.thinker._function.acp1 := @TFloorRoutines.T_MoveFloor;
        if LDirn <> 0 then
          LFloor.direction := 1
        else
          LFloor.direction := -1;
        LFloor.sector := LSec;
        LFloor.speed := LSpeed;
        LFloor.floordestheight := LHeight;
        LFloor.crush := false;
        LFloor._type := genBuildStair; // jff 3/31/98 do not leave uninited

        LOk := 1;
        break;
      end;
    until LOk = 0;
    if LManual then
      exit;
    LSecnum := LOsecnum; //jff 3/4/98 restore old loop index
  end;
  // retriggerable generalized stairs build up or down alternately
  if result <> 0 then
    ALine.special := ALine.special xor StairDirection; // alternate dir on succ activations
end;

//==============================================================================
//
// EV_DoGenCrusher
//
// Handle generalized crusher types
//
// Passed the linedef activating the crusher
// Returns true if a thinker created
//
//==============================================================================
class function TGenLineRoutines.EV_DoGenCrusher(ALine: Pline_t): integer;
var
  LSecnum: integer;
  LManual: boolean;
  LSec: Psector_t;
  LCeiling: Pceiling_t;
  LValue: integer;
  LSlnt: integer;
  LSped: integer;
  LTrig: integer;
label
  manual_crusher;
begin
  LValue := word(ALine.special) - CGENCRUSHERBASE;

  // parse the bit fields in the line's special type
  LSlnt := (LValue and CrusherSilent) shr CrusherSilentShift;
  LSped := (LValue and CrusherSpeed) shr CrusherSpeedShift;
  LTrig := (LValue and TriggerType) shr TriggerTypeShift;

  //jff 2/22/98  Reactivate in-stasis ceilings...for certain types.
  //jff 4/5/98 return if activated
  result := TCeilingRoutines.P_ActivateInStasisCeiling(ALine);

  // check if a manual trigger, if so do just the sector on the backside
  LManual := false;
  if (LTrig = Ord(PushOnce)) or (LTrig = Ord(PushMany)) then
  begin
    LSec := ALine.backsector;
    if not Assigned(LSec) then
      exit;
    LSecnum := TDelphiRoutines.pDiff(LSec, TSetupBaseRoutines.sectors, SizeOf(sector_t));
    LManual := true;
    goto manual_crusher;
  end;

  LSecnum := -1;
  // if not manual do all sectors tagged the same as the line
  while TSpecBaseRoutines.P_FindSectorFromLineTag2(ALine, LSecnum) >= 0 do
  begin
    LSec := @TSetupBaseRoutines.sectors[LSecnum];

manual_crusher:
    // Do not start another function if ceiling already moving
    if TSectorSearchRoutines.P_SectorActive(ceiling_special, LSec) then //jff 2/22/98
    begin
      if not LManual then
        continue
      else
        exit;
    end;

    // new ceiling thinker
    result := 1;
    LCeiling := TZoneRoutines.Z_Malloc(SizeOf(ceiling_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker (@LCeiling.thinker);
    LSec.ceilingdata := LCeiling; //jff 2/22/98
    LCeiling.thinker._function.acp1 := @TCeilingRoutines.T_MoveCeiling;
    LCeiling.crush := true;
    LCeiling.direction := -1;
    LCeiling.sector := LSec;
    LCeiling.texture := LSec.ceilingpic;
    LCeiling.newspecial := LSec.special;
    LCeiling.tag := LSec.tag;
    if LSlnt <> 0 then
      LCeiling._type := genSilentCrusher
    else
      LCeiling._type := genCrusher;
    LCeiling.topheight := LSec.ceilingheight;
    LCeiling.bottomheight := LSec.floorheight + 8 * FRACUNIT;

    // setup ceiling motion speed
    case LSped of
      Ord(SpeedSlow): LCeiling.speed := CEILSPEED;
      Ord(SpeedNormal): LCeiling.speed := CEILSPEED * 2;
      Ord(SpeedFast): LCeiling.speed := CEILSPEED * 4;
      Ord(SpeedTurbo): LCeiling.speed := CEILSPEED * 8;
    end;
    LCeiling.oldspeed := LCeiling.speed;

    TCeilingRoutines.P_AddActiveCeiling(LCeiling);  // add to list of active ceilings
    if LManual then
      exit;
  end;
end;

//==============================================================================
//
// EV_DoGenLockedDoor
//
// Handle generalized locked door types
//
// Passed the linedef activating the generalized locked door
// Returns true if a thinker created
//
//==============================================================================
class function TGenLineRoutines.EV_DoGenLockedDoor(ALine: Pline_t): integer;
var
  LSecnum: integer;
  LSec: Psector_t;
  LDoor: Pvldoor_t;
  LManual: boolean;
  LValue: integer;
  // parse the bit fields in the line's special type
  LKind: integer;
  LSped: integer;
  LTrig: integer;
label
  manual_locked;
begin
  LValue := word(ALine.special) - CGENLOCKEDBASE;

  // parse the bit fields in the line's special type
  LKind := (LValue and LockedKind) shr LockedKindShift;
  LSped := (LValue and LockedSpeed) shr LockedSpeedShift;
  LTrig := (LValue and TriggerType) shr TriggerTypeShift;

  result := 0;

  // check if a manual trigger, if so do just the sector on the backside
  LManual := false;
  if (LTrig = Ord(PushOnce)) or (LTrig = Ord(PushMany)) then
  begin
    LSec := ALine.backsector;
    if not Assigned(LSec) then
      exit;
    LSecnum := TDelphiRoutines.pDiff(LSec, TSetupBaseRoutines.sectors, SizeOf(sector_t));
    LManual := true;
    goto manual_locked;
  end;

  LSecnum := -1;
  result := 0;

  // if not manual do all sectors tagged the same as the line
  while TSpecBaseRoutines.P_FindSectorFromLineTag2(ALine, LSecnum) >= 0 do
  begin
    LSec := @TSetupBaseRoutines.sectors[LSecnum];

manual_locked:
    // Do not start another function if ceiling already moving
    if TSectorSearchRoutines.P_SectorActive(ceiling_special, LSec) then //jff 2/22/98
    begin
      if not LManual then
        continue
      else
        exit;
    end;

    // new door thinker
    result := 1;
    LDoor := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker (@LDoor.thinker);
    LSec.ceilingdata := LDoor; //jff 2/22/98
    LDoor.thinker._function.acp1 := @TDoorRoutines.T_VerticalDoor;
    LDoor.sector := LSec;
    LDoor.topwait := VDOORWAIT;
    LDoor.line := ALine;
    LDoor.topheight := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(LSec) - 4 * FRACUNIT;
    LDoor.direction := 1;

    // setup speed of door motion
    case LSped of
      Ord(SpeedNormal):
        begin
          if LKind <> 0 then
            LDoor._type := TEngineDoorKinds.DoorKindFromNeutral(TDoorKind.GenOpen)
          else
            LDoor._type := TEngineDoorKinds.DoorKindFromNeutral(TDoorKind.GenRaise);
          LDoor.speed := VDOORSPEED * 2;
        end;
      Ord(SpeedFast):
        begin
          if LKind <> 0 then
            LDoor._type := TEngineDoorKinds.DoorKindFromNeutral(TDoorKind.GenBlazeOpen)
          else
            LDoor._type := TEngineDoorKinds.DoorKindFromNeutral(TDoorKind.GenBlazeRaise);
          LDoor.speed := VDOORSPEED * 4;
        end;
      Ord(SpeedTurbo):
        begin
          if LKind <> 0 then
            LDoor._type := TEngineDoorKinds.DoorKindFromNeutral(TDoorKind.GenBlazeOpen)
          else
            LDoor._type := TEngineDoorKinds.DoorKindFromNeutral(TDoorKind.GenBlazeRaise);
          LDoor.speed := VDOORSPEED * 8;
        end;
    else
      begin
        if LKind <> 0 then
          LDoor._type := TEngineDoorKinds.DoorKindFromNeutral(TDoorKind.GenOpen)
        else
          LDoor._type := TEngineDoorKinds.DoorKindFromNeutral(TDoorKind.GenRaise);
        LDoor.speed := VDOORSPEED;
      end;
    end;

    // the opening sound of the game (killough 4/15/98 in Doom)
    TGeneralizedRoutines.GenDoorStartOpenSound(LDoor.sector, LDoor.speed);

    if LManual then
      exit;
  end;
end;

//==============================================================================
//
// EV_DoGenDoor
//
// Handle generalized door types
//
// Passed the linedef activating the generalized door
// Returns true if a thinker created
//
//==============================================================================
class function TGenLineRoutines.EV_DoGenDoor(ALine: Pline_t): integer;
var
  LSecnum: integer;
  LSec: Psector_t;
  LManual: boolean;
  LDoor: Pvldoor_t;
  LValue: integer;
  LDely: integer;
  LKind: integer;
  LSped: integer;
  LTrig: integer;
label
  manual_door;
begin
  LValue := word(ALine.special) - CGENDOORBASE;

  // parse the bit fields in the line's special type
  LDely := (LValue and DoorDelay) shr DoorDelayShift;
  LKind := (LValue and DoorKind) shr DoorKindShift;
  LSped := (LValue and DoorSpeed) shr DoorSpeedShift;
  LTrig := (LValue and TriggerType) shr TriggerTypeShift;

  result := 0;

  // check if a manual trigger, if so do just the sector on the backside
  LManual := false;
  if (LTrig = Ord(PushOnce)) or (LTrig = Ord(PushMany)) then
  begin
    LSec := ALine.backsector;
    if not Assigned(LSec) then
      exit;
    LSecnum := TDelphiRoutines.pDiff(LSec, TSetupBaseRoutines.sectors, SizeOf(sector_t));
    LManual := true;
    goto manual_door;
  end;

  LSecnum := -1;

  // if not manual do all sectors tagged the same as the line
  while TSpecBaseRoutines.P_FindSectorFromLineTag2(ALine, LSecnum) >= 0 do
  begin
    LSec := @TSetupBaseRoutines.sectors[LSecnum];

manual_door:
    // Do not start another function if ceiling already moving
    if TSectorSearchRoutines.P_SectorActive(ceiling_special, LSec) then //jff 2/22/98
    begin
      if not LManual then
        continue
      else
        exit;
    end;

    // new door thinker
    result := 1;
    LDoor := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@LDoor.thinker);
    LSec.ceilingdata := LDoor; //jff 2/22/98

    LDoor.thinker._function.acp1 := @TDoorRoutines.T_VerticalDoor;
    LDoor.sector := LSec;
    // setup delay for door remaining open/closed
    case LDely of
      1: LDoor.topwait := VDOORWAIT;
      2: LDoor.topwait := 2 * VDOORWAIT;
      3: LDoor.topwait := 7 * VDOORWAIT;
    else
      LDoor.topwait := 35;
    end;

    // setup speed of door motion
    case LSped of
      Ord(SpeedNormal): LDoor.speed := VDOORSPEED * 2;
      Ord(SpeedFast): LDoor.speed := VDOORSPEED * 4;
      Ord(SpeedTurbo): LDoor.speed := VDOORSPEED * 8;
    else
      LDoor.speed := VDOORSPEED;
    end;
    LDoor.line := ALine; // jff 1/31/98 remember line that triggered us

    // set kind of door, whether it opens then close, opens, closes etc.
    // assign target heights accordingly
    case LKind of

      Ord(OdCDoor):
        begin
          LDoor.direction := 1;
          LDoor.topheight := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(LSec) - 4 * FRACUNIT;
          if LDoor.topheight <> LSec.ceilingheight then
            TSoundRoutines.S_StartSound(@LDoor.sector.soundorg, Ord(sfx_bdopn));
          if LSped >= Ord(SpeedFast) then
            LDoor._type := TEngineDoorKinds.DoorKindFromNeutral(TDoorKind.GenBlazeRaise)
          else
            LDoor._type := TEngineDoorKinds.DoorKindFromNeutral(TDoorKind.GenRaise);
        end;

      Ord(ODoor):
        begin
          LDoor.direction := 1;
          LDoor.topheight := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(LSec) - 4 * FRACUNIT;
          if LDoor.topheight <> LSec.ceilingheight then
            TSoundRoutines.S_StartSound(@LDoor.sector.soundorg, Ord(sfx_bdopn));
          if LSped >= Ord(SpeedFast) then
            LDoor._type := TEngineDoorKinds.DoorKindFromNeutral(TDoorKind.GenBlazeOpen)
          else
            LDoor._type := TEngineDoorKinds.DoorKindFromNeutral(TDoorKind.GenOpen);
        end;

      ord(CdODoor):
        begin
          LDoor.topheight := LSec.ceilingheight;
          LDoor.direction := -1;
          TGeneralizedRoutines.GenDoorStartCloseSound(LDoor.sector);
          if LSped >= Ord(SpeedFast) then
            LDoor._type := TEngineDoorKinds.DoorKindFromNeutral(TDoorKind.GenBlazeCdO)
          else
            LDoor._type := TEngineDoorKinds.DoorKindFromNeutral(TDoorKind.GenCdO);
        end;

      Ord(CDoor):
        begin
          LDoor.topheight := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(LSec) - 4 * FRACUNIT;
          LDoor.direction := -1;
          TGeneralizedRoutines.GenDoorStartCloseSound(LDoor.sector);
          if LSped >= Ord(SpeedFast) then
            LDoor._type := TEngineDoorKinds.DoorKindFromNeutral(TDoorKind.GenBlazeClose)
          else
            LDoor._type := TEngineDoorKinds.DoorKindFromNeutral(TDoorKind.GenClose);
        end;

    end;

    if LManual then
      exit;
  end;
end;

end.

