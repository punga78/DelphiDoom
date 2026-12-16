{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - the snapshot section of a saved game }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.SaveSnapshot;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Classes, System.Diagnostics, System.IOUtils, DUnitX.TestFramework, DelphiDoom.War.Sound.Intf,
  DelphiDoom.War.Model.Types, DelphiDoom.War.Model.Snapshot, DelphiDoom.War.Model.Commands.Construction,
  DelphiDoom.War.Save.Types, DelphiDoom.Tests.War.ModelRig;

type
  /// <summary>
  ///   A battle with trainings that change the gold and the lumber is played on a model; at some tics its state is
  ///   taken, written in a saved game, read back and put into a world made again with another generator of random
  ///   numbers (loading without playing the frames again). The state after loading must be the state after playing the
  ///   same tics, and both must go on in the same way. Also: the bytes of the snapshot are the same at 32 and 64 bit
  ///   (sizes of the records and a digest of a whole snapshot, held to the same numbers by both builds), the file holds
  ///   it, and what is damaged is refused
  /// </summary>
  [TestFixture]
  [Category('war')]
  TTestWarSaveSnapshot = class(TObject)
  strict private
    FPlayedRandom: IWarRandom;
    FLoadedRandom: IWarRandom;
    FPlayed: TModelRig;
    FPlayedCommands: TWarConstructionCommands;
    FPlayedSnapshot: TWarModelSnapshot;
    FLoaded: TModelRig;
    FLoadedCommands: TWarConstructionCommands;
    FLoadedSnapshot: TWarModelSnapshot;
    FBarracks: Integer;
    FSecondBarracks: Integer;
    procedure FreeLoaded;
    procedure SetUpScenario(const ARig: TModelRig; const ACommands: TWarConstructionCommands);
    procedure GiveOrders(const ARig: TModelRig; const ACommands: TWarConstructionCommands; ATic: Integer);
    procedure PlayTics(const ARig: TModelRig; const ACommands: TWarConstructionCommands; AFrom, ATo: Integer);
    function CaptureAt(ATic: Integer): TBytes;
    function SaveAndRead(const ASnapshot: TBytes): TWarSaveContent;
    procedure LoadInto(const ASnapshot: TBytes);
    function Dump(const ARig: TModelRig; ATic: Integer): string;
    procedure AssertSameGame(ATic: Integer);
    function Digest(const ABytes: TBytes): Cardinal;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeAvereRecordDellaStessaDimensioneA32E64Bit;
    [Test]
    procedure DovrebbeAvereRecordDegliStatiDellaStessaDimensioneA32E64Bit;
    [Test]
    procedure DovrebbeDareLaStessaImprontaDelloSnapshotA32E64Bit;
    [Test]
    procedure DovrebbeCaricareLoStessoStatoDelRigioco;
    [Test]
    procedure DovrebbeAndareAvantiDopoIlCaricamentoComeDopoIlRigioco;
    [Test]
    procedure DovrebbeCambiareLeRisorseDuranteLaPartita;
    [Test]
    procedure DovrebbeTenereLoSnapshotNelFileEDarloComeLoHaAvuto;
    [Test]
    procedure DovrebbeScrivereUnFileSenzaSnapshotSeNonCeNe;
    [Test]
    procedure DovrebbeRifiutareUnFileConLaVersioneDelFormatoDiPrima;
    [Test]
    procedure DovrebbeRifiutareUnaDimensioneDelloSnapshotImpossibile;
    [Test]
    procedure DovrebbeRifiutareUnoSnapshotTroncatoOCambiato;
    [Test]
    procedure DovrebbeMisurareIlCaricamentoDelloSnapshotControIlRigioco;
  end;

implementation

uses
  DelphiDoom.War.Types, DelphiDoom.War.Level.Types, DelphiDoom.War.Map.Types, DelphiDoom.War.Model.EntityRecord, DelphiDoom.War.Model.Math,
  DelphiDoom.War.Model.UnitGeometry, DelphiDoom.War.Model.State.Types, DelphiDoom.War.Sound.SeededRandom,
  DelphiDoom.War.Save.Writer, DelphiDoom.War.Save.Reader, DelphiDoom.War.Save.Checksum, DelphiDoom.Tests.War.ModelDump;

const
  // a quarter of a second a tic: the training of a footman (48 s) ends after about 200 tics
  TIC_SECONDS: Single = 0.25;
  DATA_SIZE = 4242;
  CHECKPOINTS: array[0..2] of Integer = (20, 150, 400);
  TICS_AFTER = 100;

{ TTestWarSaveSnapshot }

