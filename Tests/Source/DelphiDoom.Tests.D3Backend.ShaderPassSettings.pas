{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the cvars of the shader passes    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ShaderPassSettings;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendShaderPassSettings = class(TObject)
  public
    [Test]
    procedure DovrebbePartireDaiValoriDellOriginale;
    [Test]
    procedure DovrebbeTenereIValoriDati;
  end;

implementation

uses
  DelphiDoom.D3Backend.ShaderPassSettings.Intf,
  DelphiDoom.D3Backend.ShaderPassSettings;

{ TTestD3BackendShaderPassSettings }

procedure TTestD3BackendShaderPassSettings.DovrebbePartireDaiValoriDellOriginale;
var
  LSettings: ID3ShaderPassSettings;
begin
  // RenderSystem_init.cpp: every r_skip* is "0"
  LSettings := TD3ShaderPassSettings.Create;
  Assert.IsFalse(LSettings.SkipAmbient);
  Assert.IsFalse(LSettings.SkipPostProcess);
  Assert.IsFalse(LSettings.SkipNewAmbient);
  Assert.IsFalse(LSettings.SkipFogLights);
  Assert.IsFalse(LSettings.SkipBlendLights);
  Assert.IsFalse(LSettings.SkipLightScale);
end;

procedure TTestD3BackendShaderPassSettings.DovrebbeTenereIValoriDati;
var
  LSettings: TD3ShaderPassSettings;
  LReference: ID3ShaderPassSettings;
begin
  LSettings := TD3ShaderPassSettings.Create;
  LReference := LSettings;
  LSettings.SetSkipAmbient(True);
  LSettings.SetSkipPostProcess(True);
  LSettings.SetSkipNewAmbient(True);
  LSettings.SetSkipFogLights(True);
  LSettings.SetSkipBlendLights(True);
  LSettings.SetSkipLightScale(True);
  Assert.IsTrue(LReference.SkipAmbient and LReference.SkipPostProcess and LReference.SkipNewAmbient and
    LReference.SkipFogLights and LReference.SkipBlendLights and LReference.SkipLightScale);
end;

end.
