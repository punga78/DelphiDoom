{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - loading the snapshot of a saved game }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.AppSessionSnapshot;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.GameHost.Types,
  DelphiDoom.War.Ui.Intf, DelphiDoom.War.App.SessionTypes, DelphiDoom.War.App.Session;

type
  /// <summary>
  ///   The snapshot of a saved game on the real DATA.WAR (issue #253): campaign games of the humans and of the orcs played
  ///   by a pilot that sends the events of a window (drags, clicks of the two buttons on the map and on the minimap), saved
  ///   at two moments and loaded twice, from the snapshot and playing the history again. The oracle is the replay: the
  ///   state put back must be the same bytes, and the game loaded must go on drawing the same pictures as the game that was
  ///   saved, frame by frame, with the same events. They are ignored without DATA.WAR and the fonts of the remake
  /// </summary>
  [TestFixture]
  [Category('war')]
  TTestWarAppSessionSnapshot = class(TObject)
  strict private
    FData: string;
    FDataSize: Cardinal;
    FPlan: TDictionary<Integer, TArray<TGameHostEvent>>;
    FRaceName: string;
    FBench: TStringList;
    function NewSession(ARace, AMission: Byte): TWarSession;
    procedure MakePlan(ASeed: Cardinal; AFrames: Integer);
    procedure Step(const ASession: TWarSession; AFrame: Integer);
    class function Hash(const ASession: TWarSession): Cardinal; static;
    class function Digest(const AData: TBytes): Cardinal; static;
    procedure PressKey(const ASessions: array of TWarSession; AKey: Integer; var AFrame: Integer);
    class function FirstDifference(const ALeft, ARight: TBytes): Integer; static;
    procedure AssertSameState(const AExpected, AActual: TBytes; const AWhat: string);
    procedure AssertSamePicture(const AExpected, AActual: TWarSession; const AWhat: string);
    procedure WriteBench;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    [TestCase('umani 1', '1,1')]
    [TestCase('umani 2', '1,2')]
    [TestCase('umani 3', '1,3')]
    [TestCase('umani 4', '1,4')]
    [TestCase('orchi 1', '2,1')]
    [TestCase('orchi 2', '2,2')]
    [TestCase('orchi 3', '2,3')]
    [TestCase('orchi 4', '2,4')]
    procedure DovrebbeCaricareDalloSnapshotLoStessoGiocoDelRigioco(ARace, AMission: Integer);
    [Test]
    procedure DovrebbeCaricareDalloSnapshotConIlMenuDellaMappaAperto;
    [Test]
    procedure DovrebbeSalvareSenzaSnapshotFuoriDaUnaMappa;
    [Test]
    procedure DovrebbeVerificareLoSnapshotColRigiocoNellaSessione;
    [Test]
    procedure DovrebbeMisurareIlCaricamentoDiUnaPartitaLunga;
    [Test]
    procedure DovrebbeRicominciareLaMappaDopoUnCaricamentoDalloSnapshot;
    [Test]
    procedure DovrebbeRipristinareInUnGiocoPartitoDalTitolo;
  end;

implementation

uses
  System.Diagnostics, DelphiDoom.War.Intf, DelphiDoom.War.Archive.Intf, DelphiDoom.War.Graphics.Intf,
  DelphiDoom.War.Factory,
  DelphiDoom.War.Campaign.Catalog, DelphiDoom.War.Campaign.PortMissions, DelphiDoom.War.Ui.Factory,
  DelphiDoom.War.Level.Factory, DelphiDoom.War.Map.Factory, DelphiDoom.War.Sound.SeededRandom,
  DelphiDoom.War.MapUi.Launcher, DelphiDoom.War.Ui.Game, DelphiDoom.War.App.UiSessionGame,
  DelphiDoom.Tests.War.RealData, DelphiDoom.Tests.War.UiRig, DelphiDoom.Tests.War.UiFakes;

const
  FRAME_SECONDS: Single = 1 / 60;
  // the two moments a game is saved at, and how long the loaded games go on beside the one that was saved
  FIRST_SAVE = 500;
  SECOND_SAVE = 1500;
  FOLLOW_FRAMES = 300;
  // a long game for the measure (DELPHIDOOM_WAR_SNAPSHOT_FRAMES changes it)
  BENCH_FRAMES = 3600;
  VK_F10_KEY = $79;
  VK_ESCAPE_KEY = $1B;

