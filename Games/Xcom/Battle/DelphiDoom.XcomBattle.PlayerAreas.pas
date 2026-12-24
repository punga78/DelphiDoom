{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape library - where the soldiers of the player     }
{  stand when a mission is left (AbortMissionState of OpenXcom)                }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattle.PlayerAreas;

{$I DelphiDoom.XcomBattle.inc}

interface

uses
  DelphiDoom.XcomBattle.SavedBattleGame;

type
  /// <summary>Counts the soldiers of the player by the floor they stand on</summary>
  TXcomPlayerAreas = class
  public
    /// <summary>
    ///   The units that were of the player and are neither dead nor ignored, split by entrance, exit and anything
    ///   else (a unit off the map or without a floor is outside)
    /// </summary>
    class procedure Count(const ABattle: TXcomSavedBattleGame; out AInEntrance, AInExit, AOutside: Integer); static;
  end;

implementation

uses
  DelphiDoom.XcomMod.MapData, DelphiDoom.XcomBattle.Types, DelphiDoom.XcomBattle.Model;

const
  START_POINT = 1;
  END_POINT = 13;

class procedure TXcomPlayerAreas.Count(const ABattle: TXcomSavedBattleGame;
  out AInEntrance, AInExit, AOutside: Integer);
var
  LUnit: TXcomBattleUnit;
  LTile: TXcomTile;
  LFloor: TXcomMapData;
  LSpecial: Integer;
begin
  AInEntrance := 0;
  AInExit := 0;
  AOutside := 0;
  for LUnit in ABattle.Units do
  begin
    if (LUnit.OriginalFaction <> FACTION_PLAYER) or (LUnit.Status = STATUS_DEAD) or
      (LUnit.Status = STATUS_IGNORE_ME) then
      Continue;
    LSpecial := -1;
    LTile := ABattle.TileAt(LUnit.Position);
    if Assigned(LTile) then
    begin
      LFloor := LTile.MapData[XCOM_PART_FLOOR];
      if Assigned(LFloor) then
        LSpecial := LFloor.SpecialType;
    end;
    if LSpecial = START_POINT then
      Inc(AInEntrance)
    else if LSpecial = END_POINT then
      Inc(AInExit)
    else
      Inc(AOutside);
  end;
end;

end.
