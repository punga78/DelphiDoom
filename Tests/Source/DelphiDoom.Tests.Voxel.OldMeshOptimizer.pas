{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the voxel library - the OLD mesh optimizer             }
{                                                                              }
{  The text of TOldVoxelMeshOptimizer of gl_voxels.pas as it was before the       }
{  extraction (issue #177), without the drawing: the oracle of the parity      }
{  tests. Only the names of the class and the helpers of d_delphi (shims       }
{  below) differ.                                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Voxel.OldMeshOptimizer;

{$R-}
{$Q-}

interface

uses
  System.Classes;

type
  float = Single;
  GLuint = Cardinal;

var
  vx_maxoptimizerpasscount: Integer = 0;
type
  voxelvertex_t = record
    x, y, z: float;
  end;
  voxelvertex_p = ^voxelvertex_t;

  voxelquad_t = record
    color: GLuint;
    vertexes: array[0..3] of voxelvertex_t;
    valid: Boolean;
    orientation: Char;
  end;

  voxelquad_p = ^voxelquad_t;
  voxelquad_a = array[0..$FFF] of voxelquad_t;
  voxelquad_pa = ^voxelquad_a;

  TOldVoxelMeshOptimizer = class
  private
    FQuads: voxelquad_pa;
    FNumQuads: integer;
    FRealNumQuads: integer;
    procedure Grow;
    procedure TryMergeQuads(const AQ1, AQ2: voxelquad_p);
    procedure SortQuadVertexes(const AQ: voxelquad_p);
    procedure InnerOptimize;
  public
    constructor Create; virtual;
    destructor Destroy; override;
    procedure AddQuad(const AC: GLuint; const AX0, AY0, AZ0, AX1, AY1, AZ1, AX2, AY2, AZ2, AX3, AY3, AZ3: float);
    procedure Optimize;
    procedure FastOptimize;
    /// <summary>The text of the old RenderGL: AKind 0 = base, 1 = KVX, 2 = DDVOX (the old subclasses); the calls as lines</summary>
    procedure RenderLines(const ALines: TStrings; const AKind: Integer; const AMidX, AMidY, AMidZ, AStep: float);
    property quads: voxelquad_pa read FQuads;
    property numquads: integer read FNumQuads;
  end;

implementation

uses
  System.SysUtils,
  System.Math;

function malloc(const ASize: integer): Pointer;
begin
  if ASize = 0 then
    Result := nil
  else
    GetMem(Result, ASize);
end;

procedure memfree(var AP: pointer; const ASize: integer);
begin
  FreeMem(AP);
  AP := nil;
end;

procedure realloc(var AP: pointer; const AOldsize, ANewsize: integer);
begin
  if ANewsize = 0 then
    memfree(AP, AOldsize)
  else if ANewsize <> AOldsize then
    ReallocMem(AP, ANewsize);
end;

procedure printf(const AFormat: string; const AArgs: array of const);
begin
end;

function GetIntegerInRange(const AVal, AF1, AF2: integer): integer;
begin
  Result := EnsureRange(AVal, AF1, AF2);
end;

const
  MAX_VX_OPTIMIZE = 3;
//
// TOldVoxelMeshOptimizer.Create
//
//==============================================================================
constructor TOldVoxelMeshOptimizer.Create;
begin
  FQuads := nil;
  FNumQuads := 0;
  FRealNumQuads := 0;
end;

//==============================================================================
//
// TOldVoxelMeshOptimizer.Destroy
//
//==============================================================================
destructor TOldVoxelMeshOptimizer.Destroy;
begin
  memfree(Pointer(FQuads), FRealNumQuads * SizeOf(voxelquad_t));
end;

//==============================================================================
//
// TOldVoxelMeshOptimizer.AddQuad
//
//==============================================================================
procedure TOldVoxelMeshOptimizer.AddQuad(const AC: GLuint; const AX0, AY0, AZ0, AX1, AY1, AZ1, AX2, AY2, AZ2, AX3, AY3, AZ3: float);
var
  LQ: voxelquad_p;
begin
  Grow;
  LQ := @FQuads[FNumQuads - 1];
  LQ.color := AC;
  LQ.vertexes[0].x := AX0;
  LQ.vertexes[0].y := AY0;
  LQ.vertexes[0].z := AZ0;
  LQ.vertexes[1].x := AX1;
  LQ.vertexes[1].y := AY1;
  LQ.vertexes[1].z := AZ1;
  LQ.vertexes[2].x := AX2;
  LQ.vertexes[2].y := AY2;
  LQ.vertexes[2].z := AZ2;
  LQ.vertexes[3].x := AX3;
  LQ.vertexes[3].y := AY3;
  LQ.vertexes[3].z := AZ3;
  LQ.valid := true;
  if (AX0 = AX1) and (AX0 = AX2) and (AX0 = AX3) then
    LQ.orientation := 'x'
  else if (AY0 = AY1) and (AY0 = AY2) and (AY0 = AY3) then
    LQ.orientation := 'y'
  else if (AZ0 = AZ1) and (AZ0 = AZ2) and (AZ0 = AZ3) then
    LQ.orientation := 'z'
  else
  begin
    LQ.orientation := ' ';
    LQ.valid := false;
  end;
end;

const
  VXOGROWSTEP = 256;

//==============================================================================
//
// TOldVoxelMeshOptimizer.Grow
//
//==============================================================================
procedure TOldVoxelMeshOptimizer.Grow;
begin
  Inc(FNumQuads);
  if FNumQuads > FRealNumQuads then
  begin
    realloc(Pointer(FQuads), FRealNumQuads * SizeOf(voxelquad_t), (FRealNumQuads + VXOGROWSTEP) * SizeOf(voxelquad_t));
    FRealNumQuads := FRealNumQuads + VXOGROWSTEP;
  end;
end;

//==============================================================================
//
// TOldVoxelMeshOptimizer.SortQuadVertexes
//
//==============================================================================
procedure TOldVoxelMeshOptimizer.SortQuadVertexes(const AQ: voxelquad_p);
var
  LI, LSi: integer;
  LSorttbl: array[0..3] of integer;
  LMid1, LMid2: float;
  LV: voxelvertex_t;
  LVp: voxelvertex_p;
  LDone: boolean;
begin
  LMid1 := 0;
  LMid2 := 0;
  if AQ.orientation = 'x' then
  begin
    for LI := 0 to 3 do
    begin
      LMid1 := LMid1 + AQ.vertexes[LI].y;
      LMid2 := LMid2 + AQ.vertexes[LI].z;
    end;
    LMid1 := LMid1 / 4;
    LMid2 := LMid2 / 4;
    LVp := @AQ.vertexes[0];
    for LI := 0 to 3 do
    begin
      if LVp.y < LMid1 then
      begin
        if LVp.z < LMid2 then
          LSorttbl[LI] := 0
        else
          LSorttbl[LI] := 1;
      end
      else
      begin
        if LVp.z < LMid2 then
          LSorttbl[LI] := 3
        else
          LSorttbl[LI] := 2;
      end;
      inc(LVp);
    end;
    repeat
      LDone := true;
      for LI := 0 to 3 do
        if LSorttbl[LI] <> LI then
        begin
          LV := AQ.vertexes[LI];
          LSi := LSorttbl[LI];
          AQ.vertexes[LI] := AQ.vertexes[LSi];
          AQ.vertexes[LSi] := LV;
          LSorttbl[LSi] := LSi;
          LSorttbl[LI] := LI;
          LDone := false;
          break;
        end;
    until LDone;
  end
  else if AQ.orientation = 'y' then
  begin
    for LI := 0 to 3 do
    begin
      LMid1 := LMid1 + AQ.vertexes[LI].x;
      LMid2 := LMid2 + AQ.vertexes[LI].z;
    end;
    LMid1 := LMid1 / 4;
    LMid2 := LMid2 / 4;
    LVp := @AQ.vertexes[0];
    for LI := 0 to 3 do
    begin
      if LVp.x < LMid1 then
      begin
        if LVp.z < LMid2 then
          LSorttbl[LI] := 0
        else
          LSorttbl[LI] := 1;
      end
      else
      begin
        if LVp.z < LMid2 then
          LSorttbl[LI] := 3
        else
          LSorttbl[LI] := 2;
      end;
      inc(LVp);
    end;
    repeat
      LDone := true;
      for LI := 0 to 3 do
        if LSorttbl[LI] <> LI then
        begin
          LV := AQ.vertexes[LI];
          LSi := LSorttbl[LI];
          AQ.vertexes[LI] := AQ.vertexes[LSi];
          AQ.vertexes[LSi] := LV;
          LSorttbl[LSi] := LSi;
          LSorttbl[LI] := LI;
          LDone := false;
          break;
        end;
    until LDone;
  end
  else if AQ.orientation = 'z' then
  begin
    for LI := 0 to 3 do
    begin
      LMid1 := LMid1 + AQ.vertexes[LI].x;
      LMid2 := LMid2 + AQ.vertexes[LI].y;
    end;
    LMid1 := LMid1 / 4;
    LMid2 := LMid2 / 4;
    LVp := @AQ.vertexes[0];
    for LI := 0 to 3 do
    begin
      if LVp.x < LMid1 then
      begin
        if LVp.y < LMid2 then
          LSorttbl[LI] := 0
        else
          LSorttbl[LI] := 1;
      end
      else
      begin
        if LVp.y < LMid2 then
          LSorttbl[LI] := 3
        else
          LSorttbl[LI] := 2;
      end;
      inc(LVp);
    end;
    repeat
      LDone := true;
      for LI := 0 to 3 do
        if LSorttbl[LI] <> LI then
        begin
          LV := AQ.vertexes[LI];
          LSi := LSorttbl[LI];
          AQ.vertexes[LI] := AQ.vertexes[LSi];
          AQ.vertexes[LSi] := LV;
          LSorttbl[LSi] := LSi;
          LSorttbl[LI] := LI;
          LDone := false;
          break;
        end;
    until LDone;
  end;

end;

//==============================================================================
//
// TOldVoxelMeshOptimizer.Optimize
//
//==============================================================================
procedure TOldVoxelMeshOptimizer.Optimize;
var
  LCnt: integer;
  LOldnumquads: integer;
  LPassc: integer;
begin
  vx_maxoptimizerpasscount := GetIntegerInRange(vx_maxoptimizerpasscount, 0, MAX_VX_OPTIMIZE);

  if vx_maxoptimizerpasscount = 0 then
  begin
    FastOptimize;
    exit;
  end;

  LOldnumquads := FNumQuads;
  LPassc := 0;
  repeat
    LCnt := FNumQuads;
    InnerOptimize;
    inc(LPassc);
    if LPassc = vx_maxoptimizerpasscount then
      break;
  until LCnt = FNumQuads;
  if LOldnumquads > FNumQuads then
    printf('    TOldVoxelMeshOptimizer.Optimize(): Mesh reduced from %d to %d quads, pass count = %d.'#13#10, [LOldnumquads, FNumQuads, LPassc])
  else
    printf('    TOldVoxelMeshOptimizer.Optimize(): Can not reduce mesh complexity, size is %d quads.'#13#10, [FNumQuads]);
end;

const
  FASTOPTIMIZEAHEAD = 128;

//==============================================================================
// TOldVoxelMeshOptimizer.FastOptimize
//
// As simple as it looks, we check only the next FASTOPTIMIZEAHEAD quads of the array
// FastOptimize() reduces a typical voxel mesh fast.
// Optimize() reduces the mesh about 50% - 60% more than FastOptimize() but it's much slower,
// we can' afford it at load time
//
//==============================================================================
procedure TOldVoxelMeshOptimizer.FastOptimize;
var
  LI, LJ: integer;
  LQ1, LQ2: voxelquad_p;
  LOri: Char;
  LC: GLuint;
  LFnewquads: voxelquad_pa;
  LFnewnumquads: integer;
  LFnewrealnumquads: integer;
  LOldnumquads: integer;
begin
  LOldnumquads := FNumQuads;
  for LI := 0 to FNumQuads - FASTOPTIMIZEAHEAD - 1 do
  begin
    LQ1 := @FQuads[LI];
    if LQ1.valid then
    begin
      LOri := LQ1.orientation;
      LC := LQ1.color;
      for LJ := LI + 1 to LI + FASTOPTIMIZEAHEAD do
      begin
        LQ2 := @FQuads[LJ];
        if LQ2.valid then
          if (LQ2.orientation = LOri) and (LQ2.color = LC) then
            TryMergeQuads(LQ1, LQ2);
      end;
    end;
  end;

  LFnewnumquads := 0;
  for LI := 0 to FNumQuads - 1 do
    if FQuads[LI].valid then
      Inc(LFnewnumquads);

  LFnewrealnumquads := (LFnewnumquads + VXOGROWSTEP) and (not (VXOGROWSTEP - 1));

  if LFnewrealnumquads = FRealNumQuads then
  begin
    LJ := 0;
    for LI := 0 to FNumQuads - 1 do
    begin
      LQ1 := @FQuads[LI];
      if LQ1.valid then
        if LI <> LJ then
        begin
          FQuads[LJ] := LQ1^;
          SortQuadVertexes(@FQuads[LJ]);
          Inc(LJ);
        end;
    end;
  end
  else
  begin
    LFnewquads := malloc(LFnewrealnumquads * SizeOf(voxelquad_t));

    LQ2 := @LFnewquads[0];

    for LI := 0 to FNumQuads - 1 do
    begin
      LQ1 := @FQuads[LI];
      if LQ1.valid then
      begin
        LQ2^ := LQ1^;
        SortQuadVertexes(LQ2);
        Inc(LQ2);
      end;
    end;

    memfree(Pointer(FQuads), FRealNumQuads * SizeOf(voxelquad_t));
    FQuads := LFnewquads;
    FNumQuads := LFnewnumquads;
    FRealNumQuads := LFnewrealnumquads;
  end;
  if LOldnumquads > FNumQuads then
    printf('    TOldVoxelMeshOptimizer.FastOptimize(): Mesh reduced from %d to %d quads.'#13#10, [LOldnumquads, FNumQuads])
  else
    printf('    TOldVoxelMeshOptimizer.FastOptimize(): Can not reduce mesh complexity, size is %d quads.'#13#10, [FNumQuads]);
end;

//==============================================================================
//
// TOldVoxelMeshOptimizer.InnerOptimize
//
//==============================================================================
procedure TOldVoxelMeshOptimizer.InnerOptimize;
var
  LI, LJ: integer;
  LQ1, LQ2: voxelquad_p;
  LOri: Char;
  LC: GLuint;
  LFnewquads: voxelquad_pa;
  LFnewnumquads: integer;
  LFnewrealnumquads: integer;
begin
  for LI := 0 to FNumQuads - 2 do
  begin
    LQ1 := @FQuads[LI];
    if LQ1.valid then
    begin
      LOri := LQ1.orientation;
      LC := LQ1.color;
      for LJ := LI + 1 to FNumQuads - 1 do
      begin
        LQ2 := @FQuads[LJ];
        if LQ2.valid then
          if (LQ2.orientation = LOri) and (LQ2.color = LC) then
            TryMergeQuads(LQ1, LQ2);
      end;
    end;
  end;

  LFnewnumquads := 0;
  for LI := 0 to FNumQuads - 1 do
    if FQuads[LI].valid then
      Inc(LFnewnumquads);

  LFnewrealnumquads := (LFnewnumquads + VXOGROWSTEP) and (not (VXOGROWSTEP - 1));

  if LFnewrealnumquads = FRealNumQuads then
  begin
    LJ := 0;
    for LI := 0 to FNumQuads - 1 do
    begin
      LQ1 := @FQuads[LI];
      if LQ1.valid then
        if LI <> LJ then
        begin
          FQuads[LJ] := LQ1^;
          SortQuadVertexes(@FQuads[LJ]);
          Inc(LJ);
        end;
    end;
  end
  else
  begin
    LFnewquads := malloc(LFnewrealnumquads * SizeOf(voxelquad_t));

    LQ2 := @LFnewquads[0];

    for LI := 0 to FNumQuads - 1 do
    begin
      LQ1 := @FQuads[LI];
      if LQ1.valid then
      begin
        LQ2^ := LQ1^;
        SortQuadVertexes(LQ2);
        Inc(LQ2);
      end;
    end;

    memfree(Pointer(FQuads), FRealNumQuads * SizeOf(voxelquad_t));
    FQuads := LFnewquads;
    FNumQuads := LFnewnumquads;
    FRealNumQuads := LFnewrealnumquads;
  end;
end;

//==============================================================================
// TOldVoxelMeshOptimizer.TryMergeQuads
//
// jval
// Check if q1 & q2 quads can be merged to reduce mesh complexity
// Merged quad returned to q1, q2 is flaged as invalid (we will remove it later from list)
//
//==============================================================================
procedure TOldVoxelMeshOptimizer.TryMergeQuads(const AQ1, AQ2: voxelquad_p);
var
  LMatch1, LMatch2: array[0..3] of integer; // Matching points
  LCnt: integer;
  LI, LJ: integer;
  LI2a, LI2b: integer;
  LX, LY, LZ: float;
  LVp: voxelvertex_p;
begin
  for LI := 0 to 3 do
  begin
    LMatch1[LI] := -1;
    LMatch2[LI] := -1;
  end;
  if AQ1.orientation = 'x' then
  begin
    if AQ1.vertexes[0].x <> AQ2.vertexes[0].x then
      exit;
    for LI := 0 to 3 do
    begin
      LY := AQ1.vertexes[LI].y;
      LZ := AQ1.vertexes[LI].z;
      LVp := @AQ2.vertexes[0];
      for LJ := 0 to 3 do
      begin
        if (LY = LVp.y) and (LZ = LVp.z) then
        begin
          LMatch1[LI] := LJ;
          LMatch2[LJ] := LI;
        end;
        inc(LVp);
      end;
    end;

    LCnt := 0;
    for LI := 0 to 3 do
      if LMatch1[LI] = -1 then
        Inc(LCnt);
    if LCnt = 2 then
    begin
      LI2a := -1;
      for LI := 0 to 3 do
        if LMatch2[LI] = -1 then
        begin
          LI2a := LI;
          Break;
        end;
      LI2b := -1;
      for LI := 3 downto 0 do
        if LMatch2[LI] = -1 then
        begin
          LI2b := LI;
          Break;
        end;

      if (LI2a <> -1) and (LI2a <> LI2b) then
      begin
        for LI := 0 to 3 do
          if LMatch1[LI] <> -1 then
          begin
            AQ1.vertexes[LI].y := AQ2.vertexes[LI2a].y;
            AQ1.vertexes[LI].z := AQ2.vertexes[LI2a].z;
            break;
          end;
        for LI := 3 downto 0 do
          if LMatch1[LI] <> -1 then
          begin
            AQ1.vertexes[LI].y := AQ2.vertexes[LI2b].y;
            AQ1.vertexes[LI].z := AQ2.vertexes[LI2b].z;
            break;
          end;
        AQ2.valid := false;
      end;
    end;
  end
  else if AQ1.orientation = 'y' then
  begin
    if AQ1.vertexes[0].y <> AQ2.vertexes[0].y then
      exit;
    for LI := 0 to 3 do
    begin
      LX := AQ1.vertexes[LI].x;
      LZ := AQ1.vertexes[LI].z;
      LVp := @AQ2.vertexes[0];
      for LJ := 0 to 3 do
      begin
        if (LX = LVp.x) and (LZ = LVp.z) then
        begin
          LMatch1[LI] := LJ;
          LMatch2[LJ] := LI;
        end;
        inc(LVp);
      end;
    end;

    LCnt := 0;
    for LI := 0 to 3 do
      if LMatch1[LI] = -1 then
        Inc(LCnt);
    if LCnt = 2 then
    begin
      LI2a := -1;
      for LI := 0 to 3 do
        if LMatch2[LI] = -1 then
        begin
          LI2a := LI;
          Break;
        end;
      LI2b := -1;
      for LI := 3 downto 0 do
        if LMatch2[LI] = -1 then
        begin
          LI2b := LI;
          Break;
        end;

      if (LI2a <> -1) and (LI2a <> LI2b) then
      begin
        for LI := 0 to 3 do
          if LMatch1[LI] <> -1 then
          begin
            AQ1.vertexes[LI].x := AQ2.vertexes[LI2a].x;
            AQ1.vertexes[LI].z := AQ2.vertexes[LI2a].z;
            break;
          end;
        for LI := 3 downto 0 do
          if LMatch1[LI] <> -1 then
          begin
            AQ1.vertexes[LI].x := AQ2.vertexes[LI2b].x;
            AQ1.vertexes[LI].z := AQ2.vertexes[LI2b].z;
            break;
          end;
        AQ2.valid := false;
      end;
    end;
  end
  else if AQ1.orientation = 'z' then
  begin
    if AQ1.vertexes[0].z <> AQ2.vertexes[0].z then
      exit;
    for LI := 0 to 3 do
    begin
      LX := AQ1.vertexes[LI].x;
      LY := AQ1.vertexes[LI].y;
      LVp := @AQ2.vertexes[0];
      for LJ := 0 to 3 do
      begin
        if (LX = LVp.x) and (LY = LVp.y) then
        begin
          LMatch1[LI] := LJ;
          LMatch2[LJ] := LI;
        end;
        inc(LVp);
      end;
    end;

    LCnt := 0;
    for LI := 0 to 3 do
      if LMatch1[LI] = -1 then
        Inc(LCnt);
    if LCnt = 2 then
    begin
      LI2a := -1;
      for LI := 0 to 3 do
        if LMatch2[LI] = -1 then
        begin
          LI2a := LI;
          Break;
        end;
      LI2b := -1;
      for LI := 3 downto 0 do
        if LMatch2[LI] = -1 then
        begin
          LI2b := LI;
          Break;
        end;

      if (LI2a <> -1) and (LI2a <> LI2b) then
      begin
        for LI := 0 to 3 do
          if LMatch1[LI] <> -1 then
          begin
            AQ1.vertexes[LI].x := AQ2.vertexes[LI2a].x;
            AQ1.vertexes[LI].y := AQ2.vertexes[LI2a].y;
            break;
          end;
        for LI := 3 downto 0 do
          if LMatch1[LI] <> -1 then
          begin
            AQ1.vertexes[LI].x := AQ2.vertexes[LI2b].x;
            AQ1.vertexes[LI].y := AQ2.vertexes[LI2b].y;
            break;
          end;
        AQ2.valid := false;
      end;
    end;
  end;

end;

procedure TOldVoxelMeshOptimizer.RenderLines(const ALines: TStrings; const AKind: Integer;
  const AMidX, AMidY, AMidZ, AStep: float);

  procedure RenderVertexGL(const AV: voxelvertex_p);
  var
    LX, LY, LZ: float;
  begin
    case AKind of
      1:
        begin
          LX := AV.x;
          LY := AV.z;
          LZ := -AV.y;
        end;
    else
      begin
        LX := AMidX - AV.x * AStep;
        LY := AV.y * AStep - AMidY;
        LZ := AV.z * AStep - AMidZ;
      end;
    end;
    ALines.Add(Format('v %.9g %.9g %.9g', [LX, LY, LZ]));
  end;

var
  LI: integer;
  LQ: voxelquad_p;
  LC: GLuint;
  LR, LG, LB: LongWord;
  LIdx: LongWord;
  LTexX, LTexY: LongWord;
begin
  ALines.Add('begin');

  for LI := 0 to FNumQuads - 1 do
  begin
    LQ := @FQuads[LI];
    if LQ.valid then
    begin
      LC := LQ.color;
      // Get the index to the (procedurally generated) voxeltexture
      LR := (LC shr 16) and $FF;
      LG := (LC shr  8) and $FF;
      LB := (LC       ) and $FF;
      LIdx := (LR div 4) + (LG div 4) * 64 + (LB div 4) * 64 * 64;
      LTexX := LIdx and 511;
      LTexY := LIdx shr 9;

      ALines.Add(Format('tex %.9g %.9g', [LTexX / 512 + 1 / 1024, LTexY / 512 + 1 / 1024]));

      RenderVertexGL(@LQ.vertexes[0]);

      RenderVertexGL(@LQ.vertexes[1]);

      RenderVertexGL(@LQ.vertexes[2]);

      RenderVertexGL(@LQ.vertexes[3]);
    end;
  end;

  ALines.Add('end');
end;

end.
