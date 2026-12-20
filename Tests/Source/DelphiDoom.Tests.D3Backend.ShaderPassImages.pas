{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the images of the shader passes   }
{  on globalImages                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ShaderPassImages;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.DynamicImageSettings,
  DelphiDoom.Tests.D3Backend.FakeCopyImage;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendShaderPassImages = class(TObject)
  strict private
    FCurrentRender: TTestD3BackendCopyImage;
    FCurrentRenderReference: ID3BackendImage;
    FOther: ID3BackendImage;
    FSettings: TD3DynamicImageSettings;
    FSettingsReference: IInterface;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRichiedereLeImmaginiEIParametri;
    [Test]
    procedure DovrebbeCopiareConIlBufferSovradimensionato;
    [Test]
    procedure DovrebbeDareLaDimensioneDellImmagine;
    [Test]
    procedure DovrebbeDareLeImmaginiDiGlobalImages;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Backend.ShaderPassImages.Intf,
  DelphiDoom.D3Backend.ShaderPassImages;

{ TTestD3BackendShaderPassImages }

procedure TTestD3BackendShaderPassImages.Setup;
begin
  FCurrentRender := TTestD3BackendCopyImage.Create('_currentRender', 1024, 512);
  FCurrentRenderReference := FCurrentRender;
  FOther := TTestD3BackendCopyImage.Create('_other', 16, 16);
  FSettings := TD3DynamicImageSettings.Create;
  FSettingsReference := FSettings;
end;

procedure TTestD3BackendShaderPassImages.TearDown;
begin
  FSettingsReference := nil;
  FOther := nil;
  FCurrentRenderReference := nil;
end;

procedure TTestD3BackendShaderPassImages.DovrebbeRichiedereLeImmaginiEIParametri;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3ShaderPassImages.Create(FOther, FOther, FOther, FOther, nil, FSettings);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3ShaderPassImages.Create(nil, FOther, FOther, FOther, FCurrentRender, FSettings);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3ShaderPassImages.Create(FOther, FOther, FOther, FOther, FCurrentRender, nil);
    end, EArgumentNilException);
end;

procedure TTestD3BackendShaderPassImages.DovrebbeCopiareConIlBufferSovradimensionato;
var
  LImages: ID3BackendShaderPassImages;
begin
  LImages := TD3ShaderPassImages.Create(FOther, FOther, FOther, FOther, FCurrentRender, FSettings);
  LImages.CopyCurrentRender(10, 20, 640, 480);
  // g_lowresFullscreenFX is read at every copy
  FSettings.SetLowResFullscreenFx(True);
  LImages.CopyCurrentRender(0, 0, 320, 240);
  Assert.AreEqual(2, FCurrentRender.Calls.Count);
  Assert.AreEqual('COPY 10 20 640 480 1 0', FCurrentRender.Calls[0]);
  Assert.AreEqual('COPY 0 0 320 240 1 1', FCurrentRender.Calls[1]);
end;

procedure TTestD3BackendShaderPassImages.DovrebbeDareLaDimensioneDellImmagine;
var
  LImages: ID3BackendShaderPassImages;
begin
  LImages := TD3ShaderPassImages.Create(FOther, FOther, FOther, FOther, FCurrentRender, FSettings);
  Assert.AreEqual(1024, LImages.CurrentRenderUploadWidth);
  Assert.AreEqual(512, LImages.CurrentRenderUploadHeight);
end;

procedure TTestD3BackendShaderPassImages.DovrebbeDareLeImmaginiDiGlobalImages;
var
  LImages: ID3BackendShaderPassImages;
  LScratch, LScratch2, LFog, LFogEnter: ID3BackendImage;
begin
  LScratch := TTestD3BackendCopyImage.Create('_scratch', 1, 1);
  LScratch2 := TTestD3BackendCopyImage.Create('_scratch2', 1, 1);
  LFog := TTestD3BackendCopyImage.Create('_fog', 1, 1);
  LFogEnter := TTestD3BackendCopyImage.Create('_fogEnter', 1, 1);
  LImages := TD3ShaderPassImages.Create(LScratch, LScratch2, LFog, LFogEnter, FCurrentRender, FSettings);
  Assert.AreEqual('_scratch', string(LImages.ScratchImage.Name));
  Assert.AreEqual('_scratch2', string(LImages.ScratchImage2.Name));
  Assert.AreEqual('_fog', string(LImages.FogImage.Name));
  Assert.AreEqual('_fogEnter', string(LImages.FogEnterImage.Name));
end;

end.