procedure TTestWarSaveSnapshot.Setup;
begin
  FPlayedRandom := TWarSeededRandom.Create(7);
  FPlayed := TModelRig.Create(FPlayedRandom);
  FPlayedCommands := TWarConstructionCommands.Create(FPlayed.World.Context, FPlayed.World.Machine,
    FPlayed.World.Economy);
  FPlayedSnapshot := TWarModelSnapshot.Create(FPlayed.World, FPlayed.Grid, FPlayedRandom as IWarRandomState);
  SetUpScenario(FPlayed, FPlayedCommands);
end;

procedure TTestWarSaveSnapshot.TearDown;
begin
  FreeLoaded;
  FreeAndNil(FPlayedSnapshot);
  FreeAndNil(FPlayedCommands);
  FreeAndNil(FPlayed);
end;

procedure TTestWarSaveSnapshot.FreeLoaded;
begin
  FreeAndNil(FLoadedSnapshot);
  FreeAndNil(FLoadedCommands);
  FreeAndNil(FLoaded);
end;

// two fights, a march, a farm for the food and two barracks that train one after the other
procedure TTestWarSaveSnapshot.SetUpScenario(const ARig: TModelRig; const ACommands: TWarConstructionCommands);
var
  LFootman: Integer;
  LGrunt: Integer;
  LState: PWarStateAttack;
  LIndex: Integer;
  LWalker: Integer;
begin
  for LIndex := 0 to 1 do
  begin
    LFootman := ARig.AddDude(WAR_UNIT_FOOTMAN, 10 + LIndex * 8, 20, 0);
    LGrunt := ARig.AddDude(WAR_UNIT_GRUNT, 11 + LIndex * 8, 20, 1);
    LState := ARig.World.Machine.CreateAttack(LFootman, ARig.Entity(LGrunt)^.Id,
      TWarUnitGeometry.CenterPosition(ARig.Entity(LGrunt)));
    ARig.World.Machine.ResetState(LFootman, PWarStateBase(LState), WAR_CAUSE_PLAYER_ORDER);
    LState := ARig.World.Machine.CreateAttack(LGrunt, ARig.Entity(LFootman)^.Id,
      TWarUnitGeometry.CenterPosition(ARig.Entity(LFootman)));
    ARig.World.Machine.ResetState(LGrunt, PWarStateBase(LState), WAR_CAUSE_PLAYER_ORDER);
  end;
  LWalker := ARig.AddDude(WAR_UNIT_PEASANT, 20, 30, 0);
  ARig.Move(LWalker, [TWarModelMath.Vec(20 * 16, 30 * 16), TWarModelMath.Vec(40 * 16, 34 * 16)]);
  ARig.AddBuilding(WAR_UNIT_FARM_HUMANS, 30, 40, 0);
  ARig.AddBuilding(WAR_UNIT_FARM_HUMANS, 33, 40, 0);
  FBarracks := ARig.AddBuilding(WAR_UNIT_BARRACKS_HUMANS, 10, 10, 0);
  FSecondBarracks := ARig.AddBuilding(WAR_UNIT_BARRACKS_HUMANS, 20, 10, 0);
end;

// the orders of the scenario, given before the tic: the first charges the gold at once, the second thirty tics later
procedure TTestWarSaveSnapshot.GiveOrders(const ARig: TModelRig; const ACommands: TWarConstructionCommands;
  ATic: Integer);
begin
  if ATic = 1 then
    ACommands.OrderTrain(FBarracks, WAR_UNIT_FOOTMAN)
  else if ATic = 30 then
    ACommands.OrderTrain(FSecondBarracks, WAR_UNIT_ARCHER);
end;

procedure TTestWarSaveSnapshot.PlayTics(const ARig: TModelRig; const ACommands: TWarConstructionCommands;
  AFrom, ATo: Integer);
var
  LTic: Integer;
begin
  for LTic := AFrom to ATo do
  begin
    GiveOrders(ARig, ACommands, LTic);
    ARig.World.AdvanceClock(TIC_SECONDS);
    ARig.World.Update;
    ARig.World.UpdateAfterStates;
  end;
end;

// the replay: the scenario from its start to the tic, and the state of the world then
function TTestWarSaveSnapshot.CaptureAt(ATic: Integer): TBytes;
begin
  PlayTics(FPlayed, FPlayedCommands, 1, ATic);
  Result := FPlayedSnapshot.Capture;
end;

function TTestWarSaveSnapshot.SaveAndRead(const ASnapshot: TBytes): TWarSaveContent;
var
  LContent: TWarSaveContent;
