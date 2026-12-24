{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the thinkers library - the ceilings as the old code    }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Thinkers.OldCeilings;

// The statements are the ones of T_MoveCeiling (Doom and Strife p_ceilng.pas: the same text) and
// of the case of EV_DoCeiling of Doom and of Strife before the library, copied as they were. Only
// what they call is replaced: the sector is a record of the test with the same field names, the
// step of the plane is the library one on a fake host (it has its own parity tests), sounds and
// removal are written in a log, the heights around the sector are variables of the test. The
// Heretic copy is in OldCeilingsHeretic (its enumeration has the same names with other values)
{$Q-}
{$R-}

interface

uses
  DelphiDoom.Thinkers.Plane.Types, DelphiDoom.Thinkers.Plane.Intf;

type
  fixed_t = Integer;

  Psector_t = ^sector_t;
  sector_t = record
    // the first two fields are the ones that the fake host of the planes reads
    floorheight: fixed_t;
    ceilingheight: fixed_t;
    special: Integer;
    oldspecial: Integer;
    ceilingpic: Integer;
    soundorg: Integer;
  end;

  result_e = (ok, crushed, pastdest);

  ceiling_e = (
    lowerToFloor,
    raiseToHighest,
    lowerToLowest,
    lowerToMaxFloor,
    lowerAndCrush,
    crushAndRaise,
    fastCrushAndRaise,
    silentCrushAndRaise,
    genCeiling,
    genCeilingChg,
    genCeilingChg0,
    genCeilingChgT,
    genCrusher,
    genSilentCrusher,
    CLEV_LOWERTOFLOOR,
    CLEV_RAISETOHIGHEST
  );

  Pceiling_t = ^ceiling_t;
  ceiling_t = record
    _type: ceiling_e;
    sector: Psector_t;
    bottomheight: fixed_t;
    topheight: fixed_t;
    speed: fixed_t;
    oldspeed: fixed_t;
    crush: boolean;
    direction: integer;
    newspecial: integer;
    oldspecial: smallint;
    texture: smallint;
    tag: integer;
    olddirection: integer;
  end;

const
  FRACUNIT = 65536;
  CEILSPEED = FRACUNIT;
  sfx_stnmov = 22;
  sfx_pstop = 19;
  sfx_dormov = 61;

var
  /// <summary>leveltime of the old code</summary>
  OldCeilingLevelTime: Integer;
  /// <summary>What happens when a plane moves (P_ChangeSector): set by the test</summary>
  OldCeilingHost: IPlaneSectorHost;
  /// <summary>The rules of T_MovePlane of the game under test</summary>
  OldCeilingRules: TPlaneMoveRules;
  /// <summary>Sounds and removals of the old code, in order</summary>
  OldCeilingLog: string;
  /// <summary>What the P_Find... of the old code give</summary>
  OldHighestCeilingSurrounding: fixed_t;
  OldLowestCeilingSurrounding: fixed_t;
  OldHighestFloorSurrounding: fixed_t;

/// <summary>T_MovePlane for the old code and for the test of the new one: the library step</summary>
function OldCeilingMovePlane(ASector: Psector_t; ASpeed: fixed_t; ADest: fixed_t;
  ACrush: boolean; AFloorOrCeiling: integer; ADirection: integer): result_e;
/// <summary>A line of the log, as S_StartSound of the old code writes it</summary>
procedure OldCeilingLogSound(ASound: Integer);
/// <summary>A line of the log, as P_RemoveActiveCeiling of the old code writes it</summary>
procedure OldCeilingLogRemove;

