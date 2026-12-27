{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TEngineSpeedModel - the OpenGL calls of an I3D model   }
{  against the text of the fork (CreateTexture, RenderGL, RenderGLEx)          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Speed.EngineModel;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.Classes, System.SysUtils, DUnitX.TestFramework,
  dglOpenGL,
  DelphiDoom.Models.Types, DelphiDoom.Models.I3d.Intf,
  DelphiDoom.Speed.Types, DelphiDoom.Speed.Intf, DelphiDoom.Speed.ModelAppearances.Intf,
  DelphiDoom.Engine.Speed.Model,
  DelphiDoom.Tests.Speed.FakeGl;

type
  /// <summary>
  ///   The model calls OpenGL (fakes of the test under the call recorder, no context): the lines are compared
  ///   with the ones of the text of the fork, copied here and changed only to read the model of the library
  ///   (CreateTexture, RenderGL and RenderGLEx of OPENGL/i3d_model.pas, gld_RegisterI3DTexture)
  /// </summary>
  [TestFixture]
  [Category('speed')]
  TTestSpeedEngineModel = class(TObject)
  strict private
    FGl: TSpeedFakeGl;
    FResets: Integer;
    function CarModel: II3dModel;
    function NewModel(const AModel: II3dModel; const AAppearances: ISpeedModelAppearances;
      const AFiles: ISpeedTextureSource): TEngineSpeedModel;
    function Placement: TModelPlacement;
    function Appearance: TSpeedModelAppearance;
    function LinesCopy: TStringList;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareLeChiamateDelVecchioPerUnModelloSenzaAspetto;
    [Test]
    procedure DovrebbeDareLeChiamateDelVecchioPerUnaMacchinaInGara;
    [Test]
    procedure DovrebbeGirareLAutoDellAngoloDiDeriva;
    [Test]
    procedure DovrebbeDisegnareLAutoSceltaDalGiocatore;
    [Test]
    procedure DovrebbeNonDisegnareLAutoDelGiocatoreFuoriTabellaOSenzaModello;
    [Test]
    procedure DovrebbeSostituireLaTexturaDellaLivreaERimetterlaDopo;
    [Test]
    procedure DovrebbeCaricareLaLivreaComeRossoVerdeBluAlfa;
    [Test]
    procedure DovrebbeLasciareLaTexturaDelModelloSeIlFileManca;
    [Test]
    procedure DovrebbeCreareLeTextureUnaVoltaSola;
    [Test]
    procedure DovrebbeCancellareLeTextureQuandoSiLibera;
    [Test]
    procedure DovrebbeDisegnareComeIlModelloUnaCosaCheNonEUnAuto;
    [Test]
    procedure DovrebbeNonDisegnareNullaSenzaModello;
    [Test]
    procedure DovrebbeDimenticareLUltimaTexturaDelMotoreAllaFine;
    [Test]
    procedure DovrebbeDareEccezioneSenzaRenderer;
  end;

implementation

uses
  mdl_base,
  DelphiDoom.Models.I3d.Types, DelphiDoom.Models.I3d.Factory, DelphiDoom.Models.I3d.Palette,
  DelphiDoom.Racing.Types, DelphiDoom.Racing.CarData, DelphiDoom.Engine.Speed.PlayerCarModel,
  DelphiDoom.Tests.Models.I3dFileBuilder;

const
  MAP_COEFFICIENT = 128.0;
  TEXTURE_FORMAT = GL_RGBA8;
  // the two textured materials of TI3dFileBuilder.CarModel
  LIVERY_TEXTURE = 'LIVERY';
  WIDE_TEXTURE = 'WIDE';

function CountOf(const ALines: TStringList; const APrefix: string): Integer;
var
  LLine: string;
begin
  Result := 0;
  for LLine in ALines do
    if LLine.StartsWith(APrefix) then
      Inc(Result);
end;

type
  /// <summary>The cars the test knows: one thing (the pointer 1) is a car with the appearance given</summary>
  TFakeAppearances = class(TInterfacedObject, ISpeedModelAppearances)
  strict private
    FAppearance: TSpeedModelAppearance;
  public
    constructor Create(const AAppearance: TSpeedModelAppearance);
    function TryGet(const AThing: Pointer; out AAppearance: TSpeedModelAppearance): Boolean;
  end;

  /// <summary>A PNG file of the data: a red 2x2 picture for the names that start with "red"</summary>
  TFakeTextureFiles = class(TInterfacedObject, ISpeedTextureSource)
  public
    function TryLoad(const AFileName: string; out AWidth, AHeight: Integer; out ARgba: TBytes): Boolean;
  end;

constructor TFakeAppearances.Create(const AAppearance: TSpeedModelAppearance);
begin
  inherited Create;
  FAppearance := AAppearance;
end;

function TFakeAppearances.TryGet(const AThing: Pointer; out AAppearance: TSpeedModelAppearance): Boolean;
begin
  Result := AThing = Pointer(1);
  if Result then
    AAppearance := FAppearance
  else
    AAppearance := Default(TSpeedModelAppearance);
end;

function TFakeTextureFiles.TryLoad(const AFileName: string; out AWidth, AHeight: Integer;
  out ARgba: TBytes): Boolean;
var
  LIndex: Integer;
begin
  Result := AFileName.StartsWith('red');
  AWidth := 0;
  AHeight := 0;
  ARgba := nil;
  if not Result then
    Exit;
  AWidth := 2;
  AHeight := 2;
  SetLength(ARgba, 16);
  for LIndex := 0 to 3 do
  begin
    ARgba[LIndex * 4] := 255;
    ARgba[LIndex * 4 + 1] := 0;
    ARgba[LIndex * 4 + 2] := 0;
    ARgba[LIndex * 4 + 3] := 255;
  end;
end;

// ---------------------------------------------------------------------------------------------------------
// The text of the fork (OPENGL/i3d_model.pas, OPENGL/i3d_textures.pas of Reference\Speed). Changed: the
// fields of O3DM_TObject are read from II3dModel (obj.scx -> Header.ScaleX...), the texture of the GPU of a
// material is a parameter, the color of a flat face is the one of its material as in the fork; parameters and
// locals have the names of the style of the repository (A..., L...), the expressions are the ones of the fork.

const
  DEF_I3D_SCALE = 256 * 2048;
  UVGLCONST = 262144 * 64;
  TIRE_EYE_COEF = 8.0;

procedure OldCreateTexture(const AModel: II3dModel; const AIndex: Integer; var ANames: TArray<GLuint>);
var
  LPixels: TArray<Cardinal>;
  LGlTex: GLuint;
begin
  LPixels := AModel.TextureToRgba(AIndex);
  glGenTextures(1, @LGlTex);
  glBindTexture(GL_TEXTURE_2D, LGlTex);
  glTexImage2D(GL_TEXTURE_2D, 0, TEXTURE_FORMAT,
               AModel.Textures[AIndex].Width, AModel.Textures[AIndex].Height,
               0, GL_RGBA, GL_UNSIGNED_BYTE, @LPixels[0]);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
  ANames[AIndex] := LGlTex;
end;

function OldCreateTextures(const AModel: II3dModel): TArray<GLuint>;
var
  LIndex: Integer;
begin
  SetLength(Result, AModel.TextureCount);
  for LIndex := 0 to AModel.TextureCount - 1 do
    OldCreateTexture(AModel, LIndex, Result);
end;

procedure OldRenderGL(const AModel: II3dModel; const ATextures: TArray<GLuint>;
  const AScaleX, AScaleY, AScaleZ: single; const AOffsetX, AOffsetY, AOffsetZ: single;
  const ATireRotation: array of single; const ATireAngle: single);
var
  LFace, LCorner: integer;
  LLastTexture, LNewTexture: GLuint;
  LTire: integer;
  LFaces: TArray<TI3dFace>;
  LHeader: TI3dHeader;
  LMaterial: TI3dMaterial;

  procedure _glcolor(const AMaterial: TI3dMaterial);
  var
    LColor: TI3dColor3f;
  begin
    LColor := TI3dPalette.Color3f(AMaterial.Color);
    if AMaterial.Flags and I3D_MATERIAL_TRANSLUCENT <> 0 then
      glColor4f(LColor.r, LColor.g, LColor.b, 0.5)
    else
      glColor4f(LColor.r, LColor.g, LColor.b, 1.0);
  end;

  procedure _gltexcoord(const ATextureX, ATextureY: integer);
  var
    LU, LV: single;
  begin
    LU := -ATextureX / UVGLCONST;
    LV := ATextureY / UVGLCONST;
    glTexCoord2f(LU, LV);
  end;

  procedure _glvertex(const AX, AY, AZ: integer);
  begin
    glVertex3f(
      (1.0 * AX - LHeader.CenterX) * LHeader.ScaleX / DEF_I3D_SCALE * AScaleX + AOffsetX,
      (1.0 * AY - LHeader.CenterY) * LHeader.ScaleY / DEF_I3D_SCALE * AScaleY + AOffsetY,
      -(1.0 * AZ - LHeader.CenterZ) * LHeader.ScaleZ / DEF_I3D_SCALE * AScaleZ + AOffsetZ
    );
  end;

  function _glX(const AX: integer): single;
  begin
    Result := (1.0 * AX - LHeader.CenterX) * LHeader.ScaleX / DEF_I3D_SCALE * AScaleX + AOffsetX;
  end;

  function _glY(const AY: integer): single;
  begin
    Result := (1.0 * AY - LHeader.CenterY) * LHeader.ScaleY / DEF_I3D_SCALE * AScaleY + AOffsetY;
  end;

  function _glZ(const AZ: integer): single;
  begin
    Result := -(1.0 * AZ - LHeader.CenterZ) * LHeader.ScaleZ / DEF_I3D_SCALE * AScaleZ + AOffsetZ;
  end;

begin
  LHeader := AModel.Header;
  LFaces := AModel.GetFaces;
  LLastTexture := $FFFFFFFF;

  for LFace := 0 to High(LFaces) do
  begin
    if not LFaces[LFace].Visible then
      Continue;
    if LFaces[LFace].MaterialIndex >= 0 then
    begin
      LMaterial := AModel.Materials[LFaces[LFace].MaterialIndex];
      LNewTexture := 0;
      if LMaterial.TextureIndex >= 0 then
        LNewTexture := ATextures[LMaterial.TextureIndex];
      if LNewTexture > 0 then
      begin
        glEnable(GL_TEXTURE_2D);
        if LNewTexture <> LLastTexture then
        begin
          glColor4f(1.0, 1.0, 1.0, 1.0);
          glBindTexture(GL_TEXTURE_2D, LNewTexture);
          LLastTexture := LNewTexture;
        end;
      end
      else
      begin
        glDisable(GL_TEXTURE_2D);
        LLastTexture := 0;
        _glcolor(LMaterial);
      end;
    end
    else
    begin
      glDisable(GL_TEXTURE_2D);
      LLastTexture := 0;
      glColor4f(1.0, 1.0, 1.0, 1.0);
    end;

    if AModel.HasTires and (LFace < 64) then
    begin
      LTire := LFace div 16;
      glPushMatrix;

      glTranslatef(_glX(AModel.Tires[LTire].CenterX), _glY(AModel.Tires[LTire].CenterY),
        _glZ(AModel.Tires[LTire].CenterZ));

      if LTire < 2 then
        glRotatef(ATireAngle, 0.0, 1.0, 0.0);

      glRotatef(ATireRotation[LTire], 1.0, 0.0, 0.0);

      glTranslatef(-_glX(AModel.Tires[LTire].CenterX), -_glY(AModel.Tires[LTire].CenterY),
        -_glZ(AModel.Tires[LTire].CenterZ));
    end;

    glBegin(GL_TRIANGLE_FAN);

    for LCorner := 0 to High(LFaces[LFace].Vertices) do
    begin
      _gltexcoord(LFaces[LFace].Vertices[LCorner].TextureX, LFaces[LFace].Vertices[LCorner].TextureY);
      _glvertex(LFaces[LFace].Vertices[LCorner].X, LFaces[LFace].Vertices[LCorner].Y,
        LFaces[LFace].Vertices[LCorner].Z);
    end;

    glEnd;

    if AModel.HasTires and (LFace < 64) then
      glPopMatrix;
  end;
  glEnable(GL_TEXTURE_2D);
end;

// RenderGLEx: the tires from the distances of the car, the textures of the livery for one draw
procedure OldRenderGLEx(const AModel: II3dModel; var ATextures: TArray<GLuint>;
  const AScaleX, AScaleY, AScaleZ: single; const AOffsetX, AOffsetY, AOffsetZ: single;
  const ACar: TSpeedModelAppearance; const ALivery: TArray<GLuint>);
var
  LIndex: integer;
  LTireRotation: array[0..3] of single;
  LTireAngle: single;
  LSaved: TArray<GLuint>;
  LMaterial: Integer;
begin
  if AModel.HasTires then
  begin
    for LIndex := 0 to 3 do
    begin
      LTireRotation[LIndex] := ACar.TireDistances[LIndex] / abs(AModel.Tires[LIndex].Perimeter / DEF_I3D_SCALE *
        AScaleX * MAP_COEFFICIENT * AModel.Header.ScaleY * TIRE_EYE_COEF) * 360.0;
      if LTireRotation[LIndex] > 0 then
        LTireRotation[LIndex] := LTireRotation[LIndex] - (trunc(LTireRotation[LIndex]) div 360) * 360;
    end;
    LTireAngle := ACar.TireAngle;
  end
  else
  begin
    for LIndex := 0 to 3 do
      LTireRotation[LIndex] := 0.0;
    LTireAngle := 0.0;
  end;
  LSaved := Copy(ATextures);
  for LIndex := 0 to 1 do
    if (ACar.Textures[LIndex] <> '') and (ALivery[LIndex] <> 0) then
    begin
      LMaterial := AModel.FindMaterialByTextureName(ACar.OriginalTextures[LIndex]);
      if LMaterial >= 0 then
        ATextures[AModel.Materials[LMaterial].TextureIndex] := ALivery[LIndex];
    end;
  OldRenderGL(AModel, ATextures, AScaleX, AScaleY, AScaleZ, AOffsetX, AOffsetY, AOffsetZ, LTireRotation,
    LTireAngle);
  ATextures := LSaved;
end;

// gld_RegisterI3DTexture with the PNG of the fake files: the same upload as a texture of the model
function OldRegisterTexture(const AWidth, AHeight: Integer; const ARgba: TBytes): GLuint;
begin
  glGenTextures(1, @Result);
  glBindTexture(GL_TEXTURE_2D, Result);
  glTexImage2D(GL_TEXTURE_2D, 0, TEXTURE_FORMAT, AWidth, AHeight, 0, GL_RGBA, GL_UNSIGNED_BYTE, @ARgba[0]);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
end;

{ TTestSpeedEngineModel }

procedure TTestSpeedEngineModel.Setup;
begin
  FGl := TSpeedFakeGl.Create;
  FResets := 0;
end;

procedure TTestSpeedEngineModel.TearDown;
begin
  FreeAndNil(FGl);
end;

function TTestSpeedEngineModel.CarModel: II3dModel;
begin
  Result := TI3dFactory.CreateParser.Parse(TI3dFileBuilder.CarModel);
end;

function TTestSpeedEngineModel.Placement: TModelPlacement;
begin
  Result.OffsetX := 0.5 / MAP_COEFFICIENT;
  Result.OffsetY := -1.25 / MAP_COEFFICIENT;
  Result.OffsetZ := 2.0 / MAP_COEFFICIENT;
  Result.ScaleX := -0.015 / MAP_COEFFICIENT;
  Result.ScaleY := 0.015 / MAP_COEFFICIENT;
  Result.ScaleZ := 0.015 / MAP_COEFFICIENT;
end;

function TTestSpeedEngineModel.Appearance: TSpeedModelAppearance;
begin
  Result := Default(TSpeedModelAppearance);
  Result.TireDistances[0] := 123.75;
  Result.TireDistances[1] := 2048.5;
  Result.TireDistances[2] := -77.0;
  Result.TireDistances[3] := 9999.125;
  Result.TireAngle := -12.5;
end;

function TTestSpeedEngineModel.NewModel(const AModel: II3dModel; const AAppearances: ISpeedModelAppearances;
  const AFiles: ISpeedTextureSource): TEngineSpeedModel;
begin
  Result := TEngineSpeedModel.CreateModel(AModel, TI3dFactory.CreateRenderer, Placement, MAP_COEFFICIENT,
    AAppearances, AFiles,
    function: GLint
    begin
      Result := TEXTURE_FORMAT;
    end,
    procedure
    begin
      Inc(FResets);
    end);
end;

function TTestSpeedEngineModel.LinesCopy: TStringList;
begin
  Result := TStringList.Create;
  Result.Assign(FGl.Lines);
  FGl.Clear;
end;

procedure TTestSpeedEngineModel.DovrebbeDareLeChiamateDelVecchioPerUnModelloSenzaAspetto;
var
  LModel: II3dModel;
  LNew: TEngineSpeedModel;
  LExpected, LActual: TStringList;
  LNames: TArray<GLuint>;
  LPlacement: TModelPlacement;
begin
  LModel := CarModel;
  LPlacement := Placement;
  LNames := OldCreateTextures(LModel);
  OldRenderGL(LModel, LNames, LPlacement.ScaleX, LPlacement.ScaleY, LPlacement.ScaleZ, LPlacement.OffsetX,
    LPlacement.OffsetY, LPlacement.OffsetZ, [0.0, 0.0, 0.0, 0.0], 0.0);
  LExpected := LinesCopy;
  TSpeedFakeGl.NextTexture := 1;
  LNew := NewModel(LModel, nil, nil);
  LActual := nil;
  try
    LNew.DrawSimple(0);
    LActual := LinesCopy;
    Assert.IsTrue(LExpected.Count > 100, 'chiamate del vecchio');
    Assert.AreEqual(LExpected.Text, LActual.Text);
  finally
    LNew.Free;
    LExpected.Free;
    LActual.Free;
  end;
end;

procedure TTestSpeedEngineModel.DovrebbeDareLeChiamateDelVecchioPerUnaMacchinaInGara;
var
  LModel: II3dModel;
  LNew: TEngineSpeedModel;
  LExpected, LActual: TStringList;
  LNames: TArray<GLuint>;
  LPlacement: TModelPlacement;
begin
  LModel := CarModel;
  LPlacement := Placement;
  LNames := OldCreateTextures(LModel);
  OldRenderGLEx(LModel, LNames, LPlacement.ScaleX, LPlacement.ScaleY, LPlacement.ScaleZ, LPlacement.OffsetX,
    LPlacement.OffsetY, LPlacement.OffsetZ, Appearance, [0, 0]);
  LExpected := LinesCopy;
  TSpeedFakeGl.NextTexture := 1;
  LNew := NewModel(LModel, TFakeAppearances.Create(Appearance), nil);
  LActual := nil;
  try
    LNew.DrawThing(Pointer(1), 0);
    LActual := LinesCopy;
    // the four tires are turned: 16 faces each, two rotations for the front ones and one for the back
    Assert.AreEqual(16 * 2 * 2 + 16 * 2, CountOf(LExpected, 'glRotatef('), 'rotazioni del vecchio');
    Assert.AreEqual(LExpected.Text, LActual.Text);
  finally
    LNew.Free;
    LExpected.Free;
    LActual.Free;
  end;
end;

procedure TTestSpeedEngineModel.DovrebbeGirareLAutoDellAngoloDiDeriva;
var
  LModel: II3dModel;
  LNew: TEngineSpeedModel;
  LExpected, LActual: TStringList;
  LNames: TArray<GLuint>;
  LPlacement: TModelPlacement;
  LCar: TSpeedModelAppearance;
begin
  // the fork turned the model by (angle + driftangle): the painter turns by the angle, the model by the drift
  LCar := Appearance;
  LCar.DriftDegrees := -7.25;
  LModel := CarModel;
  LPlacement := Placement;
  // the textures are made before (the old at the loading, the new at the first drawing): not compared here
  LNames := OldCreateTextures(LModel);
  FGl.Clear;
  glPushMatrix;
  glRotatef(-7.25, 0.0, 1.0, 0.0);
  OldRenderGLEx(LModel, LNames, LPlacement.ScaleX, LPlacement.ScaleY, LPlacement.ScaleZ, LPlacement.OffsetX,
    LPlacement.OffsetY, LPlacement.OffsetZ, LCar, [0, 0]);
  glPopMatrix;
  LExpected := LinesCopy;
  TSpeedFakeGl.NextTexture := 1;
  LNew := NewModel(LModel, TFakeAppearances.Create(LCar), nil);
  LActual := nil;
  try
    LNew.DrawSimple(0);
    FGl.Clear;
    LNew.DrawThing(Pointer(1), 0);
    LActual := LinesCopy;
    Assert.AreEqual('glPushMatrix', LActual[0].Substring(0, Length('glPushMatrix')));
    Assert.AreEqual(LExpected.Text, LActual.Text);
  finally
    LNew.Free;
    LExpected.Free;
    LActual.Free;
  end;
end;

procedure TTestSpeedEngineModel.DovrebbeDisegnareLAutoSceltaDalGiocatore;
var
  LModel: II3dModel;
  LPlayer: TEngineSpeedPlayerCarModel;
  LExpected, LActual: TStringList;
  LNames: TArray<GLuint>;
  LPlacement: TModelPlacement;
  LCar: TSpeedModelAppearance;
  LAsked: TStringList;
begin
  // gld_DrawPlayerModel of the fork: the car of the player is the one of its carinfo, drawn as RenderGLEx with
  // the drift; here the model of that car is made once, by its name
  LCar := Appearance;
  LCar.Car := 5;
  LCar.DriftDegrees := 3.5;
  LModel := CarModel;
  LPlacement := Placement;
  LNames := OldCreateTextures(LModel);
  FGl.Clear;
  glPushMatrix;
  glRotatef(3.5, 0.0, 1.0, 0.0);
  OldRenderGLEx(LModel, LNames, LPlacement.ScaleX, LPlacement.ScaleY, LPlacement.ScaleZ, LPlacement.OffsetX,
    LPlacement.OffsetY, LPlacement.OffsetZ, LCar, [0, 0]);
  glPopMatrix;
  LExpected := LinesCopy;
  TSpeedFakeGl.NextTexture := 1;
  LAsked := TStringList.Create;
  LActual := nil;
  LPlayer := TEngineSpeedPlayerCarModel.CreateModel(TFakeAppearances.Create(LCar),
    function(AFileName: string): TBaseModel
    begin
      LAsked.Add(AFileName);
      Result := NewModel(LModel, TFakeAppearances.Create(LCar), nil);
    end);
  try
    LPlayer.DrawSimple(0);
    LPlayer.DrawThing(Pointer(2), 0);
    Assert.AreEqual(0, FGl.Lines.Count, 'nessuna auto senza la cosa del giocatore');
    // the first drawing makes the model and its textures; the second is compared
    LPlayer.DrawThing(Pointer(1), 0);
    FGl.Clear;
    LPlayer.DrawThing(Pointer(1), 0);
    LActual := LinesCopy;
    Assert.AreEqual(LExpected.Text, LActual.Text);
    Assert.AreEqual(1, LAsked.Count, 'il modello si fa una volta');
    Assert.AreEqual(UpperCase(RACING_CAR_DATA[5].Model3d), LAsked[0]);
  finally
    LPlayer.Free;
    LExpected.Free;
    LActual.Free;
    LAsked.Free;
  end;
end;

procedure TTestSpeedEngineModel.DovrebbeNonDisegnareLAutoDelGiocatoreFuoriTabellaOSenzaModello;
var
  LCar: TSpeedModelAppearance;
  LPlayer: TEngineSpeedPlayerCarModel;
  LAsked: Integer;
begin
  LCar := Appearance;
  LCar.Car := -1;
  LAsked := 0;
  LPlayer := TEngineSpeedPlayerCarModel.CreateModel(TFakeAppearances.Create(LCar),
    function(AFileName: string): TBaseModel
    begin
      Inc(LAsked);
      Result := nil;
    end);
  try
    LPlayer.DrawThing(Pointer(1), 0);
    Assert.AreEqual(0, LAsked, 'auto fuori tabella');
  finally
    LPlayer.Free;
  end;
  LCar.Car := 0;
  LPlayer := TEngineSpeedPlayerCarModel.CreateModel(TFakeAppearances.Create(LCar),
    function(AFileName: string): TBaseModel
    begin
      Inc(LAsked);
      Result := nil;
    end);
  try
    LPlayer.DrawThing(Pointer(1), 0);
    LPlayer.DrawThing(Pointer(1), 0);
    Assert.AreEqual(1, LAsked, 'un modello che manca si chiede una volta');
    Assert.AreEqual(0, FGl.Lines.Count);
  finally
    LPlayer.Free;
  end;
  Assert.WillRaise(
    procedure
    begin
      TEngineSpeedPlayerCarModel.CreateModel(nil, nil).Free;
    end, EArgumentNilException);
end;

procedure TTestSpeedEngineModel.DovrebbeSostituireLaTexturaDellaLivreaERimetterlaDopo;
var
  LModel: II3dModel;
  LNew: TEngineSpeedModel;
  LExpected, LActual: TStringList;
  LNames, LLivery: TArray<GLuint>;
  LPlacement: TModelPlacement;
  LCar: TSpeedModelAppearance;
  LWidth, LHeight: Integer;
  LRgba: TBytes;
  LFiles: ISpeedTextureSource;
begin
  LModel := CarModel;
  Assert.IsTrue(LModel.TextureCount >= 2, 'texture del modello di prova');
  LPlacement := Placement;
  LCar := Appearance;
  // the second slot of the livery on the wide texture; the first names a texture that the model does not have
  LCar.OriginalTextures[0] := 'NOSUCH';
  LCar.Textures[0] := 'red0.png';
  LCar.OriginalTextures[1] := WIDE_TEXTURE;
  LCar.Textures[1] := 'red.png';
  LFiles := TFakeTextureFiles.Create;
  LNames := OldCreateTextures(LModel);
  LFiles.TryLoad('red.png', LWidth, LHeight, LRgba);
  SetLength(LLivery, 2);
  LLivery[1] := OldRegisterTexture(LWidth, LHeight, LRgba);
  OldRenderGLEx(LModel, LNames, LPlacement.ScaleX, LPlacement.ScaleY, LPlacement.ScaleZ, LPlacement.OffsetX,
    LPlacement.OffsetY, LPlacement.OffsetZ, LCar, LLivery);
  OldRenderGL(LModel, LNames, LPlacement.ScaleX, LPlacement.ScaleY, LPlacement.ScaleZ, LPlacement.OffsetX,
    LPlacement.OffsetY, LPlacement.OffsetZ, [0.0, 0.0, 0.0, 0.0], 0.0);
  LExpected := LinesCopy;
  TSpeedFakeGl.NextTexture := 1;
  LNew := NewModel(LModel, TFakeAppearances.Create(LCar), LFiles);
  LActual := nil;
  try
    LNew.DrawThing(Pointer(1), 0);
    LNew.DrawThing(Pointer(2), 0);
    LActual := LinesCopy;
    Assert.IsTrue(LExpected.IndexOf('glBindTexture($0DE1,' + IntToStr(LLivery[1]) + ')') >= 0,
      'la livrea e'' legata nel vecchio');
    Assert.AreEqual(LExpected.Text, LActual.Text);
  finally
    LNew.Free;
    LExpected.Free;
    LActual.Free;
  end;
end;

procedure TTestSpeedEngineModel.DovrebbeCaricareLaLivreaComeRossoVerdeBluAlfa;
var
  LModel: II3dModel;
  LNew: TEngineSpeedModel;
  LCar: TSpeedModelAppearance;
begin
  LModel := CarModel;
  LCar := Appearance;
  LCar.OriginalTextures[0] := LIVERY_TEXTURE;
  LCar.Textures[0] := 'red.png';
  LNew := NewModel(LModel, TFakeAppearances.Create(LCar), TFakeTextureFiles.Create);
  try
    LNew.DrawThing(Pointer(1), 0);
    Assert.AreEqual(LModel.TextureCount + 1, TSpeedFakeGl.FirstPixels.Count);
    Assert.AreEqual('255,0,0,255', TSpeedFakeGl.FirstPixels[TSpeedFakeGl.FirstPixels.Count - 1]);
  finally
    LNew.Free;
  end;
end;

procedure TTestSpeedEngineModel.DovrebbeLasciareLaTexturaDelModelloSeIlFileManca;
var
  LModel: II3dModel;
  LNew: TEngineSpeedModel;
  LCar: TSpeedModelAppearance;
  LWithLivery, LPlain: TStringList;
begin
  LModel := CarModel;
  LCar := Appearance;
  LCar.OriginalTextures[0] := LIVERY_TEXTURE;
  LCar.Textures[0] := 'missing.png';
  LNew := NewModel(LModel, TFakeAppearances.Create(LCar), TFakeTextureFiles.Create);
  LPlain := nil;
  try
    LNew.DrawThing(Pointer(1), 0);
    FGl.Clear;
    LNew.DrawThing(Pointer(1), 0);
    LWithLivery := LinesCopy;
    LCar.Textures[0] := '';
  finally
    LNew.Free;
  end;
  // the same names of the GPU for the textures of the second model
  TSpeedFakeGl.NextTexture := 1;
  LNew := NewModel(LModel, TFakeAppearances.Create(LCar), TFakeTextureFiles.Create);
  try
    LNew.DrawThing(Pointer(1), 0);
    FGl.Clear;
    LNew.DrawThing(Pointer(1), 0);
    LPlain := LinesCopy;
    Assert.AreEqual(LPlain.Text, LWithLivery.Text);
  finally
    LNew.Free;
    LWithLivery.Free;
    LPlain.Free;
  end;
end;

procedure TTestSpeedEngineModel.DovrebbeCreareLeTextureUnaVoltaSola;
var
  LModel: II3dModel;
  LNew: TEngineSpeedModel;
  LGenerated, LIndex: Integer;
begin
  LModel := CarModel;
  LNew := NewModel(LModel, nil, nil);
  try
    LNew.DrawSimple(0);
    LNew.DrawSimple(0);
    LNew.Draw(0, 1, 0.5);
    LGenerated := 0;
    for LIndex := 0 to FGl.Lines.Count - 1 do
      if FGl.Lines[LIndex].StartsWith('glGenTextures(') then
        Inc(LGenerated);
    Assert.AreEqual(LModel.TextureCount, LGenerated);
  finally
    LNew.Free;
  end;
end;

procedure TTestSpeedEngineModel.DovrebbeCancellareLeTextureQuandoSiLibera;
var
  LModel: II3dModel;
  LNew: TEngineSpeedModel;
  LCar: TSpeedModelAppearance;
begin
  LModel := CarModel;
  LCar := Appearance;
  LCar.OriginalTextures[0] := LIVERY_TEXTURE;
  LCar.Textures[0] := 'red.png';
  LNew := NewModel(LModel, TFakeAppearances.Create(LCar), TFakeTextureFiles.Create);
  LNew.DrawThing(Pointer(1), 0);
  LNew.Free;
  // the textures of the model and the one of the livery, each once
  Assert.AreEqual(LModel.TextureCount + 1, TSpeedFakeGl.Deleted.Count);
  Assert.AreEqual(Cardinal(1), TSpeedFakeGl.Deleted[0]);
  Assert.AreEqual(Cardinal(LModel.TextureCount + 1), TSpeedFakeGl.Deleted[TSpeedFakeGl.Deleted.Count - 1]);
end;

procedure TTestSpeedEngineModel.DovrebbeDisegnareComeIlModelloUnaCosaCheNonEUnAuto;
var
  LNew: TEngineSpeedModel;
  LThing, LSimple: TStringList;
begin
  LNew := NewModel(CarModel, TFakeAppearances.Create(Appearance), nil);
  LThing := nil;
  LSimple := nil;
  try
    LNew.DrawSimple(0);
    FGl.Clear;
    LNew.DrawThing(Pointer(2), 0);
    LThing := LinesCopy;
    LNew.DrawSimple(0);
    LSimple := LinesCopy;
    Assert.AreEqual(LSimple.Text, LThing.Text);
  finally
    LNew.Free;
    LThing.Free;
    LSimple.Free;
  end;
end;

procedure TTestSpeedEngineModel.DovrebbeNonDisegnareNullaSenzaModello;
var
  LNew: TEngineSpeedModel;
begin
  LNew := NewModel(nil, TFakeAppearances.Create(Appearance), nil);
  try
    LNew.DrawSimple(0);
    LNew.DrawThing(Pointer(1), 0);
    Assert.AreEqual(0, FGl.Lines.Count);
    Assert.AreEqual(0, FResets);
  finally
    LNew.Free;
  end;
end;

procedure TTestSpeedEngineModel.DovrebbeDimenticareLUltimaTexturaDelMotoreAllaFine;
var
  LNew: TEngineSpeedModel;
begin
  LNew := NewModel(CarModel, nil, nil);
  try
    LNew.DrawSimple(0);
    LNew.DrawSimple(0);
    Assert.AreEqual(2, FResets);
    Assert.AreEqual('glEnable($0DE1)', FGl.Lines[FGl.Lines.Count - 1]);
  finally
    LNew.Free;
  end;
end;

procedure TTestSpeedEngineModel.DovrebbeDareEccezioneSenzaRenderer;
begin
  Assert.WillRaise(
    procedure
    begin
      TEngineSpeedModel.CreateModel(CarModel, nil, Placement, MAP_COEFFICIENT, nil, nil,
        function: GLint
        begin
          Result := TEXTURE_FORMAT;
        end,
        procedure
        begin
        end).Free;
    end, EArgumentNilException);
end;

end.
