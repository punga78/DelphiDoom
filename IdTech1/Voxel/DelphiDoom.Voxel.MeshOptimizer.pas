{******************************************************************************}
{                                                                              }
{  DelphiDoom: voxel library - the mesh reducer of the voxel quads             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of TVoxelMeshOptimizer of gl_voxels.pas, without OpenGL: the algorithm }
{  is the same (and so are its defects), the drawing is an IVoxelMeshRenderer  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Voxel.MeshOptimizer;

// The vertexes are compared and merged exactly as before: the display lists of the engine have to
// be the same, so the arithmetic is not "cleaned up". The quads are a block of memory that grows by
// 256 elements, indexed past the declared size of the array type: range checking has to be off.
{$R-}
{$Q-}

interface

uses
  DelphiDoom.Voxel.MeshTypes,
  DelphiDoom.Voxel.MeshRenderer.Intf;

type
  /// <summary>
  ///   Mesh reducer for voxels. Optimize gives excellent results but is slow, FastOptimize gives
  ///   acceptable results and works significantly faster
  /// </summary>
  TVoxelMeshOptimizer = class
  strict private
    FQuads: PVoxelMeshQuadArray;
    FNumQuads: integer;
    FRealNumQuads: integer;
    procedure Grow;
    procedure TryMergeQuads(const AQ1, AQ2: PVoxelMeshQuad);
    procedure SortQuadVertexes(const AQ: PVoxelMeshQuad);
    procedure InnerOptimize;
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Adds a quad; one that is not parallel to an axis is kept but marked not valid</summary>
    procedure AddQuad(const AC: Cardinal; const AX0, AY0, AZ0, AX1, AY1, AZ1, AX2, AY2, AZ2, AX3, AY3, AZ3: Single);
    /// <summary>The full optimizer, AMaxPasses passes at most (0 calls FastOptimize; clamped to 0..3)</summary>
    function Optimize(const AMaxPasses: Integer): TVoxelMeshOptimizeResult;
    /// <summary>Looks only at the next 128 quads of each quad</summary>
    function FastOptimize: TVoxelMeshOptimizeResult;
    /// <summary>Sends the valid quads to ARenderer, the vertexes placed by AMap</summary>
    procedure Render(const ARenderer: IVoxelMeshRenderer; const AMap: IVoxelMeshVertexMap);
    property quads: PVoxelMeshQuadArray read FQuads;
    property numquads: integer read FNumQuads;
  end;

implementation

uses
  System.SysUtils;

//
// TVoxelMeshOptimizer.Create
//
//==============================================================================
constructor TVoxelMeshOptimizer.Create;
begin
  FQuads := nil;
  FNumQuads := 0;
  FRealNumQuads := 0;
end;

//==============================================================================
//
// TVoxelMeshOptimizer.Destroy
//
//==============================================================================
destructor TVoxelMeshOptimizer.Destroy;
begin
  FreeMem(FQuads);
end;

//==============================================================================
//
// TVoxelMeshOptimizer.AddQuad
//
//==============================================================================
procedure TVoxelMeshOptimizer.AddQuad(const AC: Cardinal; const AX0, AY0, AZ0, AX1, AY1, AZ1, AX2, AY2, AZ2, AX3, AY3, AZ3: Single);
var
  LQ: PVoxelMeshQuad;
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
// TVoxelMeshOptimizer.Grow
//
//==============================================================================
procedure TVoxelMeshOptimizer.Grow;
begin
  Inc(FNumQuads);
  if FNumQuads > FRealNumQuads then
  begin
    ReallocMem(FQuads, (FRealNumQuads + VXOGROWSTEP) * SizeOf(TVoxelMeshQuad));
    FRealNumQuads := FRealNumQuads + VXOGROWSTEP;
  end;
end;

//==============================================================================
//
// TVoxelMeshOptimizer.SortQuadVertexes
//
//==============================================================================
procedure TVoxelMeshOptimizer.SortQuadVertexes(const AQ: PVoxelMeshQuad);
var
  LI, LSi: integer;
  LSorttbl: array[0..3] of integer;
  LMid1, LMid2: Single;
  LV: TVoxelMeshVertex;
  LVp: PVoxelMeshVertex;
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
// TVoxelMeshOptimizer.Optimize
//
//==============================================================================
function TVoxelMeshOptimizer.Optimize(const AMaxPasses: Integer): TVoxelMeshOptimizeResult;
var
  LCnt: integer;
  LOldnumquads: integer;
  LPassc: integer;
  LMaxPasses: Integer;
begin
  LMaxPasses := AMaxPasses;
  if LMaxPasses < 0 then
    LMaxPasses := 0
  else if LMaxPasses > VOXEL_MESH_MAX_PASSES then
    LMaxPasses := VOXEL_MESH_MAX_PASSES;

  if LMaxPasses = 0 then
  begin
    Result := FastOptimize;
    exit;
  end;

  LOldnumquads := FNumQuads;
  LPassc := 0;
  repeat
    LCnt := FNumQuads;
    InnerOptimize;
    inc(LPassc);
    if LPassc = LMaxPasses then
      break;
  until LCnt = FNumQuads;
  Result.Kind := vokFull;
  Result.OldQuadCount := LOldnumquads;
  Result.NewQuadCount := FNumQuads;
  Result.Passes := LPassc;
end;

const
  FASTOPTIMIZEAHEAD = 128;

//==============================================================================
// TVoxelMeshOptimizer.FastOptimize
//
// As simple as it looks, we check only the next FASTOPTIMIZEAHEAD quads of the array
// FastOptimize() reduces a typical voxel mesh fast.
// Optimize() reduces the mesh about 50% - 60% more than FastOptimize() but it's much slower,
// we can' afford it at load time
//
//==============================================================================
function TVoxelMeshOptimizer.FastOptimize: TVoxelMeshOptimizeResult;
var
  LI, LJ: integer;
  LQ1, LQ2: PVoxelMeshQuad;
  LOri: Char;
  LC: Cardinal;
  LFnewquads: PVoxelMeshQuadArray;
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
    LFnewquads := AllocMem(LFnewrealnumquads * SizeOf(TVoxelMeshQuad));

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

    FreeMem(FQuads);
    FQuads := LFnewquads;
    FNumQuads := LFnewnumquads;
    FRealNumQuads := LFnewrealnumquads;
  end;
  Result.Kind := vokFast;
  Result.OldQuadCount := LOldnumquads;
  Result.NewQuadCount := FNumQuads;
  Result.Passes := 0;
end;

//==============================================================================
//
// TVoxelMeshOptimizer.InnerOptimize
//
//==============================================================================
procedure TVoxelMeshOptimizer.InnerOptimize;
var
  LI, LJ: integer;
  LQ1, LQ2: PVoxelMeshQuad;
  LOri: Char;
  LC: Cardinal;
  LFnewquads: PVoxelMeshQuadArray;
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
    LFnewquads := AllocMem(LFnewrealnumquads * SizeOf(TVoxelMeshQuad));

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

    FreeMem(FQuads);
    FQuads := LFnewquads;
    FNumQuads := LFnewnumquads;
    FRealNumQuads := LFnewrealnumquads;
  end;
end;

//==============================================================================
// TVoxelMeshOptimizer.TryMergeQuads
//
// jval
// Check if q1 & q2 quads can be merged to reduce mesh complexity
// Merged quad returned to q1, q2 is flaged as invalid (we will remove it later from list)
//
//==============================================================================
procedure TVoxelMeshOptimizer.TryMergeQuads(const AQ1, AQ2: PVoxelMeshQuad);
var
  LMatch1, LMatch2: array[0..3] of integer; // Matching points
  LCnt: integer;
  LI, LJ: integer;
  LI2a, LI2b: integer;
  LX, LY, LZ: Single;
  LVp: PVoxelMeshVertex;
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

//==============================================================================
//
// TVoxelMeshOptimizer.Render
//
//==============================================================================
procedure TVoxelMeshOptimizer.Render(const ARenderer: IVoxelMeshRenderer; const AMap: IVoxelMeshVertexMap);
var
  LI, LK: integer;
  LQ: PVoxelMeshQuad;
  LC: Cardinal;
  LR, LG, LB: Cardinal;
  LIdx: Cardinal;
  LX, LY: Cardinal;
  LVx, LVy, LVz: Single;
begin
  ARenderer.BeginQuads;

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
      LX := LIdx and 511;
      LY := LIdx shr 9;

      ARenderer.TexCoord(LX / 512 + 1 / 1024, LY / 512 + 1 / 1024);

      for LK := 0 to 3 do
      begin
        AMap.Map(LQ.vertexes[LK], LVx, LVy, LVz);
        ARenderer.Vertex(LVx, LVy, LVz);
      end;
    end;
  end;

  ARenderer.EndQuads;
end;

end.