/// <summary>T_MoveCeiling of Doom and of Strife</summary>
procedure OldDoomMoveCeiling(ACeiling: Pceiling_t);
/// <summary>The case of EV_DoCeiling of Doom on a new ceiling (crush already false)</summary>
procedure OldDoomSpawnCeiling(ACeiling: Pceiling_t; ASec: Psector_t; AType: ceiling_e);
/// <summary>The case of EV_DoCeiling of Strife on a new ceiling (crush already false)</summary>
procedure OldStrifeSpawnCeiling(ACeiling: Pceiling_t; ASec: Psector_t; AType: ceiling_e);
/// <summary>The head of EV_DoCeiling of Doom and of Strife: 1 if the line wakes up its stopped ceilings</summary>
function OldDoomWakesUp(AType: ceiling_e): Boolean;

implementation

uses
  System.SysUtils, DelphiDoom.Thinkers.Plane.Mover;

function OldCeilingMovePlane(ASector: Psector_t; ASpeed: fixed_t; ADest: fixed_t;
  ACrush: boolean; AFloorOrCeiling: integer; ADirection: integer): result_e;
var
  LResult: TPlaneMoveResult;
begin
  if AFloorOrCeiling = 1 then
    LResult := TPlaneMover.Move(ASector.ceilingheight, ASector.floorheight, ASpeed, ADest, ACrush,
      TPlaneKind.Ceiling, ADirection, OldCeilingRules, OldCeilingHost, ASector)
  else
    LResult := TPlaneMover.Move(ASector.floorheight, ASector.ceilingheight, ASpeed, ADest, ACrush,
      TPlaneKind.Floor, ADirection, OldCeilingRules, OldCeilingHost, ASector);
  case LResult of
    TPlaneMoveResult.Crushed:
      Result := crushed;
    TPlaneMoveResult.PastDest:
      Result := pastdest;
  else
    Result := ok;
  end;
end;

procedure OldCeilingLogSound(ASound: Integer);
begin
  OldCeilingLog := OldCeilingLog + 'S' + IntToStr(ASound) + ';';
end;

procedure OldCeilingLogRemove;
begin
  OldCeilingLog := OldCeilingLog + 'R;';
end;

function T_MovePlane(ASector: Psector_t; ASpeed: fixed_t; ADest: fixed_t;
  ACrush: boolean; AFloorOrCeiling: integer; ADirection: integer): result_e;
begin
  Result := OldCeilingMovePlane(ASector, ASpeed, ADest, ACrush, AFloorOrCeiling, ADirection);
end;

procedure S_StartSound(AOrigin: Pointer; ASound: Integer);
begin
  OldCeilingLogSound(ASound);
end;

procedure P_RemoveActiveCeiling(AC: Pceiling_t);
begin
  OldCeilingLogRemove;
end;

function leveltime: Integer;
begin
  Result := OldCeilingLevelTime;
end;

function P_FindHighestCeilingSurrounding(ASec: Psector_t): fixed_t;
begin
  Result := OldHighestCeilingSurrounding;
end;

function P_FindLowestCeilingSurrounding(ASec: Psector_t): fixed_t;
begin
  Result := OldLowestCeilingSurrounding;
end;

function P_FindHighestFloorSurrounding(ASec: Psector_t): fixed_t;
begin
  Result := OldHighestFloorSurrounding;
end;

procedure OldDoomMoveCeiling(ACeiling: Pceiling_t);
var
  LRes: result_e;