{ TTestWarAppSessionSnapshot }

procedure TTestWarAppSessionSnapshot.Setup;
var
  LStream: TFileStream;
begin
  FData := TWarRealData.RequireDataWar;
  TWarRealData.RequireFont(0);
  LStream := TFileStream.Create(FData, fmOpenRead or fmShareDenyNone);
  try
    FDataSize := Cardinal(LStream.Size);
  finally
    LStream.Free;
  end;
  FPlan := TDictionary<Integer, TArray<TGameHostEvent>>.Create;
  FBench := TStringList.Create;
end;

procedure TTestWarAppSessionSnapshot.TearDown;
begin
  WriteBench;
  FBench.Free;
  FPlan.Free;
end;

procedure TTestWarAppSessionSnapshot.WriteBench;
var
  LPath: string;
  LWriter: TStreamWriter;
begin
  LPath := GetEnvironmentVariable('DELPHIDOOM_WAR_BENCH_OUT');
  if (LPath = '') or (FBench.Count = 0) then
    Exit;
  LWriter := TStreamWriter.Create(LPath, True);
  try
    LWriter.Write(FBench.Text);
  finally
    LWriter.Free;
  end;
end;

function TTestWarAppSessionSnapshot.NewSession(ARace, AMission: Byte): TWarSession;
var
  LStart: TWarSessionStart;
  LData: string;
begin
  LData := FData;
  LStart := Default(TWarSessionStart);
  LStart.Seed := 1;
  LStart.Race := ARace;
  LStart.Mission := AMission;
  // the game of the program: the rules of missions of the port and an output of the sounds (the slots of the sounds that
  // end are given back), as TWarComposition.MakeUiGame makes it
  Result := TWarSession.Create(
    function(const AStart: TWarSessionStart; const ARequests: IWarSessionRequests): IWarSessionGame
    var
      LCatalog: IWarCatalog;
      LArchive: IWarArchive;
      LGraphics: IWarGraphics;
      LLauncher: TWarMapLauncher;
      LLauncherIntf: IWarMapLauncher;
      LGame: TWarUiGame;
    begin
      LCatalog := TWarFactory.CreateCatalog;
      LArchive := TWarFactory.OpenFile(LData, LCatalog);
      LGraphics := TWarFactory.CreateGraphics(LArchive, LCatalog);
      LLauncher := TWarMapLauncher.Create(TWarLevelFactory.CreateLevelLoader(LArchive, LCatalog), LGraphics,
        TWarMapFactory.CreateUnitCatalog, TWarLevelFactory.CreateObjectives, TWarSeededRandom.Create(AStart.Seed), True);
      LLauncherIntf := LLauncher;
      LLauncher.PortMissions := TWarPortMissions.Create;
      LGame := TWarUiFactory.CreateGame(LArchive, LCatalog, LGraphics, TWarFactory.CreateFontMetrics,
        TWarUiRig.LoadFontImages, TWarCampaigns.Create, TFakeAudio.Create, LLauncherIntf, 320, 200, ARequests);
      Result := TWarUiSessionGame.Create(LGame, AStart, TWarCampaigns.Create, 320, 200);
    end, LStart, FDataSize, nil, nil);
end;

procedure TTestWarAppSessionSnapshot.MakePlan(ASeed: Cardinal; AFrames: Integer);
var
  LState: Cardinal;
  LFrame: Integer;
  LX: Integer;
  LY: Integer;

  function Next(ARange: Integer): Integer;
  begin
    // a generator of the test only: the plan is the same for every game of the same seed
    LState := LState * 1103515245 + 12345;
    Result := Integer((LState shr 16) mod Cardinal(ARange));
  end;

  procedure Add(AFrame: Integer; AKind: TGameHostEventKind; AX, AY: Integer; AButton: TGameHostMouseButton);
  var
    LEvent: TGameHostEvent;
    LEvents: TArray<TGameHostEvent>;
  begin
    LEvent := TGameHostEvent.Make(AKind);
    LEvent.X := AX;
    LEvent.Y := AY;
    LEvent.Button := AButton;
    if not FPlan.TryGetValue(AFrame, LEvents) then
      LEvents := nil;
    FPlan.AddOrSetValue(AFrame, LEvents + [LEvent]);
  end;

  procedure Click(AFrame, AX, AY: Integer; AButton: TGameHostMouseButton);
  begin
    Add(AFrame, hekMouseMotion, AX, AY, hmbNone);
    Add(AFrame, hekMouseDown, AX, AY, AButton);
    Add(AFrame + 2, hekMouseUp, AX, AY, AButton);
  end;

  procedure Drag(AFrame, AX1, AY1, AX2, AY2: Integer);
  begin
    Add(AFrame, hekMouseMotion, AX1, AY1, hmbNone);
    Add(AFrame, hekMouseDown, AX1, AY1, hmbLeft);
    Add(AFrame + 2, hekMouseMotion, AX2, AY2, hmbNone);
    Add(AFrame + 4, hekMouseUp, AX2, AY2, hmbLeft);
  end;

