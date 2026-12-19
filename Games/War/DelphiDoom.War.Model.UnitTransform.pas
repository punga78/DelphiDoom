{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - a unit that becomes another type in place         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.UnitTransform;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.Model.Context;

type
  /// <summary>
  ///   Changes the type of a unit that lives in the pool, keeping its entity (id, position, direction, player, states, so a
  ///   selected unit stays selected). The original has no such thing: it is what TransformUnit of War1gus does and the
  ///   rescue mission needs (TWarRescue). The hit points and the mana stay, cut to the maximum of the new type
  /// </summary>
  TWarUnitTransform = class sealed
  public
    /// <summary>
    ///   The unit in the slot ASlot becomes AUnitType: size, statistics and weapon of the new type, the actions started over,
    ///   the image of the new type, the list of units of the type. EWarException if the slot holds no dude or the new type
    ///   has no size or no statistics (nothing changes then)
    /// </summary>
    class procedure Apply(AContext: TWarModelContext; ASlot, AUnitType: Integer); static;
  end;

implementation

uses
  DelphiDoom.War.Model.Types, DelphiDoom.War.Model.Stats.Types, DelphiDoom.War.Model.UnitClassifier,
  DelphiDoom.War.Model.ActionTable, DelphiDoom.War.Model.UnitSprites, DelphiDoom.War.Types;

{ TWarUnitTransform }

class procedure TWarUnitTransform.Apply(AContext: TWarModelContext; ASlot, AUnitType: Integer);
var
  LEntity: PWarEntity;
  LUnit: PWarUnitComponent;
  LStats: TWarUnitStatsFull;
  LSizeX: Integer;
  LSizeY: Integer;
  LOldType: Integer;
  LIndex: Integer;
begin
  LEntity := AContext.Pool.Slots[ASlot];
  if (LEntity^.Id = 0) or (not LEntity^.HasUnit) or (not TWarUnitClassifier.IsDude(LEntity^.UnitData.UnitType)) then
    raise EWarException.CreateFmt(SWarModelBadEntity, [ASlot]);
  if not AContext.Database.TryGetUnitSize(AUnitType, LSizeX, LSizeY) then
    raise EWarException.CreateFmt(SWarModelNoUnitData, [AUnitType]);
  if not TWarUnitClassifier.IsDude(AUnitType) then
    raise EWarException.CreateFmt(SWarModelNoUnitStats, [AUnitType]);
  LStats := AContext.Database.GetUnitStats(AUnitType);
  LUnit := @LEntity^.UnitData;
  LOldType := LUnit^.UnitType;
  LIndex := AContext.Pool.UnitsOfType[LOldType].IndexOf(ASlot);
  if LIndex >= 0 then
    AContext.Pool.UnitsOfType[LOldType].Delete(LIndex);
  AContext.Pool.AddToUnitList(ASlot, AUnitType);
  LUnit^.UnitType := AUnitType;
  LUnit^.SizeX := LSizeX;
  LUnit^.SizeY := LSizeY;
  LUnit^.MaxHp := LStats.Hp;
  if LUnit^.Hp > LUnit^.MaxHp then
    LUnit^.Hp := LUnit^.MaxHp;
  LUnit^.MaxMana := LStats.Mana;
  if (LUnit^.MaxMana >= 0) and (LUnit^.Mana > LUnit^.MaxMana) then
    LUnit^.Mana := LUnit^.MaxMana;
  LUnit^.Armor := LStats.Armor;
  LUnit^.Range := LStats.Range;
  LUnit^.MinDamage := LStats.MinDamage;
  LUnit^.RndDamage := LStats.RndDamage;
  LUnit^.Decay := LStats.Decay;
  TWarActionTable.InitActions(LUnit^);
  TWarUnitSprites.AddDefault(LEntity);
  LEntity^.SpriteFrames := AContext.ConstructionHost.UnitFrames(AUnitType);
end;

end.
