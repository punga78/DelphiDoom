{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the render models of the     }
{  effects over a render world                                                 }
{                                                                              }
{  Synthetic maps; the expected values are worked out by hand, no C++ parity. }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FxRenderModels;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameFxRenderModels = class
  public
    /// <summary>Over a render world: a missing name is counted, a definition is added and freed</summary>
    [Test]
    procedure DovrebbeAggiungereELiberareNelMondo;
    /// <summary>Without effects models the model action is nothing and the effect ends as before</summary>
    [Test]
    procedure DovrebbeFunzionareSenzaModelliDiRendering;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.SurfaceModel,
  DelphiDoom.D3Render.EntityHandles.Intf, DelphiDoom.D3Game.FxRenderModels.Intf, DelphiDoom.D3Game.FxRenderModels,
  DelphiDoom.Tests.D3Game.MapRig;

const
  SMapName = 'f';
  SNoScript = 'void main() {}'#10;
  SName = 'fx1';
  SRigModel = 'rig.prt';
  FRAMES_OF_FIVE_SECONDS = 320;

{ TTestD3GameFxRenderModels }

procedure TTestD3GameFxRenderModels.DovrebbeAggiungereELiberareNelMondo;
var
  LRig: TD3MapRig;
  LModels: TD3FxRenderModels;
  LModelsRef: ID3FxRenderModels;
  LSurfaces: TArray<TD3ModelSurface>;
  LParms: TD3RenderEntityParms;
  LHandles: ID3RenderEntityHandles;
  LHandle: Integer;
begin
  LRig := TD3MapRig.Create(nil, True);
  try
    LRig.AddMap(SMapName, SNoScript);
    LRig.Runner.LoadMap('maps/' + SMapName);
    LModels := TD3FxRenderModels.Create(LRig.Game.RenderWorld);
    LModelsRef := LModels;
    Assert.IsNull(LModels.FindModel('nothing.prt'));
    Assert.AreEqual(1, LModels.GetMissing);
    SetLength(LSurfaces, 1);
    LSurfaces[0].MaterialName := 'textures/a';
    LSurfaces[0].Bounds := TGeoBounds.Make(TIdVec3.Create(-8, -8, -8), TIdVec3.Create(8, 8, 8));
    LParms := Default(TD3RenderEntityParms);
    LParms.Model := TD3SurfaceModel.Create(SRigModel, LSurfaces);
    LParms.Origin := TIdVec3.Create(0, -200, 16);
    LParms.Axis := TIdMat3.Create(1, 0, 0, 0, 1, 0, 0, 0, 1);
    LHandle := LModels.AddEntityDef(LParms);
    Assert.IsTrue(Supports(LRig.Game.RenderWorld, ID3RenderEntityHandles, LHandles));
    Assert.IsTrue(LHandles.IsEntityDef(LHandle), 'added');
    LModels.UpdateEntityDef(LHandle, LParms);
    LModels.FreeEntityDef(LHandle);
    Assert.IsFalse(LHandles.IsEntityDef(LHandle), 'freed');
    Assert.IsFalse(LHandles.IsEntityDef(-1));
    Assert.AreEqual(1, LModels.GetAdded);
    Assert.AreEqual(1, LModels.GetUpdated);
    Assert.AreEqual(1, LModels.GetFreed);
    LRig.Runner.UnloadMap;
  finally
    LHandles := nil;
    LModelsRef := nil;
    LRig.Free;
  end;
end;

procedure TTestD3GameFxRenderModels.DovrebbeFunzionareSenzaModelliDiRendering;
var
  LRig: TD3MapRig;
begin
  LRig := TD3MapRig.Create;
  try
    LRig.AddMap(SMapName, SNoScript);
    LRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + '{'#10 +
      '"classname" "func_fx"'#10 + '"name" "' + SName + '"'#10 + '"origin" "0 -200 16"'#10 +
      '"fx" "rig_model"'#10'"start" "1"'#10 + '}'#10);
    LRig.Runner.LoadMap('maps/' + SMapName);
    LRig.Frames(FRAMES_OF_FIVE_SECONDS);
    Assert.IsNull(LRig.Game.FindEntity(SName), 'removed at the end');
  finally
    LRig.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameFxRenderModels);

end.