begin
  FPlan.Clear;
  LState := ASeed;
  // every Next() in a variable of its own: Win32 evaluates the arguments of a call from the right, Win64 from the left,
  // and the plan must be the same events on both (the y first, as Win32 did)
  // the mouse in the middle of the map, not at an edge where it would scroll
  Add(0, hekMouseMotion, 190, 100, hmbNone);
  LFrame := 30;
  while LFrame < AFrames do
  begin
    case Next(5) of
      // every unit in the window
      0:
        Drag(LFrame, 74, 14, 310, 186);
      // one thing under the mouse
      1:
        begin
          LY := 20 + Next(160);
          LX := 80 + Next(220);
          Click(LFrame, LX, LY, hmbLeft);
        end;
      // an order on the map: a walk, a tree, a mine, an enemy
      2:
        begin
          LY := 20 + Next(160);
          LX := 80 + Next(220);
          Click(LFrame, LX, LY, hmbRight);
        end;
      // an order on the minimap, then the window there
      3:
        begin
          LY := 7 + Next(62);
          LX := 4 + Next(62);
          Click(LFrame, LX, LY, hmbRight);
          LY := 7 + Next(62);
          LX := 4 + Next(62);
          Click(LFrame + 10, LX, LY, hmbLeft);
        end;
    else
      // the mouse rests on the map
      begin
        LY := 30 + Next(140);
        LX := 100 + Next(180);
        Add(LFrame, hekMouseMotion, LX, LY, hmbNone);
      end;
    end;
    Inc(LFrame, 25 + Next(30));
  end;
end;

procedure TTestWarAppSessionSnapshot.Step(const ASession: TWarSession; AFrame: Integer);
var
  LEvents: TArray<TGameHostEvent>;
  LEvent: TGameHostEvent;
begin
  if FPlan.TryGetValue(AFrame, LEvents) then
    for LEvent in LEvents do
      ASession.Post(LEvent);
  ASession.RunFrame(FRAME_SECONDS);
end;

class function TTestWarAppSessionSnapshot.Hash(const ASession: TWarSession): Cardinal;
var
  LPixels: TArray<Byte>;
  LIndex: Integer;
begin
  LPixels := ASession.Game.Pixels;
  Result := $811C9DC5;
  for LIndex := 0 to High(LPixels) do
    Result := (Result xor LPixels[LIndex]) * 16777619;
end;

class function TTestWarAppSessionSnapshot.FirstDifference(const ALeft, ARight: TBytes): Integer;
begin
  for Result := 0 to Length(ALeft) - 1 do
    if (Result >= Length(ARight)) or (ALeft[Result] <> ARight[Result]) then
      Exit;
  if Length(ALeft) = Length(ARight) then
    Result := -1
  else
    Result := Length(ALeft);
end;

procedure TTestWarAppSessionSnapshot.AssertSameState(const AExpected, AActual: TBytes; const AWhat: string);
var
  LDifference: Integer;
begin
  Assert.IsTrue(Length(AExpected) > 0, AWhat + ': nessuno stato');
  LDifference := FirstDifference(AExpected, AActual);
  Assert.AreEqual<Integer>(-1, LDifference, Format('%s: primo byte diverso %d (dimensioni %d e %d)',
    [AWhat, LDifference, Length(AExpected), Length(AActual)]));
end;

procedure TTestWarAppSessionSnapshot.AssertSamePicture(const AExpected, AActual: TWarSession; const AWhat: string);
var
  LExpected: TArray<Byte>;
  LActual: TArray<Byte>;
  LIndex: Integer;
  LFirst: Integer;
  LCount: Integer;