begin
  case ACeiling.direction of
    0:
    // IN STASIS
      begin
      end;
    1:
    // UP
      begin
        LRes := T_MovePlane(ACeiling.sector,
          ACeiling.speed,
          ACeiling.topheight,
          false, 1, ACeiling.direction);

        if leveltime and 7 = 0 then
        begin
          if (ACeiling._type <> silentCrushAndRaise) and
             (ACeiling._type <> genSilentCrusher) then
            S_StartSound(@ACeiling.sector.soundorg, Ord(sfx_stnmov));
        end;

        if LRes = pastdest then
        begin
          case ACeiling._type of
            raiseToHighest,
            genCeiling:
              P_RemoveActiveCeiling(ACeiling);
            genCeilingChgT,
            genCeilingChg0,
            genCeilingChg:
              begin
                if ACeiling._type <> genCeilingChg then
                begin
                  ACeiling.sector.special := ACeiling.newspecial;
                  //jff 3/14/98 transfer old special field as well
                  ACeiling.sector.oldspecial := ACeiling.oldspecial;
                end;
                ACeiling.sector.ceilingpic := ACeiling.texture;
                P_RemoveActiveCeiling(ACeiling);
              end;

            silentCrushAndRaise:
              begin
                S_StartSound(@ACeiling.sector.soundorg, Ord(sfx_pstop));
                ACeiling.direction := -1;
              end;
            fastCrushAndRaise,
            crushAndRaise,
            genSilentCrusher,
            genCrusher:
              ACeiling.direction := -1;
          end;
        end;
      end;
   -1:
    // DOWN
      begin
        LRes := T_MovePlane(ACeiling.sector,
          ACeiling.speed,
          ACeiling.bottomheight,
          ACeiling.crush, 1, ACeiling.direction);

        if leveltime and 7 = 0 then
        begin
          if (ACeiling._type <> silentCrushAndRaise) and
             (ACeiling._type <> genSilentCrusher) then
            S_StartSound(@ACeiling.sector.soundorg, Ord(sfx_stnmov));
        end;

        if LRes = pastdest then
        begin
          case ACeiling._type of
          // 02/09/98 jff change slow crushers' speed back to normal
          // start back up
            genSilentCrusher,
            genCrusher:
              begin
                if ACeiling.oldspeed < CEILSPEED * 3 then
                  ACeiling.speed := ACeiling.oldspeed;
                ACeiling.direction := 1; //jff 2/22/98 make it go back up!
              end;
            silentCrushAndRaise:
              begin
                S_StartSound(@ACeiling.sector.soundorg, Ord(sfx_pstop));
                ACeiling.speed := CEILSPEED;
                ACeiling.direction := 1;
              end;
            crushAndRaise:
              begin
                ACeiling.speed := CEILSPEED;
                ACeiling.direction := 1;
              end;
            fastCrushAndRaise:
              begin
                ACeiling.direction := 1;
              end;
          // in the of ceiling mover/changer, change the texture
          // then remove the active ceiling
            genCeilingChgT,
            genCeilingChg0,
            genCeilingChg:
              begin
                if ACeiling._type <> genCeilingChg then
                begin
                  ACeiling.sector.special := ACeiling.newspecial;
                  //jff add to fix bug in special transfers from changes
                  ACeiling.sector.oldspecial := ACeiling.oldspecial;
                end;
                ACeiling.sector.ceilingpic := ACeiling.texture;
                P_RemoveActiveCeiling(ACeiling);
              end;
            lowerAndCrush,
            lowerToFloor,
            lowerToLowest,
            lowerToMaxFloor,
            genCeiling:
              P_RemoveActiveCeiling(ACeiling);
          end;
        end
        else // ( res <> pastdest )
        begin
          if LRes = crushed then
          begin
            case ACeiling._type of
            //jff 02/08/98 slow down slow crushers on obstacle
              genCrusher,
              genSilentCrusher:
                if ACeiling.oldspeed < CEILSPEED * 3 then
                  ACeiling.speed := CEILSPEED div 8;
              silentCrushAndRaise,
              crushAndRaise,
              lowerAndCrush:
                ACeiling.speed := CEILSPEED div 8;
            end;
          end;
        end;
      end;
  end;
end;

