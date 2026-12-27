{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TEngineSpeedDataConverter                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Speed.EngineDataConverter;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.Speed.Fakes,
  DelphiDoom.Engine.Wad.Converter.Intf, DelphiDoom.Engine.Speed.DataConverter;

type
  [TestFixture]
  [Category('speed')]
  TTestSpeedEngineDataConverter = class(TObject)
  strict private
    FFileName: string;
    FConverter: TEngineSpeedDataConverter;
    FKeepAlive: IEngineWadConverter;
    procedure WriteFile(const ABytes: TBytes);
    function ContainsName(const AWad: TBytes; const AName: AnsiString): Boolean;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeTradurreUnContenitoreInUnWad;
    [Test]
    procedure DovrebbeAggiungereIlFontConINomiDiDoom;
    [Test]
    procedure DovrebbeDareIModelliDelContenitore;
    [Test]
    procedure DovrebbeDareFalsoPerUnFileCheNonEUnContenitore;
    [Test]
    procedure DovrebbeDareEccezioneSenzaLog;
    [Test]
    procedure DovrebbeNonDareFilePrimaDiUnaConversione;
    [Test]
    procedure DovrebbeDareIFileDelContenitoreEDellaCartellaModels;
    [Test]
    procedure DovrebbeAggiungereIlModeldefDeiSoliModelliLeggibili;
    [Test]
    procedure DovrebbeNonAggiungereIlModeldefSenzaModelliLeggibili;
    [Test]
    procedure DovrebbeLegareIModelliDelloSharewareAgliAttoriDellActordef;
    [Test]
    procedure DovrebbeNonDarePalettePrimaDiUnaConversione;
    [Test]
    procedure DovrebbeDareLePaletteDellUltimaConversione;
  end;

implementation

uses
  System.Classes, System.IOUtils, DelphiDoom.Logging.Intf, DelphiDoom.Models.Factory,
  DelphiDoom.Models.Definition.Types, DelphiDoom.Models.Definition.Intf, DelphiDoom.Models.ModelDefinitionSink.Intf,
  DelphiDoom.Speed.FileSource.Intf, DelphiDoom.Speed.GamePalettes.Intf, DelphiDoom.Speed.ModelDefinitions,
  DelphiDoom.Tests.Speed.JclBuilder,
  DelphiDoom.Tests.Models.I3dFileBuilder;

{ TTestSpeedEngineDataConverter }

procedure TTestSpeedEngineDataConverter.DovrebbeNonDarePalettePrimaDiUnaConversione;
var
  LPlayPal, LColorMap: TBytes;
begin
  Assert.IsFalse((FKeepAlive as ISpeedGamePalettes).TryGetPalettes(LPlayPal, LColorMap));
  Assert.AreEqual(0, Integer(Length(LPlayPal)));
  Assert.AreEqual(0, Integer(Length(LColorMap)));
end;

procedure TTestSpeedEngineDataConverter.DovrebbeDareLePaletteDellUltimaConversione;
var
  LWad, LPlayPal, LColorMap: TBytes;
begin
  WriteFile(TJclBuilder.SyntheticGame);

  Assert.IsTrue(FKeepAlive.TryConvert(FFileName, LWad));

  Assert.IsTrue((FKeepAlive as ISpeedGamePalettes).TryGetPalettes(LPlayPal, LColorMap));
  Assert.IsTrue(Length(LPlayPal) >= 768, 'PLAYPAL');
  Assert.IsTrue(Length(LColorMap) >= 34 * 256, 'COLORMAP');
end;

procedure TTestSpeedEngineDataConverter.Setup;
begin
  FFileName := TPath.Combine(TPath.GetTempPath, 'ddtest_' + TPath.GetGUIDFileName + '.jcl');
  FConverter := TEngineSpeedDataConverter.Create(TFakeLog.Create);
  FKeepAlive := FConverter;
end;

procedure TTestSpeedEngineDataConverter.TearDown;
begin
  FKeepAlive := nil;
  FConverter := nil;
  if TFile.Exists(FFileName) then
    TFile.Delete(FFileName);
end;

procedure TTestSpeedEngineDataConverter.WriteFile(const ABytes: TBytes);
begin
  TFile.WriteAllBytes(FFileName, ABytes);
end;

function TTestSpeedEngineDataConverter.ContainsName(const AWad: TBytes; const AName: AnsiString): Boolean;
var
  LIndex: Integer;
begin
  Result := False;
  for LIndex := 0 to Length(AWad) - Length(AName) do
  begin
    if CompareMem(@AWad[LIndex], PAnsiChar(AName), Length(AName)) then
      Exit(True);
  end;
end;

procedure TTestSpeedEngineDataConverter.DovrebbeTradurreUnContenitoreInUnWad;
var
  LWad: TBytes;
begin
  WriteFile(TJclBuilder.SyntheticGame);

  Assert.IsTrue(FKeepAlive.TryConvert(FFileName, LWad));

  Assert.IsTrue(Length(LWad) > 12);
  Assert.AreEqual('WAD', string(AnsiString(AnsiChar(LWad[1]) + AnsiChar(LWad[2]) + AnsiChar(LWad[3]))));
  Assert.IsTrue(ContainsName(LWad, 'PLAYPAL'));
  Assert.IsTrue(ContainsName(LWad, 'COLORMAP'));
end;

procedure TTestSpeedEngineDataConverter.DovrebbeAggiungereIlFontConINomiDiDoom;
var
  LWad: TBytes;
begin
  WriteFile(TJclBuilder.SyntheticGame);

  Assert.IsTrue(FKeepAlive.TryConvert(FFileName, LWad));

  Assert.IsTrue(ContainsName(LWad, 'SFNTA033'));
  Assert.IsTrue(ContainsName(LWad, 'STCFN033'));
  Assert.IsTrue(ContainsName(LWad, 'STCFN095'));
  Assert.IsFalse(ContainsName(LWad, 'STCFN096'));
end;

procedure TTestSpeedEngineDataConverter.DovrebbeDareIModelliDelContenitore;
var
  LWad: TBytes;
begin
  WriteFile(TJclBuilder.SyntheticGame);

  Assert.IsTrue(FKeepAlive.TryConvert(FFileName, LWad));

  Assert.AreEqual(2, Integer(Length(FConverter.Models)));
  Assert.AreEqual('MODELS\CAR0N0A.I3D', FConverter.Models[0].Name);
  Assert.AreEqual(77, FConverter.Models[0].Size);
end;

procedure TTestSpeedEngineDataConverter.DovrebbeDareFalsoPerUnFileCheNonEUnContenitore;
var
  LWad: TBytes;
begin
  WriteFile(TJclBuilder.RandomBytes(3, 4096, 255));

  Assert.IsFalse(FKeepAlive.TryConvert(FFileName, LWad));
  Assert.AreEqual(0, Integer(Length(LWad)));
end;

procedure TTestSpeedEngineDataConverter.DovrebbeDareEccezioneSenzaLog;
begin
  Assert.WillRaise(
    procedure
    begin
      TEngineSpeedDataConverter.Create(nil);
    end, EArgumentNilException);
end;

procedure TTestSpeedEngineDataConverter.DovrebbeNonDareFilePrimaDiUnaConversione;
var
  LBytes: TBytes;
begin
  Assert.IsFalse((FKeepAlive as ISpeedFileSource).TryRead('CAR0N0A.I3D', LBytes));
  Assert.AreEqual(0, Integer(Length(LBytes)));
  Assert.IsNull((FKeepAlive as ISpeedFileSource).Textures);
end;

procedure TTestSpeedEngineDataConverter.DovrebbeDareIFileDelContenitoreEDellaCartellaModels;
var
  LWad, LBytes: TBytes;
  LFolder, LCorrections: string;
begin
  WriteFile(TJclBuilder.SyntheticGame);
  LFolder := TPath.Combine(TPath.GetDirectoryName(FFileName), 'MODELS');
  LCorrections := TPath.Combine(LFolder, TPath.GetFileNameWithoutExtension(FFileName) + '.txt');
  TDirectory.CreateDirectory(LFolder);
  TFile.WriteAllText(LCorrections, 'face 1 vertex 0 visible 0');
  try
    Assert.IsTrue(FKeepAlive.TryConvert(FFileName, LWad));

    Assert.IsTrue(FConverter.TryRead('CAR0N0A.I3D', LBytes));
    Assert.AreEqual(77, Integer(Length(LBytes)));
    Assert.IsTrue(FConverter.TryRead(ExtractFileName(LCorrections), LBytes));
    Assert.AreEqual(25, Integer(Length(LBytes)));
    Assert.IsFalse(FConverter.TryRead('XPR999.I3D', LBytes));
  finally
    TFile.Delete(LCorrections);
  end;
end;

procedure TTestSpeedEngineDataConverter.DovrebbeAggiungereIlModeldefDeiSoliModelliLeggibili;
var
  LBuilder: TJclBuilder;
  LWad: TBytes;
  LText: string;
begin
  LBuilder := TJclBuilder.Create;
  try
    LBuilder.Add('GRAFS.PAL', TJclBuilder.RandomBytes(11, 768, 63));
    LBuilder.Add('CAR1N5A.I3D', TI3dFileBuilder.CarModel);
    LBuilder.Add('XPR040.I3D', TI3dFileBuilder.SmallModel);
    // a damaged model: the engine could not load it, MODELDEF does not name it
    LBuilder.Add('XPR041.I3D', TJclBuilder.RandomBytes(5, 90, 255));
    WriteFile(LBuilder.Build);
  finally
    LBuilder.Free;
  end;

  Assert.IsTrue(FKeepAlive.TryConvert(FFileName, LWad));

  Assert.IsTrue(ContainsName(LWad, 'MODELDEF'));
  LText := TEncoding.ANSI.GetString(LWad);
  Assert.IsTrue(LText.Contains('modeldef "CAR1N5A.I3D"'));
  Assert.IsTrue(LText.Contains('state "S_SPEEDCAR39"'));
  Assert.IsTrue(LText.Contains('modeldef "XPR040.I3D"'));
  Assert.IsTrue(LText.Contains('state "S_SPEEDSCENERY400"'));
  Assert.IsFalse(LText.Contains('XPR041'));
  Assert.IsTrue(LText.Contains('modeldef "' + SPEED_PLAYER_CAR_MODEL + '"'));
  Assert.IsTrue(LText.Contains('state "S_PLAY"'));
end;

procedure TTestSpeedEngineDataConverter.DovrebbeNonAggiungereIlModeldefSenzaModelliLeggibili;
var
  LWad: TBytes;
begin
  // the two models of the synthetic game are random bytes
  WriteFile(TJclBuilder.SyntheticGame);

  Assert.IsTrue(FKeepAlive.TryConvert(FFileName, LWad));

  Assert.IsFalse(ContainsName(LWad, 'MODELDEF'));
end;

function LumpText(const AWad: TBytes; const AName: AnsiString): string;
var
  LCount, LDirectory, LIndex, LEntry: Integer;
  LName: AnsiString;
begin
  // the directory of a WAD: 16 bytes for each lump (position, size, name of 8 characters)
  Move(AWad[4], LCount, 4);
  Move(AWad[8], LDirectory, 4);
  for LIndex := 0 to LCount - 1 do
  begin
    LEntry := LDirectory + LIndex * 16;
    SetString(LName, PAnsiChar(@AWad[LEntry + 8]), 8);
    LName := AnsiString(PAnsiChar(LName));
    if LName = AName then
      Exit(TEncoding.ANSI.GetString(AWad, PInteger(@AWad[LEntry])^, PInteger(@AWad[LEntry + 4])^));
  end;
  Result := '';
end;

type
  /// <summary>
  ///   The states of the actors of an ACTORDEF text as the engine names them (TActorDefDehWriter: S_, the
  ///   name in capitals, the number of the state in the actor)
  /// </summary>
  TActorStateLookup = class(TInterfacedObject, IModelDefinitionLookup)
  strict private
    FNames: TStringList;
  public
    constructor Create(const AActorDef: string);
    destructor Destroy; override;
    function FindState(const AName: string): Integer;
  end;

  /// <summary>Counts the models (by name) and the states that the parser gives</summary>
  TCountingSink = class(TInterfacedObject, IModelDefinitionSink)
  public
    Names: TStringList;
    States: Integer;
    constructor Create;
    destructor Destroy; override;
    function AddModel(const AItem: TModelDefinitionItem): Integer;
    function AddTexture(const AName: string): Integer;
    procedure AddState(const AState: TModelDefinitionState);
  end;

constructor TActorStateLookup.Create(const AActorDef: string);
var
  LLines: TStringList;
  LLine, LActor: string;
  LWords: TArray<string>;
  LState: Integer;
begin
  inherited Create;
  FNames := TStringList.Create;
  LLines := TStringList.Create;
  try
    LLines.Text := AActorDef;
    LActor := '';
    LState := 0;
    for LLine in LLines do
    begin
      LWords := LLine.Trim.Split([' '], TStringSplitOptions.ExcludeEmpty);
      if (Length(LWords) >= 2) and SameText(LWords[0], 'ACTOR') then
      begin
        LActor := UpperCase(LWords[1]);
        LState := 0;
      end
      // a state: a sprite of four characters, a frame and a duration
      else if (LActor <> '') and (Length(LWords) = 3) and (Length(LWords[0]) = 4) and
        (Length(LWords[1]) = 1) then
      begin
        FNames.Add('S_' + LActor + IntToStr(LState));
        Inc(LState);
      end;
    end;
  finally
    LLines.Free;
  end;
  // the states of the player are in the table of Doom, not in the ACTORDEF
  for LLine in SPEED_PLAYER_STATES do
    FNames.Add(LLine);
end;

destructor TActorStateLookup.Destroy;
begin
  FNames.Free;
  inherited Destroy;
end;

function TActorStateLookup.FindState(const AName: string): Integer;
begin
  Result := FNames.IndexOf(AName);
end;

function TCountingSink.AddModel(const AItem: TModelDefinitionItem): Integer;
begin
  // the parser gives the model of a state again: the registry of the engine keeps one for each name
  Result := Names.IndexOf(AItem.Name);
  if Result < 0 then
    Result := Names.Add(AItem.Name);
end;

constructor TCountingSink.Create;
begin
  inherited Create;
  Names := TStringList.Create;
end;

destructor TCountingSink.Destroy;
begin
  Names.Free;
  inherited Destroy;
end;

function TCountingSink.AddTexture(const AName: string): Integer;
begin
  Result := -1;
end;

procedure TCountingSink.AddState(const AState: TModelDefinitionState);
begin
  Inc(States);
end;

procedure TTestSpeedEngineDataConverter.DovrebbeLegareIModelliDelloSharewareAgliAttoriDellActordef;
var
  LRoot, LPath, LCandidate: string;
  LWad: TBytes;
  LLog: TFakeLog;
  LLogReference: ILog;
  LSink: TCountingSink;
  LSinkReference: IModelDefinitionSink;
begin
  LRoot := TPath.GetFullPath(TPath.Combine(TPath.GetDirectoryName(ParamStr(0)), '..\..\..\..'));
  LPath := '';
  for LCandidate in [TPath.Combine(LRoot, 'bin\Speed\SPEEDH.JCL'),
    TPath.Combine(LRoot, 'Reference\_dati\speed\SPEEDH.JCL'),
    TPath.GetFullPath(TPath.Combine(LRoot, '..\..\..\Reference\_dati\speed\SPEEDH.JCL'))] do
    if (LPath = '') and TFile.Exists(LCandidate) then
      LPath := LCandidate;
  if LPath = '' then
    Assert.Pass('SPEEDH.JCL is not there');

  Assert.IsTrue(FKeepAlive.TryConvert(LPath, LWad));

  LLog := TFakeLog.Create;
  LLogReference := LLog;
  LSink := TCountingSink.Create;
  LSinkReference := LSink;
  TModelsFactory.CreateDefinitionParser(TActorStateLookup.Create(LumpText(LWad, 'ACTORDEF')),
    LLogReference).Parse(LumpText(LWad, 'MODELDEF'), LSinkReference);
  // every state of MODELDEF is a state of an actor: none is unknown
  Assert.AreEqual(0, LLog.Warnings.Count, LLog.Warnings.Text);
  // the 12 models of the cars of the shareware and the 26 of the scenery, as the MODELDEF of the fork, and the
  // car of the player on the states of the player
  Assert.AreEqual(38 + 1, LSink.Names.Count);
  Assert.AreEqual(40 + 26 + Length(SPEED_PLAYER_STATES), LSink.States);
end;

end.
