{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the images that the renderer      }
{  makes                                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ImageGenerators;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendImageGenerators = class(TObject)
  public
    [Test]
    procedure DovrebbeRifiutareLeDipendenzeNil;
    [Test]
    procedure DovrebbeAvereUnGeneratorePerOgniImmagineDelMotore;
    [Test]
    procedure DovrebbeNonAvereGeneratoriPerUnAltroNome;
    [Test]
    procedure DovrebbeDareAllaRampaAlfaIlGeneratoreDellaRampa;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Backend.Image.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.ImageSettings.Intf,
  DelphiDoom.D3Backend.ImageSettings,
  DelphiDoom.D3Backend.GeneratedImage.Intf,
  DelphiDoom.D3Backend.ImageGenerators,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.FakeGeneratedImage;

function CreateGenerators: TD3ImageGenerators;
begin
  Result := TD3ImageGenerators.Create(TD3RecordingGlDevice.Create(TTestD3BackendRecorder.Create),
    TD3ImageSettings.Create, TD3ImageConfig.Make);
end;

{ TTestD3BackendImageGenerators }

procedure TTestD3BackendImageGenerators.DovrebbeRifiutareLeDipendenzeNil;
var
  LDevice: ID3GlDevice;
  LSettings: ID3ImageSettings;
begin
  LDevice := TD3RecordingGlDevice.Create(TTestD3BackendRecorder.Create);
  LSettings := TD3ImageSettings.Create;
  Assert.WillRaise(
    procedure
    begin
      TD3ImageGenerators.Create(nil, LSettings, TD3ImageConfig.Make);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3ImageGenerators.Create(LDevice, nil, TD3ImageConfig.Make);
    end, EArgumentNilException);
end;

procedure TTestD3BackendImageGenerators.DovrebbeAvereUnGeneratorePerOgniImmagineDelMotore;
var
  LGenerators: TD3ImageGenerators;
  LName: AnsiString;
begin
  LGenerators := CreateGenerators;
  try
    Assert.AreEqual(18, Integer(Length(TD3ImageGenerators.BuiltInNames)));
    for LName in TD3ImageGenerators.BuiltInNames do
      Assert.IsTrue(Assigned(LGenerators.ByName(LName)), string(LName));
    // the other names of idImageManager::Init with the same generators
    Assert.IsTrue(Assigned(LGenerators.ByName('_currentRender')));
    Assert.IsTrue(Assigned(LGenerators.ByName('_scratchCubeMap')));
  finally
    LGenerators.Free;
  end;
end;

procedure TTestD3BackendImageGenerators.DovrebbeNonAvereGeneratoriPerUnAltroNome;
var
  LGenerators: TD3ImageGenerators;
begin
  LGenerators := CreateGenerators;
  try
    Assert.IsFalse(Assigned(LGenerators.ByName('textures/base_wall/lfwall27d')));
    Assert.IsFalse(Assigned(LGenerators.ByName('_WHITE')));
  finally
    LGenerators.Free;
  end;
end;

procedure TTestD3BackendImageGenerators.DovrebbeDareAllaRampaAlfaIlGeneratoreDellaRampa;
var
  LGenerators: TD3ImageGenerators;
  LRamp, LAlphaRamp: TBytes;
  LGenerator: TD3ImageGenerator;
begin
  // Init gives R_RampImage to _alphaRamp (a defect kept): the pixels are those of the ramp
  LGenerators := CreateGenerators;
  try
    LGenerator := LGenerators.ByName('_alphaRamp');
    Assert.IsTrue(Assigned(LGenerator));
    LRamp := nil;
    LAlphaRamp := nil;
    // the two generators give their pixels to a capturing image
    LGenerators.ByName('_ramp')(TTestD3CapturedImage.Create(@LRamp));
    LGenerator(TTestD3CapturedImage.Create(@LAlphaRamp));
    Assert.AreEqual(1024, Integer(Length(LRamp)));
    Assert.IsTrue(CompareMem(@LRamp[0], @LAlphaRamp[0], Length(LRamp)));
    // the ramp has the same value in alpha as in red: the alpha ramp of R_AlphaRampImage would have red 255
    Assert.AreEqual(Integer(LRamp[4]), Integer(LRamp[7]));
  finally
    LGenerators.Free;
  end;
end;

end.