begin
  LContent := Default(TWarSaveContent);
  LContent.Seed := 7;
  LContent.DataSize := DATA_SIZE;
  LContent.Snapshot := ASnapshot;
  Result := TWarSaveReader.Read(TWarSaveWriter.Write(LContent), DATA_SIZE);
end;

// a world made again, with another seed, that the snapshot fills
procedure TTestWarSaveSnapshot.LoadInto(const ASnapshot: TBytes);
begin
  FreeLoaded;
  FLoadedRandom := TWarSeededRandom.Create(99);
  FLoaded := TModelRig.Create(FLoadedRandom);
  FLoadedCommands := TWarConstructionCommands.Create(FLoaded.World.Context, FLoaded.World.Machine,
    FLoaded.World.Economy);
  FLoadedSnapshot := TWarModelSnapshot.Create(FLoaded.World, FLoaded.Grid, FLoadedRandom as IWarRandomState);
  FLoadedSnapshot.Restore(ASnapshot);
end;

function TTestWarSaveSnapshot.Dump(const ARig: TModelRig; ATic: Integer): string;
begin
  // the observer is not state of the model: the one of the played world for both
  Result := TModelDump.Dump(ARig.World, ARig.Grid, FPlayed.Observer, ATic, 0, True);
end;

procedure TTestWarSaveSnapshot.AssertSameGame(ATic: Integer);
var
  LPlayer: Integer;
begin
  Assert.AreEqual(Dump(FPlayed, ATic), Dump(FLoaded, ATic), Format('stato al tic %d', [ATic]));
  for LPlayer := 0 to WAR_MAX_PLAYERS_COUNT - 1 do
  begin
    Assert.AreEqual<Integer>(FPlayed.World.Context.Players[LPlayer]^.Gold,
      FLoaded.World.Context.Players[LPlayer]^.Gold, Format('oro del giocatore %d al tic %d', [LPlayer, ATic]));
    Assert.AreEqual<Integer>(FPlayed.World.Context.Players[LPlayer]^.Wood,
      FLoaded.World.Context.Players[LPlayer]^.Wood, Format('legna del giocatore %d al tic %d', [LPlayer, ATic]));
  end;
end;

// FNV-1a 32 bit; the arithmetic wraps on purpose
function TTestWarSaveSnapshot.Digest(const ABytes: TBytes): Cardinal;
var
  LIndex: Integer;
begin
  Result := $811C9DC5;
  for LIndex := 0 to High(ABytes) do
    Result := (Result xor ABytes[LIndex]) * 16777619;
end;

procedure TTestWarSaveSnapshot.DovrebbeAvereRecordDellaStessaDimensioneA32E64Bit;
begin
  // the same numbers in the Win32 and the Win64 run of this test
  Assert.AreEqual<Integer>(50, SizeOf(TWarEntityHeaderRecord), 'testata dell''entita''');
  Assert.AreEqual<Integer>(336, SizeOf(TWarUnitComponent), 'componente unita''');
  Assert.AreEqual<Integer>(120, SizeOf(TWarStateMachineComponent), 'macchina a stati');
  Assert.AreEqual<Integer>(36, SizeOf(TWarProjectileComponent), 'proiettile');
  Assert.AreEqual<Integer>(32, SizeOf(TWarAnimation), 'animazione');
  Assert.AreEqual<Integer>(56, SizeOf(TWarPlayerInfo), 'giocatore');
  Assert.AreEqual<Integer>(24, SizeOf(TWarGameClock), 'orologio');
end;

procedure TTestWarSaveSnapshot.DovrebbeAvereRecordDegliStatiDellaStessaDimensioneA32E64Bit;
begin
  // the storage of the states writes each state as its record: idle, move, patrol, follow, attack, gold, mining, wood,
  // chopping, deliver, death, collapse, train, upgrade, build, repair, repairing, cast, wait
  Assert.AreEqual('32 616 552 48 40 32 32 40 40 40 24 24 56 48 48 32 32 40 32', Format('%d %d %d %d %d %d %d %d %d %d %d %d %d %d %d %d %d %d %d', [SizeOf(TWarStateIdle),
    SizeOf(TWarStateMove), SizeOf(TWarStatePatrol), SizeOf(TWarStateFollow), SizeOf(TWarStateAttack),
    SizeOf(TWarStateGold), SizeOf(TWarStateMining), SizeOf(TWarStateWood), SizeOf(TWarStateChopping),
    SizeOf(TWarStateDeliver), SizeOf(TWarStateDeath), SizeOf(TWarStateCollapse), SizeOf(TWarStateTrain),
    SizeOf(TWarStateUpgrade), SizeOf(TWarStateBuild), SizeOf(TWarStateRepair), SizeOf(TWarStateRepairing),
    SizeOf(TWarStateCast), SizeOf(TWarStateWait)]));
