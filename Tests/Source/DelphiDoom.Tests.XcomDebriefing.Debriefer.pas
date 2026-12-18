{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom debriefing library - TXcomMissionDebriefer }
{  (the end of a battle in the game), on the real resources of TFTD and the    }
{  saved games of Tests\Data\XcomDebriefing                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomDebriefing.Debriefer;

interface

uses
  System.SysUtils, System.Classes, System.IOUtils, System.ZLib, DUnitX.TestFramework, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.Shared.Skip, DelphiDoom.XcomEngine.State, DelphiDoom.XcomEngine.Widget,
  DelphiDoom.XcomEngine.Resources.Intf, DelphiDoom.XcomEngine.Music.Intf, DelphiDoom.XcomMod.Ruleset,
  DelphiDoom.XcomUi.TextButton, DelphiDoom.XcomBattle.SavedBattleGame, DelphiDoom.XcomDebriefing.Types, DelphiDoom.XcomDebriefing.DebriefingState,
  DelphiDoom.Tests.XcomEngine.World;

type
  /// <summary>IXcomMusicPlayer that writes down the music it is asked for</summary>
  TFakeDebriefMusic = class(TInterfacedObject, IXcomMusicPlayer)
  public
    Names: string;
    procedure Reload(const AResources: IXcomResources);
    procedure PlayMusic(const AName: string; AId: Integer = 0);
    procedure Stop;
    procedure Pause;
    procedure Resume;
    function IsPlaying: Boolean;
    function CurrentFormat: string;
    function LoadedCount: Integer;
  end;

  /// <summary>
  ///   The debriefer of the game on a saved game of the end of a battle: the screen it gives, the music of a good or
  ///   a bad mission, the screens that follow when the player says OK and the call at the end. Skipped without the
  ///   data of TFTD
  /// </summary>
  [TestFixture]
  [Category('xcom-debriefing')]
  [Category('xcom-debriefing-real')]
  TTestXcomMissionDebriefer = class(TObject)
  strict private
    FWorld: TTestWorld;
    FRuleset: TXcomRuleset;
    FMusic: TFakeDebriefMusic;
    FMusicRef: IXcomMusicPlayer;
    function ReadCase(const AName, AExtension: string): TBytes;
    function Aborted(const AName: string): Boolean;
    function ClickOk(AState: TXcomState): Boolean;
    /// <summary>Loads the case into the session and runs the debriefer; the caller frees the battle</summary>
    function Debrief(const AName: string; const AOnFinished: TXcomDebriefingFinished;
      const AMainMenu: TFunc<TXcomState>; out ABattle: TXcomSavedBattleGame): TXcomState;
  public
    [SetupFixture]
    procedure SetupFixture;
    [TearDownFixture]
    procedure TearDownFixture;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareLaSchermataDelDebriefingConLaMusicaDiUnaBuonaMissione;
    [Test]
    procedure DovrebbeDareLaMusicaDiUnaMissionePersa;
    [Test]
    procedure DovrebbeChiamareLaFineEMettereLeSchermateSeguentiConOk;
  end;

implementation

uses
  DelphiDoom.Yaml.Types, DelphiDoom.Yaml.Intf, DelphiDoom.Yaml.Factory, DelphiDoom.XcomSurface.Surface,
  DelphiDoom.XcomEngine.Types, DelphiDoom.XcomEngine.Language, DelphiDoom.XcomEngine.DiskFileSystem,
  DelphiDoom.XcomEngine.GameLoader.Intf, DelphiDoom.XcomEngine.ModGameLoader, DelphiDoom.XcomMod.Random,
  DelphiDoom.XcomSave.SavedGame, DelphiDoom.XcomSave.RulesetRules, DelphiDoom.XcomSave.Settings.Intf,
  DelphiDoom.XcomSave.SavedGameHolder, DelphiDoom.XcomBattle.Context, DelphiDoom.XcomBattle.SaveLink,
  DelphiDoom.XcomGeoscape.Strategy, DelphiDoom.XcomMenu.OptionsTypes, DelphiDoom.Png.Provider,
  DelphiDoom.XcomDebriefing.Debriefer, DelphiDoom.XcomDebriefing.Debriefer.Intf,
  DelphiDoom.Tests.XcomBattle.RealBattle;

type
  TDebriefStateCracker = class(TXcomState);

const
  /// <summary>A mission that went well (TFTD: GMDEBGOO) and one that did not (GMDEBPOR)</summary>
  CASE_GOOD = 'deb01v2';
  CASE_BAD = 'deb33v2';

{ TFakeDebriefMusic }

procedure TFakeDebriefMusic.Reload(const AResources: IXcomResources);
begin
end;

procedure TFakeDebriefMusic.PlayMusic(const AName: string; AId: Integer);
begin
  Names := Names + AName + ';';
end;

procedure TFakeDebriefMusic.Stop;
begin
end;

procedure TFakeDebriefMusic.Pause;
begin
end;

procedure TFakeDebriefMusic.Resume;
begin
end;

function TFakeDebriefMusic.IsPlaying: Boolean;
begin
  Result := Names <> '';
end;

function TFakeDebriefMusic.CurrentFormat: string;
begin
  Result := 'Adlib';
end;

function TFakeDebriefMusic.LoadedCount: Integer;
begin
  Result := 0;
end;

{ TTestXcomMissionDebriefer }

procedure TTestXcomMissionDebriefer.SetupFixture;
var
  LData: string;
  LSettings: TXcomLoaderSettings;
  LLoader: TXcomModGameLoader;
  LLoaderRef: IXcomGameLoader;
  LResources: IXcomResources;
  LLanguage: TXcomLanguage;
begin
  // the folder of the real program that the harness read: common, standard and the game in TFTD
  LData := TTestFiles.FindFolderUp('Reference\_dati\xcom_tftd\openxcom');
  if (LData = '') or not TDirectory.Exists(TPath.Combine(LData, 'TFTD')) then
    Exit;
  LSettings.DataFolder := LData;
  LSettings.GameFolder := TPath.Combine(LData, 'TFTD');
  LSettings.ModId := 'xcom2';
  LSettings.LanguageId := 'en-US';
  LSettings.Wordwrap := twAuto;
  LLoader := TXcomModGameLoader.Create(LSettings, TXcomDiskFileSystem.Create, TYamlFactory.CreateParser,
    TPngProvider.Client);
  LLoaderRef := LLoader;
  LLoader.LoadRules := True;
  LLoaderRef.Load(LResources, LLanguage);
  FWorld := TTestWorld.Create;
  FWorld.Game.AdoptData(LResources, LLanguage);
  FRuleset := TXcomStrategy.Ruleset(FWorld.Game);
  // two different musics, so that the choice between them can be seen
  FRuleset.Settings.Load(TTestWorld.Parse('goodDebriefingMusic: GMGOOD'#10'badDebriefingMusic: GMBAD'#10));
end;

procedure TTestXcomMissionDebriefer.TearDownFixture;
begin
  FWorld.Free;
end;

procedure TTestXcomMissionDebriefer.Setup;
begin
  if not Assigned(FWorld) then
    TTestSkip.Ignore('Senza i dati di TFTD il debriefing del gioco non si prova');
  FMusic := TFakeDebriefMusic.Create;
  FMusicRef := FMusic;
  FWorld.Game.SetMusicPlayer(FMusicRef);
end;

procedure TTestXcomMissionDebriefer.TearDown;
begin
  if Assigned(FWorld) then
  begin
    FWorld.Game.SetMusicPlayer(nil);
    FWorld.Game.SetSession(nil);
  end;
  FMusicRef := nil;
  FMusic := nil;
end;

function TTestXcomMissionDebriefer.ReadCase(const AName, AExtension: string): TBytes;
var
  LFolder, LPath: string;
  LSource: TFileStream;
  LDecompress: TZDecompressionStream;
  LTarget: TBytesStream;
begin
  LFolder := TTestFiles.FindFolderUp('Tests\Data\XcomDebriefing');
  Assert.AreNotEqual('', LFolder, 'Tests\Data\XcomDebriefing');
  LPath := TPath.Combine(LFolder, AName + AExtension);
  if not FileExists(LPath + '.gz') then
    Exit(TFile.ReadAllBytes(LPath));
  LSource := TFileStream.Create(LPath + '.gz', fmOpenRead or fmShareDenyWrite);
  try
    LDecompress := TZDecompressionStream.Create(LSource, 15 + 16);
    try
      LTarget := TBytesStream.Create;
      try
        LTarget.CopyFrom(LDecompress, 0);
        Result := Copy(LTarget.Bytes, 0, LTarget.Size);
      finally
        LTarget.Free;
      end;
    finally
      LDecompress.Free;
    end;
  finally
    LSource.Free;
  end;
end;

function TTestXcomMissionDebriefer.Aborted(const AName: string): Boolean;
var
  LText: TStringList;
begin
  LText := TStringList.Create;
  try
    LText.Text := TEncoding.UTF8.GetString(ReadCase(AName, '.txt'));
    Result := Trim(LText.Values['aborted']) = '1';
  finally
    LText.Free;
  end;
end;

function TTestXcomMissionDebriefer.ClickOk(AState: TXcomState): Boolean;
var
  LWidget: TXcomWidget;
  LButton: TXcomTextButton;
begin
  Result := False;
  for LWidget in TDebriefStateCracker(AState).Surfaces do
    if LWidget is TXcomTextButton then
    begin
      LButton := TXcomTextButton(LWidget);
      FWorld.Wait(400);
      FWorld.Click((LButton.X + LButton.Width div 2) * 2, (LButton.Y + LButton.Height div 2) * 2);
      Exit(True);
    end;
end;

function TTestXcomMissionDebriefer.Debrief(const AName: string; const AOnFinished: TXcomDebriefingFinished;
  const AMainMenu: TFunc<TXcomState>; out ABattle: TXcomSavedBattleGame): TXcomState;
var
  LBytes: TBytes;
  LYaml: TYamlText;
  LFile: TArray<IYamlNode>;
  LGame: TXcomSavedGame;
  LRules: TXcomRulesetRules;
  LRandom: IXcomRandom;
  LSettings: IXcomSaveSettings;
  LContext: TXcomBattleContext;
  LOptions: TXcomDebriefingOptions;
  LDebriefer: IXcomMissionDebriefer;
begin
  LBytes := ReadCase(AName, '.pre.sav');
  SetLength(LYaml, Length(LBytes));
  Move(LBytes[0], LYaml[1], Length(LBytes));
  LFile := TYamlFactory.CreateParser.LoadAll(LYaml);
  LRandom := TXcomRandom.Create(1);
  LSettings := TXcomBattleDefaultSettings.Create;
  LRules := TXcomRulesetRules.Create(FRuleset);
  LGame := TXcomSavedGame.Create;
  // the session owns the saved game and the adapters of the rules from now on
  FWorld.Game.SetSession(TXcomSavedGameHolder.Create(LGame, LRules, LRandom));
  LGame.Load(LFile, FRuleset, LRules, LSettings, False, LRandom);
  LContext := TXcomBattleContext.Create(LRandom);
  ABattle := TXcomBattleSaveLink.LoadBattle(LGame, FRuleset, LContext);
  ABattle.Aborted := Aborted(AName);
  LOptions := TXcomDebriefingOptions.Default;
  LDebriefer := TXcomMissionDebriefer.Create(FWorld.Game, LOptions, AOnFinished, nil, AMainMenu);
  Result := LDebriefer.Debrief(ABattle);
end;

procedure TTestXcomMissionDebriefer.DovrebbeDareLaSchermataDelDebriefingConLaMusicaDiUnaBuonaMissione;
var
  LBattle: TXcomSavedBattleGame;
  LState: TXcomState;
begin
  LState := Debrief(CASE_GOOD, nil, nil, LBattle);
  try
    Assert.IsTrue(LState is TXcomDebriefingState);
    Assert.AreEqual('Aliens defeated', TXcomDebriefingState(LState).TitleText.GetText);
    Assert.AreEqual('GMGOOD', TXcomDebriefingState(LState).Music);
    FWorld.Game.PushState(LState);
    FWorld.Wait(100);
    Assert.AreEqual('GMGOOD;', FMusic.Names);
  finally
    LBattle.Free;
  end;
end;

procedure TTestXcomMissionDebriefer.DovrebbeDareLaMusicaDiUnaMissionePersa;
var
  LBattle: TXcomSavedBattleGame;
  LState: TXcomState;
begin
  LState := Debrief(CASE_BAD, nil, nil, LBattle);
  try
    Assert.AreEqual('Base is lost', TXcomDebriefingState(LState).TitleText.GetText);
    Assert.AreEqual('GMBAD', TXcomDebriefingState(LState).Music);
  finally
    LBattle.Free;
    LState.Free;
  end;
end;

procedure TTestXcomMissionDebriefer.DovrebbeChiamareLaFineEMettereLeSchermateSeguentiConOk;
var
  LBattle: TXcomSavedBattleGame;
  LState: TXcomState;
  LTitle: string;
  LCalls: Integer;
begin
  LCalls := 0;
  LState := Debrief(CASE_GOOD,
    procedure(const AReport: TXcomDebriefingReport)
    begin
      LTitle := AReport.Title;
      Inc(LCalls);
    end, nil, LBattle);
  try
    FWorld.Game.PushState(LState);
    Assert.IsTrue(ClickOk(LState));
    Assert.AreEqual(1, LCalls);
    Assert.AreEqual('STR_ALIENS_DEFEATED', LTitle);
    Assert.IsFalse(FWorld.Game.IsState(LState));
  finally
    LBattle.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomMissionDebriefer);

end.