begin
  LExpected := AExpected.Game.Pixels;
  LActual := AActual.Game.Pixels;
  Assert.AreEqual<Integer>(Length(LExpected), Length(LActual), AWhat);
  LFirst := -1;
  LCount := 0;
  for LIndex := 0 to Length(LExpected) div 4 - 1 do
    if PCardinal(@LExpected[LIndex * 4])^ <> PCardinal(@LActual[LIndex * 4])^ then
    begin
      if LFirst < 0 then
        LFirst := LIndex;
      Inc(LCount);
    end;
  if LCount > 0 then
    Assert.Fail(Format('%s: %d pixel diversi, il primo in (%d, %d): %.8x invece di %.8x', [AWhat, LCount,
      LFirst mod AExpected.Game.Width, LFirst div AExpected.Game.Width, PCardinal(@LActual[LFirst * 4])^,
      PCardinal(@LExpected[LFirst * 4])^]));
end;

procedure TTestWarAppSessionSnapshot.DovrebbeCaricareDalloSnapshotLoStessoGiocoDelRigioco(ARace, AMission: Integer);
var
  LPlayed: TWarSession;
  LFollowers: TObjectList<TWarSession>;
  LReplayed: TWarSession;
  LLoaded: TWarSession;
  LBytes: TBytes;
  LFrame: Integer;
  LSaveFrame: Integer;
  LIndex: Integer;
  LReplayWatch: TStopwatch;
  LSnapshotWatch: TStopwatch;
begin
  if ARace = 1 then
    FRaceName := 'umani'
  else
    FRaceName := 'orchi';
  MakePlan(Cardinal(ARace * 100 + AMission), SECOND_SAVE + FOLLOW_FRAMES);
  LPlayed := NewSession(Byte(ARace), Byte(AMission));
  LFollowers := TObjectList<TWarSession>.Create(True);
  try
    LFrame := 0;
    while LFrame < SECOND_SAVE + FOLLOW_FRAMES do
    begin
      if (LFrame = FIRST_SAVE) or (LFrame = SECOND_SAVE) then
      begin
        LSaveFrame := LFrame;
        LBytes := LPlayed.Save;
        Assert.IsTrue(LPlayed.LastSaveHadSnapshot, Format('snapshot al fotogramma %d', [LSaveFrame]));
        // the oracle: the history played again
        LReplayed := NewSession(Byte(ARace), Byte(AMission));
        try
          LReplayed.UseSnapshots := False;
          LReplayWatch := TStopwatch.StartNew;
          LReplayed.Load(LBytes);
          LReplayWatch.Stop;
          LLoaded := NewSession(Byte(ARace), Byte(AMission));
          LFollowers.Add(LLoaded);
          LSnapshotWatch := TStopwatch.StartNew;
          LLoaded.Load(LBytes);
          LSnapshotWatch.Stop;
          Assert.AreEqual<Integer>(Ord(wlkSnapshot), Ord(LLoaded.LastLoad), 'caricato dallo snapshot: ' +
            LLoaded.LastSnapshotError);
          AssertSameState(LReplayed.Game.CaptureState, LLoaded.Game.CaptureState,
            Format('%s %d, stato dopo lo snapshot contro il rigioco al fotogramma %d', [FRaceName, AMission, LSaveFrame]));
          AssertSameState(LPlayed.Game.CaptureState, LReplayed.Game.CaptureState,
            Format('%s %d, stato del rigioco contro il gioco salvato al fotogramma %d', [FRaceName, AMission, LSaveFrame]));
          Assert.AreEqual<Cardinal>(Hash(LPlayed), Hash(LLoaded), Format('%s %d, la pittura del fotogramma %d',
            [FRaceName, AMission, LSaveFrame]));
          FBench.Add(Format('%s %d fotogramma %d: rigioco %.1f ms, snapshot %.1f ms, %d byte di snapshot, impronta %u',
            [FRaceName, AMission, LSaveFrame, LReplayWatch.Elapsed.TotalMilliseconds,
            LSnapshotWatch.Elapsed.TotalMilliseconds, Length(LPlayed.Game.CaptureState),
            Digest(LPlayed.Game.CaptureState)], TFormatSettings.Invariant));
        finally
          LReplayed.Free;
        end;
      end;
      Step(LPlayed, LFrame);
      for LIndex := 0 to LFollowers.Count - 1 do
      begin
        Step(LFollowers[LIndex], LFrame);
        Assert.AreEqual<Cardinal>(Hash(LPlayed), Hash(LFollowers[LIndex]),
          Format('%s %d, pittura del fotogramma %d del gioco caricato dallo snapshot %d', [FRaceName, AMission, LFrame,
          LIndex]));
      end;
      Inc(LFrame);
      // a loaded game goes beside the saved one for FOLLOW_FRAMES, then its whole state is compared
      for LIndex := LFollowers.Count - 1 downto 0 do
        if LFollowers[LIndex].FrameCount = LPlayed.FrameCount then
          if ((LIndex = 0) and (LFrame = FIRST_SAVE + FOLLOW_FRAMES)) or (LFrame = SECOND_SAVE + FOLLOW_FRAMES) then
            AssertSameState(LPlayed.Game.CaptureState, LFollowers[LIndex].Game.CaptureState,
              Format('%s %d, stato %d fotogrammi dopo il caricamento %d', [FRaceName, AMission, FOLLOW_FRAMES, LIndex]));
      if LFrame = FIRST_SAVE + FOLLOW_FRAMES then
        LFollowers.Delete(0);
    end;
  finally
    LFollowers.Free;
    LPlayed.Free;
  end;