end;
procedure TTestWarSaveSnapshot.DovrebbeDareLaStessaImprontaDelloSnapshotA32E64Bit;
var
  LSnapshot: TBytes;
begin
  LSnapshot := CaptureAt(150);
  Assert.AreEqual<Integer>(106993, Length(LSnapshot), 'dimensione dello snapshot');
  Assert.AreEqual<Cardinal>(366898723, Digest(LSnapshot), 'impronta dello snapshot');
  Assert.AreEqual<Cardinal>(366898723, Digest(LSnapshot), 'impronta dello snapshot');
end;

procedure TTestWarSaveSnapshot.DovrebbeCaricareLoStessoStatoDelRigioco;
var
  LIndex: Integer;
  LLast: Integer;
begin
  LLast := 0;
  for LIndex := 0 to High(CHECKPOINTS) do
  begin
    PlayTics(FPlayed, FPlayedCommands, LLast + 1, CHECKPOINTS[LIndex]);
    LLast := CHECKPOINTS[LIndex];
    LoadInto(SaveAndRead(FPlayedSnapshot.Capture).Snapshot);
    AssertSameGame(LLast);
  end;
end;

procedure TTestWarSaveSnapshot.DovrebbeAndareAvantiDopoIlCaricamentoComeDopoIlRigioco;
var
  LIndex: Integer;
  LLast: Integer;
  LTic: Integer;
begin
  LLast := 0;
  for LIndex := 0 to High(CHECKPOINTS) do
  begin
    PlayTics(FPlayed, FPlayedCommands, LLast + 1, CHECKPOINTS[LIndex]);
    LLast := CHECKPOINTS[LIndex];
    // the one that goes on is a copy of the replay at this tic: it is made again to be the same after the loop
    LoadInto(SaveAndRead(FPlayedSnapshot.Capture).Snapshot);
    for LTic := LLast + 1 to LLast + TICS_AFTER do
    begin
      PlayTics(FPlayed, FPlayedCommands, LTic, LTic);
      PlayTics(FLoaded, FLoadedCommands, LTic, LTic);
      AssertSameGame(LTic);
    end;
    LLast := LLast + TICS_AFTER;
  end;
end;

procedure TTestWarSaveSnapshot.DovrebbeCambiareLeRisorseDuranteLaPartita;
var
  LGold: Integer;
begin
  LGold := FPlayed.World.Context.Players[0]^.Gold;
  PlayTics(FPlayed, FPlayedCommands, 1, 2);
  Assert.IsTrue(FPlayed.World.Context.Players[0]^.Gold < LGold, 'il primo addestramento costa oro');
  LGold := FPlayed.World.Context.Players[0]^.Gold;
  PlayTics(FPlayed, FPlayedCommands, 3, 40);
  Assert.IsTrue(FPlayed.World.Context.Players[0]^.Gold < LGold, 'il secondo addestramento costa oro');
end;

procedure TTestWarSaveSnapshot.DovrebbeTenereLoSnapshotNelFileEDarloComeLoHaAvuto;
var
  LSnapshot: TBytes;
  LRead: TWarSaveContent;
  LIndex: Integer;
begin
  LSnapshot := CaptureAt(60);
  LRead := SaveAndRead(LSnapshot);
  Assert.AreEqual<Integer>(Length(LSnapshot), Length(LRead.Snapshot), 'lunghezza');
  for LIndex := 0 to High(LSnapshot) do
    if LSnapshot[LIndex] <> LRead.Snapshot[LIndex] then
      Assert.Fail(Format('primo byte diverso alla posizione %d', [LIndex]));
end;

procedure TTestWarSaveSnapshot.DovrebbeScrivereUnFileSenzaSnapshotSeNonCeNe;
var
  LContent: TWarSaveContent;
  LBytes: TBytes;
  LHeader: TWarSaveHeader;
begin
  LContent := Default(TWarSaveContent);
  LContent.DataSize := DATA_SIZE;
  LBytes := TWarSaveWriter.Write(LContent);
  Move(LBytes[0], LHeader, SizeOf(LHeader));
  Assert.AreEqual<Integer>(0, LHeader.Flags and WAR_SAVE_FLAG_SNAPSHOT, 'bit dello snapshot');
  Assert.AreEqual<Integer>(0, Length(TWarSaveReader.Read(LBytes, DATA_SIZE).Snapshot), 'snapshot riletto');
end;

