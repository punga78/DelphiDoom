{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the D3Render library - the screen rectangle, the       }
{  node tree and the portal graph                                              }
{                                                                              }
{  The portal graph is compared with the real idRenderWorldLocal::             }
{  ParseInterAreaPortals of Doom 3 (Tests\Data\MapFile\proc_parse.golden.txt,  }
{  the planes of both sides and the lists of the areas, float bits).           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.Parts;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderParts = class
  strict private
    FLines: TDictionary<string, TArray<string>>;
    function Tokens(const AKey: string): TArray<string>;
    procedure CheckGraph(const AName, AText: string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeArrotondareIPuntiDelRettangoloAlPari;
    [Test]
    procedure DovrebbeUnireEIntersecareIRettangoli;
    [Test]
    procedure DovrebbeMettereTuttoNellAreaZeroSenzaMappa;
    [Test]
    procedure DovrebbeTrovareLAreaComuneDeiFigli;
    [Test]
    procedure DovrebbeFermareUnAlberoConUnCiclo;
    [Test]
    procedure DovrebbeSpingereUnVolumeUnaVoltaPerArea;
    [Test]
    procedure DovrebbeRifiutareUnPortaleVersoUnAreaCheNonCe;
    [TestCase('tre aree', 'portals,{ 3 2 4 0 1 ( 0 0 0 ) ( 64 0 0 ) ( 64 64 0 ) ( 0 64 0 ) 3 1 2 ( 0 0 8 ) ( 16 0 8 ) ( 0 16 8 ) }')]
    [TestCase('tre portali', 'portals3,{ 4 3 3 0 1 ( 0 0 0 ) ( 8 0 0 ) ( 0 8 0 ) 3 0 2 ( 0 0 0 ) ( 0 8 0 ) ( 0 0 8 ) 3 3 0 ( 1 1 1 ) ( 2 5 1 ) ( 7 2 3 ) }')]
    [TestCase('nessun portale', 'portalsnone,{ 2 0 }')]
    procedure DovrebbeFareIPortaliComeIlCpp(const AName, AText: string);
  end;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Plane,
  DelphiDoom.IdLib.Text.Types, DelphiDoom.IdLib.Text.Lexer, DelphiDoom.MapFile.Proc.ProcFile,
  DelphiDoom.MapFile.Proc.PortalReader, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.AreaTree, DelphiDoom.D3Render.Portal, DelphiDoom.D3Render.PortalGraph;

const
  LEXER_FLAGS = LEXFL_NOSTRINGCONCAT or LEXFL_NOSTRINGESCAPECHARS or LEXFL_ALLOWPATHNAMES;
  GOLDEN_PATH = '..\..\..\..\Tests\Data\MapFile\proc_parse.golden.txt';

function Bits(const AValue: Single): string;
begin
  Result := '#' + IntToHex(PCardinal(@AValue)^, 8).ToLower;
end;

function Node(const AA, AB, AC, AD: Single; const APositive, ANegative: Integer): TD3AreaNode;
begin
  Result.Plane := TGeoPlane.Make(AA, AB, AC, AD);
  Result.Children[0] := APositive;
  Result.Children[1] := ANegative;
  Result.CommonChildrenArea := 0;
end;

{ TTestD3RenderParts }

procedure TTestD3RenderParts.Setup;
var
  LLines: TStringList;
  LLine: string;
  LPos: Integer;
begin
  FLines := TDictionary<string, TArray<string>>.Create;
  LLines := TStringList.Create;
  try
    LLines.LoadFromFile(TPath.GetFullPath(TPath.Combine(TPath.GetDirectoryName(ParamStr(0)), GOLDEN_PATH)));
    for LLine in LLines do
    begin
      LPos := Pos(' |', LLine);
      if LPos > 0 then
        FLines.AddOrSetValue(Copy(LLine, 1, LPos - 1),
          Trim(Copy(LLine, LPos + 2, MaxInt)).Split([' '], TStringSplitOptions.ExcludeEmpty));
    end;
  finally
    LLines.Free;
  end;
end;

procedure TTestD3RenderParts.TearDown;
begin
  FLines.Free;
end;

function TTestD3RenderParts.Tokens(const AKey: string): TArray<string>;
begin
  Assert.IsTrue(FLines.TryGetValue('PROC ' + AKey, Result), 'missing golden key ' + AKey);
end;

procedure TTestD3RenderParts.DovrebbeArrotondareIPuntiDelRettangoloAlPari;
var
  LRect: TD3ScreenRect;
begin
  LRect.Clear;
  Assert.IsTrue(LRect.IsEmpty);
  // FtoiFast rounds to the nearest, ties to even
  LRect.AddPoint(2.5, 3.5);
  LRect.AddPoint(10.4, -0.6);
  Assert.AreEqual(2, Integer(LRect.X1));
  Assert.AreEqual(10, Integer(LRect.X2));
  Assert.AreEqual(-1, Integer(LRect.Y1));
  Assert.AreEqual(4, Integer(LRect.Y2));
  LRect.Expand;
  Assert.IsTrue(LRect.Equals(TD3ScreenRect.Make(1, -2, 11, 5)));
end;

procedure TTestD3RenderParts.DovrebbeUnireEIntersecareIRettangoli;
var
  LRect: TD3ScreenRect;
begin
  LRect := TD3ScreenRect.Make(0, 0, 10, 10);
  LRect.Union(TD3ScreenRect.Make(5, -5, 20, 5));
  Assert.IsTrue(LRect.Equals(TD3ScreenRect.Make(0, -5, 20, 10)));
  LRect.Intersect(TD3ScreenRect.Make(2, 2, 8, 30));
  Assert.IsTrue(LRect.Equals(TD3ScreenRect.Make(2, 2, 8, 10)));
  LRect.Intersect(TD3ScreenRect.Make(50, 50, 60, 60));
  Assert.IsTrue(LRect.IsEmpty);
end;

procedure TTestD3RenderParts.DovrebbeMettereTuttoNellAreaZeroSenzaMappa;
var
  LTree: TD3AreaTree;
begin
  LTree := TD3AreaTree.CreateSingleArea;
  try
    Assert.AreEqual(1, LTree.NumAreas);
    Assert.AreEqual(0, LTree.PointInArea(TIdVec3.Create(-99999, 5, 1e6)));
    Assert.AreEqual(0, LTree.Node(0).CommonChildrenArea);
  finally
    LTree.Free;
  end;
end;

procedure TTestD3RenderParts.DovrebbeTrovareLAreaComuneDeiFigli;
var
  LTree: TD3AreaTree;
begin
  // node 0 splits into node 1 (areas 0 and solid) and node 2 (areas 1 and 2)
  LTree := TD3AreaTree.Create([Node(1, 0, 0, 0, 1, 2), Node(0, 1, 0, 0, -1, 0), Node(0, 0, 1, 0, -2, -3)], 3);
  try
    Assert.AreEqual(D3_CHILDREN_HAVE_MULTIPLE_AREAS, LTree.Node(0).CommonChildrenArea);
    // solid matches any area
    Assert.AreEqual(0, LTree.Node(1).CommonChildrenArea);
    Assert.AreEqual(D3_CHILDREN_HAVE_MULTIPLE_AREAS, LTree.Node(2).CommonChildrenArea);
    Assert.AreEqual(0, LTree.PointInArea(TIdVec3.Create(1, 1, 0)));
    Assert.AreEqual(-1, LTree.PointInArea(TIdVec3.Create(1, -1, 0)));
    Assert.AreEqual(1, LTree.PointInArea(TIdVec3.Create(-1, 0, 1)));
  finally
    LTree.Free;
  end;
end;

procedure TTestD3RenderParts.DovrebbeFermareUnAlberoConUnCiclo;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3AreaTree.Create([Node(1, 0, 0, 0, 1, -1), Node(1, 0, 0, 0, 1, -1)], 1).Free;
    end, ED3RenderException);
end;

procedure TTestD3RenderParts.DovrebbeSpingereUnVolumeUnaVoltaPerArea;
var
  LTree: TD3AreaTree;
  LAreas: TList<Integer>;
begin
  LTree := TD3AreaTree.Create([Node(1, 0, 0, 0, -1, -2)], 2);
  LAreas := TList<Integer>.Create;
  try
    LTree.PushVolumeIntoTree([TIdVec3.Create(1, 0, 0), TIdVec3.Create(2, 0, 0), TIdVec3.Create(3, 0, 0)], 3, LAreas);
    Assert.AreEqual(1, LAreas.Count);
    Assert.AreEqual(0, LAreas[0]);
    LAreas.Clear;
    // a point on the plane counts as the front (the sphere crosses the plane, so the points are tested)
    LTree.PushVolumeIntoTree([TIdVec3.Create(0, 0, 0), TIdVec3.Create(-2, 0, 0), TIdVec3.Create(-1, 5, 0)], 3, LAreas);
    Assert.AreEqual(2, LAreas.Count);
    Assert.AreEqual(0, LAreas[0]);
    Assert.AreEqual(1, LAreas[1]);
  finally
    LAreas.Free;
    LTree.Free;
  end;
end;

procedure TTestD3RenderParts.DovrebbeRifiutareUnPortaleVersoUnAreaCheNonCe;
var
  LSources: TArray<TD3PortalSource>;
begin
  SetLength(LSources, 1);
  LSources[0].Area1 := 0;
  LSources[0].Area2 := 2;
  LSources[0].Points := [TIdVec3.Create(0, 0, 0), TIdVec3.Create(1, 0, 0), TIdVec3.Create(0, 1, 0)];
  Assert.WillRaise(
    procedure
    begin
      TD3PortalGraph.Create(2, LSources).Free;
    end, ED3RenderException);
end;

procedure TTestD3RenderParts.CheckGraph(const AName, AText: string);
var
  LLexer: TIdLexer;
  LFile: TProcFile;
  LSources: TArray<TD3PortalSource>;
  LGraph: TD3PortalGraph;
  LIndex, LSide, LPoint, LArea: Integer;
  LExpected: TArray<string>;
  LPortal: TD3Portal;
begin
  LFile := TProcFile.Create;
  LLexer := TIdLexer.Create(LEXER_FLAGS);
  try
    LLexer.LoadMemory(AnsiString(AText), AnsiString(AName));
    TProcPortalReader.Parse(LLexer, LFile);
    SetLength(LSources, LFile.Portals.Count);
    for LIndex := 0 to LFile.Portals.Count - 1 do
    begin
      LSources[LIndex].Area1 := LFile.Portals[LIndex].PositiveArea;
      LSources[LIndex].Area2 := LFile.Portals[LIndex].NegativeArea;
      LSources[LIndex].Points := LFile.Portals[LIndex].Points;
    end;
    LGraph := TD3PortalGraph.Create(LFile.NumAreas, LSources);
    try
      for LIndex := 0 to LGraph.NumPortals - 1 do
        for LSide := 0 to 1 do
        begin
          LPortal := LGraph.Side(LIndex, LSide);
          LExpected := Tokens(Format('%s p%d_%d', [AName, LIndex, LSide]));
          Assert.AreEqual(StrToInt(LExpected[0]), LPortal.IntoArea, 'into area');
          Assert.AreEqual(StrToInt(LExpected[1]), LPortal.Winding.NumPoints, 'points');
          for LPoint := 0 to LPortal.Winding.NumPoints - 1 do
          begin
            Assert.AreEqual(LExpected[2 + LPoint * 3], Bits(LPortal.Winding[LPoint].X));
            Assert.AreEqual(LExpected[3 + LPoint * 3], Bits(LPortal.Winding[LPoint].Y));
            Assert.AreEqual(LExpected[4 + LPoint * 3], Bits(LPortal.Winding[LPoint].Z));
          end;
          // the plane of idWinding::GetPlane, bit for bit
          LExpected := Tokens(Format('%s p%d_%d plane', [AName, LIndex, LSide]));
          Assert.AreEqual(LExpected[0], Bits(LPortal.Plane.A), Format('%s p%d_%d a', [AName, LIndex, LSide]));
          Assert.AreEqual(LExpected[1], Bits(LPortal.Plane.B), Format('%s p%d_%d b', [AName, LIndex, LSide]));
          Assert.AreEqual(LExpected[2], Bits(LPortal.Plane.C), Format('%s p%d_%d c', [AName, LIndex, LSide]));
          Assert.AreEqual(LExpected[3], Bits(LPortal.Plane.D), Format('%s p%d_%d d', [AName, LIndex, LSide]));
        end;
      // the lists of the areas: the newest portal first
      for LArea := 0 to LGraph.NumAreas - 1 do
      begin
        LExpected := Tokens(Format('%s a%d', [AName, LArea]));
        Assert.AreEqual(StrToInt(LExpected[0]), LGraph.NumPortalsInArea(LArea), Format('area %d', [LArea]));
        for LIndex := 0 to LGraph.NumPortalsInArea(LArea) - 1 do
          Assert.AreEqual(StrToInt(LExpected[1 + LIndex]), LGraph.PortalsOfArea(LArea)[LIndex].IntoArea);
      end;
    finally
      LGraph.Free;
    end;
  finally
    LLexer.Free;
    LFile.Free;
  end;
end;

procedure TTestD3RenderParts.DovrebbeFareIPortaliComeIlCpp(const AName, AText: string);
begin
  CheckGraph(AName, AText);
end;

end.
