{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TEngineSpeedModelFormats - the format I3D of gl_models }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Speed.EngineModelFormats;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.Classes, System.SysUtils, System.Generics.Collections, DUnitX.TestFramework,
  dglOpenGL,
  mdl_base,
  DelphiDoom.Speed.Intf, DelphiDoom.Speed.FileSource.Intf,
  DelphiDoom.Engine.Models.Formats.Intf,
  DelphiDoom.Tests.Speed.Fakes,
  DelphiDoom.Tests.Speed.FakeGl;

type
  [TestFixture]
  [Category('speed')]
  TTestSpeedEngineModelFormats = class(TObject)
  strict private
    FGl: TSpeedFakeGl;
    FLog: TFakeLog;
    FFiles: TDictionary<string, TBytes>;
    FFormats: IEngineModelFormats;
    function DrawnFaces(const AModel: TBaseModel): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareFalsoPerUnaEstensioneSconosciuta;
    [Test]
    procedure DovrebbeCreareUnModelloDelContenitore;
    [Test]
    procedure DovrebbeDividereOffsetEScalaPerIlCoefficienteDellaMappa;
    [Test]
    procedure DovrebbeAvvisareENonDisegnareSeIlModelloManca;
    [Test]
    procedure DovrebbeAvvisareENonDisegnareSeIlModelloERovinato;
    [Test]
    procedure DovrebbeApplicareLeCorrezioniAccantoAlModello;
    [Test]
    procedure DovrebbeDareEccezioneSenzaFile;
    [Test]
    procedure DovrebbeCreareLAutoDelGiocatoreSenzaLeggereUnFile;
    [Test]
    procedure DovrebbeNonDisegnareLAutoDelGiocatoreSenzaGliAspettiDelleAuto;
  end;

implementation

uses
  DelphiDoom.Logging.Intf,
  DelphiDoom.Speed.Types, DelphiDoom.Speed.ModelAppearances.Intf, DelphiDoom.Speed.ModelDefinitions,
  DelphiDoom.Engine.Speed.Model, DelphiDoom.Engine.Speed.ModelFormats, DelphiDoom.Engine.Speed.PlayerCarModel,
  DelphiDoom.Models.I3d.Factory, DelphiDoom.Tests.Models.I3dFileBuilder;

type
  /// <summary>The thing 1 drives the car 0 of the table (CAR0N0A.I3D), the others drive nothing</summary>
  TFakeFirstCarAppearances = class(TInterfacedObject, ISpeedModelAppearances)
  public
    function TryGet(const AThing: Pointer; out AAppearance: TSpeedModelAppearance): Boolean;
  end;

function TFakeFirstCarAppearances.TryGet(const AThing: Pointer; out AAppearance: TSpeedModelAppearance): Boolean;
begin
  AAppearance := Default(TSpeedModelAppearance);
  Result := AThing = Pointer(1);
  AAppearance.Car := 0;
end;

type
  /// <summary>The files of the game as a dictionary of the test</summary>
  TFakeFileSource = class(TInterfacedObject, ISpeedFileSource)
  strict private
    FFiles: TDictionary<string, TBytes>;
  public
    constructor Create(const AFiles: TDictionary<string, TBytes>);
    function TryRead(const AName: string; out ABytes: TBytes): Boolean;
    function Textures: ISpeedTextureSource;
  end;

constructor TFakeFileSource.Create(const AFiles: TDictionary<string, TBytes>);
begin
  inherited Create;
  FFiles := AFiles;
end;

function TFakeFileSource.TryRead(const AName: string; out ABytes: TBytes): Boolean;
begin
  Result := FFiles.TryGetValue(UpperCase(AName), ABytes);
end;

function TFakeFileSource.Textures: ISpeedTextureSource;
begin
  Result := nil;
end;

{ TTestSpeedEngineModelFormats }

procedure TTestSpeedEngineModelFormats.Setup;
var
  LLogReference: ILog;
