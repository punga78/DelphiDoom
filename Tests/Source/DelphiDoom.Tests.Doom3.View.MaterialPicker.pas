{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - TD3ViewMaterialPicker                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.View.MaterialPicker;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Decl.Intf, DelphiDoom.Doom3.View.Types, DelphiDoom.Doom3.View.MaterialPicker;

type
  /// <summary>What the viewer takes from the materials</summary>
  [TestFixture]
  [Category('Doom3View')]
  TTestD3ViewMaterialPicker = class
  strict private
    FDecls: IDeclManager;
    FPicker: TD3ViewMaterialPicker;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbePrendereLaMappaDiffusaEPienaDiUnMuro;
    [Test]
    procedure DovrebbeRitagliareUnaGrataConAlphaTest;
    [Test]
    procedure DovrebbeSfumareUnaMacchiaColSuoBlend;
    [Test]
    procedure DovrebbeNascondereUnMaterialeSenzaStadi;
    [Test]
    procedure DovrebbeUsareLImmagineDellEditorSenzaMappaDiffusa;
    [Test]
    procedure DovrebbeUsareLImmagineOmonimaDiUnMaterialeNonDichiarato;
  end;

implementation

uses
  DelphiDoom.Decl.Material.Types, DelphiDoom.Tests.Doom3.View.Data;

procedure TTestD3ViewMaterialPicker.Setup;
begin
  FDecls := TD3ViewTestData.CreateDecls;
  FPicker := TD3ViewMaterialPicker.Create(FDecls);
end;

procedure TTestD3ViewMaterialPicker.TearDown;
begin
  FPicker.Free;
  FDecls := nil;
end;

procedure TTestD3ViewMaterialPicker.DovrebbePrendereLaMappaDiffusaEPienaDiUnMuro;
var
  LMaterial: TD3ViewMaterial;
begin
  LMaterial := FPicker.Pick('textures/t/wall');
  Assert.IsTrue(LMaterial.Visible);
  Assert.AreEqual('textures/t/wall_d', LMaterial.ImageName);
  Assert.AreEqual(Ord(vdmOpaque), Ord(LMaterial.Mode));
end;

procedure TTestD3ViewMaterialPicker.DovrebbeRitagliareUnaGrataConAlphaTest;
var
  LMaterial: TD3ViewMaterial;
begin
  LMaterial := FPicker.Pick('textures/t/grate');
  Assert.AreEqual('textures/t/grate', LMaterial.ImageName);
  Assert.AreEqual(Ord(vdmAlphaTest), Ord(LMaterial.Mode));
end;

procedure TTestD3ViewMaterialPicker.DovrebbeSfumareUnaMacchiaColSuoBlend;
var
  LMaterial: TD3ViewMaterial;
begin
  LMaterial := FPicker.Pick('textures/t/decal');
  Assert.AreEqual(Ord(vdmBlended), Ord(LMaterial.Mode));
  Assert.IsTrue(LMaterial.PolygonOffset);
  Assert.AreEqual(GLS_SRCBLEND_DST_COLOR or GLS_DSTBLEND_ZERO, LMaterial.BlendBits);
end;

procedure TTestD3ViewMaterialPicker.DovrebbeNascondereUnMaterialeSenzaStadi;
begin
  Assert.IsFalse(FPicker.Pick('textures/t/caulk').Visible);
end;

procedure TTestD3ViewMaterialPicker.DovrebbeUsareLImmagineDellEditorSenzaMappaDiffusa;
begin
  Assert.AreEqual('textures/t/ed', FPicker.Pick('textures/t/editor').ImageName);
end;

procedure TTestD3ViewMaterialPicker.DovrebbeUsareLImmagineOmonimaDiUnMaterialeNonDichiarato;
var
  LMaterial: TD3ViewMaterial;
begin
  LMaterial := FPicker.Pick('textures/t/undeclared');
  Assert.IsTrue(LMaterial.Visible);
  Assert.AreEqual('textures/t/undeclared', LMaterial.ImageName);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3ViewMaterialPicker);

end.
