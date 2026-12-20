{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the internal format of an image   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ImageFormatSelector;

{$I DelphiDoom.D3Backend.inc}

// The selection of every case is compared with the C++ by the scenario generate of TTestD3BackendImagesParity; these
// tests write down the rules that the slices after this one rely on.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendImageFormatSelector = class(TObject)
  public
    [Test]
    procedure DovrebbeRifiutareLeImpostazioniNil;
    [Test]
    procedure DovrebbeComprimereLeNormalMapInDxt5;
    [Test]
    procedure DovrebbeUsareDxt3PerUnaDiffusaConAlfa;
    [Test]
    procedure DovrebbeIgnorareUnAlfaTuttoZero;
    [Test]
    procedure DovrebbeUsareIntensitaSenzaCompressione;
    [Test]
    procedure DovrebbeVedereLImmagineMonocromaEntroSedici;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Image.Types,
  DelphiDoom.D3Backend.ImageSettings,
  DelphiDoom.D3Backend.ImageFormatSelector;

function Pixels(const ARed, AGreen, ABlue, AAlpha: Byte): TBytes;
begin
  Result := [ARed, AGreen, ABlue, AAlpha, ARed, AGreen, ABlue, AAlpha];
end;

function Select(const APixels: TBytes; const ADepth: TMaterialTextureDepth; const ACompression: Boolean;
  out AMonochrome: Boolean): Cardinal;
var
  LConfig: TD3ImageConfig;
  LSelector: TD3ImageFormatSelector;
begin
  LConfig := TD3ImageConfig.Make;
  LConfig.TextureCompressionAvailable := ACompression;
  LSelector := TD3ImageFormatSelector.Create(TD3ImageSettings.Create, LConfig);
  try
    Result := LSelector.Select([APixels], 2, 1, ADepth, AMonochrome);
  finally
    LSelector.Free;
  end;
end;

{ TTestD3BackendImageFormatSelector }

procedure TTestD3BackendImageFormatSelector.DovrebbeRifiutareLeImpostazioniNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3ImageFormatSelector.Create(nil, TD3ImageConfig.Make);
    end, EArgumentNilException);
end;

procedure TTestD3BackendImageFormatSelector.DovrebbeComprimereLeNormalMapInDxt5;
var
  LMonochrome: Boolean;
begin
  Assert.AreEqual(Cardinal($83F3), Select(Pixels(128, 128, 255, 255), TMaterialTextureDepth.Bump, True, LMonochrome));
  // without compression a normal map keeps its alpha for the swizzle
  Assert.AreEqual(Cardinal($8058), Select(Pixels(128, 128, 255, 255), TMaterialTextureDepth.Bump, False, LMonochrome));
end;

procedure TTestD3BackendImageFormatSelector.DovrebbeUsareDxt3PerUnaDiffusaConAlfa;
var
  LMonochrome: Boolean;
begin
  Assert.AreEqual(Cardinal($83F2), Select(Pixels(10, 20, 30, 40), TMaterialTextureDepth.Diffuse, True, LMonochrome));
  Assert.AreEqual(Cardinal($83F0), Select(Pixels(10, 20, 30, 255), TMaterialTextureDepth.Diffuse, True, LMonochrome));
end;

procedure TTestD3BackendImageFormatSelector.DovrebbeIgnorareUnAlfaTuttoZero;
var
  LMonochrome: Boolean;
begin
  // some tools write a 0 alpha instead of 255: no alpha channel, GL_RGB8 in high quality
  Assert.AreEqual(Cardinal($8051), Select(Pixels(10, 20, 30, 0), TMaterialTextureDepth.HighQuality, True,
    LMonochrome));
end;

procedure TTestD3BackendImageFormatSelector.DovrebbeUsareIntensitaSenzaCompressione;
var
  LMonochrome: Boolean;
begin
  // the four channels the same: GL_INTENSITY8 in high quality, DXT3 by default with compression
  Assert.AreEqual(Cardinal($804B), Select(Pixels(77, 77, 77, 77), TMaterialTextureDepth.HighQuality, True,
    LMonochrome));
  Assert.AreEqual(Cardinal($83F2), Select(Pixels(77, 77, 77, 77), TMaterialTextureDepth.Default, True, LMonochrome));
end;

procedure TTestD3BackendImageFormatSelector.DovrebbeVedereLImmagineMonocromaEntroSedici;
var
  LMonochrome: Boolean;
begin
  Select(Pixels(100, 116, 84, 255), TMaterialTextureDepth.HighQuality, True, LMonochrome);
  Assert.IsTrue(LMonochrome);
  Select(Pixels(100, 117, 100, 255), TMaterialTextureDepth.HighQuality, True, LMonochrome);
  Assert.IsFalse(LMonochrome);
end;

end.
