{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape library - a unit of the battle as the subject  }
{  of the undo of the last move (issue 210)                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattle.StepSubject;

{$I DelphiDoom.XcomBattle.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.XcomMod.MapBlock, DelphiDoom.XcomBattle.Model,
  DelphiDoom.XcomBattle.SavedBattleGame, DelphiDoom.XcomBattle.TileEngine, DelphiDoom.XcomBattle.UnitPose,
  DelphiDoom.XcomBattle.StepSubject.Intf;

type
  /// <summary>
  ///   IXcomStepSubject on the battle. The observation reads the whole map and every unit: cheap enough to be taken
  ///   at a click, and nothing is left out by a shortcut. The battle and the engine are not owned
  /// </summary>
  TXcomBattleStepSubject = class(TInterfacedObject, IXcomStepSubject)
  strict private
    FSave: TXcomSavedBattleGame;
    FEngine: TXcomTileEngine;
    FUnit: TXcomBattleUnit;
    procedure ObserveMap(AList: TList<Int64>);
    procedure ObserveUnit(AList: TList<Int64>; const AUnit: TXcomBattleUnit);
  public
    /// <summary>The unit AUnit of the battle ASave, seen through AEngine</summary>
    constructor Create(ASave: TXcomSavedBattleGame; AEngine: TXcomTileEngine; AUnit: TXcomBattleUnit);
    /// <summary>The pose of the unit</summary>
    function Pose: TXcomUnitPose;
    /// <summary>A unit of the player, standing, in the turn of the player</summary>
    function CanRestore: Boolean;
    /// <summary>The turn, the generator, every unit and every tile as numbers</summary>
    function Observation: TArray<Int64>;
    /// <summary>Moves the unit back on its tiles and computes light and view again</summary>
    procedure Restore(const APose: TXcomUnitPose);
  end;

implementation

uses
  DelphiDoom.XcomBattle.Types;

const
  SNoSave = 'ASave';
  SNoEngine = 'AEngine';
  SNoUnit = 'AUnit';

constructor TXcomBattleStepSubject.Create(ASave: TXcomSavedBattleGame; AEngine: TXcomTileEngine;
  AUnit: TXcomBattleUnit);
begin
  inherited Create;
  if not Assigned(ASave) then
    raise EArgumentNilException.Create(SNoSave);
  if not Assigned(AEngine) then
    raise EArgumentNilException.Create(SNoEngine);
  if not Assigned(AUnit) then
    raise EArgumentNilException.Create(SNoUnit);
  FSave := ASave;
  FEngine := AEngine;
  FUnit := AUnit;
end;

function TXcomBattleStepSubject.Pose: TXcomUnitPose;
begin
  Result := FUnit.Pose;
end;

function TXcomBattleStepSubject.CanRestore: Boolean;
begin
  Result := (FUnit.Faction = FACTION_PLAYER) and (FSave.Side = FACTION_PLAYER) and not FUnit.IsOut and
    (FUnit.Status = STATUS_STANDING);
end;

procedure TXcomBattleStepSubject.ObserveMap(AList: TList<Int64>);
var
  LIndex: Integer;
  LPart: Integer;
  LData: Integer;
  LSet: Integer;
  LTile: TXcomTile;
  LItem: TXcomBattleItem;
begin
  for LIndex := 0 to FSave.MapSizeX * FSave.MapSizeY * FSave.MapSizeZ - 1 do
  begin
    LTile := FSave.TileByIndex(LIndex);
    // the discovered parts: a new one is something the walk has shown
    for LPart := 0 to 2 do
      AList.Add(Ord(LTile.IsDiscovered(LPart)));
    for LPart := 0 to 3 do
    begin
      LTile.GetMapDataIds(LData, LSet, LPart);
      AList.Add(LData);
      AList.Add(LSet);
      AList.Add(Ord(LTile.IsUfoDoorOpen(LPart)));
    end;
    AList.Add(LTile.Fire);
    AList.Add(LTile.Smoke);
    AList.Add(LTile.Inventory.Count);
    for LItem in LTile.Inventory do
      AList.Add(LItem.Id);
  end;
end;

procedure TXcomBattleStepSubject.ObserveUnit(AList: TList<Int64>; const AUnit: TXcomBattleUnit);
var
  LOther: TXcomBattleUnit;
begin
  AList.Add(AUnit.Id);
  AList.Add(AUnit.Faction);
  AList.Add(AUnit.Status);
  AList.Add(AUnit.Health);
  AList.Add(AUnit.StunLevel);
  AList.Add(AUnit.Morale);
  AList.Add(AUnit.Fire);
  AList.Add(AUnit.GetFatalWounds);
  AList.Add(Ord(AUnit.GetVisible));
  AList.Add(AUnit.TurnsSinceSpotted);
  AList.Add(AUnit.UnitsSpottedThisTurn.Count);
  for LOther in AUnit.UnitsSpottedThisTurn do
    AList.Add(LOther.Id);
  AList.Add(AUnit.VisibleUnits.Count);
  for LOther in AUnit.VisibleUnits do
    AList.Add(LOther.Id);
  // the walker's own place and time units are its pose
  if AUnit <> FUnit then
  begin
    AList.Add(AUnit.Position.X);
    AList.Add(AUnit.Position.Y);
    AList.Add(AUnit.Position.Z);
    AList.Add(AUnit.Direction);
    AList.Add(AUnit.TimeUnits);
    AList.Add(AUnit.Energy);
  end;
end;

function TXcomBattleStepSubject.Observation: TArray<Int64>;
var
  LList: TList<Int64>;
  LUnit: TXcomBattleUnit;
begin
  LList := TList<Int64>.Create;
  try
    LList.Add(FSave.Turn);
    LList.Add(FSave.Side);
    // the same seed: nothing was left to chance (no reaction fire, no panic, no explosion)
    LList.Add(Int64(FSave.Random.Seed));
    LList.Add(FSave.Units.Count);
    for LUnit in FSave.Units do
      ObserveUnit(LList, LUnit);
    ObserveMap(LList);
    Result := LList.ToArray;
  finally
    LList.Free;
  end;
end;

procedure TXcomBattleStepSubject.Restore(const APose: TXcomUnitPose);
var
  LSize: Integer;
  LX: Integer;
  LY: Integer;
  LLeft: TXcomPosition;
  LPlace: TXcomPosition;
begin
  LSize := FUnit.Armor.Size - 1;
  LLeft := FUnit.Position;
  for LX := LSize downto 0 do
    for LY := LSize downto 0 do
      FSave.TileAt(LLeft + TXcomPosition.Make(LX, LY, 0)).SetUnit(nil);
  for LX := LSize downto 0 do
    for LY := LSize downto 0 do
    begin
      LPlace := APose.Position + TXcomPosition.Make(LX, LY, 0);
      FSave.TileAt(LPlace).SetUnit(FUnit, FSave.TileAt(LPlace + TXcomPosition.Make(0, 0, -1)));
    end;
  // after the tiles: putting a unit on a tile can change how it stands
  FUnit.RestorePose(APose);
  FEngine.CalculateUnitLighting;
  FEngine.CalculateFov(FUnit);
  FEngine.CalculateFovAt(APose.Position);
end;

end.
