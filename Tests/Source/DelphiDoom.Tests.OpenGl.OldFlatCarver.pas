{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the OpenGL level geometry - the OLD flat carver        }
{                                                                              }
{  The text of gld_PointOnSide, gld_CalcIntersectionVertex,                     }
{  gld_FlatEdgeClipper, gld_FlatConvexCarver, gld_CarveFlats and               }
{  gld_GetSubSectorVertices of gl_render.pas as they were before issue #177    }
{  (slice 4), with shims where they touched the engine: the BSP is a set of    }
{  arrays of the test, and the places where the polygon was written into the   }
{  vertex arrays and the loops of the sector call OldRecordLoop instead. It    }
{  is the reference of the parity tests. Win32 only (pointers as Integer).     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.OpenGl.OldFlatCarver;

interface

uses
  System.SysUtils,
  System.Classes;

type
  fixed_t = integer;

  vertex_t = packed record
    x: fixed_t;
    y: fixed_t;
    amvalidcount: integer;
    interpvalidcount: integer;
  end;
  Pvertex_t = ^vertex_t;
  vertex_tArray = packed array[0..$FFFF] of vertex_t;
  Pvertex_tArray = ^vertex_tArray;

  divline_t = record
    x: fixed_t;
    y: fixed_t;
    dx: fixed_t;
    dy: fixed_t;
  end;
  Pdivline_t = ^divline_t;
  divline_tArray = array[0..$FFFF] of divline_t;
  Pdivline_tArray = ^divline_tArray;

  OldNode = record
    x, y, dx, dy: fixed_t;
    children: array[0..1] of LongWord;
  end;
  POldNode = ^OldNode;

  OldSubsector = record
    sectorid: integer;
    numlines: LongWord;
    firstline: LongWord;
  end;
  POldSubsector = ^OldSubsector;

  OldSeg = record
    v1: Pvertex_t;
    v2: Pvertex_t;
  end;
  POldSeg = ^OldSeg;

  PBooleanArray = ^TBooleanArray;
  TBooleanArray = array[0..$FFFF] of boolean;

var
  // the BSP of the test
  old_nodes: array of OldNode;
  old_subsectors: array of OldSubsector;
  old_segs: array of OldSeg;
  // what the old code wrote: one line per polygon, "sector:x,y;x,y;..."
  old_loops: TStringList;

function gld_FlatEdgeClipper(ANumpoints: PInteger; APoints: Pvertex_tArray; ANumclippers: integer; AClippers: Pdivline_tArray): Pvertex_tArray;
procedure gld_CarveFlats(ABspnode: integer; ANumdivlines: integer; ADivlines: Pdivline_tArray; ASectorclosed: PBooleanArray);
procedure gld_GetSubSectorVertices(ASectorclosed: PBooleanArray);

implementation

const
  NF_SUBSECTOR = $8000;
  MAXINT = High(Integer);
  MININT = Low(Integer);
  MAX_CC_SIDES = 64;

procedure realloc(var AP: pointer; const AOldsize, ANewsize: integer);
begin
  ReallocMem(AP, ANewsize);
end;

function malloc(const ASize: integer): pointer;
begin
  GetMem(Result, ASize);
end;

procedure memfree(var AP: pointer; const ASize: integer);
begin
  FreeMem(AP);
  AP := nil;
end;

procedure memmove(ADest, ASrc: pointer; ACount: integer);
begin
  Move(ASrc^, ADest^, ACount);
end;

procedure memcpy(ADest, ASrc: pointer; ACount: integer);
begin
  Move(ASrc^, ADest^, ACount);
end;

procedure I_Error(const AText: string);
begin
  raise Exception.Create(AText);
end;

procedure OldRecordLoop(const ASectorid: integer; const APoints: Pvertex_tArray; const ACount: integer);
var
  LI: integer;
  LS: string;
begin
  LS := IntToStr(ASectorid) + ':';
  for LI := 0 to ACount - 1 do
    LS := LS + IntToStr(APoints[LI].x) + ',' + IntToStr(APoints[LI].y) + ';';
  old_loops.Add(LS);
end;

// ------------------------- the old text starts here ---------------------------

function FIX2DBL(const AX: fixed_t): double;
begin
  result := AX / 1.0;
end;

function gld_PointOnSide(AP: Pvertex_t; AD: Pdivline_t): boolean;
begin
  // We'll return false if the point c is on the left side.
  result := (FIX2DBL(AD.y) - FIX2DBL(AP.y)) * FIX2DBL(AD.dx) - (FIX2DBL(AD.x) - FIX2DBL(AP.x)) * FIX2DBL(AD.dy) >= 0;
end;

procedure gld_CalcIntersectionVertex(AText: Pvertex_t; AE: Pvertex_t; AD: Pdivline_t; AI: Pvertex_t);
var
  LAx: double;
  LAy: double;
  LBx: double;
  LBy: double;
  LCx: double;
  LCy: double;
  LDx: double;
  LDy: double;
  LR: double;
begin
  LAx := FIX2DBL(AText.x);
  LAy := FIX2DBL(AText.y);
  LBx := FIX2DBL(AE.x);
  LBy := FIX2DBL(AE.y);
  LCx := FIX2DBL(AD.x);
  LCy := FIX2DBL(AD.y);
  LDx := LCx + FIX2DBL(AD.dx);
  LDy := LCy + FIX2DBL(AD.dy);
  LR := ((LAy - LCy) * (LDx - LCx) - (LAx - LCx) * (LDy - LCy)) / ((LBx - LAx) * (LDy - LCy) - (LBy - LAy) * (LDx - LCx));
  AI.x := round(FIX2DBL(AText.x) + LR * (FIX2DBL(AE.x) - FIX2DBL(AText.x)));
  AI.y := round(FIX2DBL(AText.y) + LR * (FIX2DBL(AE.y) - FIX2DBL(AText.y)));
end;

function gld_FlatEdgeClipper(ANumpoints: PInteger; APoints: Pvertex_tArray; ANumclippers: integer; AClippers: Pdivline_tArray): Pvertex_tArray;
var
  LSidelist: array[0..MAX_CC_SIDES - 1] of boolean;
  LI, LK, LNum: integer;
  LCurclip: Pdivline_t;
  LStartIdx, LEndIdx: integer;
  LNewvert: vertex_t;
  LPrevidx: integer;
begin
  LNum := ANumpoints^;
  // We'll clip the polygon with each of the divlines. The left side of
  // each divline is discarded.
  for LI := 0 to ANumclippers - 1 do
  begin
    LCurclip := @AClippers[LI];

    // First we'll determine the side of each vertex. Points are allowed
    // to be on the line.
    for LK := 0 to LNum - 1 do
      LSidelist[LK] := gld_PointOnSide(@APoints[LK], LCurclip);

    LK := 0;
    while LK < LNum do
    begin
      LStartIdx := LK;
      LEndIdx := LK + 1;
      // Check the end index.
      if LEndIdx = LNum then
        LEndIdx := 0; // Wrap-around.
      // Clipping will happen when the ends are on different sides.
      if LSidelist[LStartIdx] <> LSidelist[LEndIdx] then
      begin
        gld_CalcIntersectionVertex(@APoints[LStartIdx], @APoints[LEndIdx], LCurclip, @LNewvert);

        // Add the new vertex. Also modify the sidelist.
        inc(LNum);
        realloc(pointer(APoints), (LNum - 1) * SizeOf(vertex_t), LNum * SizeOf(vertex_t));
        if LNum >= MAX_CC_SIDES then
          I_Error('gld_FlatEdgeClipper(): Too many points in carver');

        // Make room for the new vertex.
        memmove(@APoints[LEndIdx + 1], @APoints[LEndIdx], (LNum - LEndIdx - 1) * SizeOf(vertex_t)); // VJ SOS
        memcpy(@APoints[LEndIdx], @LNewvert, SizeOf(LNewvert));

        memmove(@LSidelist[LEndIdx + 1], @LSidelist[LEndIdx], LNum - LEndIdx - 1);
        LSidelist[LEndIdx] := true;

        // Skip over the new vertex.
        inc(LK);
      end;
      inc(LK);
    end;

    // Now we must discard the points that are on the wrong side.
    LK := 0;
    while LK < LNum do
    begin
      if not LSidelist[LK] then
      begin
        memmove(@APoints[LK], @APoints[LK + 1], (LNum - LK - 1) * SizeOf(vertex_t));
        memmove(@LSidelist[LK], @LSidelist[LK + 1], LNum - LK - 1);
        dec(LNum);
      end
      else
        inc(LK);
    end;
  end;

  // Screen out consecutive identical points.
  LI := 0;
  while LI < LNum do
  begin
    LPrevidx := LI - 1;
    if LPrevidx < 0 then
      LPrevidx := LNum - 1;
    if (APoints[LI].x = APoints[LPrevidx].x) and (APoints[LI].y = APoints[LPrevidx].y) then
    begin
      // This point (i) must be removed.
      memmove(@APoints[LI], @APoints[LI + 1], (LNum - LI - 1) * SizeOf(vertex_t));
      dec(LNum)
    end
    else
      inc(LI);
  end;

  ANumpoints^ := LNum;
  result := APoints;
end;

procedure gld_FlatConvexCarver(ASsidx: integer; ANum: integer; AList: Pdivline_tArray);
var
  LSsec: POldSubsector;
  LNumclippers: integer;
  LClippers: Pdivline_tArray;
  LI, LNumedgepoints: integer;
  LEdgepoints: Pvertex_tArray;
  LSeg: POldSeg;
  LPlist: Pdivline_t;
  LSnum: integer;
begin
  LSsec := @old_subsectors[ASsidx];
  LSnum := LSsec.numlines;
  LNumclippers := ANum + LSnum;

  LClippers := malloc(LNumclippers * SizeOf(divline_t));
  for LI := 0 to ANum - 1 do
  begin
    LPlist := @AList[ANum - LI - 1];
    LClippers[LI].x := LPlist.x;
    LClippers[LI].y := LPlist.y;
    LClippers[LI].dx := LPlist.dx;
    LClippers[LI].dy := LPlist.dy;
  end;
  for LI := ANum to LNumclippers - 1 do
  begin
    LSnum := LSsec.firstline;
    LSeg := @old_segs[LSnum + LI - ANum];
    LClippers[LI].x := LSeg.v1.x;
    LClippers[LI].y := LSeg.v1.y;
    LClippers[LI].dx := LSeg.v2.x - LSeg.v1.x;
    LClippers[LI].dy := LSeg.v2.y - LSeg.v1.y;
  end;

  // Setup the 'worldwide' polygon.
  LNumedgepoints := 4;
  LEdgepoints := malloc(LNumedgepoints * Sizeof(vertex_t));

  LEdgepoints[0].x := MININT;
  LEdgepoints[0].y := MAXINT;

  LEdgepoints[1].x := MAXINT;
  LEdgepoints[1].y := MAXINT;

  LEdgepoints[2].x := MAXINT;
  LEdgepoints[2].y := MININT;

  LEdgepoints[3].x := MININT;
  LEdgepoints[3].y := MININT;

  // Do some clipping, <snip> <snip>
  LEdgepoints := gld_FlatEdgeClipper(@LNumedgepoints, LEdgepoints, LNumclippers, LClippers);

  if LNumedgepoints >= 3 then
    OldRecordLoop(LSsec.sectorid, LEdgepoints, LNumedgepoints);
  // We're done, free the edgepoints memory.
  memfree(pointer(LEdgepoints), LNumedgepoints * SizeOf(vertex_t));
  memfree(pointer(LClippers), LNumclippers * SizeOf(divline_t));
end;

procedure gld_CarveFlats(ABspnode: integer; ANumdivlines: integer; ADivlines: Pdivline_tArray; ASectorclosed: PBooleanArray);
var
  LNod: POldNode;
  LDl: Pdivline_t;
  LChildlist: Pdivline_tArray;
  LChildlistsize: integer;
  LSsidx: integer;
begin
  LChildlistsize := ANumdivlines + 1;

  if ABspnode = -1 then
  begin
    if not ASectorclosed[old_subsectors[0].sectorid] then
      gld_FlatConvexCarver(0, ANumdivlines, ADivlines);
    exit;
  end;

  // If this is a subsector we are dealing with, begin carving with the
  // given list.
  if ABspnode and NF_SUBSECTOR <> 0 then
  begin
    // We have arrived at a subsector. The divline list contains all
    // the partition lines that carve out the subsector.
    LSsidx := ABspnode and not NF_SUBSECTOR;
    if not ASectorclosed[old_subsectors[LSsidx].sectorid] then
      gld_FlatConvexCarver(LSsidx, ANumdivlines, ADivlines);
    exit;
  end;

  // Get a pointer to the node.
  LNod := @old_nodes[ABspnode];

  // Allocate a new list for each child.
  LChildlist := malloc(LChildlistsize * SizeOf(divline_t));

  // Copy the previous lines.
  if Assigned(ADivlines) then
    memcpy(LChildlist, ADivlines, ANumdivlines * SizeOf(divline_t));

  LDl := @LChildlist[ANumdivlines];
  LDl.x := LNod.x;
  LDl.y := LNod.y;
  // The right child gets the original line (LEFT side clipped).
  LDl.dx := LNod.dx;
  LDl.dy := LNod.dy;
  gld_CarveFlats(LNod.children[0], LChildlistsize, LChildlist, ASectorclosed);

  // The left side. We must reverse the line, otherwise the wrong
  // side would get clipped.
  LDl.dx := -LNod.dx;
  LDl.dy := -LNod.dy;
  gld_CarveFlats(LNod.children[1], LChildlistsize, LChildlist, ASectorclosed);

  // We are finishing with this node, free the allocated list.
  memfree(pointer(LChildlist), LChildlistsize * SizeOf(divline_t));
end;

procedure gld_GetSubSectorVertices(ASectorclosed: PBooleanArray);
var
  LI, LJ: integer;
  LNumedgepoints: integer;
  LSsector: POldSubsector;
  LSeg: POldSeg;
  LPts: array of vertex_t;
begin
  for LI := 0 to Length(old_subsectors) - 1 do
  begin
    LSsector := @old_subsectors[LI];

    if ASectorclosed[LSsector.sectorid] then
      continue;

    LNumedgepoints := LSsector.numlines;
    if LNumedgepoints < 3 then
      continue;

    SetLength(LPts, LNumedgepoints);
    LSeg := @old_segs[LSsector.firstline];
    for LJ := 0 to LNumedgepoints - 1 do
    begin
      LPts[LJ].x := LSeg.v1.x;
      LPts[LJ].y := LSeg.v1.y;
      inc(LSeg);
    end;
    OldRecordLoop(LSsector.sectorid, Pvertex_tArray(@LPts[0]), LNumedgepoints);
  end;
end;

end.
