{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the shadow cache                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ShadowCache;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.D3Backend.ShadowCache;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendShadowCache = class(TObject)
  strict private
    FCache: TD3ShadowCache;
    FReference: IInterface;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeAvereUnVerticeDiSediciByte;
    [Test]
    procedure DovrebbeRaddoppiareIVerticiPerIlProgramma;
    [Test]
    procedure DovrebbeCopiareIVerticiPrivati;
    [Test]
    procedure DovrebbeDareNessunaCacheSenzaVertici;
    [Test]
    procedure DovrebbeRifiutareUnaManigliaSconosciuta;
    [Test]
    procedure DovrebbeLiberareLeManiglieAllaFineDelFotogramma;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.D3Render.Geometry.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Shadow.Types;

{ TTestD3BackendShadowCache }

procedure TTestD3BackendShadowCache.Setup;
begin
  FCache := TD3ShadowCache.Create;
  FReference := FCache;
end;

procedure TTestD3BackendShadowCache.TearDown;
begin
  FCache := nil;
  FReference := nil;
end;

procedure TTestD3BackendShadowCache.DovrebbeAvereUnVerticeDiSediciByte;
begin
  Assert.AreEqual(D3_SHADOW_CACHE_VERTEX_SIZE, Integer(SizeOf(TD3ShadowCacheVertex)));
end;

procedure TTestD3BackendShadowCache.DovrebbeRaddoppiareIVerticiPerIlProgramma;
var
  LHandle: Integer;
  LVertex: PD3ShadowCacheVertex;
begin
  LHandle := FCache.CreateVertexProgramShadowCache([TIdVec3.Create(1, 2, 3), TIdVec3.Create(-4, 5.5, 0)]);
  Assert.AreEqual(1, LHandle);
  LVertex := FCache.Position(LHandle);
  // 2i on the surface (W 1), 2i + 1 projected to infinity (W 0)
  Assert.AreEqual(Single(1), LVertex.X);
  Assert.AreEqual(Single(3), LVertex.Z);
  Assert.AreEqual(Single(1), LVertex.W);
  Inc(LVertex);
  Assert.AreEqual(Single(2), LVertex.Y);
  Assert.AreEqual(Single(0), LVertex.W);
  Inc(LVertex);
  Assert.AreEqual(Single(-4), LVertex.X);
  Assert.AreEqual(Single(1), LVertex.W);
  Inc(LVertex);
  Assert.AreEqual(Single(5.5), LVertex.Y);
  Assert.AreEqual(Single(0), LVertex.W);
end;

procedure TTestD3BackendShadowCache.DovrebbeCopiareIVerticiPrivati;
var
  LVertexes: TArray<TD3ShadowVertex>;
  LVertex: PD3ShadowCacheVertex;
  LHandle: Integer;
begin
  SetLength(LVertexes, 2);
  LVertexes[0].X := 7;
  LVertexes[0].W := 1;
  LVertexes[1].Z := -2;
  LVertexes[1].W := 0;
  FCache.CreateVertexProgramShadowCache([TIdVec3.Create(0, 0, 0)]);
  LHandle := FCache.CreatePrivateShadowCache(LVertexes);
  Assert.AreEqual(2, LHandle);
  // a copy: the source may change
  LVertexes[0].X := 100;
  LVertex := FCache.Position(LHandle);
  Assert.AreEqual(Single(7), LVertex.X);
  Assert.AreEqual(Single(1), LVertex.W);
  Inc(LVertex);
  Assert.AreEqual(Single(-2), LVertex.Z);
  Assert.AreEqual(Single(0), LVertex.W);
end;

procedure TTestD3BackendShadowCache.DovrebbeDareNessunaCacheSenzaVertici;
begin
  Assert.AreEqual(D3_NO_SHADOW_CACHE, FCache.CreateVertexProgramShadowCache([]));
  Assert.AreEqual(D3_NO_SHADOW_CACHE, FCache.CreatePrivateShadowCache([]));
  Assert.AreEqual(0, FCache.Count);
end;

procedure TTestD3BackendShadowCache.DovrebbeRifiutareUnaManigliaSconosciuta;
begin
  Assert.WillRaise(
    procedure
    begin
      FCache.Position(D3_NO_SHADOW_CACHE);
    end, ED3BackendException);
  Assert.WillRaise(
    procedure
    begin
      FCache.Position(1);
    end, ED3BackendException);
end;

procedure TTestD3BackendShadowCache.DovrebbeLiberareLeManiglieAllaFineDelFotogramma;
begin
  FCache.CreateVertexProgramShadowCache([TIdVec3.Create(1, 1, 1)]);
  Assert.AreEqual(1, FCache.Count);
  FCache.EndFrame;
  Assert.AreEqual(0, FCache.Count);
  Assert.AreEqual(1, FCache.CreateVertexProgramShadowCache([TIdVec3.Create(1, 1, 1)]));
end;

end.
