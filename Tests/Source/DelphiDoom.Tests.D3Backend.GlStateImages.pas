{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the images in the GL state        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.GlStateImages;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.Tests.D3Backend.FakeRecorder;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendGlStateImages = class(TObject)
  strict private
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FState: ID3GlState;
    function Lines: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeAbilitareIlTipoELegareUnaVolta;
    [Test]
    procedure DovrebbeCambiareTipoSullaStessaUnita;
    [Test]
    procedure DovrebbeNonAbilitareOltreLeUnitaFisse;
    [Test]
    procedure DovrebbeRifiutareUnUnitaSenzaStato;
    [Test]
    procedure DovrebbeDisabilitareConBindNull;
    [Test]
    procedure DovrebbeDimenticareLaTextureDopoLoSgancio;
    [Test]
    procedure DovrebbeImpostareLeFacceDopoLInvalidazione;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  DelphiDoom.Logging.Intf,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.GlState,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.Tests.D3Backend.FakeLog;

{ TTestD3BackendGlStateImages }

procedure TTestD3BackendGlStateImages.Setup;
begin
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  // 2 units of the fixed pipeline, 8 that a fragment program can sample
  FState := TD3GlState.Create(TD3RecordingGlDevice.Create(FRecorder), TD3BackendSettings.Create,
    TTestD3BackendLog.Create, TD3GlConfig.Make(640, 480, 2, 8));
  FState.SetDefaultState;
  FRecorder.Lines.Clear;
end;

procedure TTestD3BackendGlStateImages.TearDown;
begin
  FState := nil;
  FRecorderReference := nil;
end;

function TTestD3BackendGlStateImages.Lines: string;
begin
  Result := Trim(FRecorder.Lines.Text);
  FRecorder.Lines.Clear;
end;

procedure TTestD3BackendGlStateImages.DovrebbeAbilitareIlTipoELegareUnaVolta;
begin
  FState.BindImage(TD3TextureType.Texture2D, 5);
  Assert.AreEqual('glEnable($0DE1)' + sLineBreak + 'glBindTexture($0DE1,5)', Lines);
  FState.BindImage(TD3TextureType.Texture2D, 5);
  Assert.AreEqual('', Lines);
  FState.BindImage(TD3TextureType.Texture2D, 6);
  Assert.AreEqual('glBindTexture($0DE1,6)', Lines);
  Assert.IsTrue(FState.TextureType(0) = TD3TextureType.Texture2D);
end;

procedure TTestD3BackendGlStateImages.DovrebbeCambiareTipoSullaStessaUnita;
begin
  FState.BindImage(TD3TextureType.Texture2D, 5);
  Lines;
  FState.BindImage(TD3TextureType.Cubic, 30);
  Assert.AreEqual('glDisable($0DE1)' + sLineBreak + 'glEnable($8513)' + sLineBreak + 'glBindTexture($8513,30)', Lines);
  // the 2D texture of the unit is still the one bound before: no glBindTexture
  FState.BindImage(TD3TextureType.Texture2D, 5);
  Assert.AreEqual('glDisable($8513)' + sLineBreak + 'glEnable($0DE1)', Lines);
end;

procedure TTestD3BackendGlStateImages.DovrebbeNonAbilitareOltreLeUnitaFisse;
begin
  FState.SelectTexture(3);
  Lines;
  // a unit of the fragment programs only: the kind is not enabled (nor remembered), the texture is bound
  FState.BindImage(TD3TextureType.Texture2D, 9);
  Assert.AreEqual('glBindTexture($0DE1,9)', Lines);
  Assert.IsTrue(FState.TextureType(3) = TD3TextureType.Disabled);
end;

procedure TTestD3BackendGlStateImages.DovrebbeRifiutareUnUnitaSenzaStato;
var
  LState: ID3GlState;
begin
  LState := TD3GlState.Create(TD3RecordingGlDevice.Create(FRecorder), TD3BackendSettings.Create,
    TTestD3BackendLog.Create, TD3GlConfig.Make(640, 480, 4, 16));
  LState.SelectTexture(9);
  Assert.WillRaise(
    procedure
    begin
      LState.BindImage(TD3TextureType.Texture2D, 1);
    end, ED3BackendException);
  Assert.WillRaise(
    procedure
    begin
      LState.BindNullImage;
    end, ED3BackendException);
end;

procedure TTestD3BackendGlStateImages.DovrebbeDisabilitareConBindNull;
begin
  FState.BindImage(TD3TextureType.Texture3D, 4);
  Lines;
  FState.BindNullImage;
  Assert.AreEqual('glDisable($806F)', Lines);
  Assert.IsTrue(FState.TextureType(0) = TD3TextureType.Disabled);
  FState.BindNullImage;
  Assert.AreEqual('', Lines);
end;

procedure TTestD3BackendGlStateImages.DovrebbeDimenticareLaTextureDopoLoSgancio;
begin
  FState.BindImage(TD3TextureType.Texture2D, 5);
  Lines;
  FState.UnbindTexture2D;
  Assert.AreEqual('glBindTexture($0DE1,0)', Lines);
  FState.BindImage(TD3TextureType.Texture2D, 5);
  Assert.AreEqual('glBindTexture($0DE1,5)', Lines);
  // the reset forgets every texture: the texture 0 is the bound one again
  FState.SetDefaultState;
  Lines;
  FState.BindImage(TD3TextureType.Texture2D, 0);
  Assert.AreEqual('glEnable($0DE1)', Lines);
end;

procedure TTestD3BackendGlStateImages.DovrebbeImpostareLeFacceDopoLInvalidazione;
begin
  // after the reset the culling is front sided: nothing to do
  FState.Cull(TMaterialCullType.FrontSided);
  Assert.AreEqual('', Lines);
  FState.InvalidateCull;
  FState.Cull(TMaterialCullType.FrontSided);
  Assert.AreEqual('glCullFace($0404)', Lines);
  FState.Cull(TMaterialCullType.FrontSided);
  Assert.AreEqual('', Lines);
  // -1 is not two sided: the culling is not enabled again
  FState.InvalidateCull;
  FState.Cull(TMaterialCullType.BackSided);
  Assert.AreEqual('glCullFace($0405)', Lines);
end;

end.
