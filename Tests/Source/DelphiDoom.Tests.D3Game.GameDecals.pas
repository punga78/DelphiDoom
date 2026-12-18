{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the decals and overlays the  }
{  game projects                                                               }
{                                                                              }
{  A game on a synthetic map with its render world (two areas): a wall with    }
{  its triangles put in the world, idGameLocal::ProjectDecal on it, the random }
{  angle, idEntity::ProjectOverlay through a fake of the presentation. The     }
{  expected values are worked out by hand from Game_local.cpp and Entity.cpp:  }
{  no C++ parity.                                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.GameDecals;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Decals.Intf,
  DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.EntityRenderModels.Intf,
  DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>The presentation of one entity: the handle and whether its model is made per change</summary>
  TD3FakeEntityRenderModels = class(TInterfacedObject, ID3EntityRenderModels)
  strict private
    FHandle: Integer;
    FCached: Boolean;
    FAsked: Integer;
  public
    /// <summary>The entity definition every entity number is given (a handle below 0: none)</summary>
    constructor Create(const AHandle: Integer; const ACached: Boolean);
    /// <summary>The handle, the identity axis and the flag; counts the questions</summary>
    function FindEntityModel(const AEntityNumber: Integer; out AModel: TD3EntityRenderModel): Boolean;
    /// <summary>How many times the game asked</summary>
    property Asked: Integer read FAsked;
    /// <summary>
    ///   A quad at x = -50 facing -x (y and z from -20 to 20) as an entity definition of the render world: a model made
    ///   per change (as an MD5) or a static one; the handle
    /// </summary>
    class function AddWall(const ARenderWorld: ID3RenderWorld; const ACached: Boolean): Integer; static;
  end;

  [TestFixture]
  [Category('D3Game')]
  // stile-ok: S05 il finto della presentazione sta con la sola fixture che lo usa
  TTestD3GameDecals = class
  strict private
    FRig: TD3MapRig;
    FDecals: ID3RenderDecals;
    function AddWall(const ACached: Boolean): Integer;
    function AnyEntity: TD3Entity;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeProiettareLaDecalcomaniaDelGiocoSulMuro;
    [Test]
    procedure DovrebbeEstrarreLAngoloSoloSeNonDato;
    [Test]
    procedure DovrebbeNonEstrarreSeLEntitaNonHaUnModelloFattoPerCambio;
    [Test]
    procedure DovrebbeMettereLOverlaySulModelloDellEntita;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Random, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Decal.Types,
  DelphiDoom.D3Render.DynamicModel.Intf, DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Render.TriSurface, DelphiDoom.D3Render.SurfaceModel, DelphiDoom.D3Game.Types;

const
  SMapName = 'idle';
  SDecal = 'textures/decals/ballburn';
  SNoEntity = 'no entity in the map';
  HALF_PI = Pi / 2;
  FLOAT_TOLERANCE = 0.000001;
  // two areas split by the plane x = 0
  SProc = 'mapProcFile003'#10 +
    'model { "_area0" 0 }'#10 +
    'model { "_area1" 0 }'#10 +
    'interAreaPortals { 2 1'#10 +
    '4 0 1 ( 0 -100 -200 ) ( 0 100 -200 ) ( 0 100 200 ) ( 0 -100 200 )'#10 +
    '}'#10 +
    'nodes { 1'#10 +
    '( 1 0 0 0 ) -2 -1'#10 +
    '}'#10;

type
  /// <summary>A model made for each entity (as an MD5): the snapshot is the wall</summary>
  TCachedModel = class(TInterfacedObject, ID3RenderModel, ID3DynamicRenderModel)
  strict private
    FSnapshot: ID3RenderModel;
  public
    constructor Create(const ASnapshot: ID3RenderModel);
    function Name: AnsiString;
    function Bounds: TGeoBounds;
    function IsStaticWorldModel: Boolean;
    function NeedsPortalSky: Boolean;
    function DynamicKind: TD3DynamicModelKind;
    function InstantiateDynamicModel(const AParms: TD3RenderEntityParms): ID3RenderModel;
  end;

// a quad at x = -50 facing -x, y and z from -20 to 20, with its triangles
function WallModel: ID3RenderModel;
var
  LVerts: TArray<TGeoVec3>;
  LIndexes: TArray<Integer>;
  LTri: ID3TriSurface;
  LSurface: TD3ModelSurface;
begin
  LVerts := [TGeoVec3.Make(-50, -20, -20), TGeoVec3.Make(-50, -20, 20), TGeoVec3.Make(-50, 20, -20),
    TGeoVec3.Make(-50, 20, 20)];
  LIndexes := [0, 2, 1, 2, 3, 1];
  LTri := TD3TriSurface.Create(LVerts, LIndexes, LIndexes, nil, False);
  LSurface.MaterialName := 'textures/wall';
  LSurface.Bounds := LTri.Bounds;
  LSurface.NumIndexes := 6;
  LSurface.HasSilEdges := False;
  Result := TD3SurfaceModel.Create('wall', [LSurface], [LTri]);
end;

{ TCachedModel }

constructor TCachedModel.Create(const ASnapshot: ID3RenderModel);
begin
  inherited Create;
  FSnapshot := ASnapshot;
end;

function TCachedModel.Name: AnsiString;
begin
  Result := 'cached';
end;

function TCachedModel.Bounds: TGeoBounds;
begin
  Result := FSnapshot.Bounds;
end;

function TCachedModel.IsStaticWorldModel: Boolean;
begin
  Result := False;
end;

function TCachedModel.NeedsPortalSky: Boolean;
begin
  Result := False;
end;

function TCachedModel.DynamicKind: TD3DynamicModelKind;
begin
  Result := TD3DynamicModelKind.CachedModel;
end;

function TCachedModel.InstantiateDynamicModel(const AParms: TD3RenderEntityParms): ID3RenderModel;
begin
  Result := FSnapshot;
end;

{ TD3FakeEntityRenderModels }

constructor TD3FakeEntityRenderModels.Create(const AHandle: Integer; const ACached: Boolean);
begin
  inherited Create;
  FHandle := AHandle;
  FCached := ACached;
end;

function TD3FakeEntityRenderModels.FindEntityModel(const AEntityNumber: Integer;
  out AModel: TD3EntityRenderModel): Boolean;
begin
  Inc(FAsked);
  AModel := Default(TD3EntityRenderModel);
  AModel.Handle := FHandle;
  AModel.Axis := TGeoMat3.Identity;
  AModel.Cached := FCached;
  Result := FHandle >= 0;
end;

{ TTestD3GameDecals }

procedure TTestD3GameDecals.Setup;
begin
  FRig := TD3MapRig.Create(nil, True);
  FRig.AddMap(SMapName, 'void main() { }'#10);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.proc', SProc);
  FRig.Runner.LoadMap('maps/' + SMapName + '.map');
  Assert.IsTrue(Supports(FRig.RenderWorld, ID3RenderDecals, FDecals));
end;

procedure TTestD3GameDecals.TearDown;
begin
  FRig.Game.EntityRenderModels := nil;
  FDecals := nil;
  FreeAndNil(FRig);
end;

class function TD3FakeEntityRenderModels.AddWall(const ARenderWorld: ID3RenderWorld; const ACached: Boolean): Integer;
var
  LParms: TD3RenderEntityParms;
begin
  LParms := Default(TD3RenderEntityParms);
  if ACached then
    LParms.Model := TCachedModel.Create(WallModel)
  else
    LParms.Model := WallModel;
  LParms.Axis := TGeoMat3.Identity;
  Result := ARenderWorld.Defs.AddEntityDef(LParms);
end;

function TTestD3GameDecals.AddWall(const ACached: Boolean): Integer;
begin
  Result := TD3FakeEntityRenderModels.AddWall(FRig.RenderWorld, ACached);
end;

function TTestD3GameDecals.AnyEntity: TD3Entity;
var
  LNumber: Integer;
begin
  // the overlay asks the presentation by number: any entity of the map (the world) will do
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
    if Assigned(FRig.Game.Entities[LNumber]) then
      Exit(FRig.Game.Entities[LNumber]);
  raise Exception.Create(SNoEntity);
end;

procedure TTestD3GameDecals.DovrebbeProiettareLaDecalcomaniaDelGiocoSulMuro;
var
  LWall: Integer;
  LStats: TD3DecalStats;
begin
  LWall := AddWall(False);
  // a projectile hitting the wall at (-50, 0, 0) along +x: square 4 behind it, projection 4 in front of it
  FRig.Game.ProjectDecal(TIdVec3.Create(-50, 0, 0), TIdVec3.Create(1, 0, 0), 8, True, 16, SDecal, HALF_PI);
  Assert.AreEqual(1, FRig.Game.ProjectedDecals);
  LStats := FDecals.DecalStats(LWall);
  Assert.AreEqual(1, LStats.Blocks);
  // the two triangles of the wall clipped to the square of 16
  Assert.IsTrue((LStats.Indexes >= 6) and (LStats.Indexes mod 3 = 0), IntToStr(LStats.Indexes));
end;

procedure TTestD3GameDecals.DovrebbeEstrarreLAngoloSoloSeNonDato;
var
  LRandom: TIdRandom;
begin
  AddWall(False);
  // with an angle no number is drawn
  FRig.Game.ProjectDecal(TIdVec3.Create(-50, 0, 0), TIdVec3.Create(1, 0, 0), 8, True, 16, SDecal, HALF_PI);
  // without, one (as the original, even where the projection misses everything)
  FRig.Game.ProjectDecal(TIdVec3.Create(500, 0, 0), TIdVec3.Create(1, 0, 0), 8, True, 16, SDecal, 0);
  Assert.AreEqual(2, FRig.Game.ProjectedDecals);
  LRandom := TIdRandom.Create(0);
  LRandom.RandomFloat;
  Assert.AreEqual(Double(LRandom.RandomFloat), Double(FRig.Game.RandomFloat), FLOAT_TOLERANCE);
end;

procedure TTestD3GameDecals.DovrebbeNonEstrarreSeLEntitaNonHaUnModelloFattoPerCambio;
var
  LFake: TD3FakeEntityRenderModels;
  LEntity: TD3Entity;
  LRandom: TIdRandom;
begin
  LEntity := AnyEntity;
  // no presentation: nothing
  FRig.Game.ProjectOverlay(LEntity, TIdVec3.Create(-50, 0, 0), TIdVec3.Create(1, 0, 0), 20, SDecal);
  // a static model: nothing, no number drawn
  LFake := TD3FakeEntityRenderModels.Create(AddWall(False), False);
  FRig.Game.EntityRenderModels := LFake;
  FRig.Game.ProjectOverlay(LEntity, TIdVec3.Create(-50, 0, 0), TIdVec3.Create(1, 0, 0), 20, SDecal);
  Assert.AreEqual(1, LFake.Asked);
  Assert.AreEqual(0, FRig.Game.ProjectedOverlays);
  LRandom := TIdRandom.Create(0);
  Assert.AreEqual(Double(LRandom.RandomFloat), Double(FRig.Game.RandomFloat), FLOAT_TOLERANCE);
end;

procedure TTestD3GameDecals.DovrebbeMettereLOverlaySulModelloDellEntita;
var
  LWall: Integer;
  LEntity: TD3Entity;
  LRandom: TIdRandom;
begin
  LWall := AddWall(True);
  FRig.Game.EntityRenderModels := TD3FakeEntityRenderModels.Create(LWall, True);
  LEntity := AnyEntity;
  // a wound of 20 at the centre of the wall, hit along +x
  FRig.Game.ProjectOverlay(LEntity, TIdVec3.Create(-50, 0, 0), TIdVec3.Create(1, 0, 0), 20, SDecal);
  Assert.AreEqual(1, FRig.Game.ProjectedOverlays);
  Assert.AreEqual(1, FDecals.DecalStats(LWall).OverlaySurfaces);
  // one number drawn for the angle
  LRandom := TIdRandom.Create(0);
  LRandom.RandomFloat;
  Assert.AreEqual(Double(LRandom.RandomFloat), Double(FRig.Game.RandomFloat), FLOAT_TOLERANCE);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameDecals);

end.
