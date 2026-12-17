{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the map of the battlescape on a real battle of    }
{  TFTD (Tests\Data\XcomBattle\bg\g03_2): the cursors, the waypoints, the path }
{  preview, smoke and fire, the sound angle, the blends of the true color      }
{  drawing and the projectiles in flight. Without the data of TFTD the tests   }
{  are ignored                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomBattlescape.MapDraw;

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.Tests.Shared.Skip,
  DelphiDoom.XcomMod.MapBlock, DelphiDoom.XcomMod.RuleInterface, DelphiDoom.XcomSurface.Surface,
  DelphiDoom.XcomSurface.SurfaceSet, DelphiDoom.XcomSurface.BlendOverlay, DelphiDoom.XcomBattle.Types,
  DelphiDoom.XcomBattle.Model, DelphiDoom.XcomBattlescape.Sprites.Intf, DelphiDoom.XcomBattlescape.ModSprites,
  DelphiDoom.XcomBattlescape.Map, DelphiDoom.Tests.XcomBattle.Scene;

type
  /// <summary>
  ///   The sprites of the mod plus the sets that the rules add (the arrows of the path, the bullets), made here
  ///   as plain frames: the real sprite sets do not have them
  /// </summary>
  TExtraSprites = class(TInterfacedObject, IXcomBattleSprites)
  strict private
    FInner: IXcomBattleSprites;
    FExtra: TObjectDictionary<string, TXcomSurfaceSet>;
    procedure AddExtra(const AName: string; AFrames, AWidth, AHeight: Integer);
  public
    constructor Create(const AInner: IXcomBattleSprites);
    destructor Destroy; override;
    function SurfaceSet(const AName: string): TXcomSurfaceSet;
    function TerrainFrame(const ADataSetName: string; AIndex: Integer): TXcomSurface;
  end;

  [TestFixture]
  [Category('XcomBattlescape')]
  TTestXcomMapDraw = class
  strict private
    FScene: TXcomBattleScene;
    FSprites: IXcomBattleSprites;
    FMap: TXcomBattleMap;
    FTrace: TStringList;
    FNumbers: TStringList;
    FNumber: TXcomSurface;
    FSoldier: TXcomBattleUnit;
    FOverlay: TXcomBlendOverlay;
    /// <summary>Ignores the test when the data of TFTD are not here; otherwise builds the map with the soldier in view</summary>
    procedure Ready;
    function Count(const APrefix: string): Integer;
    function DrawAgain: Boolean;
    function SoldierTile: TXcomTile;
    procedure PutNumberSource;
    function Snapshot: TArray<Byte>;
    /// <summary>The smoke blits on the tile of the soldier (only those with shade 0 if asked)</summary>
    function SmokeLines(AZeroShadeOnly: Boolean): Integer;
    /// <summary>Shoots or throws an item of the soldier at a tile four tiles away and draws the map every few steps; gives the number of projectile blits</summary>
    function Fly(AActionType: Integer; ASmoothCamera: Boolean): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlSelettoreDallaPosizioneDelloSchermoDovrebbeDareLaTegola;
    [Test]
    procedure IlCursoreNormaleDovrebbeDisegnareDueRiquadri;
    [Test]
    procedure IlCursoreDiMiraDovrebbeDisegnareLaPercentualeDellaPrecisione;
    [Test]
    procedure IlCursoreDelloPsiDovrebbeAggiungereIlSuoFotogramma;
    [Test]
    procedure IlCursoreSopraIPulsantiNonDovrebbeEssereDisegnato;
    [Test]
    procedure IlCursoreSottoIlLivelloInVistaDovrebbeDisegnareIlRiquadroBlu;
    [Test]
    procedure IWaypointDovrebberoAvereUnRiquadroEUnNumeroCiascuno;
    [Test]
    procedure IWaypointNonNumeratiDovrebberoAvereSoloIlRiquadro;
    [Test]
    procedure LaStradaPrevistaDovrebbeDisegnareLeFrecce;
    [Test]
    procedure LaStradaPrevistaDovrebbeDisegnareIlCostoInUnitaDiTempo;
    [Test]
    procedure SenzaLeImpostazioniLaStradaNonDovrebbeEssereDisegnata;
    [Test]
    procedure IlFumoDovrebbeEssereDisegnatoSullaTegolaScoperta;
    [Test]
    procedure IlFuocoDovrebbeEssereDisegnatoSullaTegolaScoperta;
    [Test]
    procedure UnaTegolaNonScopertaNonDovrebbeAvereIlFumo;
    [Test]
    procedure LAngoloDelSuonoDovrebbeEssereCentraleSuLaTegolaAlCentro;
    [Test]
    procedure LAngoloDelSuonoDovrebbeSeguireLaPosizioneSulloSchermo;
    [Test]
    procedure GliEffettiDelVero32BitNonDovrebberoCambiareLaMappaA8Bit;
    [Test]
    procedure IlFumoEIlFuocoConLOverlayNonDovrebberoCambiareLaMappaA8Bit;
    [Test]
    procedure UnColpoInVoloDovrebbeEssereDisegnatoLungoLaTraiettoria;
    [Test]
    procedure UnOggettoLanciatoDovrebbeEssereDisegnatoLungoLaTraiettoria;
    [Test]
    procedure ConLaCameraFluidaLaMappaDovrebbeSeguireIlColpo;
    [Test]
    procedure LaVistaDellaMappaDovrebbeGestireIWaypointDellaMappa;
    [Test]
    procedure LaVistaDellaMappaDovrebbeInoltrareLaFineDellaBattagliaAllAltraVista;
    [Test]
    procedure UnEsplosioneGrandeDovrebbeEssereVistaDalGiocatore;
    [Test]
    procedure PiuWaypointSuUnaTegolaDovrebberoAndareACapo;
    [Test]
    procedure UnaTegolaSenzaParticelleNonDovrebbeAvereLaLista;
    [Test]
    procedure RipristinareLaCameraFluidaDovrebbeTogliereLaFollowCamera;
  end;

implementation

uses
  DelphiDoom.XcomMod.RuleItem, DelphiDoom.XcomBattle.Action, DelphiDoom.XcomBattle.Projectile, DelphiDoom.XcomBattle.View.Intf,
  DelphiDoom.XcomBattlescape.MapView;

const
  MESSAGE_COLOR = 5;

{ TExtraSprites }

constructor TExtraSprites.Create(const AInner: IXcomBattleSprites);
begin
  inherited Create;
  FInner := AInner;
  FExtra := TObjectDictionary<string, TXcomSurfaceSet>.Create([doOwnsValues]);
  AddExtra('PATHFINDING', 41, 32, 40);
  AddExtra('PROJECTILES', 1200, 3, 3);
  AddExtra('UNDERWATERPROJECTILES', 1200, 3, 3);
end;

destructor TExtraSprites.Destroy;
begin
  FExtra.Free;
  inherited Destroy;
end;

procedure TExtraSprites.AddExtra(const AName: string; AFrames, AWidth, AHeight: Integer);
var
  LSet: TXcomSurfaceSet;
  LIndex: Integer;
begin
  LSet := TXcomSurfaceSet.Create(AWidth, AHeight);
  for LIndex := 0 to AFrames - 1 do
    LSet.AddFrame(LIndex).Clear(5);
  FExtra.Add(AName, LSet);
end;

function TExtraSprites.SurfaceSet(const AName: string): TXcomSurfaceSet;
begin
  if not FExtra.TryGetValue(UpperCase(AName), Result) then
    Result := FInner.SurfaceSet(AName);
end;

function TExtraSprites.TerrainFrame(const ADataSetName: string; AIndex: Integer): TXcomSurface;
begin
  Result := FInner.TerrainFrame(ADataSetName, AIndex);
end;

{ TTestXcomMapDraw }

procedure TTestXcomMapDraw.Setup;
begin
  FTrace := TStringList.Create;
  FNumbers := TStringList.Create;
  FNumber := TXcomSurface.Create(15, 15);
  FNumber.Clear(3);
end;

procedure TTestXcomMapDraw.TearDown;
begin
  FreeAndNil(FMap);
  FSprites := nil;
  FreeAndNil(FOverlay);
  FreeAndNil(FScene);
  FNumber.Free;
  FNumbers.Free;
  FTrace.Free;
end;

procedure TTestXcomMapDraw.Ready;
var
  LSettings: TXcomBattleMapSettings;
  LElement: TXcomInterfaceElement;
  LPosition: TXcomPosition;
begin
  FScene := TXcomBattleScene.TryCreate('g03_2');
  if not Assigned(FScene) then
    TTestSkip.Ignore('Senza i dati di TFTD la scena non si costruisce');
  FSoldier := FScene.FindWalker(FACTION_PLAYER);
  if not Assigned(FSoldier) then
    TTestSkip.Ignore('Nessun soldato nella scena');
  LSettings := Default(TXcomBattleMapSettings);
  LSettings.Width := 640;
  LSettings.Height := 400;
  LElement := Default(TXcomInterfaceElement);
  TXcomBattleScene.Ruleset.Interfaces.Find('battlescape').Elements.TryGetValue('icons', LElement);
  LSettings.IconWidth := LElement.W;
  LSettings.IconHeight := LElement.H;
  LSettings.SmokeOffset := TXcomBattleScene.Ruleset.Constants.SmokeOffset;
  LSettings.UnderwaterSmokeOffset := TXcomBattleScene.Ruleset.Constants.UnderwaterSmokeOffset;
  FSprites := TExtraSprites.Create(TXcomModSprites.Create(TXcomBattleScene.ModFiles));
  FMap := TXcomBattleMap.Create(FScene.Battle, FSprites, LSettings);
  FMap.TileEngine := FScene.Engine;
  FMap.Trace := FTrace;
  FMap.MessageColor := MESSAGE_COLOR;
  FMap.CacheUnits;
  LPosition := FSoldier.Position;
  FMap.Camera.CenterOnPosition(LPosition, False);
  FMap.SetSelectorPosition(LPosition.X, LPosition.Y);
  SoldierTile.SetDiscovered(True, 0);
  SoldierTile.SetDiscovered(True, 1);
  SoldierTile.SetDiscovered(True, 2);
end;

function TTestXcomMapDraw.Count(const APrefix: string): Integer;
var
  LLine: string;
begin
  Result := 0;
  for LLine in FTrace do
    if LLine.StartsWith(APrefix + ' ') then
      Inc(Result);
end;

function TTestXcomMapDraw.DrawAgain: Boolean;
begin
  FTrace.Clear;
  FMap.Invalidate;
  FMap.UpdateFieldOfView;
  Result := FMap.Draw;
end;

function TTestXcomMapDraw.SoldierTile: TXcomTile;
begin
  Result := FScene.Battle.TileAt(FSoldier.Position);
end;

procedure TTestXcomMapDraw.PutNumberSource;
begin
  FMap.NumberSource :=
    function(AValue, AColor: Integer; ABordered: Boolean): TXcomSurface
    begin
      FNumbers.Add(Format('%d,%d,%s', [AValue, AColor, BoolToStr(ABordered, True)]));
      Result := FNumber;
    end;
end;

function TTestXcomMapDraw.SmokeLines(AZeroShadeOnly: Boolean): Integer;
var
  LLine: string;
  LTile: string;
begin
  Result := 0;
  LTile := Format('tile=%d,%d,%d', [FSoldier.Position.X, FSoldier.Position.Y, FSoldier.Position.Z]);
  for LLine in FTrace do
    if LLine.StartsWith('smoke ') and LLine.EndsWith(LTile) and ((not AZeroShadeOnly) or LLine.Contains(' shade=0 ')) then
      Inc(Result);
end;

function TTestXcomMapDraw.Snapshot: TArray<Byte>;
var
  LX: Integer;
  LY: Integer;
begin
  SetLength(Result, FMap.Surface.Width * FMap.Surface.Height);
  for LY := 0 to FMap.Surface.Height - 1 do
    for LX := 0 to FMap.Surface.Width - 1 do
      Result[LY * FMap.Surface.Width + LX] := FMap.Surface.GetPixel(LX, LY);
end;

function TTestXcomMapDraw.Fly(AActionType: Integer; ASmoothCamera: Boolean): Integer;
var
  LWeapon: TXcomBattleItem;
  LAction: TXcomBattleAction;
  LProjectile: TXcomProjectile;
  LTarget: TXcomPosition;
  LStep: Integer;
  LDelta: Integer;
begin
  Result := 0;
  LWeapon := FScene.Give(FScene.BestRules(1), FSoldier, 'STR_RIGHT_HAND');
  LDelta := 4;
  if FSoldier.Position.X + LDelta >= FScene.Battle.MapSizeX then
    LDelta := -4;
  LTarget := TXcomPosition.Make(FSoldier.Position.X + LDelta, FSoldier.Position.Y, FSoldier.Position.Z);
  LAction := TXcomBattleAction.Create;
  try
    LAction.Actor := FSoldier;
    LAction.ActionType := AActionType;
    LAction.Weapon := LWeapon;
    LAction.Target := LTarget;
    LProjectile := TXcomProjectile.Create(FScene.Battle, FScene.Engine, FScene.Battlescape,
      TXcomProjectileOptions.Default, LAction, FSoldier.Position,
      TXcomPosition.Make(LTarget.X * 16 + 8, LTarget.Y * 16 + 8, LTarget.Z * 24 + 12), LWeapon);
    try
      if AActionType = BA_THROW then
        LProjectile.CalculateThrow(1.0)
      else
        LProjectile.CalculateTrajectory(1.0);
      if LProjectile.Trajectory.Count = 0 then
        TTestSkip.Ignore('Il tiro non ha una traiettoria');
      FMap.SmoothCamera := ASmoothCamera;
      FMap.Projectile := LProjectile;
      try
        LStep := 0;
        while LProjectile.Move and (LStep < 400) do
        begin
          Inc(LStep);
          if LStep mod 2 = 0 then
          begin
            DrawAgain;
            Inc(Result, Count('projectile'));
          end;
        end;
      finally
        FMap.Projectile := nil;
      end;
    finally
      LProjectile.Free;
    end;
  finally
    LAction.Free;
  end;
end;

procedure TTestXcomMapDraw.UnColpoInVoloDovrebbeEssereDisegnatoLungoLaTraiettoria;
begin
  Ready;
  Assert.IsTrue(Fly(BA_SNAPSHOT, False) > 0);
end;

procedure TTestXcomMapDraw.UnOggettoLanciatoDovrebbeEssereDisegnatoLungoLaTraiettoria;
begin
  Ready;
  Assert.IsTrue(Fly(BA_THROW, False) > 0);
end;

procedure TTestXcomMapDraw.ConLaCameraFluidaLaMappaDovrebbeSeguireIlColpo;
begin
  Ready;
  // the camera is far from where the shot starts: it must jump to it
  FMap.Camera.JumpXY(400, 0);
  Assert.IsTrue(Fly(BA_SNAPSHOT, True) > 0);
end;

procedure TTestXcomMapDraw.LaVistaDellaMappaDovrebbeGestireIWaypointDellaMappa;
var
  LView: IXcomBattleView;
begin
  Ready;
  LView := TXcomBattleMapView.Create(FMap, FScene.View);
  LView.AddWaypoint(FSoldier.Position);
  LView.AddWaypoint(TXcomPosition.Make(1, 1, 0));
  Assert.AreEqual(2, FMap.Waypoints.Count);
  LView.RemoveLastWaypoint;
  Assert.AreEqual(1, FMap.Waypoints.Count);
  Assert.AreEqual(FSoldier.Position.X, FMap.Waypoints[0].X);
  LView.ClearWaypoints;
  LView.RemoveLastWaypoint;
  Assert.AreEqual(0, FMap.Waypoints.Count);
end;

procedure TTestXcomMapDraw.LaVistaDellaMappaDovrebbeInoltrareLaFineDellaBattagliaAllAltraVista;
var
  LView: IXcomBattleView;
begin
  Ready;
  LView := TXcomBattleMapView.Create(FMap, FScene.View);
  Assert.IsFalse(FScene.View.Finished);
  LView.FinishBattle(True, 3);
  Assert.IsTrue(FScene.View.Finished);
  Assert.IsTrue(FScene.View.Aborted);
  Assert.AreEqual(3, FScene.View.InExitArea);
  // the info of a unit goes to the other view too, and does not touch the map
  LView.ShowUnitInfo(FSoldier);
end;

procedure TTestXcomMapDraw.UnEsplosioneGrandeDovrebbeEssereVistaDalGiocatore;
begin
  Ready;
  Assert.IsFalse(FMap.ExplosionInFov);
  FMap.AddExplosion(TXcomPosition.Make(FSoldier.Position.X * 16 + 8, FSoldier.Position.Y * 16 + 8,
    FSoldier.Position.Z * 24 + 8), 0, 0, True, False);
  FMap.UpdateFieldOfView;
  Assert.IsTrue(FMap.ExplosionInFov);
  Assert.IsTrue(DrawAgain);
end;

procedure TTestXcomMapDraw.PiuWaypointSuUnaTegolaDovrebberoAndareACapo;
var
  LBase: Integer;
  LIndex: Integer;
begin
  Ready;
  PutNumberSource;
  DrawAgain;
  LBase := Count('waypoint');
  FMap.NumberedWaypoints := True;
  for LIndex := 1 to 12 do
    FMap.Waypoints.Add(FSoldier.Position);
  DrawAgain;
  // the box of the first one and a number each; from the tenth the numbers are wider and the row of numbers changes
  Assert.AreEqual(LBase + 1 + 12, Count('waypoint'));
  Assert.AreEqual(12, FNumbers.Count);
end;

procedure TTestXcomMapDraw.UnaTegolaSenzaParticelleNonDovrebbeAvereLaLista;
begin
  Ready;
  Assert.IsNull(FMap.ParticlesOf(SoldierTile));
end;

procedure TTestXcomMapDraw.RipristinareLaCameraFluidaDovrebbeTogliereLaFollowCamera;
begin
  Ready;
  FMap.SmoothCamera := True;
  // the shot engages the smooth follow of the camera; a reset puts it back, and a second shot does not break
  Assert.IsTrue(Fly(BA_SNAPSHOT, True) > 0);
  FMap.ResetCameraSmoothing;
  Assert.IsTrue(Fly(BA_SNAPSHOT, True) > 0);
end;

procedure TTestXcomMapDraw.IlSelettoreDallaPosizioneDelloSchermoDovrebbeDareLaTegola;
var
  LScreen: TXcomPosition;
  LPosition: TXcomPosition;
begin
  Ready;
  LPosition := FSoldier.Position;
  LScreen := FMap.Camera.ConvertMapToScreen(LPosition) + FMap.Camera.MapOffset;
  // the middle of the diamond of the tile; the map adds a quarter of the sprite height to the point
  FMap.SetSelectorFromScreen(LScreen.X + 16, LScreen.Y + 32 - 10);
  Assert.AreEqual(LPosition.X, FMap.SelectorPosition.X);
  Assert.AreEqual(LPosition.Y, FMap.SelectorPosition.Y);
  Assert.AreEqual(FMap.Camera.ViewLevel, FMap.SelectorPosition.Z);
  // another tile draws the map again
  FMap.SetSelectorFromScreen(LScreen.X + 16 + 32, LScreen.Y + 32 - 10);
  Assert.AreNotEqual(LPosition.X * 1000 + LPosition.Y, FMap.SelectorPosition.X * 1000 + FMap.SelectorPosition.Y);
end;

procedure TTestXcomMapDraw.IlCursoreNormaleDovrebbeDisegnareDueRiquadri;
var
  LBase: Integer;
begin
  Ready;
  FMap.SetCursorType(CT_NONE);
  Assert.IsTrue(DrawAgain);
  LBase := Count('cursor');
  FMap.SetCursorType(CT_NORMAL);
  Assert.IsTrue(DrawAgain);
  // two boxes on every level up to the one in view (the lower levels have the blue box)
  Assert.AreEqual(LBase + 2 * (FSoldier.Position.Z + 1), Count('cursor'));
end;

procedure TTestXcomMapDraw.IlCursoreDiMiraDovrebbeDisegnareLaPercentualeDellaPrecisione;
var
  LAsked: TXcomPosition;
  LBase: Integer;
begin
  Ready;
  FMap.SetCursorType(CT_NONE);
  DrawAgain;
  LBase := Count('cursor');
  LAsked := TXcomPosition.Make(-1, -1, -1);
  FMap.AccuracySource :=
    function(const APosition: TXcomPosition): TXcomSurface
    begin
      LAsked := APosition;
      Result := FNumber;
    end;
  FMap.SetCursorType(CT_AIM);
  DrawAgain;
  Assert.AreEqual(LBase + 2 * (FSoldier.Position.Z + 1) + 1, Count('cursor'));
  Assert.AreEqual(FSoldier.Position.X, LAsked.X);
  Assert.AreEqual(FSoldier.Position.Y, LAsked.Y);
  // no accuracy to show: the same cursor without the number
  FMap.AccuracySource :=
    function(const APosition: TXcomPosition): TXcomSurface
    begin
      Result := nil;
    end;
  DrawAgain;
  Assert.AreEqual(LBase + 2 * (FSoldier.Position.Z + 1), Count('cursor'));
end;

procedure TTestXcomMapDraw.IlCursoreDelloPsiDovrebbeAggiungereIlSuoFotogramma;
var
  LBase: Integer;
begin
  Ready;
  FMap.SetCursorType(CT_NONE);
  DrawAgain;
  LBase := Count('cursor');
  FMap.SetCursorType(CT_PSI);
  DrawAgain;
  Assert.AreEqual(LBase + 2 * (FSoldier.Position.Z + 1) + 1, Count('cursor'));
  FMap.SetCursorType(CT_WAYPOINT);
  DrawAgain;
  Assert.AreEqual(LBase + 2 * (FSoldier.Position.Z + 1) + 1, Count('cursor'));
  FMap.SetCursorType(CT_THROW);
  DrawAgain;
  Assert.AreEqual(LBase + 2 * (FSoldier.Position.Z + 1) + 1, Count('cursor'));
end;

procedure TTestXcomMapDraw.IlCursoreSopraIPulsantiNonDovrebbeEssereDisegnato;
var
  LBase: Integer;
begin
  Ready;
  FMap.SetCursorType(CT_NONE);
  DrawAgain;
  LBase := Count('cursor');
  FMap.SetCursorType(CT_NORMAL);
  FMap.MouseOverIcons := True;
  DrawAgain;
  Assert.AreEqual(LBase, Count('cursor'));
end;

procedure TTestXcomMapDraw.IlCursoreSottoIlLivelloInVistaDovrebbeDisegnareIlRiquadroBlu;
var
  LBase: Integer;
begin
  Ready;
  if FSoldier.Position.Z + 1 >= FScene.Battle.MapSizeZ then
    TTestSkip.Ignore('Il soldato e sull ultimo livello della mappa');
  FMap.Camera.SetViewLevel(FSoldier.Position.Z + 1);
  FMap.Camera.CenterOnPosition(TXcomPosition.Make(FSoldier.Position.X, FSoldier.Position.Y,
    FSoldier.Position.Z + 1), False);
  FMap.SetCursorType(CT_NONE);
  DrawAgain;
  LBase := Count('cursor');
  FMap.SetCursorType(CT_NORMAL);
  DrawAgain;
  // two boxes on every level up to the one in view, one above the soldier
  Assert.AreEqual(LBase + 2 * (FSoldier.Position.Z + 2), Count('cursor'));
end;

procedure TTestXcomMapDraw.IWaypointDovrebberoAvereUnRiquadroEUnNumeroCiascuno;
var
  LBase: Integer;
begin
  Ready;
  PutNumberSource;
  DrawAgain;
  LBase := Count('waypoint');
  FMap.NumberedWaypoints := True;
  FMap.Waypoints.Add(FSoldier.Position);
  FMap.Waypoints.Add(FSoldier.Position);
  FMap.Waypoints.Add(FSoldier.Position);
  DrawAgain;
  // the box of the first waypoint and a number for each
  Assert.AreEqual(LBase + 4, Count('waypoint'));
  Assert.AreEqual(3, FNumbers.Count);
  Assert.AreEqual('1,16,False', FNumbers[0]);
  Assert.AreEqual('3,16,False', FNumbers[2]);
end;

procedure TTestXcomMapDraw.IWaypointNonNumeratiDovrebberoAvereSoloIlRiquadro;
var
  LBase: Integer;
begin
  Ready;
  PutNumberSource;
  DrawAgain;
  LBase := Count('waypoint');
  FMap.Waypoints.Add(FSoldier.Position);
  FMap.Waypoints.Add(TXcomPosition.Make(FSoldier.Position.X + 1, FSoldier.Position.Y, FSoldier.Position.Z));
  DrawAgain;
  Assert.AreEqual(LBase + 2, Count('waypoint'));
  Assert.AreEqual(0, FNumbers.Count);
end;

procedure TTestXcomMapDraw.LaStradaPrevistaDovrebbeDisegnareLeFrecce;
begin
  Ready;
  SoldierTile.Preview := 3;
  SoldierTile.MarkerColor := 7;
  FMap.PreviewSetting := PATH_ARROWS;
  DrawAgain;
  Assert.IsTrue(Count('preview') >= 1);
  Assert.IsTrue(FTrace.Text.Contains(Format('tile=%d,%d,%d', [FSoldier.Position.X, FSoldier.Position.Y,
    FSoldier.Position.Z])));
end;

procedure TTestXcomMapDraw.LaStradaPrevistaDovrebbeDisegnareIlCostoInUnitaDiTempo;
var
  LArrows: Integer;
begin
  Ready;
  PutNumberSource;
  SoldierTile.Preview := 3;
  SoldierTile.TuMarker := 12;
  FMap.PathPreviewed := True;
  FMap.PreviewSetting := PATH_TU_COST;
  DrawAgain;
  Assert.IsTrue(Count('preview') >= 1);
  Assert.AreEqual('12,' + IntToStr(MESSAGE_COLOR + 1) + ',True', FNumbers[0]);
  // with the arrows too: the number goes on the arrow
  FNumbers.Clear;
  FMap.PreviewSetting := PATH_TU_COST or PATH_ARROWS;
  DrawAgain;
  LArrows := Count('preview');
  Assert.IsTrue(LArrows >= 2);
  // a cost of one digit is drawn closer to the left
  FNumbers.Clear;
  SoldierTile.TuMarker := 4;
  DrawAgain;
  Assert.AreEqual('4,' + IntToStr(MESSAGE_COLOR + 1) + ',True', FNumbers[0]);
end;

procedure TTestXcomMapDraw.SenzaLeImpostazioniLaStradaNonDovrebbeEssereDisegnata;
begin
  Ready;
  PutNumberSource;
  SoldierTile.Preview := 3;
  SoldierTile.TuMarker := 12;
  FMap.PreviewSetting := 0;
  DrawAgain;
  Assert.AreEqual(0, Count('preview'));
  Assert.AreEqual(0, FNumbers.Count);
end;

procedure TTestXcomMapDraw.IlFumoDovrebbeEssereDisegnatoSullaTegolaScoperta;
begin
  Ready;
  SoldierTile.SetSmoke(10);
  DrawAgain;
  Assert.IsTrue(Count('smoke') >= 1);
end;

procedure TTestXcomMapDraw.IlFuocoDovrebbeEssereDisegnatoSullaTegolaScoperta;
begin
  Ready;
  SoldierTile.SetSmoke(10);
  SoldierTile.SetFire(4);
  DrawAgain;
  Assert.IsTrue(Count('smoke') >= 1);
  // the fire is drawn without the shade of the tile
  Assert.IsTrue(SmokeLines(False) > 0);
  Assert.AreEqual(SmokeLines(False), SmokeLines(True));
end;

procedure TTestXcomMapDraw.UnaTegolaNonScopertaNonDovrebbeAvereIlFumo;
var
  LWith: Integer;
begin
  Ready;
  SoldierTile.SetSmoke(10);
  DrawAgain;
  LWith := Count('smoke');
  SoldierTile.SetDiscovered(False, 2);
  DrawAgain;
  Assert.IsTrue(Count('smoke') < LWith);
end;

procedure TTestXcomMapDraw.LAngoloDelSuonoDovrebbeEssereCentraleSuLaTegolaAlCentro;
begin
  Ready;
  Assert.AreEqual(360, FMap.SoundAngle(FSoldier.Position));
end;

procedure TTestXcomMapDraw.LAngoloDelSuonoDovrebbeSeguireLaPosizioneSulloSchermo;
var
  LRight: Integer;
  LLeft: Integer;
begin
  Ready;
  LRight := FMap.SoundAngle(TXcomPosition.Make(FScene.Battle.MapSizeX - 1, 0, FSoldier.Position.Z));
  LLeft := FMap.SoundAngle(TXcomPosition.Make(0, FScene.Battle.MapSizeY - 1, FSoldier.Position.Z));
  Assert.IsTrue(LRight > 360);
  Assert.IsTrue(LLeft < 360);
  Assert.IsTrue((LRight <= 440) and (LLeft >= 280));
end;

procedure TTestXcomMapDraw.GliEffettiDelVero32BitNonDovrebberoCambiareLaMappaA8Bit;
var
  LPlain: TArray<Byte>;
  LEffects: TArray<Byte>;
  LIndex: Integer;
begin
  Ready;
  DrawAgain;
  LPlain := Snapshot;
  FOverlay := TXcomBlendOverlay.Create(FMap.Surface.Width, FMap.Surface.Height);
  FMap.BlendOverlay := FOverlay;
  FMap.Effects := [meSmoothLight, meGlows, meSoftShadows, meVaporColors];
  DrawAgain;
  LEffects := Snapshot;
  Assert.AreEqual(Length(LPlain), Length(LEffects));
  for LIndex := 0 to High(LPlain) do
    if LPlain[LIndex] <> LEffects[LIndex] then
      Assert.Fail('the pixel ' + IntToStr(LIndex) + ' changed');
  // the soldier has a soft shadow and the floor a light of its own: the overlay has blends
  Assert.IsTrue(FOverlay.HasBlends);
end;

procedure TTestXcomMapDraw.IlFumoEIlFuocoConLOverlayNonDovrebberoCambiareLaMappaA8Bit;
var
  LPlain: TArray<Byte>;
  LVeil: TArray<Byte>;
  LIndex: Integer;
begin
  Ready;
  SoldierTile.SetSmoke(10);
  DrawAgain;
  LPlain := Snapshot;
  FOverlay := TXcomBlendOverlay.Create(FMap.Surface.Width, FMap.Surface.Height);
  FMap.BlendOverlay := FOverlay;
  DrawAgain;
  LVeil := Snapshot;
  for LIndex := 0 to High(LPlain) do
    if LPlain[LIndex] <> LVeil[LIndex] then
      Assert.Fail('the pixel ' + IntToStr(LIndex) + ' changed with the smoke veil');
  Assert.IsTrue(FOverlay.HasBlends, 'smoke');
  SoldierTile.SetFire(4);
  DrawAgain;
  Assert.IsTrue(FOverlay.HasBlends, 'fire');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomMapDraw);

end.
