{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the cutscene catalog that reads the rules of the  }
{  game (the ruleset and the files of the mod), with a ruleset and a folder    }
{  of files made in memory                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomEngine.RulesCutsceneCatalog;

interface

uses
  System.SysUtils, System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.Yaml.Intf,
  DelphiDoom.XcomMod.ModOffsets, DelphiDoom.XcomMod.ModFiles.Intf, DelphiDoom.XcomMod.Ruleset,
  DelphiDoom.XcomEngine.Rules.Intf, DelphiDoom.XcomMod.RuleVideo, DelphiDoom.XcomMenu.RulesCutsceneCatalog,
  DelphiDoom.XcomMenu.CutsceneCatalog.Intf, DelphiDoom.XcomSurface.SurfaceSet, DelphiDoom.Tests.XcomEngine.World;

type
  /// <summary>Every set has the same number of shared frames and sounds</summary>
  TCatalogShared = class(TInterfacedObject, IXcomSharedResources)
  public
    function MaxSharedSounds(const ASet: string): Integer;
    function MaxSharedFrames(const ASet: string): Integer;
  end;

  /// <summary>The virtual files of a mod: a folder name and the names inside it</summary>
  TFakeModFiles = class(TInterfacedObject, IXcomModFiles)
  strict private
    FFolders: TDictionary<string, TArray<string>>;
    FBytes: TDictionary<string, TBytes>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure AddFolder(const AFolder: string; const ANames: TArray<string>);
    procedure AddBytes(const APath: string; const ABytes: TBytes);
    function FolderContents(const AVirtualFolder: string): TArray<string>;
    function LoadYaml(const AVirtualFile: string): IYamlNode;
    function LoadBytes(const AVirtualFile: string): TBytes;
  end;

  /// <summary>The rules of the game: a ruleset and the files of its mod</summary>
  TFakeGameRules = class(TInterfacedObject, IXcomGameRules)
  strict private
    FRuleset: TXcomRuleset;
    FFiles: IXcomModFiles;
  public
    constructor Create(ARuleset: TXcomRuleset; const AFiles: IXcomModFiles);
    function Ruleset: TXcomRuleset;
    function ModFiles: IXcomModFiles;
    function GetSurfaceSet(const AName: string): TXcomSurfaceSet;
  end;

  [TestFixture]
  [Category('XcomCutscenes')]
  TTestXcomRulesCutsceneCatalog = class
  strict private
    FRuleset: TXcomRuleset;
    FFiles: TFakeModFiles;
    FFilesRef: IXcomModFiles;
    FCatalog: IXcomCutsceneCatalog;
    FRulesRef: IXcomGameRules;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeTrovareUnaCutsceneDelleRegole;
    [Test]
    procedure DovrebbeDareNilPerUnaCutsceneSconosciuta;
    [Test]
    procedure DovrebbeTrovareUnFileDelMod;
    [Test]
    procedure DovrebbeTrovareUnFileSenzaDistinzioneDiMaiuscole;
    [Test]
    procedure DovrebbeAccettareLaBarraRovescia;
    [Test]
    procedure DovrebbeDareFalsoPerUnFileCheNonCe;
    [Test]
    procedure DovrebbeDareFalsoPerUnaCartellaVuota;
    [Test]
    procedure DovrebbeCaricareIByteDiUnFile;
  end;

implementation

const
  SMissingVirtualFile = 'missing %s';

{ TCatalogShared }

function TCatalogShared.MaxSharedSounds(const ASet: string): Integer;
begin
  Result := 20;
end;

function TCatalogShared.MaxSharedFrames(const ASet: string): Integer;
begin
  Result := 100;
end;

{ TFakeModFiles }

constructor TFakeModFiles.Create;
begin
  inherited Create;
  FFolders := TDictionary<string, TArray<string>>.Create;
  FBytes := TDictionary<string, TBytes>.Create;
end;

destructor TFakeModFiles.Destroy;
begin
  FBytes.Free;
  FFolders.Free;
  inherited Destroy;
end;

procedure TFakeModFiles.AddFolder(const AFolder: string; const ANames: TArray<string>);
begin
  FFolders.AddOrSetValue(AFolder, ANames);
end;

procedure TFakeModFiles.AddBytes(const APath: string; const ABytes: TBytes);
begin
  FBytes.AddOrSetValue(APath, ABytes);
end;

function TFakeModFiles.FolderContents(const AVirtualFolder: string): TArray<string>;
begin
  if not FFolders.TryGetValue(AVirtualFolder, Result) then
    Result := nil;
end;

function TFakeModFiles.LoadYaml(const AVirtualFile: string): IYamlNode;
begin
  Result := nil;
end;

function TFakeModFiles.LoadBytes(const AVirtualFile: string): TBytes;
begin
  if not FBytes.TryGetValue(AVirtualFile, Result) then
    raise Exception.CreateFmt(SMissingVirtualFile, [AVirtualFile]);
end;

{ TFakeGameRules }

constructor TFakeGameRules.Create(ARuleset: TXcomRuleset; const AFiles: IXcomModFiles);
begin
  inherited Create;
  FRuleset := ARuleset;
  FFiles := AFiles;
end;

function TFakeGameRules.Ruleset: TXcomRuleset;
begin
  Result := FRuleset;
end;

function TFakeGameRules.ModFiles: IXcomModFiles;
begin
  Result := FFiles;
end;

function TFakeGameRules.GetSurfaceSet(const AName: string): TXcomSurfaceSet;
begin
  Result := nil;
end;

{ TTestXcomRulesCutsceneCatalog }

procedure TTestXcomRulesCutsceneCatalog.Setup;
var
  LDocument: IYamlNode;
begin
  FRuleset := TXcomRuleset.Create(TCatalogShared.Create);
  LDocument := TTestWorld.Parse('cutscenes: [{type: intro, videos: [FLC/intro.fli]}]');
  FRuleset.LoadFile(LDocument);
  FFiles := TFakeModFiles.Create;
  FFilesRef := FFiles;
  FFiles.AddFolder('FLC', ['Intro.FLI', 'other.fli']);
  FFiles.AddBytes('FLC/Intro.FLI', [1, 2, 3]);
  FRulesRef := TFakeGameRules.Create(FRuleset, FFilesRef);
  FCatalog := TXcomRulesCutsceneCatalog.Create(FRulesRef);
end;

procedure TTestXcomRulesCutsceneCatalog.TearDown;
begin
  FCatalog := nil;
  FRulesRef := nil;
  FFilesRef := nil;
  FRuleset.Free;
end;

procedure TTestXcomRulesCutsceneCatalog.DovrebbeTrovareUnaCutsceneDelleRegole;
var
  LVideo: TXcomRuleVideo;
begin
  LVideo := FCatalog.FindCutscene('intro');
  Assert.IsNotNull(LVideo);
  Assert.AreEqual('intro', LVideo.VideoId);
  Assert.AreEqual(1, Integer(Length(LVideo.Videos)));
end;

procedure TTestXcomRulesCutsceneCatalog.DovrebbeDareNilPerUnaCutsceneSconosciuta;
begin
  Assert.IsNull(FCatalog.FindCutscene('missing'));
end;

procedure TTestXcomRulesCutsceneCatalog.DovrebbeTrovareUnFileDelMod;
begin
  Assert.IsTrue(FCatalog.FileExists('FLC/other.fli'));
end;

procedure TTestXcomRulesCutsceneCatalog.DovrebbeTrovareUnFileSenzaDistinzioneDiMaiuscole;
begin
  Assert.IsTrue(FCatalog.FileExists('FLC/INTRO.fli'));
end;

procedure TTestXcomRulesCutsceneCatalog.DovrebbeAccettareLaBarraRovescia;
begin
  Assert.IsTrue(FCatalog.FileExists('FLC\other.fli'));
end;

procedure TTestXcomRulesCutsceneCatalog.DovrebbeDareFalsoPerUnFileCheNonCe;
begin
  Assert.IsFalse(FCatalog.FileExists('FLC/none.fli'));
end;

procedure TTestXcomRulesCutsceneCatalog.DovrebbeDareFalsoPerUnaCartellaVuota;
begin
  Assert.IsFalse(FCatalog.FileExists('EMPTY/intro.fli'));
end;

procedure TTestXcomRulesCutsceneCatalog.DovrebbeCaricareIByteDiUnFile;
var
  LBytes: TBytes;
begin
  LBytes := FCatalog.LoadBytes('FLC/Intro.FLI');
  Assert.AreEqual(3, Integer(Length(LBytes)));
  Assert.AreEqual(2, Integer(LBytes[1]));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomRulesCutsceneCatalog);

end.