begin
  FGl := TSpeedFakeGl.Create;
  FLog := TFakeLog.Create;
  LLogReference := FLog;
  FFiles := TDictionary<string, TBytes>.Create;
  FFormats := TEngineSpeedModelFormats.Create(TFakeFileSource.Create(FFiles), nil, LLogReference, 128.0,
    function: GLint
    begin
      Result := GL_RGBA8;
    end,
    procedure
    begin
    end);
end;

procedure TTestSpeedEngineModelFormats.TearDown;
begin
  FFormats := nil;
  FFiles.Free;
  FreeAndNil(FGl);
end;

function TTestSpeedEngineModelFormats.DrawnFaces(const AModel: TBaseModel): Integer;
var
  LLine: string;
begin
  FGl.Clear;
  AModel.DrawSimple(0);
  Result := 0;
  for LLine in FGl.Lines do
    if LLine.StartsWith('glBegin(') then
      Inc(Result);
end;

procedure TTestSpeedEngineModelFormats.DovrebbeDareFalsoPerUnaEstensioneSconosciuta;
var
  LModel: TBaseModel;
begin
  Assert.IsFalse(FFormats.TryCreate('cube.md2', 0, 0, 0, 1, 1, 1, LModel));
  Assert.IsNull(LModel);
  Assert.IsFalse(FFormats.TryCreate('model', 0, 0, 0, 1, 1, 1, LModel));
end;

procedure TTestSpeedEngineModelFormats.DovrebbeCreareUnModelloDelContenitore;
var
  LModel: TBaseModel;
begin
  FFiles.Add('CAR0N0A.I3D', TI3dFileBuilder.CarModel);
  Assert.IsTrue(FFormats.TryCreate('models\car0n0a.i3d', 0, 0, 0, -0.015, 0.015, 0.015, LModel));
  try
    Assert.IsTrue(LModel is TEngineSpeedModel);
    Assert.IsNotNull(TEngineSpeedModel(LModel).Model);
    Assert.AreEqual(TEngineSpeedModel(LModel).Model.FaceCount, DrawnFaces(LModel));
    Assert.AreEqual(0, FLog.Warnings.Count);
  finally
    LModel.Free;
  end;
end;

procedure TTestSpeedEngineModelFormats.DovrebbeDividereOffsetEScalaPerIlCoefficienteDellaMappa;
var
  LModel, LScaled: TBaseModel;
  LPlain, LDivided: string;
begin
  // the same model at scale 128 is the model at scale 1 of the placement: the same vertexes
  FFiles.Add('XPR040.I3D', TI3dFileBuilder.SmallModel);
  Assert.IsTrue(FFormats.TryCreate('XPR040.I3D', 0, 0, 0, 128.0, 128.0, 128.0, LModel));
  Assert.IsTrue(FFormats.TryCreate('XPR040.I3D', 0, 0, 0, 256.0, 256.0, 256.0, LScaled));
  try
    DrawnFaces(LModel);
    LPlain := FGl.Lines.Text;
    DrawnFaces(LScaled);
    LDivided := FGl.Lines.Text;
    Assert.AreNotEqual(LPlain, LDivided);
    Assert.IsTrue(LPlain.Contains('glVertex3f('));
  finally
    LModel.Free;
    LScaled.Free;
  end;
end;

procedure TTestSpeedEngineModelFormats.DovrebbeAvvisareENonDisegnareSeIlModelloManca;
var
  LModel: TBaseModel;
begin
  Assert.IsTrue(FFormats.TryCreate('XPR099.I3D', 0, 0, 0, 1, 1, 1, LModel));
  try
    Assert.AreEqual(1, FLog.Warnings.Count);
    Assert.IsNull(TEngineSpeedModel(LModel).Model);
    Assert.AreEqual(0, DrawnFaces(LModel));
  finally
    LModel.Free;
  end;
end;

procedure TTestSpeedEngineModelFormats.DovrebbeAvvisareENonDisegnareSeIlModelloERovinato;
var
  LModel: TBaseModel;
begin
  FFiles.Add('XPR041.I3D', TBytes.Create(1, 2, 3, 4, 5, 6, 7));
  Assert.IsTrue(FFormats.TryCreate('XPR041.I3D', 0, 0, 0, 1, 1, 1, LModel));
  try
    Assert.AreEqual(1, FLog.Warnings.Count);
    Assert.AreEqual(0, DrawnFaces(LModel));
  finally
    LModel.Free;
  end;
