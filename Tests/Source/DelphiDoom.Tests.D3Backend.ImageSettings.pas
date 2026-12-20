{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the settings of the images        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ImageSettings;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendImageSettings = class(TObject)
  public
    [Test]
    procedure DovrebbePartireDaiDefaultDellOriginale;
  end;

implementation

uses
  DelphiDoom.D3Backend.ImageSettings;

{ TTestD3BackendImageSettings }

procedure TTestD3BackendImageSettings.DovrebbePartireDaiDefaultDellOriginale;
var
  LSettings: TD3ImageSettings;
begin
  LSettings := TD3ImageSettings.Create;
  try
    Assert.IsTrue(LSettings.UseCompression);
    Assert.AreEqual(2, LSettings.UseNormalCompression);
    Assert.IsTrue(LSettings.UseAllFormats);
    Assert.AreEqual(0, LSettings.DownSize);
    Assert.AreEqual(256, LSettings.DownSizeLimit);
    Assert.AreEqual(64, LSettings.DownSizeSpecularLimit);
    Assert.AreEqual(128, LSettings.DownSizeBumpLimit);
    Assert.IsFalse(LSettings.ForceDownSize);
    Assert.IsFalse(LSettings.ColorMipLevels);
    Assert.AreEqual($2703, LSettings.TextureMinFilter);
    Assert.AreEqual($2601, LSettings.TextureMaxFilter);
    Assert.AreEqual(Single(1), LSettings.TextureAnisotropy);
    Assert.IsTrue(LSettings.IgnoreGlErrors);
    Assert.IsFalse(LSettings.Developer);
  finally
    LSettings.Free;
  end;
end;

end.
