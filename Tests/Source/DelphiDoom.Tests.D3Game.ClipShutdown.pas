{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a clip model that outlives   }
{  the sectors of idClip                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.ClipShutdown;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.ClipModel, DelphiDoom.Tests.D3Game.ClipRig;

type
  /// <summary>
  ///   A clip model still linked when the clip frees its sectors (Shutdown at the end of a map, Init of the next one):
  ///   the physics of an entity held by an interface past the unload of the map keeps its clip model. Its links must
  ///   not point into the freed sectors, or its Unlink (when it is freed or linked again) writes into memory that the
  ///   heap has given to other objects (issue #255: the AV of RealPlay at Win64 after mars_city2).
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameClipShutdown = class
  strict private
    FWorld: TD3ClipWorld;
    FEntity: TObject;
    FWasGuarded: Boolean;
    function CreateLinkedModel: TD3ClipModel;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Shutdown unlinks the model: freeing it later touches no freed sector</summary>
    [Test]
    procedure DovrebbeScollegareIClipModelRimastiQuandoIlClipChiude;
    /// <summary>Init of the next map frees the sectors as well: the model is linked again into the new ones</summary>
    [Test]
    procedure DovrebbeRicollegareUnClipModelSopravvissutoAllaMappaDopo;
  end;

implementation

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.TraceModel, DelphiDoom.Tests.Shared.GuardedMemory;

const
  SNotReserved = 'guarded memory not reserved';
  BOX_HALF_SIZE = 16.0;
  MAX_CLIP_MODELS = 64;

procedure TTestD3GameClipShutdown.Setup;
begin
  Assert.IsTrue(TGuardedMemory.Available, SNotReserved);
  // the sectors and the links are made while the guard is on: once freed, a write into them is an access violation
  FWasGuarded := TGuardedMemory.Enabled;
  TGuardedMemory.Enable;
  FWorld := TD3ClipWorld.Create;
  FEntity := TObject.Create;
  FWorld.Clip.Init;
end;

procedure TTestD3GameClipShutdown.TearDown;
begin
  FreeAndNil(FWorld);
  FreeAndNil(FEntity);
  if not FWasGuarded then
    TGuardedMemory.Disable;
end;

function TTestD3GameClipShutdown.CreateLinkedModel: TD3ClipModel;
var
  LBounds: TGeoBounds;
  LTraceModel: TTraceModel;
begin
  LBounds.Mins := TIdVec3.Create(-BOX_HALF_SIZE, -BOX_HALF_SIZE, 0);
  LBounds.Maxs := TIdVec3.Create(BOX_HALF_SIZE, BOX_HALF_SIZE, 2 * BOX_HALF_SIZE);
  LTraceModel := TTraceModel.CreateBox(LBounds);
  try
    Result := TD3ClipModel.Create(FWorld.Manager, LTraceModel);
  finally
    LTraceModel.Free;
  end;
  FWorld.Clip.Link(Result, FEntity, 0, TIdVec3.Create(0, 0, 8), TIdMat3.Identity);
end;

procedure TTestD3GameClipShutdown.DovrebbeScollegareIClipModelRimastiQuandoIlClipChiude;
var
  LModel: TD3ClipModel;
begin
  LModel := CreateLinkedModel;
  try
    Assert.IsTrue(LModel.IsLinked, 'linked before the shutdown');
    FWorld.Clip.Shutdown;
    Assert.IsFalse(LModel.IsLinked, 'unlinked by the shutdown');
  finally
    // before the correction its Unlink wrote into the freed sector: an access violation with the guard on
    LModel.Free;
  end;
end;

procedure TTestD3GameClipShutdown.DovrebbeRicollegareUnClipModelSopravvissutoAllaMappaDopo;
var
  LModel: TD3ClipModel;
  LTouching: TList<TD3ClipModel>;
  LBounds: TGeoBounds;
begin
  LModel := CreateLinkedModel;
  LTouching := TList<TD3ClipModel>.Create;
  try
    // the next map: new sectors without a Shutdown in between
    FWorld.Clip.Init;
    Assert.IsFalse(LModel.IsLinked, 'unlinked by the new sectors');
    FWorld.Clip.Link(LModel, FEntity, 0, TIdVec3.Create(0, 0, 8), TIdMat3.Identity);
    LBounds.Mins := TIdVec3.Create(-1, -1, 7);
    LBounds.Maxs := TIdVec3.Create(1, 1, 9);
    FWorld.Clip.ClipModelsTouchingBounds(LBounds, -1, LTouching, MAX_CLIP_MODELS);
    Assert.IsTrue(LTouching.Contains(LModel), 'found in the new sectors');
  finally
    LTouching.Free;
    LModel.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameClipShutdown);

end.
