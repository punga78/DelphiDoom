{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the cvars of the backend          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.Settings;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendSettings = class(TObject)
  public
    [Test]
    procedure DovrebbePartireConIValoriDellOriginale;
    [Test]
    procedure DovrebbeTenereIValoriImpostati;
  end;

implementation

uses
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.Settings;

{ TTestD3BackendSettings }

procedure TTestD3BackendSettings.DovrebbePartireConIValoriDellOriginale;
var
  LSettings: ID3BackendSettings;
begin
  LSettings := TD3BackendSettings.Create;
  Assert.IsTrue(LSettings.UseStateCaching);
  Assert.IsTrue(LSettings.UseScissor);
end;

procedure TTestD3BackendSettings.DovrebbeTenereIValoriImpostati;
var
  LSettings: ID3BackendSettings;
begin
  LSettings := TD3BackendSettings.Create;
  LSettings.SetUseStateCaching(False);
  LSettings.SetUseScissor(False);
  Assert.IsFalse(LSettings.UseStateCaching);
  Assert.IsFalse(LSettings.UseScissor);
  LSettings.SetUseScissor(True);
  Assert.IsTrue(LSettings.UseScissor);
end;

end.
