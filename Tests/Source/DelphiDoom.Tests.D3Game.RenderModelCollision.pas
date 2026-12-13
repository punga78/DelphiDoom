{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the collision models of the  }
{  render models without .cm (synthetic files)                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.RenderModelCollision;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.RenderModelCollision.Intf, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3RenderModelCollision = class
  strict private
    FRig: TD3MapRig;
    function Converter: ID3RenderModelCollision;
  public
    /// <summary>Makes the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>A cube of an ASE file becomes a model with its name</summary>
    [Test]
    procedure DovrebbeConvertireUnCuboAse;
    /// <summary>A missing file warns and gives nothing</summary>
    [Test]
    procedure NonDovrebbeDareUnModelloSeIlFileManca;
    /// <summary>A damaged file warns and gives nothing</summary>
    [Test]
    procedure NonDovrebbeDareUnModelloSeIlFileERotto;
    /// <summary>MD5 and MD3 models are not converted</summary>
    [Test]
    procedure NonDovrebbeConvertireLeAltreEstensioni;
    /// <summary>The path of a bitmap starts after the folder base</summary>
    [Test]
    procedure DovrebbeDareIlPercorsoDopoLaCartellaBase;
    /// <summary>A folder that only contains "base" in its name does not count</summary>
    [Test]
    procedure DovrebbeDareVuotoSenzaLaCartellaBase;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Collision.Model, DelphiDoom.D3Game.RenderModelCollision,
  DelphiDoom.D3Game.ModelPathResolver, DelphiDoom.Tests.D3Game.AseCube;

const
  SCubeFile = 'models/cube.ase';
  CUBE_HALF = 8;

procedure TTestD3RenderModelCollision.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3RenderModelCollision.TearDown;
begin
  FreeAndNil(FRig);
end;

function TTestD3RenderModelCollision.Converter: ID3RenderModelCollision;
begin
  Result := FRig.RenderModels;
end;

procedure TTestD3RenderModelCollision.DovrebbeConvertireUnCuboAse;
var
  LModel: TCollisionModel;
begin
  FRig.Scripts.Files.SetFile(SCubeFile, TD3AseCube.Text);
  LModel := Converter.Build(SCubeFile);
  try
    Assert.IsNotNull(LModel, FRig.Scripts.Warnings);
    Assert.AreEqual(SCubeFile, LModel.Name);
    Assert.AreEqual<Single>(-CUBE_HALF, LModel.Bounds.Mins.X);
    Assert.AreEqual<Single>(CUBE_HALF, LModel.Bounds.Maxs.Z);
    // the first edge is not used
    Assert.AreEqual(13, Integer(LModel.NumEdges));
  finally
    LModel.Free;
  end;
end;

procedure TTestD3RenderModelCollision.NonDovrebbeDareUnModelloSeIlFileManca;
begin
  Assert.IsNull(Converter.Build('models/none.lwo'));
  Assert.Contains(FRig.Scripts.Warnings, 'Couldn''t load model: ''models/none.lwo''');
end;

procedure TTestD3RenderModelCollision.NonDovrebbeDareUnModelloSeIlFileERotto;
begin
  FRig.Scripts.Files.SetFile('models/bad.lwo', 'not a LightWave object');
  Assert.IsNull(Converter.Build('models/bad.lwo'));
  Assert.Contains(FRig.Scripts.Warnings, 'Couldn''t load model: ''models/bad.lwo''');
end;

procedure TTestD3RenderModelCollision.NonDovrebbeConvertireLeAltreEstensioni;
begin
  FRig.Scripts.Files.SetFile('models/a.md3', TD3AseCube.Text);
  Assert.IsNull(Converter.Build('models/a.md3'));
  Assert.IsNull(Converter.Build('models/a.md5mesh'));
  Assert.IsNull(Converter.Build('func_door_1'));
  Assert.DoesNotContain(FRig.Scripts.Warnings, 'Couldn''t load model');
end;

procedure TTestD3RenderModelCollision.DovrebbeDareIlPercorsoDopoLaCartellaBase;
begin
  Assert.AreEqual('models/a/b.tga', string(TD3ModelPaths.RelativePath('//server/doom/base/models/a/b.tga', nil)));
  Assert.AreEqual('textures/x.tga', string(TD3ModelPaths.RelativePath('w:/database/base/textures/x.tga', nil)));
end;

procedure TTestD3RenderModelCollision.DovrebbeDareVuotoSenzaLaCartellaBase;
begin
  Assert.AreEqual('', string(TD3ModelPaths.RelativePath('w:/database/textures/base.tga', FRig.Scripts.Log)));
  Assert.Contains(FRig.Scripts.Warnings, 'OSPathToRelativePath failed');
end;

end.