end;

procedure TTestWarAppSessionSnapshot.DovrebbeCaricareDalloSnapshotConIlMenuDellaMappaAperto;
var
  LPlayed: TWarSession;
  LLoaded: TWarSession;
  LReplayed: TWarSession;
  LBytes: TBytes;
  LFrame: Integer;

  procedure Press(const ASession: TWarSession; AKey: Integer; ADown: Boolean);
  var
    LEvent: TGameHostEvent;
  begin
    if ADown then
      LEvent := TGameHostEvent.Make(hekKeyDown)
    else
      LEvent := TGameHostEvent.Make(hekKeyUp);
    LEvent.VirtualKey := AKey;
    ASession.Post(LEvent);
  end;

begin
  // no click of the plan while the menu is open: a button of the menu would end the map
  MakePlan(7, 390);
  LPlayed := NewSession(2, 2);
  try
    for LFrame := 0 to 399 do
      Step(LPlayed, LFrame);
    // the menu of the map opens (F10): the game time goes on, the model does not
    Press(LPlayed, VK_F10_KEY, True);
    Step(LPlayed, 400);
    Press(LPlayed, VK_F10_KEY, False);
    Step(LPlayed, 401);
    // a frame with no event: the picture of the frame saved has no button that has just been pressed or let go (the
    // input of that frame is over, a game loaded from the snapshot draws it again without it)
    Step(LPlayed, 402);
    LBytes := LPlayed.Save;
    Assert.IsTrue(LPlayed.LastSaveHadSnapshot);
    LLoaded := NewSession(2, 2);
    LReplayed := NewSession(2, 2);
    try
      LReplayed.UseSnapshots := False;
      LReplayed.Load(LBytes);
      LLoaded.Load(LBytes);
      Assert.AreEqual<Integer>(Ord(wlkSnapshot), Ord(LLoaded.LastLoad), LLoaded.LastSnapshotError);
      AssertSameState(LReplayed.Game.CaptureState, LLoaded.Game.CaptureState, 'con il menu aperto');
      AssertSamePicture(LPlayed, LLoaded, 'la pittura del menu');
      // the menu closes (Escape) and the games go on alike
      Press(LPlayed, VK_ESCAPE_KEY, True);
      Press(LLoaded, VK_ESCAPE_KEY, True);
      Step(LPlayed, 403);
      Step(LLoaded, 403);
      Press(LPlayed, VK_ESCAPE_KEY, False);
      Press(LLoaded, VK_ESCAPE_KEY, False);
      for LFrame := 404 to 599 do
      begin
        Step(LPlayed, LFrame);
        Step(LLoaded, LFrame);
        Assert.AreEqual<Cardinal>(Hash(LPlayed), Hash(LLoaded), Format('pittura del fotogramma %d', [LFrame]));
      end;
      AssertSameState(LPlayed.Game.CaptureState, LLoaded.Game.CaptureState, 'dopo la chiusura del menu');
    finally
      LReplayed.Free;
      LLoaded.Free;
    end;
  finally
    LPlayed.Free;
  end;
end;

procedure TTestWarAppSessionSnapshot.DovrebbeSalvareSenzaSnapshotFuoriDaUnaMappa;
var
  LPlayed: TWarSession;
  LLoaded: TWarSession;
  LFrame: Integer;