procedure TTestWarSaveSnapshot.DovrebbeRifiutareUnFileConLaVersioneDelFormatoDiPrima;
var
  LContent: TWarSaveContent;
  LBytes: TBytes;
  LHeader: TWarSaveHeader;
  LChecksum: Cardinal;
begin
  LContent := Default(TWarSaveContent);
  LContent.DataSize := DATA_SIZE;
  LBytes := TWarSaveWriter.Write(LContent);
  Move(LBytes[0], LHeader, SizeOf(LHeader));
  // a file of the format 1 with the rules 5, as the program wrote them before: the format is what is asked first
  LHeader.FormatVersion := 1;
  LHeader.ModelVersion := 5;
  Move(LHeader, LBytes[0], SizeOf(LHeader));
  LChecksum := TWarSaveChecksum.Compute(LBytes, Length(LBytes) - SizeOf(Cardinal));
  Move(LChecksum, LBytes[Length(LBytes) - SizeOf(LChecksum)], SizeOf(LChecksum));
  Assert.WillRaise(
    procedure
    begin
      TWarSaveReader.Read(LBytes, DATA_SIZE);
    end, EWarSaveException);
end;

procedure TTestWarSaveSnapshot.DovrebbeRifiutareUnaDimensioneDelloSnapshotImpossibile;
var
  LContent: TWarSaveContent;
  LBytes: TBytes;
  LSize: Cardinal;
  LChecksum: Cardinal;
  LAt: Integer;
begin
  LContent := Default(TWarSaveContent);
  LContent.DataSize := DATA_SIZE;
  SetLength(LContent.Snapshot, 16);
  LBytes := TWarSaveWriter.Write(LContent);
  // no frames: the size follows the header
  LAt := SizeOf(TWarSaveHeader);
  LSize := 1000;
  Move(LSize, LBytes[LAt], SizeOf(LSize));
  LChecksum := TWarSaveChecksum.Compute(LBytes, Length(LBytes) - SizeOf(Cardinal));
  Move(LChecksum, LBytes[Length(LBytes) - SizeOf(LChecksum)], SizeOf(LChecksum));
  Assert.WillRaise(
    procedure
    begin
      TWarSaveReader.Read(LBytes, DATA_SIZE);
    end, EWarSaveException);
end;

procedure TTestWarSaveSnapshot.DovrebbeRifiutareUnoSnapshotTroncatoOCambiato;
var
  LSnapshot: TBytes;
  LBad: TBytes;
begin
  LSnapshot := CaptureAt(40);
  LoadInto(LSnapshot);
  FreeLoaded;
  // cut short
  LBad := Copy(LSnapshot, 0, Length(LSnapshot) - 10);
  Assert.WillRaise(
    procedure
    begin
      LoadInto(LBad);
    end, EWarException);
  // another signature
  LBad := Copy(LSnapshot, 0, Length(LSnapshot));
  LBad[0] := LBad[0] xor $FF;
  Assert.WillRaise(
    procedure
    begin
      LoadInto(LBad);
    end, EWarException);
end;

procedure TTestWarSaveSnapshot.DovrebbeMisurareIlCaricamentoDelloSnapshotControIlRigioco;
var
  LWatch: TStopwatch;
  LReplayMicroseconds: Int64;
  LLoadMicroseconds: Int64;
  LReport: string;
  LReportFile: string;
  LSnapshot: TBytes;
begin
  LWatch := TStopwatch.StartNew;
  PlayTics(FPlayed, FPlayedCommands, 1, 600);
  LReplayMicroseconds := LWatch.ElapsedTicks * 1000000 div TStopwatch.Frequency;
  LSnapshot := FPlayedSnapshot.Capture;
  LWatch := TStopwatch.StartNew;
  LoadInto(SaveAndRead(LSnapshot).Snapshot);
  LLoadMicroseconds := LWatch.ElapsedTicks * 1000000 div TStopwatch.Frequency;
  LReport := Format('snapshot: %d byte, rigioco di 600 tic %d us, caricamento (con riscrittura e rilettura del file ' +
    'e creazione del mondo) %d us', [Length(LSnapshot), LReplayMicroseconds, LLoadMicroseconds]);
  // DELPHIDOOM_WAR_BENCH_OUT = the file that gets the numbers
  LReportFile := GetEnvironmentVariable('DELPHIDOOM_WAR_BENCH_OUT');
  if LReportFile <> '' then
    TFile.AppendAllText(LReportFile, LReport + sLineBreak);
  TDUnitX.CurrentRunner.Log(TLogLevel.Information, LReport);
  AssertSameGame(600);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestWarSaveSnapshot);

end.
