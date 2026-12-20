{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the images of the subview stages  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.DynamicStageImages;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.DynamicStageImages.Intf;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendDynamicStageImages = class(TObject)
  strict private
    FScratch: ID3BackendImage;
    FScratch2: ID3BackendImage;
    FOwnMap: ID3BackendImage;
    FImages: ID3BackendDynamicStageImages;
    function Material(const AName: AnsiString; const AImage: ID3BackendImage): ID3BackendMaterial;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRichiedereLeImmaginiScratch;
    [Test]
    procedure DovrebbeDareLImmagineDelMaterialePrimaDellaCattura;
    [Test]
    [TestCase('specchio', '3,_scratch')]
    [TestCase('xray', '4,_scratch2')]
    [TestCase('remota senza mappa', '5,_scratch')]
    procedure DovrebbeDareLImmagineDellOriginale(const AKind: Integer; const AExpected: string);
    [Test]
    procedure DovrebbeTenereLaMappaDiUnoStadioRemoto;
    [Test]
    procedure DovrebbeTenereLImmagineTraIFotogrammiEPerNome;
    [Test]
    procedure DovrebbeRifiutareUnoStadioSenzaSottovista;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.DynamicStageImages,
  DelphiDoom.Tests.D3Backend.FakeCopyImage,
  DelphiDoom.Tests.D3Backend.FakeMaterial;

{ TTestD3BackendDynamicStageImages }

procedure TTestD3BackendDynamicStageImages.Setup;
begin
  FScratch := TTestD3BackendCopyImage.Create('_scratch', 16, 16);
  FScratch2 := TTestD3BackendCopyImage.Create('_scratch2', 16, 16);
  FOwnMap := TTestD3BackendCopyImage.Create('textures/camera', 64, 64);
  FImages := TD3DynamicStageImages.Create(FScratch, FScratch2);
end;

procedure TTestD3BackendDynamicStageImages.TearDown;
begin
  FImages := nil;
  FOwnMap := nil;
  FScratch2 := nil;
  FScratch := nil;
end;

function TTestD3BackendDynamicStageImages.Material(const AName: AnsiString;
  const AImage: ID3BackendImage): ID3BackendMaterial;
var
  LMaterial: TTestD3BackendMaterial;
begin
  LMaterial := TTestD3BackendMaterial.Create(AName, True, TMaterialCoverage.Translucent, 2, 0, 0);
  Result := LMaterial;
  LMaterial.AddStage(Default(TMaterialStage), AImage);
end;

procedure TTestD3BackendDynamicStageImages.DovrebbeRichiedereLeImmaginiScratch;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3DynamicStageImages.Create(nil, FScratch2);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3DynamicStageImages.Create(FScratch, nil);
    end, EArgumentNilException);
end;

procedure TTestD3BackendDynamicStageImages.DovrebbeDareLImmagineDelMaterialePrimaDellaCattura;
begin
  // a stage no subview has rendered: the image of the material (nil without a map: nothing is bound)
  Assert.IsNull(FImages.StageImage(Material('a', nil), 0));
  Assert.AreEqual('textures/camera', string(FImages.StageImage(Material('b', FOwnMap), 0).Name));
end;

procedure TTestD3BackendDynamicStageImages.DovrebbeDareLImmagineDellOriginale(const AKind: Integer;
  const AExpected: string);
var
  LMaterial: ID3BackendMaterial;
begin
  LMaterial := Material('a', nil);
  Assert.AreEqual(AExpected, string(FImages.CaptureImage(LMaterial, 0, TMaterialDynamicImage(AKind)).Name));
  Assert.AreEqual(AExpected, string(FImages.StageImage(LMaterial, 0).Name));
end;

procedure TTestD3BackendDynamicStageImages.DovrebbeTenereLaMappaDiUnoStadioRemoto;
var
  LMaterial: ID3BackendMaterial;
begin
  // R_RemoteRender: if (!stage->image) stage->image = globalImages->scratchImage; a mirror always takes _scratch
  LMaterial := Material('a', FOwnMap);
  Assert.AreEqual('textures/camera', string(FImages.CaptureImage(LMaterial, 0,
    TMaterialDynamicImage.RemoteRender).Name));
  Assert.AreEqual('_scratch', string(FImages.CaptureImage(LMaterial, 0, TMaterialDynamicImage.MirrorRender).Name));
  // once it has _scratch, a remote capture keeps it
  Assert.AreEqual('_scratch', string(FImages.CaptureImage(LMaterial, 0, TMaterialDynamicImage.RemoteRender).Name));
end;

procedure TTestD3BackendDynamicStageImages.DovrebbeTenereLImmagineTraIFotogrammiEPerNome;
begin
  FImages.CaptureImage(Material('a', nil), 0, TMaterialDynamicImage.XRayRender);
  // another object of the same name is the same material of the original (one material for a name)
  Assert.AreEqual('_scratch2', string(FImages.StageImage(Material('a', nil), 0).Name));
  Assert.IsNull(FImages.StageImage(Material('b', nil), 0));
end;

procedure TTestD3BackendDynamicStageImages.DovrebbeRifiutareUnoStadioSenzaSottovista;
begin
  Assert.WillRaise(
    procedure
    begin
      FImages.CaptureImage(Material('a', nil), 0, TMaterialDynamicImage.Static);
    end, ED3BackendException);
  Assert.WillRaise(
    procedure
    begin
      FImages.CaptureImage(nil, 0, TMaterialDynamicImage.MirrorRender);
    end, EArgumentNilException);
end;

end.
