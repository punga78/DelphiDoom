{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the D3Render library - the flow of a view through the  }
{  portals, the entities and lights it sees                                    }
{                                                                              }
{  Expected values worked out by hand from RenderWorld_portals.cpp and         }
{  tr_main.cpp on the rooms of DelphiDoom.Tests.D3Render.Sample.               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.View;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Render.World.Intf;

type
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderView = class
  strict private
    FWorld: ID3RenderWorld;
    function SameAreas(const AExpected, AActual: array of Integer): Boolean;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeVedereTutteLeStanzeGuardandoAvanti;
    [Test]
    procedure DovrebbeTogliereLaStanzaDietroUnPortaleChiuso;
    [Test]
    procedure DovrebbeVedereSoloLaPropriaStanzaGuardandoIndietro;
    [Test]
    procedure DovrebbeVedereLaStanzaDiLatoAttraversoDuePortali;
    [Test]
    procedure DovrebbeVedereTuttoFuoriDalMondo;
    [Test]
    procedure DovrebbeDareAllaPropriaStanzaTuttoLoSchermo;
    [Test]
    procedure DovrebbeRestringereIlRettangoloDelleStanzeLontane;
    [Test]
    procedure DovrebbeVedereUnEntitaDavanti;
    [Test]
    procedure DovrebbeNonVedereUnEntitaAlleSpalle;
    [Test]
    procedure DovrebbeNonVedereUnEntitaSoppressaNellaVista;
    [Test]
    procedure DovrebbeTogliereLaLuceDietroUnaPortaChiusa;
    [Test]
    procedure DovrebbeDireLeAreeCollegate;
    [Test]
    procedure DovrebbeOrientareIPianiDellaVistaVersoLEsterno;
    [Test]
    procedure DovrebbeProiettareAlCentroUnPuntoDavanti;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.ScreenRect, DelphiDoom.D3Render.ViewSetup, DelphiDoom.Tests.D3Render.Sample;

function Vec(const AX, AY, AZ: Single): TGeoVec3;
begin
  Result := TGeoVec3.Make(AX, AY, AZ);
end;

function Entity(const AOrigin: TGeoVec3): TD3RenderEntityParms;
begin
  Result := Default(TD3RenderEntityParms);
  Result.HasCallback := True;
  Result.Bounds := TGeoBounds.Make(Vec(-8, -8, -8), Vec(8, 8, 8));
  Result.Origin := AOrigin;
  Result.Axis := TGeoMat3.Identity;
end;

function Contains(const AViewDefs: TArray<TD3ViewDef>; const AHandle: Integer): Boolean;
var
  LDef: TD3ViewDef;
begin
  for LDef in AViewDefs do
    if LDef.Handle = AHandle then
      Exit(True);
  Result := False;
end;

{ TTestD3RenderView }

procedure TTestD3RenderView.Setup;
begin
  FWorld := TD3RenderSample.LoadRooms;
end;

procedure TTestD3RenderView.TearDown;
begin
  FWorld := nil;
end;

function TTestD3RenderView.SameAreas(const AExpected, AActual: array of Integer): Boolean;
var
  LIndex: Integer;
begin
  Result := Length(AExpected) = Length(AActual);
  if Result then
    for LIndex := 0 to High(AExpected) do
      if AExpected[LIndex] <> AActual[LIndex] then
        Exit(False);
end;

procedure TTestD3RenderView.DovrebbeVedereTutteLeStanzeGuardandoAvanti;
var
  LResult: TD3ViewResult;
begin
  LResult := FWorld.Views.FindView(TD3RenderSample.View(Vec(64, 64, 64), 0));
  Assert.AreEqual(0, LResult.AreaNum);
  // area 3 through portal 1 and then portal 3, seen from above the edge of the first window
  Assert.IsTrue(SameAreas([0, 1, 2, 3], LResult.Areas));
end;

procedure TTestD3RenderView.DovrebbeTogliereLaStanzaDietroUnPortaleChiuso;
var
  LResult: TD3ViewResult;
begin
  FWorld.Portals.SetPortalState(3, D3_PS_BLOCK_VIEW);
  LResult := FWorld.Views.FindView(TD3RenderSample.View(Vec(64, 64, 64), 0));
  Assert.IsTrue(SameAreas([0, 1, 2], LResult.Areas));
  // and back
  FWorld.Portals.SetPortalState(3, D3_PS_BLOCK_NONE);
  LResult := FWorld.Views.FindView(TD3RenderSample.View(Vec(64, 64, 64), 0));
  Assert.IsTrue(SameAreas([0, 1, 2, 3], LResult.Areas));
  // closing the first door leaves only the room of the eye
  FWorld.Portals.SetPortalState(1, D3_PS_BLOCK_ALL);
  LResult := FWorld.Views.FindView(TD3RenderSample.View(Vec(64, 64, 64), 0));
  Assert.IsTrue(SameAreas([0], LResult.Areas));
end;

procedure TTestD3RenderView.DovrebbeVedereSoloLaPropriaStanzaGuardandoIndietro;
var
  LResult: TD3ViewResult;
begin
  // portal 1 faces away from the eye but is behind the near plane: clipped away
  LResult := FWorld.Views.FindView(TD3RenderSample.View(Vec(64, 64, 64), 180));
  Assert.IsTrue(SameAreas([0], LResult.Areas));
  LResult := FWorld.Views.FindView(TD3RenderSample.View(Vec(320, 64, 64), 0));
  Assert.IsTrue(SameAreas([2], LResult.Areas));
end;

procedure TTestD3RenderView.DovrebbeVedereLaStanzaDiLatoAttraversoDuePortali;
var
  LResult: TD3ViewResult;
begin
  LResult := FWorld.Views.FindView(TD3RenderSample.View(Vec(320, 64, 64), 180));
  Assert.AreEqual(2, LResult.AreaNum);
  Assert.IsTrue(SameAreas([0, 1, 2, 3], LResult.Areas));
  // looking to the side (up the y axis) from area 1 the next room is straight ahead and the windows at x = 128 and
  // x = 256 are out of the field of view
  LResult := FWorld.Views.FindView(TD3RenderSample.View(Vec(192, 100, 64), 90));
  Assert.IsTrue(SameAreas([1, 3], LResult.Areas));
end;

procedure TTestD3RenderView.DovrebbeVedereTuttoFuoriDalMondo;
var
  LView: TD3RenderView;
  LResult: TD3ViewResult;
  LArea: Integer;
begin
  LView := TD3RenderSample.View(Vec(64, 64, 64), 180);
  LView.NoPortals := True;
  LResult := FWorld.Views.FindView(LView);
  Assert.AreEqual(-1, LResult.AreaNum);
  Assert.IsTrue(SameAreas([0, 1, 2, 3], LResult.Areas));
  for LArea := 0 to 3 do
    Assert.IsTrue(LResult.AreaScreenRects[LArea].Equals(TD3ScreenRect.Make(0, 0, 639, 479)));
end;

procedure TTestD3RenderView.DovrebbeDareAllaPropriaStanzaTuttoLoSchermo;
var
  LResult: TD3ViewResult;
begin
  LResult := FWorld.Views.FindView(TD3RenderSample.View(Vec(64, 64, 64), 0));
  Assert.IsTrue(LResult.AreaScreenRects[0].Equals(TD3ScreenRect.Make(0, 0, 639, 479)));
end;

procedure TTestD3RenderView.DovrebbeRestringereIlRettangoloDelleStanzeLontane;
var
  LResult: TD3ViewResult;
  LRect: TD3ScreenRect;
begin
  // from the middle of area 0 the far window at x = 256 is 192 units away and 128 wide: half of the width of the
  // window seen at 64 units, so it covers the middle third of the view
  LResult := FWorld.Views.FindView(TD3RenderSample.View(Vec(64, 64, 64), 0));
  LRect := LResult.AreaScreenRects[2];
  Assert.IsFalse(LRect.IsEmpty);
  Assert.IsTrue((LRect.X1 > 150) and (LRect.X1 < 230), 'x1');
  Assert.IsTrue((LRect.X2 > 410) and (LRect.X2 < 490), 'x2');
  Assert.IsTrue((LRect.Y1 > 110) and (LRect.Y2 < 370), 'y');
end;

procedure TTestD3RenderView.DovrebbeVedereUnEntitaDavanti;
var
  LHandle: Integer;
  LResult: TD3ViewResult;
begin
  LHandle := FWorld.Defs.AddEntityDef(Entity(Vec(320, 64, 64)));
  LResult := FWorld.Views.FindView(TD3RenderSample.View(Vec(64, 64, 64), 0));
  Assert.IsTrue(Contains(LResult.Entities, LHandle));
  // the models of the areas are entities too: the floor of area 2 is in view; the one of area 0 is all below the
  // bottom plane (45 degrees down from the eye at z = 64 reaches z = 0 at x = 128, the end of the room)
  Assert.IsTrue(Contains(LResult.Entities, 2));
  Assert.IsFalse(Contains(LResult.Entities, 0));
end;

procedure TTestD3RenderView.DovrebbeNonVedereUnEntitaAlleSpalle;
var
  LHandle: Integer;
  LResult: TD3ViewResult;
begin
  LHandle := FWorld.Defs.AddEntityDef(Entity(Vec(20, 64, 64)));
  LResult := FWorld.Views.FindView(TD3RenderSample.View(Vec(64, 64, 64), 0));
  Assert.IsFalse(Contains(LResult.Entities, LHandle));
  LResult := FWorld.Views.FindView(TD3RenderSample.View(Vec(64, 64, 64), 180));
  Assert.IsTrue(Contains(LResult.Entities, LHandle));
end;

procedure TTestD3RenderView.DovrebbeNonVedereUnEntitaSoppressaNellaVista;
var
  LParms: TD3RenderEntityParms;
  LHandle: Integer;
  LView: TD3RenderView;
begin
  LParms := Entity(Vec(100, 64, 64));
  LParms.SuppressSurfaceInViewId := 7;
  LHandle := FWorld.Defs.AddEntityDef(LParms);
  LView := TD3RenderSample.View(Vec(64, 64, 64), 0);
  LView.ViewId := 7;
  Assert.IsFalse(Contains(FWorld.Views.FindView(LView).Entities, LHandle));
  LView.ViewId := 1;
  Assert.IsTrue(Contains(FWorld.Views.FindView(LView).Entities, LHandle));
end;

procedure TTestD3RenderView.DovrebbeTogliereLaLuceDietroUnaPortaChiusa;
var
  LParms: TD3RenderLightParms;
  LLight: Integer;
  LResult: TD3ViewResult;
begin
  LParms := Default(TD3RenderLightParms);
  LParms.PointLight := True;
  LParms.Origin := Vec(192, 192, 64);
  LParms.Axis := TGeoMat3.Identity;
  LParms.LightRadius := Vec(16, 16, 16);
  LLight := FWorld.Defs.AddLightDef(LParms);
  LResult := FWorld.Views.FindView(TD3RenderSample.View(Vec(64, 64, 64), 0));
  Assert.IsTrue(Contains(LResult.Lights, LLight));
  FWorld.Portals.SetPortalState(3, D3_PS_BLOCK_VIEW);
  LResult := FWorld.Views.FindView(TD3RenderSample.View(Vec(64, 64, 64), 0));
  Assert.IsFalse(Contains(LResult.Lights, LLight));
end;

procedure TTestD3RenderView.DovrebbeDireLeAreeCollegate;
var
  LResult: TD3ViewResult;
begin
  FWorld.Portals.SetPortalState(2, D3_PS_BLOCK_VIEW);
  LResult := FWorld.Views.FindView(TD3RenderSample.View(Vec(64, 64, 64), 180));
  Assert.IsTrue(LResult.ConnectedAreas[0]);
  Assert.IsTrue(LResult.ConnectedAreas[1]);
  Assert.IsFalse(LResult.ConnectedAreas[2]);
  Assert.IsTrue(LResult.ConnectedAreas[3]);
end;

procedure TTestD3RenderView.DovrebbeOrientareIPianiDellaVistaVersoLEsterno;
var
  LSetup: TD3ViewSetup;
  LIndex: Integer;
begin
  LSetup := TD3ViewSetup.Create(TD3RenderSample.View(Vec(64, 64, 64), 0));
  try
    // a point in front is on the negative side of all five planes, a point behind is out of the near plane
    for LIndex := 0 to 4 do
      Assert.IsTrue(LSetup.FrustumPlanes[LIndex].Distance(Vec(100, 64, 64)) < 0, 'plane ' + LIndex.ToString);
    Assert.IsTrue(LSetup.FrustumPlanes[4].Distance(Vec(30, 64, 64)) > 0);
    // plane 0 (xs * forward + xc * left, flipped) is the right side: 45 degrees to the right is on it
    Assert.AreEqual(0.0, Double(LSetup.FrustumPlanes[0].Distance(Vec(100, 28, 64))), 1e-4);
    Assert.AreEqual(0.0, Double(LSetup.FrustumPlanes[1].Distance(Vec(100, 100, 64))), 1e-4);
  finally
    LSetup.Free;
  end;
end;

procedure TTestD3RenderView.DovrebbeProiettareAlCentroUnPuntoDavanti;
var
  LSetup: TD3ViewSetup;
  LNdc: TGeoVec3;
begin
  LSetup := TD3ViewSetup.Create(TD3RenderSample.View(Vec(64, 64, 64), 0));
  try
    LNdc := LSetup.GlobalToNormalizedDeviceCoordinates(Vec(164, 64, 64));
    Assert.AreEqual(0.0, Double(LNdc.X), 1e-5);
    Assert.AreEqual(0.0, Double(LNdc.Y), 1e-5);
    // a point to the left (+y) goes to the left of the screen (negative x)
    LNdc := LSetup.GlobalToNormalizedDeviceCoordinates(Vec(164, 114, 64));
    Assert.AreEqual(-0.5, Double(LNdc.X), 1e-5);
    // a point above goes up
    LNdc := LSetup.GlobalToNormalizedDeviceCoordinates(Vec(164, 64, 114));
    Assert.AreEqual(0.5, Double(LNdc.Y), 1e-5);
  finally
    LSetup.Free;
  end;
end;

end.