end;

procedure TTestSpeedEngineModelFormats.DovrebbeApplicareLeCorrezioniAccantoAlModello;
var
  LModel: TBaseModel;
  LAll: Integer;
begin
  FFiles.Add('CAR0N0A.I3D', TI3dFileBuilder.CarModel);
  Assert.IsTrue(FFormats.TryCreate('CAR0N0A.I3D', 0, 0, 0, 1, 1, 1, LModel));
  try
    LAll := DrawnFaces(LModel);
  finally
    LModel.Free;
  end;
  // the corrections of the fork (MODELS\CAR0N0A.txt): a face that is hidden
  FFiles.Add('CAR0N0A.TXT', TEncoding.ANSI.GetBytes('face 65 vertex 0 visible 0 x 0 y 0 z 0 tx 0 ty 0 color 1'#13#10));
  Assert.IsTrue(FFormats.TryCreate('CAR0N0A.I3D', 0, 0, 0, 1, 1, 1, LModel));
  try
    Assert.AreEqual(LAll - 1, DrawnFaces(LModel));
  finally
    LModel.Free;
  end;
end;

procedure TTestSpeedEngineModelFormats.DovrebbeDareEccezioneSenzaFile;
begin
  Assert.WillRaise(
    procedure
    begin
      TEngineSpeedModelFormats.Create(nil, nil, TFakeLog.Create, 128.0,
        function: GLint
        begin
          Result := GL_RGBA8;
        end,
        procedure
        begin
        end);
    end, EArgumentNilException);
end;

procedure TTestSpeedEngineModelFormats.DovrebbeCreareLAutoDelGiocatoreSenzaLeggereUnFile;
var
  LLogReference: ILog;
  LFormats: IEngineModelFormats;
  LModel: TBaseModel;
  LFaces: Integer;
  LLine: string;
begin
  LLogReference := FLog;
  LFormats := TEngineSpeedModelFormats.Create(TFakeFileSource.Create(FFiles), TFakeFirstCarAppearances.Create,
    LLogReference, 128.0,
    function: GLint
    begin
      Result := GL_RGBA8;
    end,
    procedure
    begin
    end);
  FFiles.Add('CAR0N0A.I3D', TI3dFileBuilder.CarModel);
  Assert.IsTrue(LFormats.TryCreate(SPEED_PLAYER_CAR_MODEL, 0, 0, 0, -0.015, 0.015, 0.015, LModel));
  try
    Assert.IsTrue(LModel is TEngineSpeedPlayerCarModel);
    Assert.AreEqual(0, FLog.Warnings.Count, FLog.Warnings.Text);
    // without the thing the car is not known: nothing
    Assert.AreEqual(0, DrawnFaces(LModel));
    // the thing 1 drives the car 0: its model, every face
    FGl.Clear;
    LModel.DrawThing(Pointer(1), 0);
    LFaces := 0;
    for LLine in FGl.Lines do
      if LLine.StartsWith('glBegin(') then
        Inc(LFaces);
    Assert.AreEqual(TI3dFactory.CreateParser.Parse(TI3dFileBuilder.CarModel).FaceCount, LFaces);
    Assert.AreEqual(0, FLog.Warnings.Count, FLog.Warnings.Text);
  finally
    LModel.Free;
  end;
end;

procedure TTestSpeedEngineModelFormats.DovrebbeNonDisegnareLAutoDelGiocatoreSenzaGliAspettiDelleAuto;
var
  LModel: TBaseModel;
begin
  // the formats of Setup know no car: the name is read as a file, which is not there
  Assert.IsTrue(FFormats.TryCreate(SPEED_PLAYER_CAR_MODEL, 0, 0, 0, 1, 1, 1, LModel));
  try
    Assert.IsTrue(LModel is TEngineSpeedModel);
    Assert.AreEqual(1, FLog.Warnings.Count);
    Assert.AreEqual(0, DrawnFaces(LModel));
  finally
    LModel.Free;
  end;
end;

end.
