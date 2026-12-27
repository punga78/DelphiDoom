{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - long games on the real DATA.WAR      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.LongPlay;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, System.Classes, System.Types, System.Generics.Collections, DUnitX.TestFramework,
  DelphiDoom.War.Ui.Game, DelphiDoom.War.MapUi.Scene, DelphiDoom.War.MapUi.Host, DelphiDoom.War.Model.Types,
  DelphiDoom.Tests.War.UiFakes;

type
  /// <summary>
  ///   Long games without a window on the real DATA.WAR (issue 253): what a player saw break only after minutes of
  ///   play. The games are played with commands given to the model, as the panel and the mouse give them, and with the
  ///   output of the sounds and the rules of the port of the program. Ignored without DATA.WAR and without
  ///   DELPHIDOOM_WAR_LONGPLAY (they take minutes); DELPHIDOOM_WAR_LONGPLAY_OUT is a file where they write what they
  ///   saw, DELPHIDOOM_WAR_LONGPLAY_SEED the seed of the games (1 if not given)
  /// </summary>
  [TestFixture]
  [Category('warlong')]
  TTestWarLongPlay = class(TObject)
  strict private
    FGame: TWarUiGame;
    FAudio: TFakeAudio;
    FAudioIntf: IInterface;
    FLog: TStringList;
    FSecond: Integer;
    FProblems: TStringList;
    FLastDelivery: TDictionary<Word, Integer>;
    FHiddenSince: TDictionary<Word, Integer>;
    FLastAmount: TDictionary<Word, Integer>;
    FMaxUsedSlots: Integer;
    FMaxAudioEntities: Integer;
    FRefusals: Integer;
    FSilentRefusals: Integer;
    FMessages: TDictionary<string, Integer>;
    FBuildDone: Boolean;
    FStalls: Integer;
    FMaxStates: Integer;
    /// <summary>The second each worker was found stuck (until it delivers again)</summary>
    FStallSince: TDictionary<Word, Integer>;
    /// <summary>The last two minutes of each worker, every five seconds: written when it is found stuck</summary>
    FHistory: TObjectDictionary<Word, TStringList>;
    /// <summary>Where each worker that walks to a building was (the key) and since when it has not moved</summary>
    FStill: TDictionary<Word, TPair<TWarVec2, Integer>>;
    /// <summary>How many workers were found stuck, by what is on the tile of their center</summary>
    FStallKinds: TDictionary<string, Integer>;
    procedure Start(const ACampaign: string; AMission: Integer);
    procedure Frames(ACount: Integer);
    function Scene: TWarMapScene;
    function Host: IWarMapHost;
    function Entity(ASlot: Integer): PWarEntity;
    function UnitsOf(APlayer: Integer): TArray<Integer>;
    function FindUnit(AUnitType, APlayer: Integer): Integer;
    function FindClosest(ASlot, AUnitType: Integer; APlayer: Integer = -1): Integer;
    function TileOf(ASlot: Integer): TPoint;
    function CenterTileOf(ASlot: Integer): TPoint;
    function Describe(ASlot: Integer): string;
    /// <summary>For a worker that delivers or goes to a mine: where the building is, the range, the way</summary>
    function DescribeTarget(ASlot: Integer): string;
    /// <summary>A unit can walk (eight directions, around what is static) from a tile to one next to the rectangle</summary>
    function CanReach(const AFrom: TPoint; ALeft, ATop, AWidth, AHeight: Integer): Boolean;
    /// <summary>Writes the tiles around a unit (. empty, # static, u a unit, W the unit) and its move</summary>
    procedure DumpArea(ASlot: Integer);
    /// <summary>A worker that does not get on with its work: written down and counted</summary>
    procedure Stall(ASlot: Integer; const AWhat: string);
    /// <summary>
    ///   What is on the tile of the center of a unit, read from the grid only (the flow fields are not touched: the
    ///   game goes on the same): free, fixed terrain, a building, a unit that stands
    /// </summary>
    function TileKindOf(ASlot: Integer): string;
    class function VecText(const AVector: TWarVec2): string; static;
    function ActiveStateType(ASlot: Integer): Integer;
    function IsGatherState(AStateType: Integer): Boolean;
    function IsBusyBuilding(ASlot: Integer): Boolean;
    procedure Select(const ASlots: array of Integer);
    procedure Say(const AText: string);
    procedure Problem(const AText: string);
    /// <summary>Clears the flash of the status bar before an order, to see whether the order says something</summary>
    procedure ClearFlash;
    /// <summary>Counts a refused order and whether it flashed a message</summary>
    procedure CheckRefusal(const AWhat: string);
    function HarvestGold(AWorker: Integer): Boolean;
    function HarvestWood(AWorker: Integer): Boolean;
    function FindBuildingSite(AWorker, ABuildingType: Integer; out ATile: TPoint): Boolean;
    procedure CheckInvariants;
    procedure PlayEconomy;
    procedure PlayBuild;
    procedure PlayArmy;
    procedure PlaySounds;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbePortareLOroAlMunicipioDopoLaMiniera;
    [Test]
    procedure DovrebbeEntrareInMinieraEConsegnareDaOgniCasellaVicina;
    [Test]
    procedure DovrebbeRaccogliereConCinqueLavoratoriSullaStessaMiniera;
    [Test]
    [TestCase('umani 1', 'human,1')]
    [TestCase('umani 2', 'human,2')]
    [TestCase('umani 3', 'human,3')]
    [TestCase('umani 4', 'human,4')]
    [TestCase('umani 5', 'human,5')]
    [TestCase('umani 6', 'human,6')]
    [TestCase('umani 7', 'human,7')]
    [TestCase('umani 8', 'human,8')]
    [TestCase('umani 9', 'human,9')]
    [TestCase('umani 10', 'human,10')]
    [TestCase('umani 11', 'human,11')]
    [TestCase('umani 12', 'human,12')]
    [TestCase('orchi 1', 'orc,1')]
    [TestCase('orchi 2', 'orc,2')]
    [TestCase('orchi 3', 'orc,3')]
    [TestCase('orchi 4', 'orc,4')]
    [TestCase('orchi 5', 'orc,5')]
    [TestCase('orchi 6', 'orc,6')]
    [TestCase('orchi 7', 'orc,7')]
    [TestCase('orchi 8', 'orc,8')]
    [TestCase('orchi 9', 'orc,9')]
    [TestCase('orchi 10', 'orc,10')]
    [TestCase('orchi 11', 'orc,11')]
    [TestCase('orchi 12', 'orc,12')]
    procedure DovrebbeReggereUnaPartitaLunga(const ACampaign: string; AMission: Integer);
    /// <summary>The saved game of DELPHIDOOM_WAR_SAVE (a game of a player), played again with the same checks</summary>
    [Test]
    procedure DovrebbeRigiocareUnSalvataggioSenzaLavoratoriFermi;
  end;

implementation

uses
  System.IOUtils, DUnitX.Exceptions, DelphiDoom.War.Level.Types, DelphiDoom.War.Map.Forest,
  DelphiDoom.War.Autotile.Types, DelphiDoom.War.Campaign.PortMissions, DelphiDoom.War.Campaign.Types,
  DelphiDoom.War.Ui.Intf,
  DelphiDoom.War.Model.State.Types, DelphiDoom.War.Model.UnitClassifier, DelphiDoom.War.Model.UnitSearch,
  DelphiDoom.War.Model.TargetGeometry, DelphiDoom.War.Model.UnitGeometry, DelphiDoom.War.Model.EntityPool,
  DelphiDoom.War.Model.StateMachine, DelphiDoom.War.Model.StateStorage, DelphiDoom.War.Model.Math, DelphiDoom.War.Path.Types, DelphiDoom.War.Path.Intf,
  DelphiDoom.War.Path.FlowField, DelphiDoom.War.Model.FlowSteering, DelphiDoom.War.Model.Rvo,
  DelphiDoom.War.Save.Types, DelphiDoom.War.Save.Reader,
  DelphiDoom.War.App.SessionTypes, DelphiDoom.War.App.UiSessionGame, DelphiDoom.War.Campaign.Catalog,
  DelphiDoom.Tests.War.RealData, DelphiDoom.Tests.War.UiRig;

resourcestring
  SLongPlayOnly = 'partite lunghe: solo con DELPHIDOOM_WAR_LONGPLAY';
  SNoSavedGame = 'serve un salvataggio in DELPHIDOOM_WAR_SAVE';

const
  FRAMES_PER_SECOND = 60;

{ TTestWarLongPlay }

procedure TTestWarLongPlay.Setup;
begin
  FLog := TStringList.Create;
  FProblems := TStringList.Create;
  FLastDelivery := TDictionary<Word, Integer>.Create;
  FHiddenSince := TDictionary<Word, Integer>.Create;
  FLastAmount := TDictionary<Word, Integer>.Create;
  FMessages := TDictionary<string, Integer>.Create;
  FHistory := TObjectDictionary<Word, TStringList>.Create([doOwnsValues]);
  FStill := TDictionary<Word, TPair<TWarVec2, Integer>>.Create;
  FStallSince := TDictionary<Word, Integer>.Create;
  FStallKinds := TDictionary<string, Integer>.Create;
end;

procedure TTestWarLongPlay.TearDown;
var
  LFile: string;
begin
  FreeAndNil(FGame);
  FAudioIntf := nil;
  LFile := GetEnvironmentVariable('DELPHIDOOM_WAR_LONGPLAY_OUT');
  if (LFile <> '') and (FLog.Count > 0) then
    TFile.AppendAllText(LFile, FLog.Text);
  FreeAndNil(FStallKinds);
  FreeAndNil(FStallSince);
  FreeAndNil(FStill);
  FreeAndNil(FHistory);
  FreeAndNil(FMessages);
  FreeAndNil(FLastAmount);
  FreeAndNil(FHiddenSince);
  FreeAndNil(FLastDelivery);
  FreeAndNil(FProblems);
  FreeAndNil(FLog);
end;

procedure TTestWarLongPlay.Say(const AText: string);
begin
  FLog.Add(AText);
end;

procedure TTestWarLongPlay.Problem(const AText: string);
begin
  if FProblems.Count < 40 then
    FProblems.Add(AText);
  Say('  PROBLEMA ' + AText);
end;

procedure TTestWarLongPlay.Start(const ACampaign: string; AMission: Integer);
var
  LOutput: TStringList;
begin
  TWarRealData.RequireDataWar;
  if GetEnvironmentVariable('DELPHIDOOM_WAR_LONGPLAY') = '' then
    raise ETestIgnored.Create(SLongPlayOnly);
  // DELPHIDOOM_WAR_LONGPLAY_ONLY=human 5, orc 11 (a comma and a space between them): only those missions
  if (GetEnvironmentVariable('DELPHIDOOM_WAR_LONGPLAY_ONLY') <> '') and (Pos(' ' + Format('%s %d,', [ACampaign,
    AMission]), ' ' + GetEnvironmentVariable('DELPHIDOOM_WAR_LONGPLAY_ONLY') + ',') = 0) then
    raise ETestIgnored.Create(SLongPlayOnly);
  FreeAndNil(FGame);
  // as the program: an output for the sounds (they give back their place in the pool) and the rules of the port;
  // DELPHIDOOM_WAR_LONGPLAY_SEED gives another seed (the same pilot then plays another game)
  FAudio := TFakeAudio.Create;
  FAudioIntf := FAudio;
  FGame := TWarUiRig.CreateRealMapGame(TWarPortMissions.Create, FAudio,
    StrToIntDef(GetEnvironmentVariable('DELPHIDOOM_WAR_LONGPLAY_SEED'), 1));
  LOutput := TWarUiRig.RunScript(FGame, [Format('campaign %s %d', [ACampaign, AMission]), 'move 190 100', 'run 10 0'],
    nil);
  LOutput.Free;
  FGame.Canvas.Blitter.Drawing := False;
  FSecond := 0;
  FLastDelivery.Clear;
  FHiddenSince.Clear;
  FLastAmount.Clear;
  FHistory.Clear;
  FStill.Clear;
  FStallSince.Clear;
end;

procedure TTestWarLongPlay.Frames(ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    FGame.Manager.RunFrame(Single(1) / Single(60));
    FGame.Manager.BeginInputFrame;
  end;
end;

function TTestWarLongPlay.Scene: TWarMapScene;
begin
  Result := FGame.Manager.Scene as TWarMapScene;
end;

function TTestWarLongPlay.Host: IWarMapHost;
begin
  if not Supports(Scene.Binding.World.Context.Events, IWarMapHost, Result) then
    Result := nil;
end;

function TTestWarLongPlay.Entity(ASlot: Integer): PWarEntity;
begin
  Result := Scene.Binding.World.Context.Pool.Slots[ASlot];
end;

function TTestWarLongPlay.UnitsOf(APlayer: Integer): TArray<Integer>;
var
  LSlots: TArray<Integer>;
  LIndex: Integer;
  LCount: Integer;
  LMachine: Boolean;
begin
  LSlots := Scene.Binding.World.Context.Pool.OfType[WAR_ENTITY_UNIT].ToArray;
  SetLength(Result, Length(LSlots));
  LCount := 0;
  for LIndex := 0 to High(LSlots) do
  begin
    LMachine := Entity(LSlots[LIndex])^.HasStateMachine;
    if (Entity(LSlots[LIndex])^.UnitData.Player = APlayer) and LMachine and
      not Scene.Binding.World.Machine.IsDead(LSlots[LIndex]) and
      not Scene.Binding.World.Machine.IsGoingToDie(LSlots[LIndex]) and
      not Scene.Binding.World.Machine.IsCollapsing(LSlots[LIndex]) and
      not Scene.Binding.World.Machine.IsGoingToCollapse(LSlots[LIndex]) then
    begin
      Result[LCount] := LSlots[LIndex];
      Inc(LCount);
    end;
  end;
  SetLength(Result, LCount);
end;

function TTestWarLongPlay.FindUnit(AUnitType, APlayer: Integer): Integer;
var
  LSlot: Integer;
begin
  for LSlot in UnitsOf(APlayer) do
    if Entity(LSlot)^.UnitData.UnitType = AUnitType then
      Exit(LSlot);
  Result := 0;
end;

function TTestWarLongPlay.TileOf(ASlot: Integer): TPoint;
begin
  Result := Point(Trunc(Entity(ASlot)^.Position.X / WAR_MODEL_MEGA_TILE),
    Trunc(Entity(ASlot)^.Position.Y / WAR_MODEL_MEGA_TILE));
end;

function TTestWarLongPlay.CenterTileOf(ASlot: Integer): TPoint;
var
  LTile: TWarVec2;
begin
  LTile := TWarUnitGeometry.CenterTile(Entity(ASlot));
  Result := Point(Trunc(LTile.X), Trunc(LTile.Y));
end;

function TTestWarLongPlay.FindClosest(ASlot, AUnitType, APlayer: Integer): Integer;
var
  LSlots: TArray<Integer>;
  LIndex: Integer;
  LFrom: TPoint;
  LTile: TPoint;
  LBest: Integer;
  LDistance: Integer;
begin
  LFrom := TileOf(ASlot);
  LSlots := Scene.Binding.World.Context.Pool.OfType[WAR_ENTITY_UNIT].ToArray;
  Result := 0;
  LBest := MaxInt;
  for LIndex := 0 to High(LSlots) do
    if (Entity(LSlots[LIndex])^.UnitData.UnitType = AUnitType) and
      ((APlayer < 0) or (Entity(LSlots[LIndex])^.UnitData.Player = APlayer)) then
    begin
      LTile := TileOf(LSlots[LIndex]);
      LDistance := Abs(LTile.X - LFrom.X) + Abs(LTile.Y - LFrom.Y);
      if LDistance < LBest then
      begin
        LBest := LDistance;
        Result := LSlots[LIndex];
      end;
    end;
end;

function TTestWarLongPlay.ActiveStateType(ASlot: Integer): Integer;
var
  LState: PWarStateBase;
begin
  LState := Scene.Binding.World.Machine.ActiveState(ASlot);
  if Assigned(LState) then
    Result := LState^.StateType
  else
    Result := WAR_STATE_NONE;
end;

function TTestWarLongPlay.IsGatherState(AStateType: Integer): Boolean;
begin
  Result := AStateType in [WAR_STATE_GOLD, WAR_STATE_MINING, WAR_STATE_WOOD, WAR_STATE_CHOPPING, WAR_STATE_DELIVER];
end;

function TTestWarLongPlay.IsBusyBuilding(ASlot: Integer): Boolean;
begin
  Result := Scene.Binding.World.Machine.Contains(ASlot, WAR_STATE_BUILD) or
    Scene.Binding.World.Machine.Contains(ASlot, WAR_STATE_TRAIN) or
    Scene.Binding.World.Machine.Contains(ASlot, WAR_STATE_UPGRADE) or
    (Scene.Binding.World.Context.Pool.Slots[ASlot]^.StateMachine.Pending.Operation <> WAR_OP_NONE);
end;

function TTestWarLongPlay.Describe(ASlot: Integer): string;
var
  LEntity: PWarEntity;
  LStates: string;
  LDepth: Integer;
begin
  LEntity := Entity(ASlot);
  LStates := '';
  for LDepth := 0 to LEntity^.StateMachine.Depth - 1 do
    LStates := LStates + Format('%d/', [LEntity^.StateMachine.Stack[LDepth].StateType]);
  Result := Format('id %d tipo %d pos %.1f,%.1f sprite %s/%s carico %d tipo %d stati %s', [LEntity^.Id,
    LEntity^.UnitData.UnitType, LEntity^.Position.X, LEntity^.Position.Y, BoolToStr(LEntity^.HasSprite, True),
    BoolToStr(LEntity^.SpriteEnabled, True), LEntity^.UnitData.Amount, Ord(LEntity^.UnitData.ResourceKind), LStates]);
end;

function TTestWarLongPlay.CanReach(const AFrom: TPoint; ALeft, ATop, AWidth, AHeight: Integer): Boolean;
var
  LSeen: array[0..63, 0..63] of Boolean;
  LQueue: array[0..4095] of TPoint;
  LHead: Integer;
  LTail: Integer;
  LTile: TPoint;
  LX: Integer;
  LY: Integer;
begin
  FillChar(LSeen, SizeOf(LSeen), 0);
  LSeen[AFrom.X, AFrom.Y] := True;
  LQueue[0] := AFrom;
  LHead := 0;
  LTail := 1;
  while LHead < LTail do
  begin
    LTile := LQueue[LHead];
    Inc(LHead);
    if (LTile.X >= ALeft - 1) and (LTile.X <= ALeft + AWidth) and (LTile.Y >= ATop - 1) and
      (LTile.Y <= ATop + AHeight) then
      Exit(True);
    for LX := LTile.X - 1 to LTile.X + 1 do
      for LY := LTile.Y - 1 to LTile.Y + 1 do
        if (LX >= 0) and (LX < 64) and (LY >= 0) and (LY < 64) and not LSeen[LX, LY] and
          not Scene.Map.Grid.IsStatic(LX, LY) then
        begin
          LSeen[LX, LY] := True;
          LQueue[LTail] := Point(LX, LY);
          Inc(LTail);
        end;
  end;
  Result := False;
end;

function TTestWarLongPlay.TileKindOf(ASlot: Integer): string;
var
  LTile: TPoint;
  LId: Word;
  LOther: Integer;
begin
  LTile := CenterTileOf(ASlot);
  if not Scene.Map.Grid.IsStatic(LTile.X, LTile.Y) then
    Exit('casella libera');
  LId := Scene.Map.Grid.GetTileEntityId(LTile.X, LTile.Y);
  if LId = 0 then
    Exit('terreno fisso');
  // the grid keeps 12 bits of the id
  for LOther in Scene.Binding.World.Context.Pool.OfType[WAR_ENTITY_UNIT].ToArray do
    if (Entity(LOther)^.Id and $0FFF) = LId then
    begin
      if TWarUnitClassifier.IsBuilding(Entity(LOther)^.UnitData.UnitType) then
        Exit('edificio')
      else
        Exit('unita'' ferma');
    end;
  Result := 'fissa (altro)';
end;

procedure TTestWarLongPlay.Stall(ASlot: Integer; const AWhat: string);
var
  LKind: string;
  LCount: Integer;
begin
  // counted and written, not a failure (issue 253): the kind of the tile of the center says whether the worker
  // walked into something that does not move
  Inc(FStalls);
  if not FStallSince.ContainsKey(Entity(ASlot)^.Id) then
    FStallSince.Add(Entity(ASlot)^.Id, FSecond);
  LKind := TileKindOf(ASlot);
  if not FStallKinds.TryGetValue(LKind, LCount) then
    LCount := 0;
  FStallKinds.AddOrSetValue(LKind, LCount + 1);
  Say(Format('  NOTA %d s: lavoratore %s (%s): %s%s', [FSecond, AWhat, LKind, Describe(ASlot), DescribeTarget(ASlot)]));
  if GetEnvironmentVariable('DELPHIDOOM_WAR_LONGPLAY_DUMP') <> '' then
    DumpArea(ASlot);
end;

class function TTestWarLongPlay.VecText(const AVector: TWarVec2): string;
begin
  Result := Format('%.2f,%.2f', [AVector.X, AVector.Y]);
end;

procedure TTestWarLongPlay.DumpArea(ASlot: Integer);
var
  LCenter: TPoint;
  LX: Integer;
  LY: Integer;
  LLine: string;
  LMove: PWarStateMove;
  LFollow: PWarStateFollow;
  LIndex: Integer;
  LSource: IWarFlowFieldSource;
  LGoalTile: TWarVec2;
  LUnitTile: TWarVec2;
  LField: TWarFlowField;
  LReached: Integer;
  LHistory: TStringList;
  LNeighbours: TWarRvoNeighbours;
  LWithout: TWarRvoNeighbours;
  LSpeed: Single;
begin
  if FHistory.TryGetValue(Entity(ASlot)^.Id, LHistory) then
    for LIndex := 0 to LHistory.Count - 1 do
      Say('    storia ' + LHistory[LIndex]);
  LCenter := CenterTileOf(ASlot);
  for LY := LCenter.Y - 4 to LCenter.Y + 4 do
  begin
    LLine := Format('    %2d ', [LY]);
    for LX := LCenter.X - 6 to LCenter.X + 6 do
      if (LX < 0) or (LY < 0) or (LX > 63) or (LY > 63) then
        LLine := LLine + ' '
      else if (LX = LCenter.X) and (LY = LCenter.Y) then
        LLine := LLine + 'W'
      else if Scene.Map.Grid.IsStatic(LX, LY) then
        LLine := LLine + '#'
      else if Scene.Map.Grid.IsEmpty(LX, LY) then
        LLine := LLine + '.'
      else
        LLine := LLine + 'u';
    Say(LLine + Format('   (x da %d)', [LCenter.X - 6]));
  end;
  LFollow := PWarStateFollow(Scene.Binding.World.Machine.FindState(ASlot, WAR_STATE_FOLLOW));
  if Assigned(LFollow) then
    Say(Format('    follow verso %.1f,%.1f distanza %d bloccato %s', [LFollow^.TargetPosition.X,
      LFollow^.TargetPosition.Y, LFollow^.TargetDistance, BoolToStr(LFollow^.ChildBlocked, True)]));
  LMove := PWarStateMove(Scene.Binding.World.Machine.FindState(ASlot, WAR_STATE_MOVE));
  if Assigned(LMove) then
  begin
    LLine := Format('    move punto %d di %d:', [LMove^.WaypointsIndex, LMove^.WaypointsCount]);
    for LIndex := 0 to LMove^.WaypointsCount - 1 do
      LLine := LLine + Format(' %.1f,%.1f', [LMove^.Waypoints[LIndex].X, LMove^.Waypoints[LIndex].Y]);
    Say(LLine + Format(' velocita'' %.2f,%.2f preferita %.2f,%.2f', [LMove^.RvoVelocity.X, LMove^.RvoVelocity.Y,
      LMove^.RvoPreferredVelocity.X, LMove^.RvoPreferredVelocity.Y]));
    // the field of the goal (made again now) where the unit is
    if Supports(Scene.Binding.World.Context.Steering, IWarFlowFieldSource, LSource) then
    begin
      LGoalTile := TWarModelMath.MapToTile(LMove^.Waypoints[LMove^.WaypointsCount - 1]);
      LUnitTile := TWarModelMath.MapToTile(TWarUnitGeometry.CenterPosition(Entity(ASlot)));
      LField := LSource.ComputeFlowField(Trunc(LGoalTile.X), Trunc(LGoalTile.Y));
      LIndex := Trunc(LUnitTile.Y) * 64 + Trunc(LUnitTile.X);
      LReached := 0;
      for LX := 0 to 4095 do
        if LField.Cost[LX] <> WAR_FLOW_UNREACHED then
          Inc(LReached);
      Say(Format('    campo della meta %d,%d (fissa %s): caselle raggiunte %d; casella dell''unita'' %d,%d costo %d ' +
        'direzione %d', [Trunc(LGoalTile.X), Trunc(LGoalTile.Y), BoolToStr(Scene.Map.Grid.IsStatic(Trunc(LGoalTile.X),
        Trunc(LGoalTile.Y)), True), LReached, Trunc(LUnitTile.X), Trunc(LUnitTile.Y), LField.Cost[LIndex],
        LField.Direction[LIndex]]));
    end;
    // the units that the avoidance looks at (80 pixels), with the entity that is there
    if Scene.Binding.World.Context.Steering is TWarFlowSteering then
    begin
      TWarFlowSteering(Scene.Binding.World.Context.Steering).Neighbours(Entity(ASlot)^.Id,
        TWarUnitGeometry.CenterPosition(Entity(ASlot)), 80, LNeighbours);
      LLine := Format('    vicini %d:', [LNeighbours.Count]);
      for LIndex := 0 to LNeighbours.Count - 1 do
      begin
        LLine := LLine + Format(' [%.1f,%.1f v %.1f,%.1f', [LNeighbours.Items[LIndex].Position.X,
          LNeighbours.Items[LIndex].Position.Y, LNeighbours.Items[LIndex].Velocity.X,
          LNeighbours.Items[LIndex].Velocity.Y]);
        for LX in Scene.Binding.World.Context.Pool.OfType[WAR_ENTITY_UNIT].ToArray do
          if (TWarModelMath.DistanceSqr(TWarUnitGeometry.CenterPosition(Entity(LX)),
            LNeighbours.Items[LIndex].Position) < 0.01) then
            LLine := LLine + Format(' tipo %d %s', [Entity(LX)^.UnitData.UnitType, Describe(LX)]);
        LLine := LLine + ']';
      end;
      Say(LLine);
      // the velocity the avoidance gives, and the one it gives without each neighbour: who stops the unit
      LSpeed := Scene.Binding.World.Context.UnitSpeed(Entity(ASlot)^.UnitData.UnitType, Entity(ASlot)^.UnitData.Speed);
      LLine := Format('    evitamento: con tutti %s', [VecText(TWarRvo.ComputeNewVelocity(LMove^.RvoPreferredVelocity,
        TWarUnitGeometry.CenterPosition(Entity(ASlot)), LMove^.RvoVelocity, 7.2, LSpeed,
        Scene.Binding.World.Context.Clock^.DeltaTime, LNeighbours))]);
      for LIndex := 0 to LNeighbours.Count - 1 do
      begin
        LWithout := LNeighbours;
        LWithout.Items[LIndex] := LWithout.Items[LWithout.Count - 1];
        Dec(LWithout.Count);
        LLine := LLine + Format('; senza %d %s', [LIndex, VecText(TWarRvo.ComputeNewVelocity(
          LMove^.RvoPreferredVelocity, TWarUnitGeometry.CenterPosition(Entity(ASlot)), LMove^.RvoVelocity, 7.2,
          LSpeed, Scene.Binding.World.Context.Clock^.DeltaTime, LWithout))]);
      end;
      Say(LLine);
    end;
  end;
  // DELPHIDOOM_WAR_LONGPLAY_TRACE: four seconds of the unit, every tenth frame (the game goes on)
  if GetEnvironmentVariable('DELPHIDOOM_WAR_LONGPLAY_TRACE') = '' then
    Exit;
  for LIndex := 1 to 24 do
  begin
    Frames(10);
    LMove := PWarStateMove(Scene.Binding.World.Machine.FindState(ASlot, WAR_STATE_MOVE));
    LLine := Format('    +%3d %s', [LIndex * 10, Describe(ASlot)]);
    if Assigned(LMove) then
      LLine := LLine + Format(' move %d/%d verso %.1f,%.1f velocita'' %.2f,%.2f preferita %.2f,%.2f ' +
        'senza progressi %.2f', [
        LMove^.WaypointsIndex, LMove^.WaypointsCount, LMove^.Waypoints[LMove^.WaypointsCount - 1].X,
        LMove^.Waypoints[LMove^.WaypointsCount - 1].Y, LMove^.RvoVelocity.X, LMove^.RvoVelocity.Y,
        LMove^.RvoPreferredVelocity.X, LMove^.RvoPreferredVelocity.Y, LMove^.Progress.NoProgressTime]);
    Say(LLine);
  end;
end;

function TTestWarLongPlay.DescribeTarget(ASlot: Integer): string;
var
  LState: PWarStateBase;
  LTargetId: Word;
  LTarget: Integer;
  LTile: TPoint;
  LDistance: Single;
begin
  LTargetId := 0;
  LState := Scene.Binding.World.Machine.FindState(ASlot, WAR_STATE_DELIVER);
  if Assigned(LState) then
    LTargetId := PWarStateDeliver(LState)^.TownHallId
  else
  begin
    LState := Scene.Binding.World.Machine.FindState(ASlot, WAR_STATE_GOLD);
    if Assigned(LState) then
      LTargetId := PWarStateGold(LState)^.GoldmineId;
  end;
  if LTargetId = 0 then
    Exit('');
  LTarget := Scene.Binding.World.Context.Pool.FindSlot(LTargetId);
  if LTarget = 0 then
    Exit(Format(' bersaglio %d sparito', [LTargetId]));
  LTile := TileOf(LTarget);
  LDistance := Sqrt(TWarModelMath.DistanceSqr(TWarUnitGeometry.CenterPosition(Entity(ASlot)),
    TWarTargetGeometry.PointOnTarget(Entity(ASlot), Entity(LTarget))));
  Result := Format(' bersaglio %d tipo %d in %d,%d (%dx%d) a %.1f pixel, in portata %s, raggiungibile %s', [LTargetId,
    Entity(LTarget)^.UnitData.UnitType, LTile.X, LTile.Y, Entity(LTarget)^.UnitData.SizeX,
    Entity(LTarget)^.UnitData.SizeY, LDistance, BoolToStr(TWarTargetGeometry.UnitInRange(Entity(ASlot),
    Entity(LTarget), 1), True), BoolToStr(CanReach(CenterTileOf(ASlot), LTile.X, LTile.Y,
    Entity(LTarget)^.UnitData.SizeX, Entity(LTarget)^.UnitData.SizeY), True)]);
end;

procedure TTestWarLongPlay.Select(const ASlots: array of Integer);
var
  LSlot: Integer;
begin
  Scene.Binding.World.Context.Selection.Clear;
  for LSlot in ASlots do
    Scene.Binding.World.Context.Selection.Add(Entity(LSlot)^.Id);
end;

procedure TTestWarLongPlay.ClearFlash;
begin
  Host.SetFlash(Default(TWarFlashStatus));
end;

procedure TTestWarLongPlay.CheckRefusal(const AWhat: string);
var
  LText: string;
  LCount: Integer;
begin
  Inc(FRefusals);
  if Host.GetFlash.Enabled and (Host.GetFlash.Text <> '') then
  begin
    LText := string(Host.GetFlash.Text);
    if not FMessages.TryGetValue(LText, LCount) then
      LCount := 0;
    FMessages.AddOrSetValue(LText, LCount + 1);
  end
  else
  begin
    Inc(FSilentRefusals);
    Problem(Format('%d s: ordine rifiutato senza messaggio: %s', [FSecond, AWhat]));
  end;
end;

function TTestWarLongPlay.HarvestGold(AWorker: Integer): Boolean;
var
  LMine: Integer;
  LTile: TPoint;
begin
  LMine := FindClosest(AWorker, WAR_UNIT_GOLDMINE);
  if LMine = 0 then
    Exit(False);
  LTile := TileOf(LMine);
  Select([AWorker]);
  Result := Scene.Binding.Commands.Gather.Harvest(LMine, LTile.X, LTile.Y);
end;

function TTestWarLongPlay.HarvestWood(AWorker: Integer): Boolean;
var
  LForests: TArray<Integer>;
  LIndex: Integer;
  LForest: TWarMapForest;
  LTree: TWarTree;
  LFrom: TPoint;
  LBest: Integer;
  LBestForest: Integer;
  LBestTree: TWarTree;
  LDistance: Integer;
begin
  // the tree that a player would click: a known one with wood, that a worker can reach, the closest to the worker
  LFrom := TileOf(AWorker);
  LForests := Scene.Binding.World.Context.Pool.OfType[WAR_ENTITY_FOREST].ToArray;
  LBest := MaxInt;
  LBestForest := 0;
  for LIndex := 0 to High(LForests) do
  begin
    LForest := Scene.Binding.World.Context.RequireGather.Forests.FindForest(Entity(LForests[LIndex])^.Id);
    if not Assigned(LForest) then
      Continue;
    for LTree in LForest.Trees do
    begin
      if (LTree.Amount <= 0) or Scene.Binding.World.Context.Fog.IsTileUnknown(LTree.TileX, LTree.TileY) or
        not Scene.Binding.World.Context.RequireGather.Grid.IsTileAccessible(LTree.TileX, LTree.TileY) then
        Continue;
      LDistance := Abs(LTree.TileX - LFrom.X) + Abs(LTree.TileY - LFrom.Y);
      if LDistance < LBest then
      begin
        LBest := LDistance;
        LBestForest := LForests[LIndex];
        LBestTree := LTree;
      end;
    end;
  end;
  if LBestForest = 0 then
    Exit(False);
  Select([AWorker]);
  Result := Scene.Binding.Commands.Gather.Harvest(LBestForest, LBestTree.TileX, LBestTree.TileY);
end;

function TTestWarLongPlay.FindBuildingSite(AWorker, ABuildingType: Integer; out ATile: TPoint): Boolean;
var
  LTownHall: Integer;
  LCenter: TPoint;
  LRadius: Integer;
  LX: Integer;
  LY: Integer;
begin
  LTownHall := FindUnit(TWarUnitSearch.TownHallOfRace(Scene.Binding.World.Context.Players[0]^.Race), 0);
  if LTownHall <> 0 then
    LCenter := CenterTileOf(LTownHall)
  else
    LCenter := CenterTileOf(AWorker);
  for LRadius := 3 to 12 do
    for LY := LCenter.Y - LRadius to LCenter.Y + LRadius do
      for LX := LCenter.X - LRadius to LCenter.X + LRadius do
        if ((Abs(LX - LCenter.X) = LRadius) or (Abs(LY - LCenter.Y) = LRadius)) and (LX >= 0) and (LY >= 0) and
          (LX < 61) and (LY < 61) and Scene.Binding.Commands.Construction.CheckTileToBuild(ABuildingType, LX, LY) then
        begin
          ATile := Point(LX, LY);
          Exit(True);
        end;
  Result := False;
end;

procedure TTestWarLongPlay.CheckInvariants;
var
  LPool: TWarEntityPool;
  LSlot: Integer;
  LUsed: Integer;
  LAudio: Integer;
  LType: Integer;
  LIndex: Integer;
  LTile: TPoint;
  LEntity: PWarEntity;
  LState: Integer;
  LLast: Integer;
  LSince: Integer;
  LAmount: Integer;
  LHidden: Boolean;
  LHistory: TStringList;
  LStill: TPair<TWarVec2, Integer>;
begin
  LPool := Scene.Binding.World.Context.Pool;
  LUsed := 0;
  LAudio := 0;
  for LSlot := 1 to WAR_MODEL_MAX_ENTITIES - 1 do
    if LPool.Slots[LSlot]^.Id <> 0 then
    begin
      Inc(LUsed);
      if LPool.Slots[LSlot]^.EntityType = WAR_ENTITY_AUDIO then
        Inc(LAudio);
    end;
  if LUsed > FMaxUsedSlots then
    FMaxUsedSlots := LUsed;
  if LAudio > FMaxAudioEntities then
    FMaxAudioEntities := LAudio;
  if LAudio > 8 then
    Problem(Format('%d s: %d entita'' di suoni nella piscina', [FSecond, LAudio]));
  // the storage of the states (512 of each type) must not fill up as the pool did with the sounds: a state that is
  // not freed is a leak
  for LType := 0 to WAR_STATE_COUNT - 1 do
  begin
    LUsed := 0;
    for LIndex := 0 to WAR_MODEL_MAX_STATES_PER_TYPE - 1 do
      if Scene.Binding.World.Context.Storage.Occupied[LType, LIndex] then
        Inc(LUsed);
    if LUsed > FMaxStates then
      FMaxStates := LUsed;
    if LUsed > WAR_MODEL_MAX_STATES_PER_TYPE div 2 then
      Problem(Format('%d s: %d stati del tipo %d occupati', [FSecond, LUsed, LType]));
  end;
  for LSlot in LPool.OfType[WAR_ENTITY_UNIT].ToArray do
  begin
    LEntity := LPool.Slots[LSlot];
    LTile := CenterTileOf(LSlot);
    if (LTile.X < 0) or (LTile.Y < 0) or (LTile.X > 63) or (LTile.Y > 63) then
      Problem(Format('%d s: unita'' fuori dalla mappa: %s', [FSecond, Describe(LSlot)]));
    if not (LEntity^.HasUnit and LEntity^.HasStateMachine) or (LEntity^.UnitData.Player <> 0) or
      not TWarUnitClassifier.IsWorker(LEntity^.UnitData.UnitType) or Scene.Binding.World.Machine.IsDead(LSlot) or
      Scene.Binding.World.Machine.IsGoingToDie(LSlot) then
      Continue;
    // a worker is hidden only while it is inside a mine or a hall: a few seconds
    // (a worker that builds is inside the building for as long as it takes)
    LHidden := (not LEntity^.HasSprite or not LEntity^.SpriteEnabled) and
      not Scene.Binding.World.Machine.Contains(LSlot, WAR_STATE_REPAIRING);
    if LHidden then
    begin
      if not FHiddenSince.TryGetValue(LEntity^.Id, LSince) then
        FHiddenSince.Add(LEntity^.Id, FSecond)
      else if FSecond - LSince = 15 then
        Problem(Format('%d s: lavoratore nascosto da 15 s: %s', [FSecond, Describe(LSlot)]));
    end
    else
      FHiddenSince.Remove(LEntity^.Id);
    // a worker that has to walk and stands still: the move gives up after 3 s and the follow pushes it again
    if Scene.Binding.World.Machine.IsActive(LSlot, WAR_STATE_MOVE) and
      (Scene.Binding.World.Machine.Contains(LSlot, WAR_STATE_DELIVER) or
      Scene.Binding.World.Machine.Contains(LSlot, WAR_STATE_GOLD)) then
    begin
      if FStill.TryGetValue(LEntity^.Id, LStill) and
        (TWarModelMath.DistanceSqr(LStill.Key, LEntity^.Position) < 4) then
      begin
        if FSecond - LStill.Value = 20 then
          Stall(LSlot, 'fermo da 20 s mentre cammina');
      end
      else
      begin
        FStill.AddOrSetValue(LEntity^.Id, TPair<TWarVec2, Integer>.Create(LEntity^.Position, FSecond));
      end;
    end
    else
      FStill.Remove(LEntity^.Id);
    if FSecond mod 5 = 0 then
    begin
      if not FHistory.TryGetValue(LEntity^.Id, LHistory) then
      begin
        LHistory := TStringList.Create;
        FHistory.Add(LEntity^.Id, LHistory);
      end;
      LHistory.Add(Format('%d s %s%s', [FSecond, Describe(LSlot), DescribeTarget(LSlot)]));
      if LHistory.Count > 24 then
        LHistory.Delete(0);
    end;
    // a worker that gathers delivers its load every so often
    if not FLastAmount.TryGetValue(LEntity^.Id, LAmount) then
      LAmount := 0;
    if (LAmount > 0) and (LEntity^.UnitData.Amount = 0) then
    begin
      FLastDelivery.AddOrSetValue(LEntity^.Id, FSecond);
      // a worker found stuck delivers again: how long it lasted
      if FStallSince.TryGetValue(LEntity^.Id, LSince) then
      begin
        Say(Format('  NOTA %d s: il lavoratore %d consegna di nuovo, %d s dopo la nota', [FSecond, LEntity^.Id,
          FSecond - LSince]));
        FStallSince.Remove(LEntity^.Id);
      end;
    end;
    FLastAmount.AddOrSetValue(LEntity^.Id, LEntity^.UnitData.Amount);
    LState := ActiveStateType(LSlot);
    if IsGatherState(LState) or Scene.Binding.World.Machine.Contains(LSlot, WAR_STATE_GOLD) or
      Scene.Binding.World.Machine.Contains(LSlot, WAR_STATE_WOOD) or
      Scene.Binding.World.Machine.Contains(LSlot, WAR_STATE_DELIVER) then
    begin
      if not FLastDelivery.TryGetValue(LEntity^.Id, LLast) then
      begin
        FLastDelivery.Add(LEntity^.Id, FSecond);
        LLast := FSecond;
      end;
      if FSecond - LLast = 120 then
        Stall(LSlot, 'senza consegne da 120 s');
    end
    else
      FLastDelivery.Remove(LEntity^.Id);
  end;
end;

procedure TTestWarLongPlay.PlayEconomy;
var
  LSlot: Integer;
  LGold: Integer;
  LWood: Integer;
  LWorkers: Integer;
  LTownHall: Integer;
  LBarracks: Integer;
  LRace: TWarRace;
  LWorker: Integer;
  LSoldier: Integer;
begin
  LRace := Scene.Binding.World.Context.Players[0]^.Race;
  LGold := 0;
  LWood := 0;
  LWorkers := 0;
  for LSlot in UnitsOf(0) do
    if TWarUnitClassifier.IsWorker(Entity(LSlot)^.UnitData.UnitType) then
    begin
      Inc(LWorkers);
      if Scene.Binding.World.Machine.Contains(LSlot, WAR_STATE_GOLD) or
        Scene.Binding.World.Machine.Contains(LSlot, WAR_STATE_MINING) or
        (Entity(LSlot)^.UnitData.ResourceKind = wrkGold) then
        Inc(LGold)
      else if Scene.Binding.World.Machine.Contains(LSlot, WAR_STATE_WOOD) or
        Scene.Binding.World.Machine.Contains(LSlot, WAR_STATE_CHOPPING) or
        (Entity(LSlot)^.UnitData.ResourceKind = wrkWood) then
        Inc(LWood);
    end;
  // the idle workers go to the mine or to the trees, half and half
  for LSlot in UnitsOf(0) do
    if TWarUnitClassifier.IsWorker(Entity(LSlot)^.UnitData.UnitType) and (ActiveStateType(LSlot) = WAR_STATE_IDLE) and
      (Entity(LSlot)^.StateMachine.Pending.Operation = WAR_OP_NONE) then
    begin
      if (LGold <= LWood) and HarvestGold(LSlot) then
        Inc(LGold)
      else if HarvestWood(LSlot) then
        Inc(LWood)
      else if HarvestGold(LSlot) then
        Inc(LGold);
    end;
  if LRace = wraOrcs then
  begin
    LWorker := WAR_UNIT_PEON;
    LSoldier := WAR_UNIT_GRUNT;
  end
  else
  begin
    LWorker := WAR_UNIT_PEASANT;
    LSoldier := WAR_UNIT_FOOTMAN;
  end;
  LTownHall := FindUnit(TWarUnitSearch.TownHallOfRace(LRace), 0);
  if (LTownHall <> 0) and (LWorkers < 8) and not IsBusyBuilding(LTownHall) and
    Scene.Binding.World.Machine.IsActive(LTownHall, WAR_STATE_IDLE) then
  begin
    ClearFlash;
    if not Scene.Binding.Commands.Construction.OrderTrain(LTownHall, LWorker, WAR_CAUSE_PLAYER_ORDER) then
      CheckRefusal('addestramento di un lavoratore');
  end;
  if LRace = wraOrcs then
    LBarracks := FindUnit(WAR_UNIT_BARRACKS_ORCS, 0)
  else
    LBarracks := FindUnit(WAR_UNIT_BARRACKS_HUMANS, 0);
  // the soldiers once the buildings are there (the first mission asks for the farms and the barracks)
  if FBuildDone and (LBarracks <> 0) and not IsBusyBuilding(LBarracks) and
    Scene.Binding.World.Machine.IsActive(LBarracks, WAR_STATE_IDLE) then
  begin
    ClearFlash;
    if not Scene.Binding.Commands.Construction.OrderTrain(LBarracks, LSoldier, WAR_CAUSE_PLAYER_ORDER) then
      CheckRefusal('addestramento di un soldato');
  end;
end;

procedure TTestWarLongPlay.PlayBuild;
const
  // what a player builds first: a farm, the barracks, then farms (six farms and the barracks win the first mission)
  ORDER_HUMANS: array[0..7] of Integer = (WAR_UNIT_FARM_HUMANS, WAR_UNIT_BARRACKS_HUMANS, WAR_UNIT_FARM_HUMANS,
    WAR_UNIT_FARM_HUMANS, WAR_UNIT_FARM_HUMANS, WAR_UNIT_FARM_HUMANS, WAR_UNIT_FARM_HUMANS, WAR_UNIT_FARM_HUMANS);
  ORDER_ORCS: array[0..7] of Integer = (WAR_UNIT_FARM_ORCS, WAR_UNIT_BARRACKS_ORCS, WAR_UNIT_FARM_ORCS,
    WAR_UNIT_FARM_ORCS, WAR_UNIT_FARM_ORCS, WAR_UNIT_FARM_ORCS, WAR_UNIT_FARM_ORCS, WAR_UNIT_FARM_ORCS);
var
  LRace: TWarRace;
  LIndex: Integer;
  LType: Integer;
  LCount: array[0..WAR_UNIT_COUNT - 1] of Integer;
  LNeeded: array[0..WAR_UNIT_COUNT - 1] of Integer;
  LSlot: Integer;
  LWorker: Integer;
  LTile: TPoint;
begin
  LRace := Scene.Binding.World.Context.Players[0]^.Race;
  FillChar(LCount, SizeOf(LCount), 0);
  for LSlot in UnitsOf(0) do
    Inc(LCount[Entity(LSlot)^.UnitData.UnitType]);
  FillChar(LNeeded, SizeOf(LNeeded), 0);
  for LIndex := 0 to 7 do
  begin
    if LRace = wraOrcs then
      LType := ORDER_ORCS[LIndex]
    else
      LType := ORDER_HUMANS[LIndex];
    Inc(LNeeded[LType]);
    if LCount[LType] < LNeeded[LType] then
      Break;
    LType := -1;
  end;
  FBuildDone := LType < 0;
  if FBuildDone then
    Exit;
  // a worker that is outside (not in a mine or a hall), not already building
  LWorker := 0;
  for LSlot in UnitsOf(0) do
    if TWarUnitClassifier.IsWorker(Entity(LSlot)^.UnitData.UnitType) and Entity(LSlot)^.HasSprite and
      Entity(LSlot)^.SpriteEnabled and not Scene.Binding.World.Machine.Contains(LSlot, WAR_STATE_REPAIR) and
      not Scene.Binding.World.Machine.IsInsideBuilding(LSlot) and
      (Entity(LSlot)^.StateMachine.Pending.Operation = WAR_OP_NONE) then
    begin
      LWorker := LSlot;
      Break;
    end;
  if (LWorker = 0) or not FindBuildingSite(LWorker, LType, LTile) then
    Exit;
  ClearFlash;
  if not Scene.Binding.Commands.Construction.PlaceBuilding(LWorker, LType, LTile.X, LTile.Y) then
    CheckRefusal(Format('costruzione del tipo %d in %d,%d', [LType, LTile.X, LTile.Y]));
end;

procedure TTestWarLongPlay.PlayArmy;
var
  LArmy: TList<Integer>;
  LSlot: Integer;
  LTarget: Integer;
  LBest: Integer;
  LDistance: Integer;
  LFrom: TPoint;
  LTile: TPoint;
  LPlayer: Integer;
begin
  LArmy := TList<Integer>.Create;
  try
    for LSlot in UnitsOf(0) do
      if TWarUnitClassifier.IsDude(Entity(LSlot)^.UnitData.UnitType) and
        not TWarUnitClassifier.IsWorker(Entity(LSlot)^.UnitData.UnitType) and
        (ActiveStateType(LSlot) = WAR_STATE_IDLE) then
        LArmy.Add(LSlot);
    if LArmy.Count = 0 then
      Exit;
    // the closest enemy (players 1 to 3) of the first soldier: units first, then buildings
    LFrom := TileOf(LArmy[0]);
    LTarget := 0;
    LBest := MaxInt;
    for LPlayer := 1 to 3 do
      for LSlot in UnitsOf(LPlayer) do
      begin
        LTile := TileOf(LSlot);
        LDistance := Abs(LTile.X - LFrom.X) + Abs(LTile.Y - LFrom.Y);
        if TWarUnitClassifier.IsBuilding(Entity(LSlot)^.UnitData.UnitType) then
          Inc(LDistance, 1000);
        if LDistance < LBest then
        begin
          LBest := LDistance;
          LTarget := LSlot;
        end;
      end;
    if LTarget = 0 then
      Exit;
    Select(LArmy.ToArray);
    Scene.Binding.Commands.Attack.Attack(LTarget, TWarUnitGeometry.CenterPosition(Entity(LTarget)));
  finally
    LArmy.Free;
  end;
end;

procedure TTestWarLongPlay.PlaySounds;
var
  LSlot: Integer;
begin
  // a click on a unit of the player: a sound of the selection, as a player that clicks around
  for LSlot in UnitsOf(0) do
    if TWarUnitClassifier.IsDude(Entity(LSlot)^.UnitData.UnitType) and (ActiveStateType(LSlot) = WAR_STATE_IDLE) and
      Scene.Binding.Commands.Selecting.IsSelectable(LSlot) then
    begin
      Select([LSlot]);
      Scene.Binding.Commands.Movement.Stop;
      Exit;
    end;
end;

procedure TTestWarLongPlay.DovrebbePortareLOroAlMunicipioDopoLaMiniera;
const
  CAMPAIGNS: array[0..1] of string = ('human', 'orc');
  WORKERS: array[0..1] of Integer = (WAR_UNIT_PEASANT, WAR_UNIT_PEON);
var
  LCampaign: Integer;
  LMission: Integer;
  LWorker: Integer;
  LGold: Integer;
  LSecond: Integer;
  LGains: Integer;
begin
  for LCampaign := 0 to 1 do
    for LMission := 1 to 2 do
    begin
      Start(CAMPAIGNS[LCampaign], LMission);
      LWorker := FindUnit(WORKERS[LCampaign], 0);
      Assert.IsTrue(LWorker <> 0, 'un lavoratore');
      Assert.IsTrue(HarvestGold(LWorker), 'ordine dato');
      LGold := Scene.Binding.World.Context.Players[0]^.Gold;
      LGains := 0;
      for LSecond := 1 to 360 do
      begin
        Frames(FRAMES_PER_SECOND);
        if Scene.Binding.World.Context.Players[0]^.Gold > LGold then
          Inc(LGains);
        LGold := Scene.Binding.World.Context.Players[0]^.Gold;
      end;
      Say(Format('%s %d: un lavoratore, consegne in 6 minuti %d', [CAMPAIGNS[LCampaign], LMission, LGains]));
      Assert.IsTrue(LGains >= 10, Format('%s %d: consegne in 6 minuti %d', [CAMPAIGNS[LCampaign], LMission, LGains]));
    end;
end;

procedure TTestWarLongPlay.DovrebbeEntrareInMinieraEConsegnareDaOgniCasellaVicina;
const
  CAMPAIGNS: array[0..1] of string = ('human', 'orc');
  WORKERS: array[0..1] of Integer = (WAR_UNIT_PEASANT, WAR_UNIT_PEON);
  TOWN_HALLS: array[0..1] of Integer = (WAR_UNIT_TOWNHALL_HUMANS, WAR_UNIT_TOWNHALL_ORCS);
var
  LCampaign: Integer;
  LMission: Integer;
  LWorker: Integer;
  LMine: Integer;
  LTownHall: Integer;
  LCenter: TPoint;
  LX: Integer;
  LY: Integer;
  LFrame: Integer;
  LGold: Integer;
  LTrials: Integer;
  LFailures: Integer;
  LTarget: Integer;
  LWhat: Integer;
begin
  for LCampaign := 0 to 1 do
    for LMission := 1 to 2 do
    begin
      Start(CAMPAIGNS[LCampaign], LMission);
      LWorker := FindUnit(WORKERS[LCampaign], 0);
      LTownHall := FindUnit(TOWN_HALLS[LCampaign], 0);
      LMine := FindClosest(LTownHall, WAR_UNIT_GOLDMINE);
      Assert.IsTrue((LWorker <> 0) and (LTownHall <> 0) and (LMine <> 0));
      LTrials := 0;
      LFailures := 0;
      // 0: from each free tile near the mine, the worker goes in; 1: from each free tile near the hall, it delivers
      for LWhat := 0 to 1 do
      begin
        if LWhat = 0 then
          LTarget := LMine
        else
          LTarget := LTownHall;
        LCenter := CenterTileOf(LTarget);
        for LY := LCenter.Y - 4 to LCenter.Y + 4 do
          for LX := LCenter.X - 4 to LCenter.X + 4 do
          begin
            if (LX < 0) or (LY < 0) or (LX > 63) or (LY > 63) or not Scene.Map.Grid.IsEmpty(LX, LY) then
              Continue;
            // a worker that does nothing and carries nothing, or 100 gold for the hall
            Select([LWorker]);
            Scene.Binding.Commands.Movement.Stop;
            Frames(2);
            if not Entity(LWorker)^.HasSprite then
              Continue;
            TWarTargetGeometry.SetCenterTile(Entity(LWorker), LX, LY);
            Inc(LTrials);
            // the mine does not run out during the trials
            Entity(LMine)^.UnitData.Amount := 10000;
            if LWhat = 0 then
            begin
              Entity(LWorker)^.UnitData.Amount := 0;
              Entity(LWorker)^.UnitData.ResourceKind := wrkNone;
              Select([LWorker]);
              Scene.Binding.Commands.Gather.Harvest(LMine, TileOf(LMine).X, TileOf(LMine).Y);
              LFrame := 0;
              while (LFrame < 30 * FRAMES_PER_SECOND) and (ActiveStateType(LWorker) <> WAR_STATE_MINING) do
              begin
                Frames(1);
                Inc(LFrame);
              end;
              if ActiveStateType(LWorker) <> WAR_STATE_MINING then
              begin
                Inc(LFailures);
                Say(Format('  %s %d: dalla casella %d,%d non entra in miniera: %s', [CAMPAIGNS[LCampaign], LMission, LX,
                  LY, Describe(LWorker)]));
              end
              else
                // out again with the gold
                Frames(3 * FRAMES_PER_SECOND);
            end
            else
            begin
              Entity(LWorker)^.UnitData.Amount := 100;
              Entity(LWorker)^.UnitData.ResourceKind := wrkGold;
              LGold := Scene.Binding.World.Context.Players[0]^.Gold;
              Select([LWorker]);
              Scene.Binding.Commands.Gather.Deliver(LTownHall);
              LFrame := 0;
              while (LFrame < 30 * FRAMES_PER_SECOND) and (Scene.Binding.World.Context.Players[0]^.Gold = LGold) do
              begin
                Frames(1);
                Inc(LFrame);
              end;
              if Scene.Binding.World.Context.Players[0]^.Gold = LGold then
              begin
                Inc(LFailures);
                Say(Format('  %s %d: dalla casella %d,%d non consegna: %s', [CAMPAIGNS[LCampaign], LMission, LX, LY,
                  Describe(LWorker)]));
              end
              else
                Frames(2 * FRAMES_PER_SECOND);
            end;
          end;
      end;
      Say(Format('%s %d: prove dalla miniera e dal municipio %d, fallite %d', [CAMPAIGNS[LCampaign], LMission, LTrials,
        LFailures]));
      Assert.AreEqual(0, LFailures, Format('%s %d', [CAMPAIGNS[LCampaign], LMission]));
    end;
end;

procedure TTestWarLongPlay.DovrebbeRaccogliereConCinqueLavoratoriSullaStessaMiniera;
const
  CAMPAIGNS: array[0..1] of string = ('human', 'orc');
  WORKERS: array[0..1] of Integer = (WAR_UNIT_PEASANT, WAR_UNIT_PEON);
var
  LCampaign: Integer;
  LMission: Integer;
  LWorkers: TList<Integer>;
  LSlot: Integer;
  LIndex: Integer;
begin
  LWorkers := TList<Integer>.Create;
  try
    for LCampaign := 0 to 1 do
      for LMission := 1 to 2 do
      begin
        Start(CAMPAIGNS[LCampaign], LMission);
        LWorkers.Clear;
        for LSlot in UnitsOf(0) do
          if Entity(LSlot)^.UnitData.UnitType = WORKERS[LCampaign] then
            LWorkers.Add(LSlot);
        // the cheat of the original that makes the units (a player that has five workers after a while)
        while LWorkers.Count < 5 do
        begin
          LSlot := Scene.Binding.World.Entities.CreateUnit(WORKERS[LCampaign], TileOf(LWorkers[0]).X,
            TileOf(LWorkers[0]).Y, 0, wrkNone, 0, True);
          Assert.IsTrue(LSlot <> 0);
          LWorkers.Add(LSlot);
        end;
        for LIndex := 0 to LWorkers.Count - 1 do
          Assert.IsTrue(HarvestGold(LWorkers[LIndex]));
        FProblems.Clear;
        FSecond := 0;
        while FSecond < 360 do
        begin
          Inc(FSecond);
          Frames(FRAMES_PER_SECOND);
          CheckInvariants;
        end;
        Say(Format('%s %d: cinque lavoratori sulla stessa miniera, oro %d, problemi %d', [CAMPAIGNS[LCampaign],
          LMission, Scene.Binding.World.Context.Players[0]^.Gold, FProblems.Count]));
        Assert.AreEqual('', FProblems.Text, Format('%s %d', [CAMPAIGNS[LCampaign], LMission]));
      end;
  finally
    LWorkers.Free;
  end;
end;

procedure TTestWarLongPlay.DovrebbeReggereUnaPartitaLunga(const ACampaign: string; AMission: Integer);
const
  // a quarter of an hour of game; the first mission, played only with what is gathered, up to 25 minutes
  SECONDS = 900;
  FIRST_MISSION_SECONDS = 1500;
var
  LGold: Integer;
  LWood: Integer;
  LGoldIncome: Integer;
  LWoodIncome: Integer;
  LMessage: TPair<string, Integer>;
  LMessages: string;
  LUnits: string;
  LCount: array[0..WAR_UNIT_COUNT - 1] of Integer;
  LSlot: Integer;
  LType: Integer;
  LWorkers: Integer;
  LSeconds: Integer;
  LStalled: TPair<Word, Integer>;
begin
  Start(ACampaign, AMission);
  LWorkers := 0;
  for LSlot in UnitsOf(0) do
    if TWarUnitClassifier.IsWorker(Entity(LSlot)^.UnitData.UnitType) then
      Inc(LWorkers);
  FBuildDone := False;
  FProblems.Clear;
  FMessages.Clear;
  FMaxUsedSlots := 0;
  FMaxAudioEntities := 0;
  FRefusals := 0;
  FSilentRefusals := 0;
  FStalls := 0;
  FMaxStates := 0;
  LGoldIncome := 0;
  LWoodIncome := 0;
  try
    if AMission = 1 then
      LSeconds := FIRST_MISSION_SECONDS
    else
      LSeconds := SECONDS;
    while (FSecond < LSeconds) and Scene.Playing do
    begin
      Inc(FSecond);
      LGold := Scene.Binding.World.Context.Players[0]^.Gold;
      LWood := Scene.Binding.World.Context.Players[0]^.Wood;
      Frames(FRAMES_PER_SECOND);
      if not (FGame.Manager.Scene is TWarMapScene) then
        Break;
      if Scene.Binding.World.Context.Players[0]^.Gold > LGold then
        Inc(LGoldIncome, Scene.Binding.World.Context.Players[0]^.Gold - LGold);
      if Scene.Binding.World.Context.Players[0]^.Wood > LWood then
        Inc(LWoodIncome, Scene.Binding.World.Context.Players[0]^.Wood - LWood);
      CheckInvariants;
      PlaySounds;
      if FSecond mod 3 = 0 then
        PlayEconomy;
      if FSecond mod 10 = 0 then
        PlayBuild;
      if (FSecond >= 120) and (FSecond mod 20 = 0) then
        PlayArmy;
    end;
  except
    on E: Exception do
      Problem(Format('%d s: eccezione %s: %s', [FSecond, E.ClassName, E.Message]));
  end;
  LMessages := '';
  for LMessage in FMessages do
    LMessages := LMessages + Format(' [%s x%d]', [LMessage.Key, LMessage.Value]);
  if FGame.Manager.Scene is TWarMapScene then
  begin
    LUnits := '';
    FillChar(LCount, SizeOf(LCount), 0);
    for LSlot in UnitsOf(0) do
      Inc(LCount[Entity(LSlot)^.UnitData.UnitType]);
    for LType := 0 to WAR_UNIT_COUNT - 1 do
      if LCount[LType] > 0 then
        LUnits := LUnits + Format(' %d:%d', [LType, LCount[LType]]);
    for LType := 0 to 4 do
      LUnits := LUnits + Format(' [giocatore %d: %d unita'']', [LType, Length(UnitsOf(LType))]);
    for LMessage in FStallKinds do
      LMessages := LMessages + Format(' {fermi su %s x%d}', [LMessage.Key, LMessage.Value]);
    for LStalled in FStallSince do
      Say(Format('  NOTA alla fine il lavoratore %d non ha ancora consegnato, %d s dopo la nota', [LStalled.Key,
        FSecond - LStalled.Value]));
    // the buildings that are not finished (the objectives count the finished ones)
    for LSlot in UnitsOf(0) do
      if Scene.Binding.World.Machine.IsBuilding(LSlot) or Scene.Binding.World.Machine.IsGoingToBuild(LSlot) then
        LUnits := LUnits + Format(' (%d in costruzione)', [Entity(LSlot)^.UnitData.UnitType]);
    Say(Format('%s %d: %d s, risultato %d, oro entrato %d, legna entrata %d, suoni %d, piscina al massimo %d, ' +
      'entita'' di suoni al massimo %d, stati di un tipo al massimo %d, rifiuti %d (senza messaggio %d)%s, ' +
      'lavoratori fermi %d, unita'' (tipo:numero)%s', [ACampaign, AMission, FSecond, Ord(Scene.Result), LGoldIncome,
      LWoodIncome, FAudio.Played.Count, FMaxUsedSlots, FMaxAudioEntities, FMaxStates, FRefusals, FSilentRefusals,
      LMessages, FStalls, LUnits]));
  end
  else
    Say(Format('%s %d: %d s, la scena della mappa e'' finita', [ACampaign, AMission, FSecond]));
  Assert.AreEqual('', FProblems.Text, Format('%s %d', [ACampaign, AMission]));
  // the missions that start with workers gather (some start with soldiers only)
  Assert.IsTrue((LWorkers = 0) or (LGoldIncome + LWoodIncome > 0), 'nessuna risorsa raccolta');
end;

procedure TTestWarLongPlay.DovrebbeRigiocareUnSalvataggioSenzaLavoratoriFermi;
var
  LPath: string;
  LContent: TWarSaveContent;
  LStart: TWarSessionStart;
  LSession: IWarSessionGame;
  LFrame: Integer;
  LEvent: Integer;
  LMap: TWarMapScene;
begin
  LPath := GetEnvironmentVariable('DELPHIDOOM_WAR_SAVE');
  if LPath = '' then
    raise ETestIgnored.Create(SNoSavedGame);
  LContent := TWarSaveReader.Read(TFile.ReadAllBytes(LPath), TFile.GetSize(TWarRealData.RequireDataWar));
  LStart.Seed := LContent.Seed;
  LStart.Race := LContent.StartRace;
  LStart.Mission := LContent.StartMission;
  LStart.Introduction := LContent.Introduction;
  FAudio := TFakeAudio.Create;
  FAudioIntf := FAudio;
  // DELPHIDOOM_WAR_SAVE_NOAUDIO: without an output for the sounds, as the program was before the sounds gave back their
  // place in the pool (the game goes another way, but the pool fills up as it did)
  if GetEnvironmentVariable('DELPHIDOOM_WAR_SAVE_NOAUDIO') <> '' then
    FGame := TWarUiRig.CreateRealMapGame(TWarPortMissions.Create, nil, LContent.Seed)
  else
    FGame := TWarUiRig.CreateRealMapGame(TWarPortMissions.Create, FAudio, LContent.Seed);
  LSession := TWarUiSessionGame.Create(FGame, LStart, TWarCampaigns.Create, 320, 200);
  try
    LSession.SetDrawing(False);
    FProblems.Clear;
    FSecond := 0;
    LMap := nil;
    for LFrame := 0 to High(LContent.Frames) do
    begin
      for LEvent := 0 to High(LContent.Frames[LFrame].Events) do
        LSession.Post(LContent.Frames[LFrame].Events[LEvent]);
      LSession.RunFrame(LContent.Frames[LFrame].Delta);
      if (LFrame mod FRAMES_PER_SECOND = 0) and (FGame.Manager.Scene is TWarMapScene) then
      begin
        if Scene <> LMap then
        begin
          LMap := Scene;
          FSecond := 0;
          FLastDelivery.Clear;
          FHiddenSince.Clear;
          FLastAmount.Clear;
          Say(Format('salvataggio, fotogramma %d: una mappa', [LFrame]));
        end;
        Inc(FSecond);
        CheckInvariants;
        if FSecond mod 60 = 0 then
          Say(Format('  %d s oro %d legna %d suoni %d piscina %d', [FSecond,
            Scene.Binding.World.Context.Players[0]^.Gold, Scene.Binding.World.Context.Players[0]^.Wood,
            FAudio.Played.Count, FMaxUsedSlots]));
      end;
    end;
  finally
    // the session owns the game
    FGame := nil;
    LSession := nil;
  end;
  Assert.AreEqual('', FProblems.Text);
end;

end.