begin
  MakePlan(3, 100);
  // from the title: the logo of the Blizzard, then the menu
  LPlayed := NewSession(0, 0);
  try
    for LFrame := 0 to 99 do
      Step(LPlayed, LFrame);
    LLoaded := NewSession(0, 0);
    try
      LLoaded.Load(LPlayed.Save);
      Assert.IsFalse(LPlayed.LastSaveHadSnapshot, 'nessuno snapshot fuori da una mappa');
      Assert.AreEqual<Integer>(Ord(wlkReplay), Ord(LLoaded.LastLoad));
      Assert.AreEqual<Cardinal>(Hash(LPlayed), Hash(LLoaded));
    finally
      LLoaded.Free;
    end;
  finally
    LPlayed.Free;
  end;
end;

procedure TTestWarAppSessionSnapshot.DovrebbeVerificareLoSnapshotColRigiocoNellaSessione;
var
  LPlayed: TWarSession;
  LLoaded: TWarSession;
  LFrame: Integer;
begin
  MakePlan(11, 300);
  LPlayed := NewSession(1, 3);
  try
    for LFrame := 0 to 299 do
      Step(LPlayed, LFrame);
    LLoaded := NewSession(1, 3);
    try
      LLoaded.VerifyLoad := True;
      LLoaded.Load(LPlayed.Save);
      Assert.AreEqual<Integer>(Ord(wlcSame), Ord(LLoaded.LastCheck));
      Assert.AreEqual<Integer>(Ord(wlkSnapshot), Ord(LLoaded.LastLoad));
    finally
      LLoaded.Free;
    end;
  finally
    LPlayed.Free;
  end;
end;

procedure TTestWarAppSessionSnapshot.DovrebbeMisurareIlCaricamentoDiUnaPartitaLunga;
var
  LPlayed: TWarSession;
  LReplayed: TWarSession;
  LLoaded: TWarSession;
  LBytes: TBytes;
  LFrames: Integer;
  LFrame: Integer;
  LReplayWatch: TStopwatch;
  LSnapshotWatch: TStopwatch;
begin
  LFrames := StrToIntDef(GetEnvironmentVariable('DELPHIDOOM_WAR_SNAPSHOT_FRAMES'), BENCH_FRAMES);
  MakePlan(5, LFrames + FOLLOW_FRAMES);
  LPlayed := NewSession(2, 3);
  try
    for LFrame := 0 to LFrames - 1 do
      Step(LPlayed, LFrame);
    LBytes := LPlayed.Save;
    LReplayed := NewSession(2, 3);
    LLoaded := NewSession(2, 3);
    try
      LReplayed.UseSnapshots := False;
      LReplayWatch := TStopwatch.StartNew;
      LReplayed.Load(LBytes);
      LReplayWatch.Stop;
      LSnapshotWatch := TStopwatch.StartNew;
      LLoaded.Load(LBytes);
      LSnapshotWatch.Stop;
      Assert.AreEqual<Integer>(Ord(wlkSnapshot), Ord(LLoaded.LastLoad), LLoaded.LastSnapshotError);
      AssertSameState(LReplayed.Game.CaptureState, LLoaded.Game.CaptureState, 'partita lunga');
      FBench.Add(Format('partita lunga orchi 3, %d fotogrammi, file di %d byte: rigioco %.1f ms, snapshot %.1f ms, impronta %u',
        [LFrames, Length(LBytes), LReplayWatch.Elapsed.TotalMilliseconds, LSnapshotWatch.Elapsed.TotalMilliseconds,
        Digest(LLoaded.Game.CaptureState)],
        TFormatSettings.Invariant));
      Assert.IsTrue(LSnapshotWatch.Elapsed.TotalMilliseconds < LReplayWatch.Elapsed.TotalMilliseconds,
        'lo snapshot si carica prima del rigioco');
      // the long game goes on alike: the trees felled, the buildings of the computer, the ruins are in the state
      for LFrame := LFrames to LFrames + FOLLOW_FRAMES - 1 do
      begin
        Step(LPlayed, LFrame);
        Step(LLoaded, LFrame);
        Assert.AreEqual<Cardinal>(Hash(LPlayed), Hash(LLoaded), Format('pittura del fotogramma %d', [LFrame]));
      end;
      AssertSameState(LPlayed.Game.CaptureState, LLoaded.Game.CaptureState, 'partita lunga, dopo il caricamento');
    finally
      LLoaded.Free;
      LReplayed.Free;
    end;
  finally
    LPlayed.Free;
  end;
