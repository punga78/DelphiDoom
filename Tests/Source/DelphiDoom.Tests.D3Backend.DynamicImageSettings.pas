{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the cvars of the copies and of    }
{  the dynamic images                                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.DynamicImageSettings;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendDynamicImageSettings = class(TObject)
  public
    [Test]
    procedure DovrebbePartireDaiValoriDellOriginale;
    [Test]
    procedure DovrebbeCambiareOgniValore;
  end;

implementation

uses
  DelphiDoom.D3Backend.DynamicImageSettings;

{ TTestD3BackendDynamicImageSettings }

procedure TTestD3BackendDynamicImageSettings.DovrebbePartireDaiValoriDellOriginale;
var
  LSettings: TD3DynamicImageSettings;
  LReference: IInterface;
begin
  LSettings := TD3DynamicImageSettings.Create;
  LReference := LSettings;
  Assert.IsFalse(LSettings.SkipCopyTexture);
  Assert.IsFalse(LSettings.SkipDynamicTextures);
  Assert.IsFalse(LSettings.LowResFullscreenFx);
end;

procedure TTestD3BackendDynamicImageSettings.DovrebbeCambiareOgniValore;
var
  LSettings: TD3DynamicImageSettings;
  LReference: IInterface;
begin
  LSettings := TD3DynamicImageSettings.Create;
  LReference := LSettings;
  LSettings.SetSkipCopyTexture(True);
  Assert.IsTrue(LSettings.SkipCopyTexture);
  Assert.IsFalse(LSettings.SkipDynamicTextures);
  LSettings.SetSkipDynamicTextures(True);
  Assert.IsTrue(LSettings.SkipDynamicTextures);
  Assert.IsFalse(LSettings.LowResFullscreenFx);
  LSettings.SetLowResFullscreenFx(True);
  Assert.IsTrue(LSettings.LowResFullscreenFx);
end;


end.