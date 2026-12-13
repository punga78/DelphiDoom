{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the renderer library - the polygon clipper of the      }
{  slopes and of the 3D floors against the text it had before issue #266       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Renderer.Clipper;

interface

uses
  System.SysUtils, DUnitX.TestFramework, r_clipper,
  DelphiDoom.Tests.Renderer.ClipperOriginal;

type
  [TestFixture]
  [Category('renderer')]
  TTestRendererClipper = class(TObject)
  private type
    TNewPaths = r_clipper.TPaths;
    TOldPaths = DelphiDoom.Tests.Renderer.ClipperOriginal.TPaths;
  strict private
    FSeed: Cardinal;
    function Next(const ARange: Integer): Integer;
    /// <summary>A convex polygon as the subsectors: points of an ellipse in the order of the angle</summary>
    function Convex(const ACount, ARadius, ACenterX, ACenterY: Integer): TNewPaths;
    /// <summary>Random vertexes, self intersecting, with collinear and horizontal edges</summary>
    function Ragged(const APaths, ACount, ARange: Integer): TNewPaths;
    class function ToOld(const APaths: TNewPaths): TOldPaths; static;
    class function Text(const APaths: TNewPaths): string; overload; static;
    class function OldText(const APaths: TOldPaths): string; static;
    procedure Compare(const ASubject, AClip: TNewPaths; const APreserveCollinear: Boolean;
      const AMessage: string);
    procedure CompareAll(const ASubject, AClip: TNewPaths; const AMessage: string);
  public
    [Setup]
    procedure Setup;

    [Test]
    procedure DovrebbeRitagliareIlSubsectorComeLeChiamateDeiPianiInclinati;
    [Test]
    procedure DovrebbeDareGliStessiPoligoniConTuttiITipiDiRitaglio;
    [Test]
    procedure DovrebbeDareGliStessiPoligoniConCoordinateA64Bit;
    [Test]
    procedure DovrebbeDareLoStessoRisultatoNellePolylinee;
    [Test]
    procedure DovrebbeDareLoStessoRisultatoDelleFunzioniPubbliche;
    [Test]
    procedure DovrebbeDareGliStessiPoligoniScostati;
  end;

implementation

procedure TTestRendererClipper.Setup;
begin
  FSeed := 266;
end;

function TTestRendererClipper.Next(const ARange: Integer): Integer;
begin
{$Q-}
  FSeed := FSeed * 1664525 + 1013904223;
{$Q+}
  Result := Integer((FSeed shr 8) mod Cardinal(ARange));
end;

function TTestRendererClipper.Convex(const ACount, ARadius, ACenterX, ACenterY: Integer): TNewPaths;
var
  LIndex: Integer;
  LAngle: Double;
begin
  SetLength(Result, 1);
  SetLength(Result[0], ACount);
  for LIndex := 0 to ACount - 1 do
  begin
    LAngle := 2 * Pi * LIndex / ACount;
    Result[0][LIndex].X := ACenterX + Round(ARadius * Cos(LAngle)) + Next(5);
    Result[0][LIndex].Y := ACenterY + Round(ARadius * Sin(LAngle) * 0.75) + Next(5);
  end;
end;

function TTestRendererClipper.Ragged(const APaths, ACount, ARange: Integer): TNewPaths;
var
  LPath, LIndex: Integer;
begin
  SetLength(Result, APaths);
  for LPath := 0 to APaths - 1 do
  begin
    SetLength(Result[LPath], ACount);
    for LIndex := 0 to ACount - 1 do
    begin
      Result[LPath][LIndex].X := Next(2 * ARange) - ARange;
      Result[LPath][LIndex].Y := Next(2 * ARange) - ARange;
      // every third vertex stays on the line of the previous one: horizontal edges
      if (LIndex > 0) and (LIndex mod 3 = 0) then
        Result[LPath][LIndex].Y := Result[LPath][LIndex - 1].Y;
    end;
  end;
end;

class function TTestRendererClipper.ToOld(const APaths: TNewPaths): TOldPaths;
var
  LPath, LIndex: Integer;
begin
  SetLength(Result, Length(APaths));
  for LPath := 0 to High(APaths) do
  begin
    SetLength(Result[LPath], Length(APaths[LPath]));
    for LIndex := 0 to High(APaths[LPath]) do
    begin
      Result[LPath][LIndex].X := APaths[LPath][LIndex].X;
      Result[LPath][LIndex].Y := APaths[LPath][LIndex].Y;
    end;
  end;
end;

class function TTestRendererClipper.Text(const APaths: TNewPaths): string;
var
  LPath, LIndex: Integer;
begin
  Result := '';
  for LPath := 0 to High(APaths) do
  begin
    Result := Result + '[';
    for LIndex := 0 to High(APaths[LPath]) do
      Result := Result + Format('%d,%d;', [APaths[LPath][LIndex].X, APaths[LPath][LIndex].Y]);
    Result := Result + ']';
  end;
end;

class function TTestRendererClipper.OldText(const APaths: TOldPaths): string;
var
  LPath, LIndex: Integer;
begin
  Result := '';
  for LPath := 0 to High(APaths) do
  begin
    Result := Result + '[';
    for LIndex := 0 to High(APaths[LPath]) do
      Result := Result + Format('%d,%d;', [APaths[LPath][LIndex].X, APaths[LPath][LIndex].Y]);
    Result := Result + ']';
  end;
end;

procedure TTestRendererClipper.Compare(const ASubject, AClip: TNewPaths;
  const APreserveCollinear: Boolean; const AMessage: string);
var
  LClip, LFill: Integer;
  LNew: r_clipper.TClipper;
  LOld: DelphiDoom.Tests.Renderer.ClipperOriginal.TClipper;
  LNewSolution: TNewPaths;
  LOldSolution: TOldPaths;
  LNewDone, LOldDone: Boolean;
begin
  for LClip := 0 to 3 do
    for LFill := 0 to 3 do
    begin
      if APreserveCollinear then
      begin
        LNew := r_clipper.TClipper.Create([r_clipper.ioPreserveCollinear]);
        LOld := DelphiDoom.Tests.Renderer.ClipperOriginal.TClipper.Create(
          [DelphiDoom.Tests.Renderer.ClipperOriginal.ioPreserveCollinear]);
      end
      else
      begin
        LNew := r_clipper.TClipper.Create;
        LOld := DelphiDoom.Tests.Renderer.ClipperOriginal.TClipper.Create;
      end;
      try
        LNew.AddPaths(ASubject, r_clipper.ptSubject, True);
        LNew.AddPaths(AClip, r_clipper.ptClip, True);
        LOld.AddPaths(ToOld(ASubject), DelphiDoom.Tests.Renderer.ClipperOriginal.ptSubject, True);
        LOld.AddPaths(ToOld(AClip), DelphiDoom.Tests.Renderer.ClipperOriginal.ptClip, True);
        LNewDone := LNew.Execute(r_clipper.TClipType(LClip), LNewSolution,
          r_clipper.TPolyFillType(LFill), r_clipper.TPolyFillType(LFill));
        LOldDone := LOld.Execute(DelphiDoom.Tests.Renderer.ClipperOriginal.TClipType(LClip), LOldSolution,
          DelphiDoom.Tests.Renderer.ClipperOriginal.TPolyFillType(LFill),
          DelphiDoom.Tests.Renderer.ClipperOriginal.TPolyFillType(LFill));
        Assert.AreEqual(LOldDone, LNewDone, AMessage);
        Assert.AreEqual(OldText(LOldSolution), Text(LNewSolution),
          Format('%s clip %d fill %d', [AMessage, LClip, LFill]));
      finally
        LNew.Free;
        LOld.Free;
      end;
    end;
end;

procedure TTestRendererClipper.CompareAll(const ASubject, AClip: TNewPaths; const AMessage: string);
begin
  Compare(ASubject, AClip, False, AMessage);
  Compare(ASubject, AClip, True, AMessage + ' collinear');
end;

procedure TTestRendererClipper.DovrebbeRitagliareIlSubsectorComeLeChiamateDeiPianiInclinati;
var
  LIndex: Integer;
  LView: TNewPaths;
begin
  // the view trapezoid of r_3dfloors and r_slopes: the eye and two far points of the field of view
  SetLength(LView, 1);
  SetLength(LView[0], 4);
  LView[0][0] := r_clipper.TClipper.IntPoint(Int64(0), Int64(16));
  LView[0][1] := r_clipper.TClipper.IntPoint(Int64(0), Int64(-16));
  LView[0][2] := r_clipper.TClipper.IntPoint(Int64(92000), Int64(-92000));
  LView[0][3] := r_clipper.TClipper.IntPoint(Int64(92000), Int64(92000));
  for LIndex := 0 to 199 do
    CompareAll(Convex(3 + Next(10), 20 + Next(6000), Next(16000) - 4000, Next(16000) - 8000), LView,
      'subsector ' + IntToStr(LIndex));
end;

procedure TTestRendererClipper.DovrebbeDareGliStessiPoligoniConTuttiITipiDiRitaglio;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 99 do
    CompareAll(Ragged(1 + Next(3), 3 + Next(10), 40 + Next(2000)), Ragged(1 + Next(2), 3 + Next(8), 40 + Next(2000)),
      'ragged ' + IntToStr(LIndex));
end;

procedure TTestRendererClipper.DovrebbeDareGliStessiPoligoniConCoordinateA64Bit;
var
  LIndex, LPath, LPoint: Integer;
  LSubject, LClip: TNewPaths;
begin
  // beyond LoRange the slopes are compared with the 128 bit arithmetic
  for LIndex := 0 to 39 do
  begin
    LSubject := Ragged(1, 3 + Next(8), 1000000);
    LClip := Ragged(1, 3 + Next(6), 1000000);
    for LPath := 0 to High(LSubject) do
      for LPoint := 0 to High(LSubject[LPath]) do
      begin
        LSubject[LPath][LPoint].X := LSubject[LPath][LPoint].X * 100003;
        LSubject[LPath][LPoint].Y := LSubject[LPath][LPoint].Y * 100019;
      end;
    for LPath := 0 to High(LClip) do
      for LPoint := 0 to High(LClip[LPath]) do
      begin
        LClip[LPath][LPoint].X := LClip[LPath][LPoint].X * 99991;
        LClip[LPath][LPoint].Y := LClip[LPath][LPoint].Y * 100043;
      end;
    CompareAll(LSubject, LClip, 'large ' + IntToStr(LIndex));
  end;
end;

procedure TTestRendererClipper.DovrebbeDareLoStessoRisultatoNellePolylinee;
var
  LIndex: Integer;
  LLines, LClip: TNewPaths;
  LNew: r_clipper.TClipper;
  LOld: DelphiDoom.Tests.Renderer.ClipperOriginal.TClipper;
  LNewTree: r_clipper.TPolyTree;
  LOldTree: DelphiDoom.Tests.Renderer.ClipperOriginal.TPolyTree;
begin
  for LIndex := 0 to 49 do
  begin
    LLines := Ragged(1 + Next(3), 2 + Next(6), 1000);
    LClip := Ragged(1, 3 + Next(6), 1000);
    LNew := r_clipper.TClipper.Create;
    LOld := DelphiDoom.Tests.Renderer.ClipperOriginal.TClipper.Create;
    LNewTree := r_clipper.TPolyTree.Create;
    LOldTree := DelphiDoom.Tests.Renderer.ClipperOriginal.TPolyTree.Create;
    try
      LNew.AddPaths(LLines, r_clipper.ptSubject, False);
      LNew.AddPaths(LClip, r_clipper.ptClip, True);
      LOld.AddPaths(ToOld(LLines), DelphiDoom.Tests.Renderer.ClipperOriginal.ptSubject, False);
      LOld.AddPaths(ToOld(LClip), DelphiDoom.Tests.Renderer.ClipperOriginal.ptClip, True);
      LNew.Execute(r_clipper.ctIntersection, LNewTree, r_clipper.pftEvenOdd);
      LOld.Execute(DelphiDoom.Tests.Renderer.ClipperOriginal.ctIntersection, LOldTree,
        DelphiDoom.Tests.Renderer.ClipperOriginal.pftEvenOdd);
      Assert.AreEqual(OldText(DelphiDoom.Tests.Renderer.ClipperOriginal.OpenPathsFromPolyTree(LOldTree)),
        Text(r_clipper.TClipper.OpenPathsFromPolyTree(LNewTree)), 'open ' + IntToStr(LIndex));
      Assert.AreEqual(OldText(DelphiDoom.Tests.Renderer.ClipperOriginal.ClosedPathsFromPolyTree(LOldTree)),
        Text(r_clipper.TClipper.ClosedPathsFromPolyTree(LNewTree)), 'closed ' + IntToStr(LIndex));
      Assert.AreEqual(OldText(DelphiDoom.Tests.Renderer.ClipperOriginal.PolyTreeToPaths(LOldTree)),
        Text(r_clipper.TClipper.PolyTreeToPaths(LNewTree)), 'all ' + IntToStr(LIndex));
    finally
      LNewTree.Free;
      LOldTree.Free;
      LNew.Free;
      LOld.Free;
    end;
  end;
end;

procedure TTestRendererClipper.DovrebbeDareLoStessoRisultatoDelleFunzioniPubbliche;
var
  LIndex: Integer;
  LPaths, LOther: TNewPaths;
  LOld, LOldOther: TOldPaths;
  LPoint: r_clipper.TIntPoint;
  LOldPoint: DelphiDoom.Tests.Renderer.ClipperOriginal.TIntPoint;
  LRect: r_clipper.TIntRect;
  LOldRect: DelphiDoom.Tests.Renderer.ClipperOriginal.TIntRect;
begin
  for LIndex := 0 to 49 do
  begin
    LPaths := Ragged(2, 4 + Next(6), 500);
    LOther := Ragged(1, 3, 20);
    LOld := ToOld(LPaths);
    LOldOther := ToOld(LOther);
    Assert.AreEqual(DelphiDoom.Tests.Renderer.ClipperOriginal.Area(LOld[0]), r_clipper.TClipper.Area(LPaths[0]));
    Assert.AreEqual(DelphiDoom.Tests.Renderer.ClipperOriginal.Orientation(LOld[0]),
      r_clipper.TClipper.Orientation(LPaths[0]));

    LPoint := r_clipper.TClipper.IntPoint(Next(1000) - 500.25, Next(1000) - 499.5);
    LOldPoint.X := LPoint.X;
    LOldPoint.Y := LPoint.Y;
    Assert.AreEqual(DelphiDoom.Tests.Renderer.ClipperOriginal.PointInPolygon(LOldPoint, LOld[0]),
      r_clipper.TClipper.PointInPolygon(LPoint, LPaths[0]));
    Assert.AreEqual(DelphiDoom.Tests.Renderer.ClipperOriginal.DoublePoint(LOldPoint).X,
      r_clipper.TClipper.DoublePoint(LPoint).X);

    LRect := r_clipper.TClipper.GetBounds(LPaths);
    LOldRect := DelphiDoom.Tests.Renderer.ClipperOriginal.GetBounds(LOld);
    Assert.AreEqual(Format('%d %d %d %d', [LOldRect.Left, LOldRect.Top, LOldRect.Right, LOldRect.Bottom]),
      Format('%d %d %d %d', [LRect.Left, LRect.Top, LRect.Right, LRect.Bottom]));

    Assert.AreEqual(OldText(DelphiDoom.Tests.Renderer.ClipperOriginal.ReversePaths(LOld)),
      Text(r_clipper.TClipper.ReversePaths(LPaths)), 'reverse ' + IntToStr(LIndex));
    Assert.AreEqual(OldText(DelphiDoom.Tests.Renderer.ClipperOriginal.SimplifyPolygon(LOld[0])),
      Text(r_clipper.TClipper.SimplifyPolygon(LPaths[0])), 'simplify ' + IntToStr(LIndex));
    Assert.AreEqual(OldText(DelphiDoom.Tests.Renderer.ClipperOriginal.SimplifyPolygons(LOld,
      DelphiDoom.Tests.Renderer.ClipperOriginal.pftNonZero)),
      Text(r_clipper.TClipper.SimplifyPolygons(LPaths, r_clipper.pftNonZero)), 'simplify all ' + IntToStr(LIndex));
    Assert.AreEqual(OldText(DelphiDoom.Tests.Renderer.ClipperOriginal.CleanPolygons(LOld, 40)),
      Text(r_clipper.TClipper.CleanPolygons(LPaths, 40)), 'clean ' + IntToStr(LIndex));
    Assert.AreEqual(OldText(DelphiDoom.Tests.Renderer.ClipperOriginal.MinkowskiSum(LOldOther[0], LOld, DelphiDoom.Tests.Renderer.ClipperOriginal.pftNonZero, True)),
      Text(r_clipper.TClipper.MinkowskiSum(LOther[0], LPaths, r_clipper.pftNonZero, True)),
      'sum ' + IntToStr(LIndex));
    Assert.AreEqual(OldText(DelphiDoom.Tests.Renderer.ClipperOriginal.MinkowskiDiff(LOldOther[0], LOld[0])),
      Text(r_clipper.TClipper.MinkowskiDiff(LOther[0], LPaths[0])), 'diff ' + IntToStr(LIndex));
  end;
end;

procedure TTestRendererClipper.DovrebbeDareGliStessiPoligoniScostati;
var
  LIndex, LJoin: Integer;
  LPaths, LNewSolution: TNewPaths;
  LOldSolution: TOldPaths;
  LNew: r_clipper.TClipperOffset;
  LOld: DelphiDoom.Tests.Renderer.ClipperOriginal.TClipperOffset;
  LDelta: Double;
begin
  for LIndex := 0 to 29 do
  begin
    LPaths := Ragged(1, 4 + Next(6), 800);
    if Next(2) = 0 then
      LDelta := 5 + Next(40)
    else
      LDelta := -(5 + Next(40));
    for LJoin := 0 to 2 do
    begin
      LNew := r_clipper.TClipperOffset.Create;
      LOld := DelphiDoom.Tests.Renderer.ClipperOriginal.TClipperOffset.Create;
      try
        LNew.AddPaths(LPaths, r_clipper.TJoinType(LJoin), r_clipper.etClosedPolygon);
        LOld.AddPaths(ToOld(LPaths), DelphiDoom.Tests.Renderer.ClipperOriginal.TJoinType(LJoin),
          DelphiDoom.Tests.Renderer.ClipperOriginal.etClosedPolygon);
        LNew.Execute(LNewSolution, LDelta);
        LOld.Execute(LOldSolution, LDelta);
        Assert.AreEqual(OldText(LOldSolution), Text(LNewSolution), Format('offset %d join %d', [LIndex, LJoin]));
      finally
        LNew.Free;
        LOld.Free;
      end;
    end;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestRendererClipper);

end.
