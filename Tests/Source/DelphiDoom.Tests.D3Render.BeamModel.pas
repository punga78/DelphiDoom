{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the beam model of the Doom 3 render world              }
{                                                                              }
{  The _BEAM model (TD3BeamRenderModel), its snapshot for a view, its bounds   }
{  for an entity and the world that finds it and draws it. Expected values     }
{  worked out by hand from Model_beam.cpp. Written for the repository.         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.BeamModel;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Render.Types;

type
  /// <summary>
  ///   A beam from the origin of its entity to the end point of its shader parameters, seen from above: the quad lies
  ///   across the view (attesi ricavati a mano da idRenderModelBeam; nessun oracolo del C++)
  /// </summary>
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderBeamModel = class
  strict private
    class function BeamParms(const AOrigin, AEnd: TIdVec3; const AWidth: Single): TD3RenderEntityParms; static;
    class procedure CheckVec(const AExpected, AActual: TIdVec3; const AMessage: string); static;
  public
    [Test]
    procedure DovrebbeEssereUnModelloContinuoVuotoFuoriDaUnaVista;
    [Test]
    procedure DovrebbeFareIlQuadratoRivoltoAllaVista;
    [Test]
    procedure DovrebbeUsareLoSpazioDellEntitaGirata;
    [Test]
    procedure DovrebbeDareIColoriDeiParametri;
    [Test]
    procedure DovrebbeDareILimitiDelPuntoFinaleConLaLarghezza;
    [Test]
    procedure DovrebbeTrovareIlModelloNelMondoInOgniMaiuscola;
    [Test]
    procedure DovrebbeDisegnareIlRaggioNellaVista;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Geometry.Bounds, DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Conversions, DelphiDoom.Models.Static.Types,
  DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Render.Scenes.Intf,
  DelphiDoom.D3Render.Factory, DelphiDoom.D3Render.DynamicModel.Intf, DelphiDoom.D3Render.ViewDynamicModel.Intf,
  DelphiDoom.D3Render.EntityBoundsModel.Intf, DelphiDoom.D3Render.ModelSurfaces.Intf,
  DelphiDoom.D3Render.ModelGeometry.Intf, DelphiDoom.D3Render.SurfaceVertexes.Intf, DelphiDoom.D3Render.BeamModel,
  DelphiDoom.Tests.D3Render.Sample, DelphiDoom.Tests.D3Render.FakeMaterials;

const
  TOLERANCE: Single = 1E-4;

class function TTestD3RenderBeamModel.BeamParms(const AOrigin, AEnd: TIdVec3;
  const AWidth: Single): TD3RenderEntityParms;
begin
  Result := Default(TD3RenderEntityParms);
  Result.Axis := TIdMat3.Identity;
  Result.Origin := AOrigin;
  Result.ShaderParms[D3_SHADERPARM_BEAM_END_X] := AEnd.X;
  Result.ShaderParms[D3_SHADERPARM_BEAM_END_Y] := AEnd.Y;
  Result.ShaderParms[D3_SHADERPARM_BEAM_END_Z] := AEnd.Z;
  Result.ShaderParms[D3_SHADERPARM_BEAM_WIDTH] := AWidth;
  Result.ShaderParms[0] := 1;
  Result.ShaderParms[1] := 1;
  Result.ShaderParms[2] := 1;
  Result.ShaderParms[3] := 1;
end;

class procedure TTestD3RenderBeamModel.CheckVec(const AExpected, AActual: TIdVec3; const AMessage: string);
begin
  Assert.AreEqual(AExpected.X, AActual.X, TOLERANCE, AMessage + ' x');
  Assert.AreEqual(AExpected.Y, AActual.Y, TOLERANCE, AMessage + ' y');
  Assert.AreEqual(AExpected.Z, AActual.Z, TOLERANCE, AMessage + ' z');
end;

function Snapshot(const AParms: TD3RenderEntityParms; const AEye: TIdVec3): TArray<TStaticDrawVert>;
var
  LModel: ID3ViewDynamicRenderModel;
  LView: TD3RenderView;
  LSnapshot: ID3RenderModel;
  LGeometry: ID3RenderModelGeometry;
  LVertexes: ID3SurfaceVertexes;
begin
  LModel := TD3BeamRenderModel.Create;
  LView := TD3RenderSample.View(AEye, 0);
  LSnapshot := LModel.InstantiateForView(AParms, LView);
  Assert.IsTrue(Supports(LSnapshot, ID3RenderModelGeometry, LGeometry), 'the geometry of the snapshot');
  Assert.IsTrue(Supports(LGeometry.SurfaceGeometry(0), ID3SurfaceVertexes, LVertexes), 'the vertexes');
  Result := LVertexes.DrawVerts;
end;

procedure TTestD3RenderBeamModel.DovrebbeEssereUnModelloContinuoVuotoFuoriDaUnaVista;
var
  LModel: ID3DynamicRenderModel;
  LBounds: TGeoBounds;
begin
  LModel := TD3BeamRenderModel.Create;
  Assert.IsTrue(LModel.DynamicKind = TD3DynamicModelKind.ContinuousModel);
  Assert.IsNull(LModel.InstantiateDynamicModel(BeamParms(TIdVec3.Create(0, 0, 0), TIdVec3.Create(1, 0, 0), 0)));
  // Bounds( NULL ): zero expanded by 8
  LBounds := (LModel as ID3RenderModel).Bounds;
  CheckVec(TIdVec3.Create(-8, -8, -8), LBounds.Mins, 'mins');
  CheckVec(TIdVec3.Create(8, 8, 8), LBounds.Maxs, 'maxs');
end;

procedure TTestD3RenderBeamModel.DovrebbeFareIlQuadratoRivoltoAllaVista;
var
  LVerts: TArray<TStaticDrawVert>;
  LModel: ID3RenderModel;
  LSurfaces: ID3RenderModelSurfaces;
  LView: TD3RenderView;
begin
  // the beam along x, the eye above its middle: minor = (100 0 0) x (0 0 -100), normalized, times half the width
  LVerts := Snapshot(BeamParms(TIdVec3.Create(0, 0, 0), TIdVec3.Create(100, 0, 0), 10), TIdVec3.Create(50, 0, 100));
  Assert.AreEqual(4, Integer(Length(LVerts)));
  CheckVec(TIdVec3.Create(0, 5, 0), LVerts[0].Xyz, 'vertex 0');
  CheckVec(TIdVec3.Create(0, -5, 0), LVerts[1].Xyz, 'vertex 1');
  CheckVec(TIdVec3.Create(100, 5, 0), LVerts[2].Xyz, 'vertex 2');
  CheckVec(TIdVec3.Create(100, -5, 0), LVerts[3].Xyz, 'vertex 3');
  Assert.AreEqual(Single(0), LVerts[1].St.X, 's of 1');
  Assert.AreEqual(Single(1), LVerts[1].St.Y, 't of 1');
  Assert.AreEqual(Single(1), LVerts[2].St.X, 's of 2');
  Assert.AreEqual(Single(0), LVerts[2].St.Y, 't of 2');
  // one surface with the default material and the indexes 0 2 1 2 3 1
  LView := TD3RenderSample.View(TIdVec3.Create(50, 0, 100), 0);
  LModel := (TD3BeamRenderModel.Create as ID3ViewDynamicRenderModel).InstantiateForView(
    BeamParms(TIdVec3.Create(0, 0, 0), TIdVec3.Create(100, 0, 0), 10), LView);
  Assert.IsTrue(Supports(LModel, ID3RenderModelSurfaces, LSurfaces));
  Assert.AreEqual(1, LSurfaces.NumSurfaces);
  Assert.AreEqual('_default', string(LSurfaces.Surface(0).MaterialName));
  Assert.AreEqual(6, LSurfaces.Surface(0).NumIndexes);
  Assert.AreEqual('0 2 1 2 3 1', Format('%d %d %d %d %d %d', [(LModel as ID3RenderModelGeometry).SurfaceGeometry(0)
    .Indexes[0], (LModel as ID3RenderModelGeometry).SurfaceGeometry(0).Indexes[1],
    (LModel as ID3RenderModelGeometry).SurfaceGeometry(0).Indexes[2],
    (LModel as ID3RenderModelGeometry).SurfaceGeometry(0).Indexes[3],
    (LModel as ID3RenderModelGeometry).SurfaceGeometry(0).Indexes[4],
    (LModel as ID3RenderModelGeometry).SurfaceGeometry(0).Indexes[5]]));
  // the bounds of the quad
  CheckVec(TIdVec3.Create(0, -5, 0), LModel.Bounds.Mins, 'mins of the snapshot');
  CheckVec(TIdVec3.Create(100, 5, 0), LModel.Bounds.Maxs, 'maxs of the snapshot');
end;

procedure TTestD3RenderBeamModel.DovrebbeUsareLoSpazioDellEntitaGirata;
var
  LParms: TD3RenderEntityParms;
  LVerts: TArray<TStaticDrawVert>;
begin
  // the entity at 10 0 0 turned by 90 degrees of yaw: the end 10 100 0 of the world is 100 0 0 in its space, the eye
  // 10 50 100 of the world is 50 0 100
  LParms := BeamParms(TIdVec3.Create(10, 0, 0), TIdVec3.Create(10, 100, 0), 0);
  LParms.Axis := TIdRotationConversions.AnglesToMat(TIdAngles.Create(0, 90, 0));
  LVerts := Snapshot(LParms, TIdVec3.Create(10, 50, 100));
  // no width: the minor axis stays a unit vector
  CheckVec(TIdVec3.Create(0, 1, 0), LVerts[0].Xyz, 'vertex 0');
  CheckVec(TIdVec3.Create(100, -1, 0), LVerts[3].Xyz, 'vertex 3');
end;

procedure TTestD3RenderBeamModel.DovrebbeDareIColoriDeiParametri;
var
  LParms: TD3RenderEntityParms;
  LVerts: TArray<TStaticDrawVert>;
  LIndex: Integer;
begin
  LParms := BeamParms(TIdVec3.Create(0, 0, 0), TIdVec3.Create(100, 0, 0), 10);
  LParms.ShaderParms[0] := 1;
  // 127.5 rounds to the even 128 (FtoiFast), 63.75 to 64
  LParms.ShaderParms[1] := 0.5;
  LParms.ShaderParms[2] := 0;
  LParms.ShaderParms[3] := 0.25;
  LVerts := Snapshot(LParms, TIdVec3.Create(50, 0, 100));
  for LIndex := 0 to 3 do
  begin
    Assert.AreEqual(255, Integer(LVerts[LIndex].Color.R), 'red');
    Assert.AreEqual(128, Integer(LVerts[LIndex].Color.G), 'green');
    Assert.AreEqual(0, Integer(LVerts[LIndex].Color.B), 'blue');
    Assert.AreEqual(64, Integer(LVerts[LIndex].Color.A), 'alpha');
  end;
end;

procedure TTestD3RenderBeamModel.DovrebbeDareILimitiDelPuntoFinaleConLaLarghezza;
var
  LModel: ID3EntityBoundsRenderModel;
  LBounds: TGeoBounds;
begin
  LModel := TD3BeamRenderModel.Create;
  // the zero of the origin, the end point, half the width around
  LBounds := LModel.EntityBounds(BeamParms(TIdVec3.Create(20, 0, 0), TIdVec3.Create(120, 0, 30), 10));
  CheckVec(TIdVec3.Create(-5, -5, -5), LBounds.Mins, 'mins');
  CheckVec(TIdVec3.Create(105, 5, 35), LBounds.Maxs, 'maxs');
  LBounds := LModel.EntityBounds(BeamParms(TIdVec3.Create(0, 0, 0), TIdVec3.Create(-40, 0, 0), 0));
  CheckVec(TIdVec3.Create(-40, 0, 0), LBounds.Mins, 'mins without width');
  CheckVec(TIdVec3.Create(0, 0, 0), LBounds.Maxs, 'maxs without width');
end;

procedure TTestD3RenderBeamModel.DovrebbeTrovareIlModelloNelMondoInOgniMaiuscola;
var
  LWorld: ID3RenderWorld;
  LScenes: ID3RenderScenes;
  LFiles: IIdLibFileSystem;
  LModel: ID3RenderModel;
begin
  LFiles := TD3RenderSample.Files;
  LWorld := TD3RenderFactory.CreateWorld(LFiles, nil, TD3FakeMaterials.Create);
  Assert.IsTrue(LWorld.InitFromMap('maps/rooms'));
  Assert.IsTrue(Supports(LWorld, ID3RenderScenes, LScenes));
  LModel := LScenes.FindProcModel('_beam');
  Assert.IsNotNull(LModel);
  Assert.AreEqual('_BEAM', string(LModel.Name));
  Assert.IsTrue(LModel = LScenes.FindProcModel('_BEAM'), 'the same model');
  Assert.IsTrue(Supports(LModel, ID3EntityBoundsRenderModel));
end;

procedure TTestD3RenderBeamModel.DovrebbeDisegnareIlRaggioNellaVista;
var
  LWorld: ID3RenderWorld;
  LScenes: ID3RenderScenes;
  LFiles: IIdLibFileSystem;
  LScene: TD3SceneResult;
  LSurface: TD3DrawSurf;
  LHandle, LFound: Integer;
  LParms: TD3RenderEntityParms;
begin
  LFiles := TD3RenderSample.Files;
  LWorld := TD3RenderFactory.CreateWorld(LFiles, nil, TD3FakeMaterials.Create);
  Assert.IsTrue(LWorld.InitFromMap('maps/rooms'));
  Assert.IsTrue(Supports(LWorld, ID3RenderScenes, LScenes));
  // in front of the eye at 64 64 32, over the floor of area 0
  LParms := BeamParms(TIdVec3.Create(160, 40, 32), TIdVec3.Create(160, 88, 32), 8);
  LParms.Model := LScenes.FindProcModel('_beam');
  LParms.Bounds.Clear;
  LHandle := LWorld.Defs.AddEntityDef(LParms);
  LScene := LScenes.RenderScene(TD3RenderSample.View(TIdVec3.Create(64, 64, 32), 0));
  LFound := 0;
  for LSurface in LScene.DrawSurfs do
    if LSurface.EntityHandle = LHandle then
    begin
      Inc(LFound);
      Assert.AreEqual('_default', string(LSurface.MaterialName));
      Assert.AreEqual(6, LSurface.Ambient.NumIndexes);
    end;
  Assert.AreEqual(1, LFound, 'una superficie del raggio');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3RenderBeamModel);

end.
