{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the light scale                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.LightScale;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.D3Backend.View.Types;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendLightScale = class(TObject)
  strict private
    class function Light(const ARed, AGreen, ABlue: Single; const AInteractions: Boolean): TD3BackendLight; static;
  public
    [Test]
    procedure DovrebbeTenereLaScalaSenzaLuci;
    [Test]
    procedure DovrebbeIgnorareLeLuciSenzaInterazioni;
    [Test]
    procedure DovrebbeRidurreLaScalaOltreIlMassimo;
  end;

implementation

uses
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.LightScale,
  DelphiDoom.Tests.D3Backend.FakeMaterial;

{ TTestD3BackendLightScale }

class function TTestD3BackendLightScale.Light(const ARed, AGreen, ABlue: Single;
  const AInteractions: Boolean): TD3BackendLight;
var
  LMaterial: TTestD3BackendMaterial;
  LStage: TMaterialStage;
begin
  LMaterial := TTestD3BackendMaterial.Create('light', True, TMaterialCoverage.Opaque, 0, 0, 0);
  LStage := Default(TMaterialStage);
  LStage.ColorRegisters[0] := 1;
  LStage.ColorRegisters[1] := 2;
  LStage.ColorRegisters[2] := 3;
  LMaterial.AddStage(LStage, nil);
  Result.Material := LMaterial;
  Result.ShaderRegisters := [1, ARed, AGreen, ABlue];
  Result.HasInteractions := AInteractions;
end;

procedure TTestD3BackendLightScale.DovrebbeTenereLaScalaSenzaLuci;
var
  LScales: TD3LightScale.TScales;
begin
  LScales := TD3LightScale.Determine(Default(TD3BackendView), 2, D3_ARB2_MAX_LIGHT);
  Assert.AreEqual(Single(2), LScales.LightScale);
  Assert.AreEqual(Single(1), LScales.OverBright);
  Assert.AreEqual(Single(1), LScales.MaxLightValue);
end;

procedure TTestD3BackendLightScale.DovrebbeIgnorareLeLuciSenzaInterazioni;
var
  LView: TD3BackendView;
  LScales: TD3LightScale.TScales;
begin
  LView := Default(TD3BackendView);
  LView.Lights := [Light(5000, 0, 0, False), Light(0.25, 3, 0.5, True)];
  LScales := TD3LightScale.Determine(LView, 2, D3_ARB2_MAX_LIGHT);
  Assert.AreEqual(Single(6), LScales.MaxLightValue);
  Assert.AreEqual(Single(1), LScales.OverBright);
end;

procedure TTestD3BackendLightScale.DovrebbeRidurreLaScalaOltreIlMassimo;
var
  LView: TD3BackendView;
  LScales: TD3LightScale.TScales;
begin
  LView := Default(TD3BackendView);
  LView.Lights := [Light(1, 600, 1, True)];
  LScales := TD3LightScale.Determine(LView, 2, 999);
  Assert.AreEqual(Single(1200), LScales.MaxLightValue);
  Assert.AreEqual(Single(Single(2) * Single(999) / Single(1200)), LScales.LightScale);
  Assert.AreEqual(Single(Single(1200) / Single(999)), LScales.OverBright);
end;

end.
