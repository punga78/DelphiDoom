{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - what finishing a model asks  }
{  to the declarations                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.StaticMaterialInfo;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Decl.Intf, DelphiDoom.Models.Static.MaterialInfo.Intf;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3StaticMaterialInfo = class
  strict private
    FManager: IDeclManager;
    FInfo: IStaticMaterialInfo;
  public
    /// <summary>Some materials</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees them</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>A lit two sided material wants the back sides</summary>
    [Test]
    procedure DovrebbeChiedereIRetriPerUnMaterialeIlluminatoADueFacce;
    /// <summary><c>unsmoothedTangents</c></summary>
    [Test]
    procedure DovrebbeLeggereLeTangentiNonLevigate;
    /// <summary>A name with no declaration is the default material</summary>
    [Test]
    procedure UnNomeSenzaDichiarazioneNonDovrebbeChiedereNulla;
  end;

implementation

uses
  DelphiDoom.Decl.Types, DelphiDoom.Decl.Source.Memory, DelphiDoom.Decl.Factory, DelphiDoom.D3Game.StaticMaterialInfo;

const
  SMaterials = 'textures/leaf { twoSided diffusemap textures/leaf_d }'#10 +
    'textures/sharp { unsmoothedTangents }'#10;

procedure TTestD3StaticMaterialInfo.Setup;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('materials/test.mtr', SMaterials);
  FManager := TDeclFactory.CreateStandardManager(LSource, nil, False);
  FManager.GetRegistry.RegisterDeclFolder('materials', '.mtr', DECL_MATERIAL);
  FInfo := TD3StaticMaterialInfo.Create(FManager);
end;

procedure TTestD3StaticMaterialInfo.TearDown;
begin
  FInfo := nil;
  FManager := nil;
end;

procedure TTestD3StaticMaterialInfo.DovrebbeChiedereIRetriPerUnMaterialeIlluminatoADueFacce;
begin
  Assert.IsTrue(FInfo.ShouldCreateBackSides('textures/leaf'));
  Assert.IsFalse(FInfo.ShouldCreateBackSides('textures/sharp'));
end;

procedure TTestD3StaticMaterialInfo.DovrebbeLeggereLeTangentiNonLevigate;
begin
  Assert.IsTrue(FInfo.UseUnsmoothedTangents('textures/sharp'));
  Assert.IsFalse(FInfo.UseUnsmoothedTangents('textures/leaf'));
end;

procedure TTestD3StaticMaterialInfo.UnNomeSenzaDichiarazioneNonDovrebbeChiedereNulla;
begin
  Assert.IsFalse(FInfo.ShouldCreateBackSides('textures/missing'));
  Assert.IsFalse(FInfo.UseUnsmoothedTangents('textures/missing'));
end;

end.
