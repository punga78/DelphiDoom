{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the materials of the declarations }
{                                                                              }
{  Materials written for the test, read by the declaration manager of          }
{  IdTech4\Decl from memory; the images are those of a fake resolver.          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.DeclMaterial;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DUnitX.TestFramework,
  DelphiDoom.Decl.Intf,
  DelphiDoom.D3Backend.Materials.Intf,
  DelphiDoom.D3Backend.MegaTexture.Intf,
  DelphiDoom.D3Backend.MegaTextureLoader.Intf,
  DelphiDoom.Tests.D3Backend.FakeNamingResolver;

type
  [TestFixture]
  [Category('D3Backend')]
  TTestD3BackendDeclMaterial = class
  strict private
    type
      /// <summary>A loader of mega textures that keeps the names it is asked and loads none</summary>
      TNamesLoader = class(TInterfacedObject, ID3MegaTextureLoader)
      strict private
        FNames: TStringList;
      public
        constructor Create;
        destructor Destroy; override;
        function Load(const AFileBase: AnsiString): ID3MegaTexture;
        property Names: TStringList read FNames;
      end;
  strict private
    FManager: IDeclManager;
    FResolver: TTestD3BackendNamingResolver;
    FResolverReference: IInterface;
    FMaterials: ID3BackendMaterials;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareIMembriDelMaterialeDelleDichiarazioni;
    [Test]
    procedure DovrebbeChiedereAlRisolutoreLImmagineDiOgniStadioConUnaMappa;
    [Test]
    procedure DovrebbeDareLImmagineDiAttenuazioneDiUnaLuce;
    [Test]
    procedure DovrebbeDareLoStessoOggettoPerLoStessoNome;
    [Test]
    procedure DovrebbeDareIlMaterialeDiDefaultPerUnNomeNonDichiarato;
    [Test]
    procedure DovrebbeLasciareGliStadiSenzaImmagineSenzaRisolutore;
    [Test]
    procedure DovrebbeRifiutareIlMaterialeNil;
    [Test]
    procedure DovrebbeDareIMembriDellePassateDegliShader;
    [Test]
    procedure DovrebbeChiedereLaMegaTextureDegliStadiQuandoNasceIlMateriale;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Decl.Types,
  DelphiDoom.Decl.Factory,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.Decl.Source.Memory,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.LightMaterial.Intf,
  DelphiDoom.D3Backend.ShaderMaterial.Intf,
  DelphiDoom.D3Backend.MegaTextureMaterial.Intf,
  DelphiDoom.D3Backend.DeclMaterial,
  DelphiDoom.D3Backend.DeclMaterials;

const
  SMaterials =
    'textures/test/wall' + #10 +
    '{' + #10 +
    '  polygonOffset 2' + #10 +
    '  sort decal' + #10 +
    '  { blend blend map textures/test/a.tga }' + #10 +
    '  { blend add cameraCubeMap env/sky }' + #10 +
    '  { blend add color 1, 0, 0, 1 }' + #10 +
    '}' + #10 +
    'lights/test/fog' + #10 +
    '{' + #10 +
    '  fogLight' + #10 +
    '  lightFalloffImage makeIntensity( lights/falloff )' + #10 +
    '  { map _fog }' + #10 +
    '}' + #10 +
    'textures/test/glass' + #10 +
    '{' + #10 +
    '  backSided' + #10 +
    '  bumpmap textures/test/n.tga' + #10 +
    '  {' + #10 +
    '    program heatHaze.vfp' + #10 +
    '    vertexParm 0 1' + #10 +
    '    fragmentMap 0 _currentRender' + #10 +
    '    fragmentMap 2 textures/test/b.tga' + #10 +
    '  }' + #10 +
    '}' + #10 +
    'textures/test/terrain' + #10 +
    '{' + #10 +
    '  { megaTexture terrain/big.tga }' + #10 +
    '}' + #10;

{ TTestD3BackendDeclMaterial }

procedure TTestD3BackendDeclMaterial.Setup;
var
  LSource: TDeclMemorySource;
  LSourceReference: IInterface;
begin
  LSource := TDeclMemorySource.Create;
  LSourceReference := LSource;
  LSource.Add('materials/test.mtr', SMaterials);
  FManager := TDeclFactory.CreateStandardManager(LSource, nil, False);
  FManager.GetRegistry.RegisterDeclFolder('materials', '.mtr', DECL_MATERIAL);
  FResolver := TTestD3BackendNamingResolver.Create;
  FResolverReference := FResolver;
  FMaterials := TD3BackendDeclMaterials.Create(FManager, FResolver);
end;

procedure TTestD3BackendDeclMaterial.TearDown;
begin
  FMaterials := nil;
  FResolverReference := nil;
  FManager := nil;
end;

procedure TTestD3BackendDeclMaterial.DovrebbeDareIMembriDelMaterialeDelleDichiarazioni;
var
  LMaterial: ID3BackendMaterial;
begin
  LMaterial := FMaterials.FindMaterial('textures/test/wall');
  Assert.AreEqual('textures/test/wall', string(LMaterial.Name));
  Assert.IsTrue(LMaterial.IsDrawn);
  Assert.AreEqual(3, LMaterial.NumStages);
  Assert.IsTrue(LMaterial.TestMaterialFlag(MF_POLYGONOFFSET));
  Assert.AreEqual(Single(2), LMaterial.PolygonOffset);
  // sort decal (SS_DECAL)
  Assert.AreEqual(Single(2), LMaterial.Sort);
  Assert.IsTrue(LMaterial.Stage(0).Texture.HasImage);
end;

procedure TTestD3BackendDeclMaterial.DovrebbeChiedereAlRisolutoreLImmagineDiOgniStadioConUnaMappa;
var
  LMaterial: ID3BackendMaterial;
begin
  LMaterial := FMaterials.FindMaterial('textures/test/wall');
  // the name as the material gives it (the canonical name of ImageFromFile is slice 4)
  Assert.AreEqual('textures/test/a.tga', string(LMaterial.StageImage(0).Name));
  Assert.AreEqual('env/sky:cube', string(LMaterial.StageImage(1).Name));
  // a stage without a map has the default image, as ParseStage gives it
  Assert.AreEqual('_default', string(LMaterial.StageImage(2).Name));
  Assert.AreEqual(3, FResolver.Asked.Count);
end;

procedure TTestD3BackendDeclMaterial.DovrebbeDareLImmagineDiAttenuazioneDiUnaLuce;
var
  LLight: ID3BackendLightMaterial;
begin
  Assert.IsTrue(Supports(FMaterials.FindMaterial('lights/test/fog'), ID3BackendLightMaterial, LLight));
  Assert.IsTrue(LLight.IsFogLight);
  Assert.IsFalse(LLight.IsBlendLight);
  Assert.IsFalse(LLight.IsAmbientLight);
  // ImageFromFile( str, TF_DEFAULT, false, TR_CLAMP, TD_DEFAULT )
  Assert.AreEqual('makeIntensity( lights/falloff):clamp', string(LLight.LightFalloffImage.Name));
end;

procedure TTestD3BackendDeclMaterial.DovrebbeDareLoStessoOggettoPerLoStessoNome;
begin
  Assert.IsTrue(FMaterials.FindMaterial('textures/test/wall') = FMaterials.FindMaterial('textures/test/wall'));
  Assert.AreEqual(3, FResolver.Asked.Count, FResolver.Asked.CommaText);
end;

procedure TTestD3BackendDeclMaterial.DovrebbeDareIlMaterialeDiDefaultPerUnNomeNonDichiarato;
var
  LMaterial: ID3BackendMaterial;
begin
  LMaterial := FMaterials.FindMaterial('textures/test/missing');
  Assert.IsNotNull(LMaterial);
  Assert.AreEqual('textures/test/missing', string(LMaterial.Name));
  // the implicit text of idMaterial: the image of the same name
  Assert.IsTrue(LMaterial.NumStages > 0);
end;

procedure TTestD3BackendDeclMaterial.DovrebbeLasciareGliStadiSenzaImmagineSenzaRisolutore;
var
  LMaterials: ID3BackendMaterials;
  LMaterial: ID3BackendMaterial;
  LLight: ID3BackendLightMaterial;
begin
  LMaterials := TD3BackendDeclMaterials.Create(FManager, nil);
  LMaterial := LMaterials.FindMaterial('lights/test/fog');
  Assert.AreEqual(1, LMaterial.NumStages);
  Assert.IsNull(LMaterial.StageImage(0));
  Assert.IsTrue(Supports(LMaterial, ID3BackendLightMaterial, LLight));
  Assert.IsNull(LLight.LightFalloffImage);
end;

procedure TTestD3BackendDeclMaterial.DovrebbeRifiutareIlMaterialeNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3BackendDeclMaterial.Create('x', nil, nil).Free;
    end, EArgumentNilException);
