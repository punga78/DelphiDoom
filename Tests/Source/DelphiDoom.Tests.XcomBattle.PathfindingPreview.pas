{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom battlescape library - the preview of      }
{  a path on the tiles (arrows, time units left, colors of the reserve), on     }
{  a saved battle of the scenarios                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattle.PathfindingPreview;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.Shared.Skip, DelphiDoom.XcomMod.MapBlock,
  DelphiDoom.XcomBattle.Types, DelphiDoom.XcomBattle.Model, DelphiDoom.Tests.XcomBattle.Scene;

type
  [TestFixture]
  [Category('xcom-battle')]
  TTestXcomPathfindingPreview = class(TObject)
  strict private
    FScene: TXcomBattleScene;
    FSoldier: TXcomBattleUnit;
    FTarget: TXcomPosition;
    function Ready: Boolean;
    function FindPath: Boolean;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeSegnareLeTegoleDelPercorsoConLeFrecceEITempiRimasti;
    [Test]
    procedure DovrebbeSegnareUnaVoltaSola;
    [Test]
    procedure DovrebbeTogliereLaAnteprima;
    [Test]
    procedure DovrebbeNonTogliereUnaAnteprimaCheNonCe;
    [Test]
    procedure DovrebbeColorareDiRossoSeIlTempoNonBasta;
    [Test]
    procedure DovrebbeColorareDiVerdeSeLaRiservaRegge;
    [Test]
    procedure DovrebbeTenereContoDelleGinocchia;
    [Test]
    procedure DovrebbeNonSegnareNullaSenzaPercorso;
    [Test]
    procedure DovrebbeRimettereLaRiservaNessunaDopoLAnteprima;
  end;

implementation

function TTestXcomPathfindingPreview.Ready: Boolean;
begin
  Result := Assigned(FScene);
  if not Result then
    TTestSkip.Ignore('Senza i dati di TFTD la scena non si costruisce');
end;

procedure TTestXcomPathfindingPreview.Setup;
begin
  FScene := TXcomBattleScene.TryCreate('g03_2');
  if Assigned(FScene) then
  begin
    FSoldier := FScene.FindWalker(FACTION_PLAYER);
    FScene.Battle.SelectedUnit := FSoldier;
    FSoldier.SetTimeUnits(100);
  end;
end;

procedure TTestXcomPathfindingPreview.TearDown;
begin
  FreeAndNil(FScene);
end;

function TTestXcomPathfindingPreview.FindPath: Boolean;
var
  LX: Integer;
  LY: Integer;
begin
  for LX := 2 to 4 do
    for LY := -3 to 3 do
    begin
      FTarget := FSoldier.Position + TXcomPosition.Make(LX, LY, 0);
      if not Assigned(FScene.Battle.TileAt(FTarget)) then
        Continue;
      FScene.Pathfinding.Calculate(FSoldier, FTarget);
      if FScene.Pathfinding.GetStartDirection <> -1 then
        Exit(True);
    end;
  Result := False;
end;

procedure TTestXcomPathfindingPreview.DovrebbeSegnareLeTegoleDelPercorsoConLeFrecceEITempiRimasti;
var
  LTile: TXcomTile;
begin
  if not Ready then
    Exit;
  Assert.IsTrue(FindPath, 'the scenario has a walkable path');
  Assert.IsTrue(FScene.Pathfinding.PreviewPath);
  Assert.IsTrue(FScene.Pathfinding.PathPreviewed);
  LTile := FScene.Battle.TileAt(FTarget);
  Assert.AreEqual(10, LTile.Preview, 'the last tile has the end marker');
  Assert.IsTrue(LTile.TuMarker >= 0, 'the time units that remain');
  Assert.IsTrue(LTile.TuMarker < 100, 'the walk costs time units');
end;

procedure TTestXcomPathfindingPreview.DovrebbeSegnareUnaVoltaSola;
begin
  if not Ready then
    Exit;
  Assert.IsTrue(FindPath);
  Assert.IsTrue(FScene.Pathfinding.PreviewPath);
  Assert.IsFalse(FScene.Pathfinding.PreviewPath, 'the second request does nothing');
end;

procedure TTestXcomPathfindingPreview.DovrebbeTogliereLaAnteprima;
var
  LTile: TXcomTile;
begin
  if not Ready then
    Exit;
  Assert.IsTrue(FindPath);
  FScene.Pathfinding.PreviewPath;
  Assert.IsTrue(FScene.Pathfinding.RemovePreview);
  Assert.IsFalse(FScene.Pathfinding.PathPreviewed);
  LTile := FScene.Battle.TileAt(FTarget);
  Assert.AreEqual(-1, LTile.Preview);
  Assert.AreEqual(-1, LTile.TuMarker);
  Assert.AreEqual(0, LTile.MarkerColor);
end;

procedure TTestXcomPathfindingPreview.DovrebbeNonTogliereUnaAnteprimaCheNonCe;
begin
  if not Ready then
    Exit;
  Assert.IsFalse(FScene.Pathfinding.RemovePreview);
end;

procedure TTestXcomPathfindingPreview.DovrebbeColorareDiRossoSeIlTempoNonBasta;
begin
  if not Ready then
    Exit;
  Assert.IsTrue(FindPath);
  FSoldier.SetTimeUnits(1);
  FScene.Pathfinding.PreviewPath;
  Assert.AreEqual(FScene.Pathfinding.PreviewRed, FScene.Battle.TileAt(FTarget).MarkerColor);
  Assert.AreEqual(0, FScene.Battle.TileAt(FTarget).TuMarker, 'never below zero');
end;

procedure TTestXcomPathfindingPreview.DovrebbeColorareDiVerdeSeLaRiservaRegge;
var
  LColor: Integer;
begin
  if not Ready then
    Exit;
  Assert.IsTrue(FindPath);
  FScene.Battlescape.SetTuReserved(BA_NONE);
  FScene.Pathfinding.PreviewPath;
  LColor := FScene.Battle.TileAt(FTarget).MarkerColor;
  Assert.IsTrue((LColor = FScene.Pathfinding.PreviewGreen) or (LColor = FScene.Pathfinding.PreviewYellow),
    'enough time units: green when the reserve holds, yellow when not');
  FScene.Pathfinding.RemovePreview;
  FScene.Battlescape.SetTuReserved(BA_SNAPSHOT);
  FSoldier.SetTimeUnits(100);
  FScene.Pathfinding.PreviewPath;
  Assert.IsTrue(FScene.Battle.TileAt(FTarget).MarkerColor <> FScene.Pathfinding.PreviewRed);
end;

procedure TTestXcomPathfindingPreview.DovrebbeTenereContoDelleGinocchia;
var
  LStanding: Integer;
begin
  if not Ready then
    Exit;
  Assert.IsTrue(FindPath);
  FScene.Pathfinding.PreviewPath;
  LStanding := FScene.Battle.TileAt(FTarget).TuMarker;
  FScene.Pathfinding.RemovePreview;
  FSoldier.Kneel(True);
  FScene.Pathfinding.PreviewPath;
  Assert.AreEqual(LStanding - 8, FScene.Battle.TileAt(FTarget).TuMarker, 'kneeling costs eight more');
end;

procedure TTestXcomPathfindingPreview.DovrebbeNonSegnareNullaSenzaPercorso;
begin
  if not Ready then
    Exit;
  FScene.Pathfinding.AbortPath;
  Assert.IsFalse(FScene.Pathfinding.PreviewPath);
  Assert.IsFalse(FScene.Pathfinding.PathPreviewed);
end;

procedure TTestXcomPathfindingPreview.DovrebbeRimettereLaRiservaNessunaDopoLAnteprima;
begin
  if not Ready then
    Exit;
  Assert.IsTrue(FindPath);
  FScene.Battlescape.SetTuReserved(BA_NONE);
  FScene.Pathfinding.PreviewPath;
  Assert.AreEqual(BA_NONE, FScene.Battle.TuReserved, 'the reserve of the player is back');
end;

end.
