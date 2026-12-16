{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the material of a surface of an entity (skins)         }
{                                                                              }
{  Expected values worked out by hand from R_RemapShaderBySkin. Written for    }
{  the repository.                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.SkinRemap;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Materials.Intf;

type
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderSkinRemap = class
  strict private
    FMaterials: ID3RenderMaterials;
    function Parms(const ASkin, AShader: AnsiString): TD3RenderEntityParms;
    function NameFor(const AMaterial: AnsiString; const AParms: TD3RenderEntityParms): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeLasciareIlMaterialeSenzaPelleNeShader;
    [Test]
    procedure DovrebbeSostituireIlMaterialeConLaPelle;
    [Test]
    procedure DovrebbeTogliereLaSuperficieSeLaPelleLaMappaANulla;
    [Test]
    procedure DovrebbePreferireLoShaderDellEntitaAllaPelle;
    [Test]
    procedure DovrebbeTogliereLeSuperficiDeformateConLoShaderDellEntita;
    [Test]
    procedure DovrebbeNonRimappareUnMaterialeNonDisegnato;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.Material.Intf,
  DelphiDoom.D3Render.Skins.Intf, DelphiDoom.D3Render.SkinRemap, DelphiDoom.Tests.D3Render.FakeMaterials;

type
  /// <summary>
  ///   The fake materials of the tests with one skin: "red" maps "wall" to "redwall" and "hidden" to nothing
  /// </summary>
  TSkinnedMaterials = class(TInterfacedObject, ID3RenderMaterials, ID3RenderSkins)
  strict private
    FInner: TD3FakeMaterials;
    FInnerRef: ID3RenderMaterials;
  public
    constructor Create;
    function FindMaterial(const AName: AnsiString): ID3RenderMaterial;
    function RemapShaderBySkin(const AMaterialName, ASkinName: AnsiString): AnsiString;
  end;

constructor TSkinnedMaterials.Create;
var
  LInfo: TD3MaterialInfo;
begin
  inherited Create;
  FInner := TD3FakeMaterials.Create;
  FInnerRef := FInner;
  LInfo := TD3FakeMaterials.Info('sprite', 0, TD3MaterialCoverage.Opaque);
  LInfo.HasDeform := True;
  FInner.SetMaterial(LInfo);
  LInfo := TD3FakeMaterials.Info('clip', 0, TD3MaterialCoverage.Opaque);
  LInfo.IsDrawn := False;
  FInner.SetMaterial(LInfo);
end;

function TSkinnedMaterials.FindMaterial(const AName: AnsiString): ID3RenderMaterial;
begin
  Result := FInnerRef.FindMaterial(AName);
end;

function TSkinnedMaterials.RemapShaderBySkin(const AMaterialName, ASkinName: AnsiString): AnsiString;
begin
  Result := AMaterialName;
  if ASkinName <> 'red' then
    Exit;
  if AMaterialName = 'wall' then
    Result := 'redwall'
  else if AMaterialName = 'hidden' then
    Result := '';
end;

{ TTestD3RenderSkinRemap }

procedure TTestD3RenderSkinRemap.Setup;
begin
  FMaterials := TSkinnedMaterials.Create;
end;

procedure TTestD3RenderSkinRemap.TearDown;
begin
  FMaterials := nil;
end;

function TTestD3RenderSkinRemap.Parms(const ASkin, AShader: AnsiString): TD3RenderEntityParms;
begin
  Result := Default(TD3RenderEntityParms);
  Result.CustomSkin := ASkin;
  Result.CustomShader := AShader;
end;

function TTestD3RenderSkinRemap.NameFor(const AMaterial: AnsiString; const AParms: TD3RenderEntityParms): string;
var
  LMaterial: ID3RenderMaterial;
begin
  LMaterial := TD3SkinRemap.ShaderFor(FMaterials, AMaterial, AParms);
  if Assigned(LMaterial) then
    Result := string(LMaterial.Info.Name)
  else
    Result := 'nil';
end;

procedure TTestD3RenderSkinRemap.DovrebbeLasciareIlMaterialeSenzaPelleNeShader;
begin
  Assert.AreEqual('wall', NameFor('wall', Parms('', '')));
  Assert.AreEqual('wall', NameFor('wall', Parms('blue', '')));
end;

procedure TTestD3RenderSkinRemap.DovrebbeSostituireIlMaterialeConLaPelle;
begin
  Assert.AreEqual('redwall', NameFor('wall', Parms('red', '')));
  Assert.AreEqual('floor', NameFor('floor', Parms('red', '')));
end;

procedure TTestD3RenderSkinRemap.DovrebbeTogliereLaSuperficieSeLaPelleLaMappaANulla;
begin
  Assert.AreEqual('nil', NameFor('hidden', Parms('red', '')));
end;

procedure TTestD3RenderSkinRemap.DovrebbePreferireLoShaderDellEntitaAllaPelle;
begin
  Assert.AreEqual('glow', NameFor('wall', Parms('red', 'glow')));
end;

procedure TTestD3RenderSkinRemap.DovrebbeTogliereLeSuperficiDeformateConLoShaderDellEntita;
begin
  Assert.AreEqual('nil', NameFor('sprite', Parms('', 'glow')));
  // without a custom shader a deformed surface keeps its material
  Assert.AreEqual('sprite', NameFor('sprite', Parms('red', '')));
end;

procedure TTestD3RenderSkinRemap.DovrebbeNonRimappareUnMaterialeNonDisegnato;
begin
  Assert.AreEqual('clip', NameFor('clip', Parms('red', 'glow')));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3RenderSkinRemap);

end.
