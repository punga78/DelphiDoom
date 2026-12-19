{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the vertex cache                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.VertexCache;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.D3Backend.VertexCache;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendVertexCache = class(TObject)
  strict private
    FCache: TD3VertexCache;
    FReference: IInterface;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareHandleDaUno;
    [Test]
    procedure DovrebbeCopiareIVertici;
    [Test]
    procedure DovrebbeRifiutareUnHandleSconosciuto;
    [Test]
    procedure DovrebbeRifiutareNessunVertice;
    [Test]
    procedure DovrebbeLiberareTuttoAFineFotogramma;
  end;

implementation

uses
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.View.Types;

{ TTestD3BackendVertexCache }

procedure TTestD3BackendVertexCache.Setup;
begin
  FCache := TD3VertexCache.Create;
  FReference := FCache;
end;

procedure TTestD3BackendVertexCache.TearDown;
begin
  FCache := nil;
  FReference := nil;
end;

procedure TTestD3BackendVertexCache.DovrebbeDareHandleDaUno;
var
  LVertices: TArray<TD3DrawVert>;
begin
  SetLength(LVertices, 2);
  Assert.AreEqual(1, FCache.AllocFrameTemp(LVertices));
  Assert.AreEqual(2, FCache.AllocFrameTemp(LVertices));
  Assert.AreNotEqual(D3_NO_VERTEX_CACHE, 1);
  Assert.AreEqual(2, FCache.Count);
end;

procedure TTestD3BackendVertexCache.DovrebbeCopiareIVertici;
var
  LVertices: TArray<TD3DrawVert>;
  LHandle: Integer;
  LFirst: PD3DrawVert;
begin
  SetLength(LVertices, 2);
  LVertices[1].Xyz[2] := 7;
  LHandle := FCache.AllocFrameTemp(LVertices);
  LVertices[1].Xyz[2] := 9;
  LFirst := FCache.Position(LHandle);
  Inc(LFirst);
  Assert.AreEqual(Single(7), LFirst.Xyz[2]);
end;

procedure TTestD3BackendVertexCache.DovrebbeRifiutareUnHandleSconosciuto;
begin
  Assert.WillRaise(
    procedure
    begin
      FCache.Position(1);
    end, ED3BackendException);
  Assert.WillRaise(
    procedure
    begin
      FCache.Position(D3_NO_VERTEX_CACHE);
    end, ED3BackendException);
end;

procedure TTestD3BackendVertexCache.DovrebbeRifiutareNessunVertice;
begin
  Assert.WillRaise(
    procedure
    begin
      FCache.AllocFrameTemp([]);
    end, ED3BackendException);
end;

procedure TTestD3BackendVertexCache.DovrebbeLiberareTuttoAFineFotogramma;
var
  LVertices: TArray<TD3DrawVert>;
  LHandle: Integer;
begin
  SetLength(LVertices, 1);
  LHandle := FCache.AllocFrameTemp(LVertices);
  FCache.EndFrame;
  Assert.AreEqual(0, FCache.Count);
  Assert.WillRaise(
    procedure
    begin
      FCache.Position(LHandle);
    end, ED3BackendException);
  Assert.AreEqual(1, FCache.AllocFrameTemp(LVertices));
end;

end.
