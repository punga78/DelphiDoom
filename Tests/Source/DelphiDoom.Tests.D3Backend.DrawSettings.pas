{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the cvars of the drawing          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.DrawSettings;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendDrawSettings = class(TObject)
  public
    [Test]
    procedure DovrebbePartireConIValoriDellOriginale;
    [Test]
    procedure DovrebbeTenereIValoriImpostati;
  end;

implementation

uses
  DelphiDoom.D3Backend.DrawSettings.Intf,
  DelphiDoom.D3Backend.DrawSettings;

{ TTestD3BackendDrawSettings }

procedure TTestD3BackendDrawSettings.DovrebbePartireConIValoriDellOriginale;
var
  LSettings: ID3BackendDrawSettings;
begin
  // RenderSystem_init.cpp
  LSettings := TD3BackendDrawSettings.Create;
  Assert.AreEqual(Single(0), LSettings.OffsetFactor);
  Assert.AreEqual(Single(-600), LSettings.OffsetUnits);
  Assert.AreEqual(Single(2), LSettings.LightScale);
  Assert.IsFalse(LSettings.SingleTriangle);
  Assert.IsFalse(LSettings.SkipRender);
  Assert.AreEqual('2', LSettings.ClearMode);
  Assert.IsFalse(LSettings.Finish);
  Assert.IsFalse(LSettings.FrontBuffer);
end;

procedure TTestD3BackendDrawSettings.DovrebbeTenereIValoriImpostati;
var
  LSettings: ID3BackendDrawSettings;
begin
  LSettings := TD3BackendDrawSettings.Create;
  LSettings.SetOffsetFactor(1.5);
  LSettings.SetOffsetUnits(-2);
  LSettings.SetLightScale(3);
  LSettings.SetSingleTriangle(True);
  LSettings.SetSkipRender(True);
  LSettings.SetClearMode('0.5 0 0');
  LSettings.SetFinish(True);
  LSettings.SetFrontBuffer(True);
  Assert.AreEqual(Single(1.5), LSettings.OffsetFactor);
  Assert.AreEqual(Single(-2), LSettings.OffsetUnits);
  Assert.AreEqual(Single(3), LSettings.LightScale);
  Assert.IsTrue(LSettings.SingleTriangle);
  Assert.IsTrue(LSettings.SkipRender);
  Assert.AreEqual('0.5 0 0', LSettings.ClearMode);
  Assert.IsTrue(LSettings.Finish);
  Assert.IsTrue(LSettings.FrontBuffer);
end;

end.