end;

class function TTestWarAppSessionSnapshot.Digest(const AData: TBytes): Cardinal;
var
  LIndex: Integer;
begin
  Result := $811C9DC5;
  for LIndex := 0 to High(AData) do
    Result := (Result xor AData[LIndex]) * 16777619;
end;

procedure TTestWarAppSessionSnapshot.PressKey(const ASessions: array of TWarSession; AKey: Integer; var AFrame: Integer);
var
  LSession: TWarSession;
  LEvent: TGameHostEvent;
begin
  // the key goes down in a frame and up in the next one, on every session alike
  for LSession in ASessions do
  begin
    LEvent := TGameHostEvent.Make(hekKeyDown);
    LEvent.VirtualKey := AKey;
    LSession.Post(LEvent);
    Step(LSession, AFrame);
  end;
  Inc(AFrame);
  for LSession in ASessions do
  begin
    LEvent := TGameHostEvent.Make(hekKeyUp);
    LEvent.VirtualKey := AKey;
    LSession.Post(LEvent);
    Step(LSession, AFrame);
  end;
  Inc(AFrame);
end;

procedure TTestWarAppSessionSnapshot.DovrebbeRicominciareLaMappaDopoUnCaricamentoDalloSnapshot;
var
  LPlayed: TWarSession;
  LLoaded: TWarSession;
  LFrame: Integer;
  LLast: Integer;
begin
  // the restart makes a new map from the setup of the scene: the level of the game saved and the one just read must give
  // the same map
  MakePlan(13, 600);
  LPlayed := NewSession(1, 2);
  try
    for LFrame := 0 to 599 do
      Step(LPlayed, LFrame);
    LLoaded := NewSession(1, 2);
    try
      LLoaded.Load(LPlayed.Save);
      Assert.AreEqual<Integer>(Ord(wlkSnapshot), Ord(LLoaded.LastLoad), LLoaded.LastSnapshotError);
      LFrame := 600;
      // F10, Restart scenario (R), Restart (R)
      PressKey([LPlayed, LLoaded], VK_F10_KEY, LFrame);
      PressKey([LPlayed, LLoaded], Ord('R'), LFrame);
      PressKey([LPlayed, LLoaded], Ord('R'), LFrame);
      LLast := LFrame + 240;
      while LFrame < LLast do
      begin
        Step(LPlayed, LFrame);
        Step(LLoaded, LFrame);
        Assert.AreEqual<Cardinal>(Hash(LPlayed), Hash(LLoaded), Format('pittura del fotogramma %d', [LFrame]));
        Inc(LFrame);
      end;
      AssertSameState(LPlayed.Game.CaptureState, LLoaded.Game.CaptureState, 'dopo aver ricominciato la mappa');
    finally
      LLoaded.Free;
    end;
  finally
    LPlayed.Free;
  end;
end;

procedure TTestWarAppSessionSnapshot.DovrebbeRipristinareInUnGiocoPartitoDalTitolo;
var
  LPlayed: TWarSession;
  LTitle: TWarSession;
  LState: TBytes;
  LFrame: Integer;
begin
  // the window starts from the title: the map saved (here the third of the humans) is not the one the game was going to
  // start, which is the logo of the Blizzard waiting to enter
  MakePlan(17, 700);
  LPlayed := NewSession(1, 3);
  try
    for LFrame := 0 to 399 do
      Step(LPlayed, LFrame);
    LState := LPlayed.Game.CaptureState;
    LTitle := NewSession(0, 0);
    try
      LTitle.Game.RestoreState(LState);
      AssertSameState(LState, LTitle.Game.CaptureState, 'subito dopo il ripristino');
      Assert.AreEqual<Cardinal>(Hash(LPlayed), Hash(LTitle), 'la pittura del fotogramma salvato');
      for LFrame := 400 to 699 do
      begin
        Step(LPlayed, LFrame);
        Step(LTitle, LFrame);
        Assert.AreEqual<Cardinal>(Hash(LPlayed), Hash(LTitle), Format('pittura del fotogramma %d', [LFrame]));
      end;
      AssertSameState(LPlayed.Game.CaptureState, LTitle.Game.CaptureState, '300 fotogrammi dopo');
    finally
      LTitle.Free;
    end;
  finally
    LPlayed.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestWarAppSessionSnapshot);

end.
