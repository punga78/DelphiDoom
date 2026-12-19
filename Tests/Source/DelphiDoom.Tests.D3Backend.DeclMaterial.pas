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
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.ImageResolver.Intf,
  DelphiDoom.D3Backend.Materials.Intf;

type
  /// <summary>An image resolver that names every image it is asked for and gives an image with its name</summary>
  TTestD3BackendNamingResolver = class(TInterfacedObject, ID3BackendImageResolver)
  strict private
    FAsked: TStringList;
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>An image named as the reference, with ":cube" for a cube map, "clamp" for a clamped one</summary>
    function ResolveImage(const AImage: TMaterialImageReference): ID3BackendImage;
    /// <summary>The names asked, in order</summary>
    property Asked: TStringList read FAsked;
  end;

  [TestFixture]
  [Category('D3Backend')]
  TTestD3BackendDeclMaterial = class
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
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Decl.Types,
  DelphiDoom.Decl.Factory,
  DelphiDoom.Decl.Source.Memory,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.LightMaterial.Intf,
  DelphiDoom.D3Backend.DeclMaterial,
  DelphiDoom.D3Backend.DeclMaterials;

type
  TTestD3BackendNamedImage = class(TInterfacedObject, ID3BackendImage)
  strict private
    FName: AnsiString;
  public
    constructor Create(const AName: AnsiString);
    procedure Bind;
    function Name: AnsiString;
  end;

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
    '}' + #10;

{ TTestD3BackendNamedImage }

constructor TTestD3BackendNamedImage.Create(const AName: AnsiString);
begin
  inherited Create;
  FName := AName;
end;

procedure TTestD3BackendNamedImage.Bind;
begin
end;

function TTestD3BackendNamedImage.Name: AnsiString;
begin
  Result := FName;
end;

{ TTestD3BackendNamingResolver }

constructor TTestD3BackendNamingResolver.Create;
begin
  inherited Create;
  FAsked := TStringList.Create;
end;

destructor TTestD3BackendNamingResolver.Destroy;
begin
  FAsked.Free;
  inherited Destroy;
end;

function TTestD3BackendNamingResolver.ResolveImage(const AImage: TMaterialImageReference): ID3BackendImage;
var
  LName: AnsiString;
begin
  LName := AImage.Name;
  if AImage.CubeMap <> TMaterialCubeMap.Flat2D then
    LName := LName + ':cube';
  if AImage.RepeatMode = TMaterialTextureRepeat.Clamp then
    LName := LName + ':clamp';
  FAsked.Add(string(LName));
  Result := TTestD3BackendNamedImage.Create(LName);
end;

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

end.