end;

procedure TTestD3BackendDeclMaterial.DovrebbeDareIMembriDellePassateDegliShader;
var
  LShader: ID3BackendShaderMaterial;
  LMaterial: ID3BackendMaterial;
  LIndex, LProgramStage: Integer;
begin
  LMaterial := FMaterials.FindMaterial('textures/test/glass');
  Assert.IsTrue(Supports(LMaterial, ID3BackendShaderMaterial, LShader));
  Assert.IsTrue(LShader.HasAmbient);
  Assert.IsFalse(LShader.IsPortalSky);
  Assert.IsFalse(LShader.SuppressInSubview);
  Assert.AreEqual(Ord(TMaterialCullType.BackSided), Ord(LShader.CullType));
  Assert.IsTrue(LShader.BumpStageIndex >= 0);
  Assert.AreEqual(Ord(TMaterialLighting.Bump), Ord(LMaterial.Stage(LShader.BumpStageIndex).Lighting));
  LProgramStage := -1;
  for LIndex := 0 to LMaterial.NumStages - 1 do
    if LMaterial.Stage(LIndex).HasNewStage then
      LProgramStage := LIndex;
  Assert.IsTrue(LProgramStage >= 0);
  // the images of the fragment program: the slot 1 that the material skips is NULL
  Assert.AreEqual('_currentRender', string(LShader.FragmentProgramImage(LProgramStage, 0).Name));
  Assert.IsNull(LShader.FragmentProgramImage(LProgramStage, 1));
  Assert.AreEqual('textures/test/b.tga', string(LShader.FragmentProgramImage(LProgramStage, 2).Name));
  Assert.IsNull(LShader.FragmentProgramImage(LProgramStage, 3));
