{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - the rescue in the scene of the map   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.RescueScene;

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.War.Ui.Game, DelphiDoom.War.MapUi.Scene;

type
  /// <summary>
  ///   Human mission 4 played by the scene of the map on the real DATA.WAR (ignored without it): the rescue rule is on
  ///   when the game gives the port missions, off otherwise (issue 253)
  /// </summary>
  [TestFixture]
  [Category('war')]
  TTestWarRescueScene = class(TObject)
  strict private
    FGame: TWarUiGame;
    procedure Start(AWithRule: Boolean; const AMission: string);
    procedure Run(const ALines: array of string);
    function Scene: TWarMapScene;
    function CountUnits(AUnitType, APlayer: Integer): Integer;
    function FindLothar: Integer;
  public
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareCinqueDiVitaAIFeritiCheLaMappaFaEntrare;
    [Test]
    procedure DovrebbeLasciareIFeritiAVitaPienaSenzaLaRegola;
    [Test]
    procedure DovrebbeLasciareLeAltreMappeComeSono;
    [Test]
    procedure DovrebbeFinireLaMappaConSconfittaSeLotharMuore;
    [Test]
    procedure DovrebbeNonFinireLaMappaSeLotharMuoreSenzaLaRegola;
    [Test]
    procedure DovrebbeFinireLaMappaConVittoriaConLotharCuratoALUscita;
  end;

implementation

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Campaign.Types, DelphiDoom.War.Model.Types, DelphiDoom.War.Campaign.PortMissions,
  DelphiDoom.Tests.War.RealData, DelphiDoom.Tests.War.UiRig;

{ TTestWarRescueScene }

procedure TTestWarRescueScene.Start(AWithRule: Boolean; const AMission: string);
begin
  TWarRealData.RequireDataWar;
  if AWithRule then
    FGame := TWarUiRig.CreateRealMapGame(TWarPortMissions.Create)
  else
    FGame := TWarUiRig.CreateRealMapGame;
  Run(['campaign human ' + AMission, 'move 190 100', 'run 10 1']);
end;

procedure TTestWarRescueScene.TearDown;
begin
  FGame.Free;
end;

procedure TTestWarRescueScene.Run(const ALines: array of string);
var
  LLines: TArray<string>;
  LIndex: Integer;
  LOutput: TStringList;
begin
  SetLength(LLines, Length(ALines));
  for LIndex := 0 to High(ALines) do
    LLines[LIndex] := ALines[LIndex];
  LOutput := TWarUiRig.RunScript(FGame, LLines, nil);
  LOutput.Free;
end;

function TTestWarRescueScene.Scene: TWarMapScene;
begin
  Result := FGame.Manager.Scene as TWarMapScene;
end;

function TTestWarRescueScene.CountUnits(AUnitType, APlayer: Integer): Integer;
var
  LSlots: TArray<Integer>;
  LIndex: Integer;
  LUnit: PWarUnitComponent;
begin
  Result := 0;
  LSlots := Scene.Binding.World.Context.Pool.OfType[WAR_ENTITY_UNIT].ToArray;
  for LIndex := 0 to High(LSlots) do
  begin
    LUnit := @Scene.Binding.World.Context.Pool.Slots[LSlots[LIndex]]^.UnitData;
    if (LUnit^.UnitType = AUnitType) and (LUnit^.Player = APlayer) then
      Inc(Result);
  end;
end;

function TTestWarRescueScene.FindLothar: Integer;
var
  LSlots: TArray<Integer>;
  LIndex: Integer;
begin
  // with the rule Lothar is the entity it follows (a wounded until healed); without it the unit of his type
  if Assigned(Scene.Rescue) then
    Exit(Scene.Binding.World.Context.Pool.FindSlot(Scene.Rescue.LotharId));
  LSlots := Scene.Binding.World.Context.Pool.OfType[WAR_ENTITY_UNIT].ToArray;
  for LIndex := 0 to High(LSlots) do
    if Scene.Binding.World.Context.Pool.Slots[LSlots[LIndex]]^.UnitData.UnitType = WAR_UNIT_LOTHAR then
      Exit(LSlots[LIndex]);
  Result := 0;
end;

procedure TTestWarRescueScene.DovrebbeDareCinqueDiVitaAIFeritiCheLaMappaFaEntrare;
var
  LSlots: TArray<Integer>;
  LIndex: Integer;
  LWounded: Integer;
begin
  Start(True, '4');
  LWounded := 0;
  LSlots := Scene.Binding.World.Context.Pool.OfType[WAR_ENTITY_UNIT].ToArray;
  for LIndex := 0 to High(LSlots) do
    if Scene.Binding.World.Context.Pool.Slots[LSlots[LIndex]]^.UnitData.Player = 4 then
    begin
      Inc(LWounded);
      Assert.AreEqual<Integer>(WAR_UNIT_WOUNDED, Scene.Binding.World.Context.Pool.Slots[LSlots[LIndex]]^.UnitData.UnitType);
      Assert.IsTrue(Scene.Binding.World.Context.Pool.Slots[LSlots[LIndex]]^.UnitData.Hp <= 5);
    end;
  Assert.AreEqual<Integer>(6, LWounded, 'cinque feriti e Lothar ferito');
end;

procedure TTestWarRescueScene.DovrebbeLasciareIFeritiAVitaPienaSenzaLaRegola;
begin
  Start(False, '4');
  Assert.AreEqual<Integer>(5, CountUnits(WAR_UNIT_WOUNDED, 4));
  Assert.AreEqual<Integer>(1, CountUnits(WAR_UNIT_LOTHAR, 4));
  Assert.AreEqual<Integer>(50, Scene.Binding.World.Context.Pool.Slots[FindLothar]^.UnitData.Hp, 'Lothar a vita piena');
end;

procedure TTestWarRescueScene.DovrebbeLasciareLeAltreMappeComeSono;
begin
  Start(True, '1');
  Assert.AreEqual<Integer>(0, CountUnits(WAR_UNIT_WOUNDED, 4));
end;

procedure TTestWarRescueScene.DovrebbeFinireLaMappaConSconfittaSeLotharMuore;
begin
  Start(True, '4');
  Assert.IsTrue(Scene.Playing);
  Scene.Binding.World.Context.Pool.Slots[FindLothar]^.UnitData.Hp := 0;
  Run(['run 150 1']);
  Assert.IsFalse(Scene.Playing, 'la mappa e'' finita');
  Assert.IsTrue(Scene.Result = wlrLose);
end;

procedure TTestWarRescueScene.DovrebbeNonFinireLaMappaSeLotharMuoreSenzaLaRegola;
begin
  Start(False, '4');
  Scene.Binding.World.Context.Pool.Slots[FindLothar]^.UnitData.Hp := 0;
  Run(['run 150 1']);
  Assert.IsTrue(Scene.Playing, 'la tabella del C non ha regola per la mappa');
end;

procedure TTestWarRescueScene.DovrebbeFinireLaMappaConVittoriaConLotharCuratoALUscita;
var
  LSlot: Integer;
begin
  Start(True, '4');
  LSlot := FindLothar;
  // healed (the cleric's cure, here the hit points), and brought to the exit tile (54, 2)
  Scene.Binding.World.Context.Pool.Slots[LSlot]^.UnitData.Hp := 30;
  Run(['run 3 1']);
  Assert.AreEqual<Integer>(1, CountUnits(WAR_UNIT_LOTHAR, 0));
  Scene.Binding.World.Context.Pool.Slots[LSlot]^.Position.X := 54 * WAR_MODEL_MEGA_TILE;
  Scene.Binding.World.Context.Pool.Slots[LSlot]^.Position.Y := 2 * WAR_MODEL_MEGA_TILE;
  Run(['run 150 1']);
  Assert.IsFalse(Scene.Playing, 'la mappa e'' finita');
  Assert.IsTrue(Scene.Result = wlrWin);
end;

end.
