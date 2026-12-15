{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - how near a unit is to a tile or to a player       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.UnitReach;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.Model.Context;

type
  /// <summary>The distances that the rules of missions of the port ask (issue 253), in tiles</summary>
  TWarUnitReach = class
  public
    /// <summary>Chebyshev distance between the tiles the unit covers and the tile; 0 if it covers it</summary>
    class function DistanceToTile(AContext: TWarModelContext; ASlot, ATileX, ATileY: Integer): Integer; static;
    /// <summary>
    ///   True if a living fighter or worker of the player is within that distance of the tile of the unit (its top left
    ///   corner)
    /// </summary>
    class function IsNearUnitOf(AContext: TWarModelContext; ASlot, APlayer, ADistance: Integer): Boolean; static;
  end;

implementation

uses
  System.Generics.Collections, DelphiDoom.War.Model.Types, DelphiDoom.War.Model.UnitClassifier,
  DelphiDoom.War.Model.UnitGeometry;

{ TWarUnitReach }

class function TWarUnitReach.DistanceToTile(AContext: TWarModelContext; ASlot, ATileX, ATileY: Integer): Integer;
var
  LEntity: PWarEntity;
  LTile: TWarVec2;
  LX: Integer;
  LY: Integer;
  LGapX: Integer;
  LGapY: Integer;
begin
  LEntity := AContext.Pool.Slots[ASlot];
  LTile := TWarUnitGeometry.Tile(LEntity);
  LX := Trunc(LTile.X);
  LY := Trunc(LTile.Y);
  LGapX := ATileX - (LX + LEntity^.UnitData.SizeX - 1);
  if LX - ATileX > LGapX then
    LGapX := LX - ATileX;
  LGapY := ATileY - (LY + LEntity^.UnitData.SizeY - 1);
  if LY - ATileY > LGapY then
    LGapY := LY - ATileY;
  if LGapX < 0 then
    LGapX := 0;
  if LGapY < 0 then
    LGapY := 0;
  if LGapX > LGapY then
    Result := LGapX
  else
    Result := LGapY;
end;

class function TWarUnitReach.IsNearUnitOf(AContext: TWarModelContext; ASlot, APlayer, ADistance: Integer): Boolean;
var
  LUnits: TList<Integer>;
  LIndex: Integer;
  LOther: PWarEntity;
  LTile: TWarVec2;
begin
  Result := False;
  LTile := TWarUnitGeometry.Tile(AContext.Pool.Slots[ASlot]);
  LUnits := AContext.Pool.OfType[WAR_ENTITY_UNIT];
  for LIndex := 0 to LUnits.Count - 1 do
  begin
    LOther := AContext.Pool.Slots[LUnits[LIndex]];
    if LOther^.HasUnit and (LOther^.UnitData.Player = APlayer) and (LOther^.UnitData.Hp > 0) and
      TWarUnitClassifier.IsDude(LOther^.UnitData.UnitType) and
      (DistanceToTile(AContext, LUnits[LIndex], Trunc(LTile.X), Trunc(LTile.Y)) <= ADistance) then
      Exit(True);
  end;
end;

end.