end;

{ TTestD3BackendDeclMaterial.TNamesLoader }

constructor TTestD3BackendDeclMaterial.TNamesLoader.Create;
begin
  inherited Create;
  FNames := TStringList.Create;
end;

destructor TTestD3BackendDeclMaterial.TNamesLoader.Destroy;
begin
  FNames.Free;
  inherited Destroy;
end;

function TTestD3BackendDeclMaterial.TNamesLoader.Load(const AFileBase: AnsiString): ID3MegaTexture;
begin
  FNames.Add(string(AFileBase));
  Result := nil;
end;

procedure TTestD3BackendDeclMaterial.DovrebbeChiedereLaMegaTextureDegliStadiQuandoNasceIlMateriale;
var
  LLoader: TNamesLoader;
  LLoaderReference: ID3MegaTextureLoader;
  LMaterials: ID3BackendMaterials;
  LMaterial: ID3BackendMaterial;
  LMega: ID3BackendMegaTextureMaterial;
begin
  LLoader := TNamesLoader.Create;
  LLoaderReference := LLoader;
  LMaterials := TD3BackendDeclMaterials.Create(FManager, FResolver, LLoaderReference);
  LMaterial := LMaterials.FindMaterial('textures/test/terrain');
  Assert.AreEqual(1, LLoader.Names.Count);
  Assert.AreEqual('terrain/big.tga', LLoader.Names[0]);
  Assert.IsTrue(Supports(LMaterial, ID3BackendMegaTextureMaterial, LMega));
  // the loader had no file: the stage has no mega texture (the shader passes refuse to draw it)
  Assert.IsNull(LMega.StageMegaTexture(0));
  Assert.AreEqual('megaTexture.vfp', string(LMaterial.Stage(0).NewStage.VertexProgram));
  // a material without megaTexture stages asks nothing
  LMaterials.FindMaterial('textures/test/wall');
  Assert.AreEqual(1, LLoader.Names.Count);
end;

end.
