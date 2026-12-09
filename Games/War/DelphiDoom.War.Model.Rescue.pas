{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the rescue of the wounded (human mission 4)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.Rescue;

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.War.Campaign.Types, DelphiDoom.War.Model.Context,
  DelphiDoom.War.Model.Rescue.Types;

type
  /// <summary>
  ///   The campaign rule of the human mission 4 as War1gus plays it (campaigns\human\04_c.sms): the units of the rescue
  ///   player start with few hit points, a wounded that is healed above a limit becomes a soldier, Lothar starts wounded and
  ///   becomes himself, the mission is lost if Lothar dies or if nobody is left, and won when Lothar is brought to the exit.
  ///   It works on the entities of the model, no other part of the model knows it. Start runs once, before the first tic,
  ///   without drawing random numbers (a saved game is the replay of the frames: it gets the same start)
  /// </summary>
  TWarRescue = class
  strict private
    FContext: TWarModelContext;
    FRules: TWarRescueRules;
    FTracked: TList<Word>;
    FLotharId: Word;
    function IsNearRescuer(ASlot: Integer): Boolean;
    function DistanceToTile(ASlot, ATileX, ATileY: Integer): Integer;
    procedure Heal(ASlot: Integer);
    function CountUnits(APlayer: Integer): Integer;
  public
    constructor Create(AContext: TWarModelContext; const ARules: TWarRescueRules);
    destructor Destroy; override;
    /// <summary>
    ///   The units of the wounded player (wounded and Lothar) get the start hit points and are followed from now on; Lothar
    ///   becomes a wounded until healed. Only the units that are there now: call it once, before the first tic
    /// </summary>
    procedure Start;
    /// <summary>
    ///   Once per tic: a followed unit of the wounded player that a unit of the rescue player touches goes to the rescue
    ///   player; a wounded above the limit becomes a soldier (Lothar himself), and if it was still the wounded player's it
    ///   goes to the rescue player (a soldier of nobody would fight whoever is near)
    /// </summary>
    procedure Update;
    /// <summary>
    ///   wlrWin when Lothar, healed and of the rescue player, is near the exit; wlrLose when the rescue player has no unit
    ///   left or Lothar is dead (the win is looked at first, as in the original objectives); wlrNone otherwise and always
    ///   when the level has no Lothar
    /// </summary>
    function Check: TWarLevelResult;
    /// <summary>The id of Lothar's entity; 0 if the level has none (before Start too)</summary>
    property LotharId: Word read FLotharId;
  end;

implementation

uses
  DelphiDoom.War.Model.Types, DelphiDoom.War.Model.UnitClassifier, DelphiDoom.War.Model.UnitGeometry,
  DelphiDoom.War.Model.UnitTransform;

{ TWarRescue }

constructor TWarRescue.Create(AContext: TWarModelContext; const ARules: TWarRescueRules);
begin
  inherited Create;
  if not Assigned(AContext) then
    raise EArgumentNilException.Create('AContext');
  FContext := AContext;
  FRules := ARules;
  FTracked := TList<Word>.Create;
end;

destructor TWarRescue.Destroy;
begin
  FTracked.Free;
  inherited;
end;

procedure TWarRescue.Start;
var
  LSlots: TArray<Integer>;
  LIndex: Integer;
  LEntity: PWarEntity;
  LIsLothar: Boolean;
begin
  FTracked.Clear;
  FLotharId := 0;
  LSlots := FContext.Pool.OfType[WAR_ENTITY_UNIT].ToArray;
  for LIndex := 0 to High(LSlots) do
  begin
    LEntity := FContext.Pool.Slots[LSlots[LIndex]];
    if (not LEntity^.HasUnit) or (LEntity^.UnitData.Player <> FRules.WoundedPlayer) then
      Continue;
    LIsLothar := LEntity^.UnitData.UnitType = FRules.LotharType;
    if (not LIsLothar) and (LEntity^.UnitData.UnitType <> FRules.WoundedType) then
      Continue;
    if LIsLothar then
    begin
      TWarUnitTransform.Apply(FContext, LSlots[LIndex], FRules.WoundedType);
      FLotharId := LEntity^.Id;
    end;
    LEntity^.UnitData.Hp := FRules.StartHp;
    FTracked.Add(LEntity^.Id);
  end;
end;

function TWarRescue.DistanceToTile(ASlot, ATileX, ATileY: Integer): Integer;
var
  LEntity: PWarEntity;
  LTile: TWarVec2;
  LX: Integer;
  LY: Integer;
  LGapX: Integer;
  LGapY: Integer;
begin
  // Chebyshev distance in tiles between the tiles the unit covers and the tile
  LEntity := FContext.Pool.Slots[ASlot];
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

function TWarRescue.IsNearRescuer(ASlot: Integer): Boolean;
var
  LUnits: TList<Integer>;
  LIndex: Integer;
  LOther: PWarEntity;
  LTile: TWarVec2;
begin
  Result := False;
  LTile := TWarUnitGeometry.Tile(FContext.Pool.Slots[ASlot]);
  LUnits := FContext.Pool.OfType[WAR_ENTITY_UNIT];
  for LIndex := 0 to LUnits.Count - 1 do
  begin
    LOther := FContext.Pool.Slots[LUnits[LIndex]];
    if LOther^.HasUnit and (LOther^.UnitData.Player = FRules.RescuePlayer) and (LOther^.UnitData.Hp > 0) and
      TWarUnitClassifier.IsDude(LOther^.UnitData.UnitType) and
      (DistanceToTile(LUnits[LIndex], Trunc(LTile.X), Trunc(LTile.Y)) <= FRules.RescueDistance) then
      Exit(True);
  end;
end;

procedure TWarRescue.Heal(ASlot: Integer);
var
  LEntity: PWarEntity;
  LNewType: Integer;
begin
  LEntity := FContext.Pool.Slots[ASlot];
  if LEntity^.Id = FLotharId then
    LNewType := FRules.LotharType
  else
    LNewType := FRules.HealedType;
  TWarUnitTransform.Apply(FContext, ASlot, LNewType);
  // not the gold of War1gus (SetPlayerData gold 400 is a hack of its own TransformUnit, and would reset the treasury)
  LEntity^.UnitData.Player := FRules.RescuePlayer;
end;

procedure TWarRescue.Update;
var
  LIndex: Integer;
  LSlot: Integer;
  LUnit: PWarUnitComponent;
begin
  for LIndex := 0 to FTracked.Count - 1 do
  begin
    LSlot := FContext.Pool.FindSlot(FTracked[LIndex]);
    if LSlot = 0 then
      Continue;
    LUnit := @FContext.Pool.Slots[LSlot]^.UnitData;
    if (LUnit^.Player = FRules.WoundedPlayer) and IsNearRescuer(LSlot) then
      LUnit^.Player := FRules.RescuePlayer;
    // the type is the "not fired yet" of War1gus: after the change it is no longer a wounded
    if (LUnit^.UnitType = FRules.WoundedType) and (LUnit^.Hp > FRules.HealedAboveHp) then
      Heal(LSlot);
  end;
end;

function TWarRescue.CountUnits(APlayer: Integer): Integer;
var
  LUnits: TList<Integer>;
  LIndex: Integer;
begin
  Result := 0;
  LUnits := FContext.Pool.OfType[WAR_ENTITY_UNIT];
  for LIndex := 0 to LUnits.Count - 1 do
    if FContext.Pool.Slots[LUnits[LIndex]]^.UnitData.Player = APlayer then
      Inc(Result);
end;

function TWarRescue.Check: TWarLevelResult;
var
  LSlot: Integer;
  LUnit: PWarUnitComponent;
begin
  if FLotharId = 0 then
    Exit(wlrNone);
  LSlot := FContext.Pool.FindSlot(FLotharId);
  if LSlot <> 0 then
  begin
    LUnit := @FContext.Pool.Slots[LSlot]^.UnitData;
    if (LUnit^.UnitType = FRules.LotharType) and (LUnit^.Player = FRules.RescuePlayer) and (LUnit^.Hp > 0) and
      (DistanceToTile(LSlot, FRules.ExitTileX, FRules.ExitTileY) <= FRules.ExitDistance) then
      Exit(wlrWin);
  end;
  if CountUnits(FRules.RescuePlayer) = 0 then
    Exit(wlrLose);
  if (LSlot = 0) or (FContext.Pool.Slots[LSlot]^.UnitData.Hp < 1) then
    Exit(wlrLose);
  Result := wlrNone;
end;

end.
