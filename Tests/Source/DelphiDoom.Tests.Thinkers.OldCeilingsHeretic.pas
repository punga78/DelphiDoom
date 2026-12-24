{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the thinkers library - the ceilings of Heretic as the  }
{  old code                                                                    }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Thinkers.OldCeilingsHeretic;

// The statements are the ones of T_MoveCeiling and of the case of EV_DoCeiling of Heretic
// (p_ceilng.pas) before the library, copied as they were, on the records and with the
// replacements of OldCeilings. Heretic has its own enumeration of the kinds (fewer values) and
// its ceiling_t has no fields for the changers of Boom: the copy uses the record of the test
{$Q-}
{$R-}

interface

uses
  DelphiDoom.Tests.Thinkers.OldCeilings;

type
  /// <summary>ceiling_e of Heretic</summary>
  heretic_ceiling_e = (
    lowerToFloor,
    raiseToHighest,
    lowerAndCrush,
    crushAndRaise,
    fastCrushAndRaise,
    CLEV_LOWERTOFLOOR,
    CLEV_RAISETOHIGHEST
  );

/// <summary>T_MoveCeiling of Heretic; AType is the kind of the ceiling (the record keeps the one of Doom)</summary>
procedure OldHereticMoveCeiling(ACeiling: Pceiling_t; AType: heretic_ceiling_e);
/// <summary>The case of EV_DoCeiling of Heretic on a new ceiling (crush already false)</summary>
procedure OldHereticSpawnCeiling(ACeiling: Pceiling_t; ASec: Psector_t; AType: heretic_ceiling_e);
/// <summary>The head of EV_DoCeiling of Heretic: the line wakes up its stopped ceilings</summary>
function OldHereticWakesUp(AType: heretic_ceiling_e): Boolean;

implementation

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

procedure OldHereticMoveCeiling(ACeiling: Pceiling_t; AType: heretic_ceiling_e);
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
          S_StartSound(@ACeiling.sector.soundorg, Ord(sfx_dormov));

        if LRes = pastdest then
        begin
          case AType of
            raiseToHighest:
              P_RemoveActiveCeiling(ACeiling);
            fastCrushAndRaise,
            crushAndRaise:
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
          S_StartSound(@ACeiling.sector.soundorg, Ord(sfx_dormov));

        if LRes = pastdest then
        begin
          case AType of
            crushAndRaise:
              begin
                ACeiling.speed := CEILSPEED;
                ACeiling.direction := 1;
              end;
            fastCrushAndRaise:
              begin
                ACeiling.direction := 1;
              end;
            lowerAndCrush,
            lowerToFloor:
              P_RemoveActiveCeiling(ACeiling);
          end;
        end
        else // ( res <> pastdest )
        begin
          if LRes = crushed then
          begin
            case AType of
              crushAndRaise,
              lowerAndCrush:
                ACeiling.speed := CEILSPEED div 8;
            end;
          end;
        end;
      end;
  end;
end;

procedure OldHereticSpawnCeiling(ACeiling: Pceiling_t; ASec: Psector_t; AType: heretic_ceiling_e);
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

      crushAndRaise:
        begin
          ACeiling.crush := true;
          ACeiling.topheight := ASec.ceilingheight;
          ACeiling.bottomheight := ASec.floorheight;
          if AType <> lowerToFloor then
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
    end;
end;

function OldHereticWakesUp(AType: heretic_ceiling_e): Boolean;
begin
  // Reactivate in-stasis ceilings...for certain types.
  result := false;
  case AType of
    fastCrushAndRaise,
    crushAndRaise:
      result := true;
  end;
end;

end.