procedure OldDoomSpawnCeiling(ACeiling: Pceiling_t; ASec: Psector_t; AType: ceiling_e);
begin
    case AType of
      fastCrushAndRaise:
        begin
          ACeiling.crush := true;
          ACeiling.topheight := ASec.ceilingheight;
          ACeiling.bottomheight := ASec.floorheight + (8 * FRACUNIT);
          ACeiling.direction := -1;
          ACeiling.speed := CEILSPEED * 2;
        end;

      silentCrushAndRaise,
      crushAndRaise:
        begin
          ACeiling.crush := true;
          ACeiling.topheight := ASec.ceilingheight;
          ACeiling.bottomheight := ASec.floorheight;
          ACeiling.bottomheight := ACeiling.bottomheight + 8 * FRACUNIT;
          ACeiling.direction := -1;
          ACeiling.speed := CEILSPEED;
        end;
      lowerAndCrush,
      lowerToFloor:
        begin
          ACeiling.bottomheight := ASec.floorheight;
          if AType <> lowerToFloor then
            ACeiling.bottomheight := ACeiling.bottomheight + 8 * FRACUNIT;
          ACeiling.direction := -1;
          ACeiling.speed := CEILSPEED;
        end;

      raiseToHighest:
        begin
          ACeiling.topheight := P_FindHighestCeilingSurrounding(ASec);
          ACeiling.direction := 1;
          ACeiling.speed := CEILSPEED;
        end;

      lowerToLowest:
        begin
          ACeiling.bottomheight := P_FindLowestCeilingSurrounding(ASec);
          ACeiling.direction := -1;
          ACeiling.speed := CEILSPEED;
        end;

      lowerToMaxFloor:
        begin
          ACeiling.bottomheight := P_FindHighestFloorSurrounding(ASec);
          ACeiling.direction := -1;
          ACeiling.speed := CEILSPEED;
        end;
    end;
end;

procedure OldStrifeSpawnCeiling(ACeiling: Pceiling_t; ASec: Psector_t; AType: ceiling_e);
begin
    case AType of
      fastCrushAndRaise:
        begin
          // [STRIFE]: Speed of fast crushers increased by 2x!
          ACeiling.crush := true;
          ACeiling.topheight := ASec.ceilingheight;
          ACeiling.bottomheight := ASec.floorheight + (8 * FRACUNIT);
          ACeiling.direction := -1;
          ACeiling.speed := CEILSPEED * 4; // [STRIFE]
        end;

      lowerAndCrush:
        begin
          // [STRIFE] lowerAndCrush doesn't seem to have crushed in DOOM,
          // but it was certainly made to do so in Strife! It is also
          // changed to lower all the way to the floor.
          ACeiling.crush := true;
          ACeiling.direction := -1;
          ACeiling.speed := CEILSPEED;
          ACeiling.bottomheight := ASec.floorheight;
        end;

      silentCrushAndRaise,
      crushAndRaise:
        begin
          ACeiling.topheight := ASec.ceilingheight;
          ACeiling.bottomheight := ASec.floorheight;
          if AType <> lowerToFloor then
            ACeiling.bottomheight := ACeiling.bottomheight + 8 * FRACUNIT;
          ACeiling.direction := -1;
          ACeiling.speed := CEILSPEED;
        end;
      lowerToFloor:
        begin
          ACeiling.bottomheight := ASec.floorheight;
          if AType <> lowerToFloor then
            ACeiling.bottomheight := ACeiling.bottomheight + 8 * FRACUNIT;
          ACeiling.direction := -1;
          ACeiling.speed := CEILSPEED;
        end;

      raiseToHighest:
        begin
          ACeiling.topheight := P_FindHighestCeilingSurrounding(ASec);
          ACeiling.direction := 1;
          ACeiling.speed := CEILSPEED;
        end;

      lowerToLowest:
        begin
          ACeiling.bottomheight := P_FindLowestCeilingSurrounding(ASec);
          ACeiling.direction := -1;
          ACeiling.speed := CEILSPEED;
        end;

      lowerToMaxFloor:
        begin
          ACeiling.bottomheight := P_FindHighestFloorSurrounding(ASec);
          ACeiling.direction := -1;
          ACeiling.speed := CEILSPEED;
        end;
    end;
end;

function OldDoomWakesUp(AType: ceiling_e): Boolean;
begin
  // Reactivate in-stasis ceilings...for certain types.
  case AType of
    fastCrushAndRaise,
    silentCrushAndRaise,
    crushAndRaise:
      result := true;
  else
    result := false;
  end;
end;

end.
