//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Voxel stuff (OpenGL)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit gl_voxels;

{$I Doom32.inc}

interface

uses
  d_delphi,
  tables,
  gl_types,
  DelphiDoom.Voxel.Types,
  DelphiDoom.Voxel.Intf;

type
  /// <summary>
  ///   The voxel model of the OpenGL renderer: a display list for each frame. Named apart from TVoxelModel of
  ///   r_voxels (software) so that the two renderers can be linked in one program (issue #252)
  /// </summary>
  TGlVoxelModel = class
  private
    FPrecalc: PGLuintArray;
    FNumFrames: integer;
  public
    /// <summary>The display list of the voxel file name, read by ALoader (ACubes for DDVOX and VOX)</summary>
    constructor Create(const AName: string; const AOffset, AScale: float;
      const ALoader: IVoxelLoader; const ACubes: IVoxelCubeBuilder);
    destructor Destroy; override;
    /// <summary>Draws the voxel with the given frame and rotation</summary>
    procedure Draw(const AFrm: Integer; const ARot: angle_t);
  end;

const
  MAX_VX_OPTIMIZE = 3;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface
  /// </summary>
  // stile-ok: S05 the class of the routines beside the voxel model TGlVoxelModel
  TGlVoxelRoutines = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      gl_drawvoxels: boolean = true;
      // the sprites of the voxels without a patch are made from the voxel (otherwise an empty picture): the option
      // r_generatespritesfromvoxels of the file, named apart from the variable of r_voxels (issue #252)
      gl_generatespritesfromvoxels: boolean = true;
      // When = 0 we use TVoxelMeshOptimizer.FastOptimize(),
      // otherwize indicate the pass count for TVoxelMeshOptimizer.Optimize()
      vx_maxoptimizerpasscount: integer = 0;  // OpenGL
    /// <summary>Loads the voxels</summary>
    class procedure gld_InitVoxels; static;
    /// <summary>Releases the voxels</summary>
    class procedure gld_VoxelsDone; static;
  end;


implementation

uses
  dglOpenGL,
  doomdef,
  gl_defs,
  i_system,
  vx_base,
  DelphiDoom.Voxel.MeshTypes,
  DelphiDoom.Voxel.MeshRenderer.Intf,
  DelphiDoom.Voxel.MeshOptimizer,
  DelphiDoom.Voxel.MeshKvxMap,
  DelphiDoom.Voxel.MeshDdvoxMap,
  DelphiDoom.Engine.Voxel.MeshRenderer;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TGlVoxelsData = class sealed
  public
    class var
      vx_membuffer: pointer;
      voxeltexture: TGLuint;
  end;

const
  FLG_SKIPX0 = 1;
  FLG_SKIPX1 = 2;
  FLG_SKIPY0 = 4;
  FLG_SKIPY1 = 8;
  FLG_SKIPZ0 = 16;
  FLG_SKIPZ1 = 32;

const
  MAXVOXELSIZE = 256;

type
  // stile-ok: S06 historic name
  voxelitem_t = record
    color: Cardinal;
    flags: byte;
  end;
  voxelitem_p = ^voxelitem_t;
  voxelbuffer_t = array[0..MAXVOXELSIZE - 1, 0..MAXVOXELSIZE - 1, 0..MAXVOXELSIZE - 1] of voxelitem_t;
  voxelbuffer_p = ^voxelbuffer_t;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods (issue #266): their signatures use types that the
  ///   interface section does not see
  /// </summary>
  TGlVoxelLocalRoutines = class sealed
  public
    /// <summary>Optimizes the mesh of a voxel and compiles it in a display list</summary>
    class function gld_BuildMeshList(const AVmx: TVoxelMeshOptimizer; const AMap: IVoxelMeshVertexMap): GLuint; static;
    /// <summary>Marks the visible faces of the cells of a voxel</summary>
    class procedure gld_BuildVoxelbufferFlags(const AVoxelbuffer: voxelbuffer_p; const AVoxelsize: integer); static;
    /// <summary>Clears the colour buffer of a voxel</summary>
    class procedure gld_ClearVoxelBuffer(const AVoxelbuffer: voxelbuffer_p; const AVoxelsize: integer); static;
    /// <summary>Builds the display list of a voxel read as a cube of colours</summary>
    class function gld_ListFromCube(const ACube: IVoxelCube; const AOffset, AScale: float): GLuint; static;
    /// <summary>Builds the display list of a voxel given as quads</summary>
    class function gld_ListFromQuads(const AModel: IVoxelModel; const AOffset, AScale: float): GLuint; static;
    /// <summary>Builds the display list of a KVX voxel</summary>
    class function gld_ListFromKvx(const AModel: IVoxelModel; const AOffset, AScale: float): GLuint; static;
    /// <summary>Loads the display list of a voxel from its file</summary>
    class function gld_LoadVoxelList(const AName: string; const AOffset, AScale: float;
      const ALoader: IVoxelLoader; const ACubes: IVoxelCubeBuilder): GLuint; static;
    /// <summary>Creates the texture of the voxel colours</summary>
    class procedure gld_InitVoxelTexture; static;
  end;

// jval
//==============================================================================
//
// gld_BuildMeshList
// Optimizes the mesh and compiles it into a display list (vx_maxoptimizerpasscount = 0
// is the fast optimizer)
//
//==============================================================================
class function TGlVoxelLocalRoutines.gld_BuildMeshList(const AVmx: TVoxelMeshOptimizer; const AMap: IVoxelMeshVertexMap): GLuint;
var
  LOptimized: TVoxelMeshOptimizeResult;
  LRenderer: IVoxelMeshRenderer;
begin
  TGlVoxelRoutines.vx_maxoptimizerpasscount := TDelphiRoutines.GetIntegerInRange(
    TGlVoxelRoutines.vx_maxoptimizerpasscount, 0, MAX_VX_OPTIMIZE);
  LOptimized := AVmx.Optimize(TGlVoxelRoutines.vx_maxoptimizerpasscount);
  if LOptimized.Kind = vokFast then
  begin
    if LOptimized.OldQuadCount > LOptimized.NewQuadCount then
      TConsolePrinter.Printf('    TVoxelMeshOptimizer.FastOptimize(): Mesh reduced from %d to %d quads.'#13#10, [LOptimized.OldQuadCount, LOptimized.NewQuadCount])
    else
      TConsolePrinter.Printf('    TVoxelMeshOptimizer.FastOptimize(): Can not reduce mesh complexity, size is %d quads.'#13#10, [LOptimized.NewQuadCount]);
  end
  else
  begin
    if LOptimized.OldQuadCount > LOptimized.NewQuadCount then
      TConsolePrinter.Printf('    TVoxelMeshOptimizer.Optimize(): Mesh reduced from %d to %d quads, pass count = %d.'#13#10, [LOptimized.OldQuadCount, LOptimized.NewQuadCount, LOptimized.Passes])
    else
      TConsolePrinter.Printf('    TVoxelMeshOptimizer.Optimize(): Can not reduce mesh complexity, size is %d quads.'#13#10, [LOptimized.NewQuadCount]);
  end;

  result := glGenLists(1);

  glNewList(result, GL_COMPILE);

    LRenderer := TEngineVoxelMeshRenderer.Create;
    AVmx.Render(LRenderer, AMap);

  glEndList;
end;

//
// gld_BuildVoxelbufferFlags
//
//==============================================================================
class procedure TGlVoxelLocalRoutines.gld_BuildVoxelbufferFlags(const AVoxelbuffer: voxelbuffer_p; const AVoxelsize: integer);
var
  LXx, LYy, LZz: integer;
  LVp: voxelitem_p;
begin
  for LXx := 1 to AVoxelsize - 2 do
    for LYy := 1 to AVoxelsize - 2 do
      for LZz := 1 to AVoxelsize - 2 do
      begin
        LVp := @AVoxelbuffer[LXx, LYy, LZz];
        if AVoxelbuffer[LXx - 1, LYy, LZz].color <> 0 then
          LVp.flags := LVp.flags or FLG_SKIPX0;
        if AVoxelbuffer[LXx + 1, LYy, LZz].color <> 0 then
          LVp.flags := LVp.flags or FLG_SKIPX1;
        if AVoxelbuffer[LXx, LYy - 1, LZz].color <> 0 then
          LVp.flags := LVp.flags or FLG_SKIPY0;
        if AVoxelbuffer[LXx, LYy + 1, LZz].color <> 0 then
          LVp.flags := LVp.flags or FLG_SKIPY1;
        if AVoxelbuffer[LXx, LYy, LZz - 1].color <> 0 then
          LVp.flags := LVp.flags or FLG_SKIPZ0;
        if AVoxelbuffer[LXx, LYy, LZz + 1].color <> 0 then
          LVp.flags := LVp.flags or FLG_SKIPZ1;
      end;
end;

//==============================================================================
//
// gld_ClearVoxelBuffer
//
//==============================================================================
class procedure TGlVoxelLocalRoutines.gld_ClearVoxelBuffer(const AVoxelbuffer: voxelbuffer_p; const AVoxelsize: integer);
var
  LXx, LYy, LZz: integer;
begin
  for LXx := 0 to AVoxelsize - 1 do
    for LYy := 0 to AVoxelsize - 1 do
      for LZz := 0 to AVoxelsize - 1 do
      begin
        AVoxelbuffer[LXx, LYy, LZz].color := 0;
        AVoxelbuffer[LXx, LYy, LZz].flags := 0;
      end;
end;

//==============================================================================
//
// gld_ListFromCube
// The list of a DDVOX or VOX model (the loader of IdTech1\Voxel puts it in a cube)
//
//==============================================================================
class function TGlVoxelLocalRoutines.gld_ListFromCube(const ACube: IVoxelCube; const AOffset, AScale: float): GLuint;
var
  LCells: TArray<Cardinal>;
  LVoxelbuffer: voxelbuffer_p;
  LVoxelsize: integer;
  LXx, LYy, LZz: integer;
  LIdx: integer;
  LVp: voxelitem_p;
  LXxx, LYyy, LZzz: float;
  LXxx1, LYyy1, LZzz1: float;
  LC: GLuint;
  LSkip_x0, LSkip_x1: boolean;
  LSkip_y0, LSkip_y1: boolean;
  LSkip_z0, LSkip_z1: boolean;
  LVmx: TVoxelMeshOptimizer;
  LVstep, LVmidx, LVmidy, LVmidz: float;
begin
  LVoxelsize := ACube.Size;
  LCells := ACube.Cells;

  LVoxelbuffer := TGlVoxelsData.vx_membuffer;
  gld_ClearVoxelBuffer(LVoxelbuffer, LVoxelsize);
  LIdx := 0;
  for LXx := 0 to LVoxelsize - 1 do
    for LYy := 0 to LVoxelsize - 1 do
      for LZz := 0 to LVoxelsize - 1 do
      begin
        LVoxelbuffer[LXx, LYy, LZz].color := LCells[LIdx];
        Inc(LIdx);
      end;

  gld_BuildVoxelbufferFlags(LVoxelbuffer, LVoxelsize);

  LVmx := TVoxelMeshOptimizer.Create;

  LVstep := - 1 / MAP_COEFF * AScale;
  LVmidx := LVstep * LVoxelsize / 2;
  LVmidy := LVstep * LVoxelsize + AOffset / MAP_COEFF; // Align down
  LVmidz := LVstep * LVoxelsize / 2;

  for LXx := 0 to LVoxelsize - 1 do
  begin
    LXxx := LXx;
    LXxx1 := LXx + 1;
    for LYy := 0 to LVoxelsize - 1 do
    begin
      LYyy := LYy;
      LYyy1 := LYy + 1;
      for LZz := 0 to LVoxelsize - 1 do
      begin
        LVp := @LVoxelbuffer[LXx, LYy, LZz];
        LC := LVp.color;

        if LC <> 0 then
        begin
          LZzz := LZz;
          LZzz1 := LZz + 1;

          LSkip_x0 := LVp.flags and FLG_SKIPX0 <> 0;
          LSkip_x1 := LVp.flags and FLG_SKIPX1 <> 0;
          LSkip_y0 := LVp.flags and FLG_SKIPY0 <> 0;
          LSkip_y1 := LVp.flags and FLG_SKIPY1 <> 0;
          LSkip_z0 := LVp.flags and FLG_SKIPZ0 <> 0;
          LSkip_z1 := LVp.flags and FLG_SKIPZ1 <> 0;

          if not LSkip_z0 then
          begin
            LVmx.AddQuad(LC,
                        LXxx, LYyy, LZzz,
                        LXxx, LYyy1, LZzz,
                        LXxx1, LYyy1, LZzz,
                        LXxx1, LYyy, LZzz);
          end;

          if not LSkip_y0 then
          begin
            LVmx.AddQuad(LC,
                        LXxx, LYyy, LZzz,
                        LXxx, LYyy, LZzz1,
                        LXxx1, LYyy, LZzz1,
                        LXxx1, LYyy, LZzz);
          end;

          if not LSkip_x0 then
          begin
            LVmx.AddQuad(LC,
                        LXxx, LYyy, LZzz,
                        LXxx, LYyy, LZzz1,
                        LXxx, LYyy1, LZzz1,
                        LXxx, LYyy1, LZzz);
          end;

          if not LSkip_z1 then
          begin
            LVmx.AddQuad(LC,
                        LXxx, LYyy, LZzz1,
                        LXxx, LYyy1, LZzz1,
                        LXxx1, LYyy1, LZzz1,
                        LXxx1, LYyy, LZzz1);
          end;

          if not LSkip_y1 then
          begin
            LVmx.AddQuad(LC,
                        LXxx, LYyy1, LZzz,
                        LXxx, LYyy1, LZzz1,
                        LXxx1, LYyy1, LZzz1,
                        LXxx1, LYyy1, LZzz);
          end;

          if not LSkip_x1 then
          begin
            LVmx.AddQuad(LC,
                        LXxx1, LYyy, LZzz,
                        LXxx1, LYyy1, LZzz,
                        LXxx1, LYyy1, LZzz1,
                        LXxx1, LYyy , LZzz1);
          end;
        end;
      end;
    end;
  end;

  result := gld_BuildMeshList(LVmx, TVoxelMeshDdvoxMap.Create(LVmidx, LVmidy, LVmidz, LVstep));

  LVmx.Free;
end;

//==============================================================================
//
// gld_ListFromQuads
// The list of a DDMESH model: the faces that the file already has
//
//==============================================================================
class function TGlVoxelLocalRoutines.gld_ListFromQuads(const AModel: IVoxelModel; const AOffset, AScale: float): GLuint;
var
  LVoxelsize: integer;
  LStep: float;
  LMidx, LMidy, LMidz: float;
  LQuad: TVoxelQuad;
  LC: Cardinal;
  LI, LJ: integer;
  LR, LG, LB: Cardinal;
  LIdx: Cardinal;
  LX, LY: Cardinal;

  procedure _vertex(const AV: TVoxelQuadVertex);
  begin
    glVertex3f(LMidx - AV.X * LStep, AV.Y * LStep - LMidy, AV.Z * LStep - LMidz);
  end;

begin
  LVoxelsize := AModel.SizeX;
  LStep := - 1 / MAP_COEFF * AScale;
  LMidx := LStep * LVoxelsize / 2;
  LMidy := LStep * LVoxelsize + AOffset / MAP_COEFF; // Align down
  LMidz := LStep * LVoxelsize / 2;

  result := glGenLists(1);

  glNewList(result, GL_COMPILE);

    glBegin(GL_QUADS);

      for LI := 0 to AModel.QuadCount - 1 do
      begin
        LQuad := AModel.Quad(LI);
        LC := LQuad.Color;
        // Get the index to the (procedurally generated) voxeltexture
        LR := (LC shr 16) and $FF;
        LG := (LC shr  8) and $FF;
        LB := (LC       ) and $FF;
        LIdx := (LR div 4) + (LG div 4) * 64 + (LB div 4) * 64 * 64;
        LX := LIdx and 511;
        LY := LIdx shr 9;

        glTexCoord2f(LX / 512 + 1 / 1024, LY / 512 + 1 / 1024);
        for LJ := 0 to 3 do
          _vertex(LQuad.Vertexes[LJ]);
      end;

    glEnd;

  glEndList;
end;

//==============================================================================
//
// gld_ListFromKvx
// The list of a KVX model: the voxels as the file has them, with the pivot of the file
//
//==============================================================================
class function TGlVoxelLocalRoutines.gld_ListFromKvx(const AModel: IVoxelModel; const AOffset, AScale: float): GLuint;
var
  LCells: TArray<Cardinal>;
  LXsiz, LYsiz, LZsiz: integer;
  LXx, LYy, LZz: integer;
  LI: integer;
  LStep: float;
  LMidx, LMidy, LMidz: float;
  LXxx, LYyy, LZzz,
  LXxx1, LYyy1, LZzz1: float;
  LC: GLuint;
  LSkip_x0, LSkip_x1: boolean;
  LSkip_y0, LSkip_y1: boolean;
  LSkip_z0, LSkip_z1: boolean;
  LOld_skip_x0, LOld_skip_x1: boolean;
  LOld_skip_y0, LOld_skip_y1: boolean;
  LOld_skip_z0, LOld_skip_z1: boolean;
  LSkip: integer;
  LVmx: TVoxelMeshOptimizer;

  function _solid(const AAx, AAy, AAz: integer): boolean;
  begin
    result := LCells[(AAx * LYsiz + AAy) * LZsiz + AAz] <> 0;
  end;

  function _color(const AAx, AAy, AAz: integer): Cardinal;
  begin
    result := LCells[(AAx * LYsiz + AAy) * LZsiz + AAz];
  end;

begin
  LCells := AModel.Cells;
  LXsiz := AModel.SizeX;
  LYsiz := AModel.SizeY;
  LZsiz := AModel.SizeZ;

  LStep := - 1 / MAP_COEFF * AScale;
  LMidx := LStep * AModel.PivotX / 256;
  LMidy := LStep * AModel.PivotY / 256;
  LMidz := LStep * AModel.PivotZ / 256;

  LSkip := 0;

  LVmx := TVoxelMeshOptimizer.Create;

  for LXx := 0 to LXsiz - 1 do
  begin
    LXxx := LMidx - LXx * LStep;
    LXxx1 := LMidx - (1 + LXx) * LStep;
    for LYy := 0 to LYsiz - 1 do
    begin
      LOld_skip_x0 := true;
      LOld_skip_x1 := true;
      LOld_skip_y0 := true;
      LOld_skip_y1 := true;
      LOld_skip_z0 := true;
      LOld_skip_z1 := true;
      LYyy := LYy * LStep - LMidy;
      LYyy1 := (1 + LYy) * LStep - LMidy;
      for LZz := 0 to LZsiz - 1 do
      begin
        if LSkip > 0 then
        begin
          dec(LSkip);
          Continue;
        end;
        LSkip := 0;

        if _solid(LXx, LYy, LZz) then
        begin
          for LI := LZz to LZsiz - 1 do
          begin
            LSkip_x0 := (LXx > 0) and _solid(LXx - 1, LYy, LI);
            LSkip_x1 := (LXx < LXsiz - 1) and _solid(LXx + 1, LYy, LI);
            LSkip_y0 := (LYy > 0) and _solid(LXx, LYy - 1, LI);
            LSkip_y1 := (LYy < LYsiz - 1) and _solid(LXx, LYy + 1, LI);
            LSkip_z0 := (LI > 0) and _solid(LXx, LYy, LI - 1);
            LSkip_z1 := (LI < LZsiz - 1) and _solid(LXx, LYy, LI + 1);

            if (LOld_skip_x0 = LSkip_x0) and
               (LOld_skip_x1 = LSkip_x1) and
               (LOld_skip_y0 = LSkip_y0) and
               (LOld_skip_y1 = LSkip_y1) and
               (LOld_skip_z0 = LSkip_z0) and
               (LOld_skip_z1 = LSkip_z1) and
               (_color(LXx, LYy, LI) = _color(LXx, LYy, LZz)) then
              Inc(LSkip)
            else
              break;
          end;

          LSkip_x0 := (LXx > 0) and _solid(LXx - 1, LYy, LZz);
          LSkip_x1 := (LXx < LXsiz - 1) and _solid(LXx + 1, LYy, LZz);
          LSkip_y0 := (LYy > 0) and _solid(LXx, LYy - 1, LZz);
          LSkip_y1 := (LYy < LYsiz - 1) and _solid(LXx, LYy + 1, LZz);
          LSkip_z0 := (LZz > 0) and _solid(LXx, LYy, LZz - 1);
          LSkip_z1 := (LZz < LZsiz - 1) and _solid(LXx, LYy, LZz + 1);

          LZzz := LZz * LStep - LMidz;
          if LSkip > 0 then
            dec(LSkip);
          LZzz1 := (1 + LSkip + LZz) * LStep - LMidz;

          LOld_skip_x0 := LSkip_x0;
          LOld_skip_x1 := LSkip_x1;
          LOld_skip_y0 := LSkip_y0;
          LOld_skip_y1 := LSkip_y1;
          LOld_skip_z0 := LSkip_z0;
          LOld_skip_z1 := LSkip_z1;

          LC := _color(LXx, LYy, LZz);

          if not LSkip_z0 then
          begin
            LVmx.AddQuad(LC,
                        LXxx, LYyy, LZzz,
                        LXxx, LYyy1, LZzz,
                        LXxx1, LYyy1, LZzz,
                        LXxx1, LYyy, LZzz);
          end;

          if not LSkip_y0 then
          begin
            LVmx.AddQuad(LC,
                        LXxx, LYyy, LZzz,
                        LXxx, LYyy, LZzz1,
                        LXxx1, LYyy, LZzz1,
                        LXxx1, LYyy, LZzz);
          end;

          if not LSkip_x0 then
          begin
            LVmx.AddQuad(LC,
                        LXxx, LYyy, LZzz,
                        LXxx, LYyy, LZzz1,
                        LXxx, LYyy1, LZzz1,
                        LXxx, LYyy1, LZzz);
          end;

          if not LSkip_z1 then
          begin
            LVmx.AddQuad(LC,
                        LXxx, LYyy, LZzz1,
                        LXxx, LYyy1, LZzz1,
                        LXxx1, LYyy1, LZzz1,
                        LXxx1, LYyy, LZzz1);
          end;

          if not LSkip_y1 then
          begin
            LVmx.AddQuad(LC,
                        LXxx, LYyy1, LZzz,
                        LXxx, LYyy1, LZzz1,
                        LXxx1, LYyy1, LZzz1,
                        LXxx1, LYyy1, LZzz);
          end;

          if not LSkip_x1 then
          begin
            LVmx.AddQuad(LC,
                        LXxx1, LYyy, LZzz,
                        LXxx1, LYyy1, LZzz,
                        LXxx1, LYyy1, LZzz1,
                        LXxx1, LYyy , LZzz1);
          end;
        end;

      end;
    end;
  end;

  result := gld_BuildMeshList(LVmx, TVoxelMeshKvxMap.Create);

  LVmx.Free;
end;

//==============================================================================
//
// gld_LoadVoxelList
// The file is read by the loader of IdTech1\Voxel; each format makes its list
//
//==============================================================================
class function TGlVoxelLocalRoutines.gld_LoadVoxelList(const AName: string; const AOffset, AScale: float;
  const ALoader: IVoxelLoader; const ACubes: IVoxelCubeBuilder): GLuint;
var
  LModel: IVoxelModel;
begin
  result := GL_BAD_LIST;
  LModel := ALoader.Load(AName);
  if not Assigned(LModel) then
    Exit;

  case LModel.Format of
    vfDdmesh: result := gld_ListFromQuads(LModel, AOffset, AScale);
    vfKvx: result := gld_ListFromKvx(LModel, AOffset, AScale);
  else
    result := gld_ListFromCube(ACubes.Build(LModel, cfRenderer), AOffset, AScale);
  end;
end;

//==============================================================================
//
// TGlVoxelModel.Create
//
//==============================================================================
constructor TGlVoxelModel.Create(const AName: string; const AOffset, AScale: float;
  const ALoader: IVoxelLoader; const ACubes: IVoxelCubeBuilder);
var
  LExt: string;
begin
  TConsolePrinter.Printf('  Found external voxel %s'#13#10, [AName]);

  LExt := TDelphiRoutines.strupper(TDelphiRoutines.fext(AName));

  if ALoader.IsSupported(AName) then
  begin
    FNumFrames := 1;
    FPrecalc := TDelphiRoutines.mallocz(FNumFrames * SizeOf(GLuint));
    FPrecalc[0] := TGlVoxelLocalRoutines.gld_LoadVoxelList(AName, AOffset, AScale, ALoader, ACubes);
  end
  else
    I_Error('TVoxelModel.Create(): Can not identify voxel type "%s"', [AName]);
end;

//==============================================================================
//
// TGlVoxelModel.Destroy
//
//==============================================================================
destructor TGlVoxelModel.Destroy;
var
  LI: integer;
begin
  for LI := 0 to FNumFrames - 1 do
    if FPrecalc[LI] <> GL_BAD_LIST then
      glDeleteLists(FPrecalc[LI], 1);
end;

//==============================================================================
//
// TGlVoxelModel.Draw
//
//==============================================================================
procedure TGlVoxelModel.Draw(const AFrm: Integer; const ARot: angle_t);
begin
  glBindTexture(GL_TEXTURE_2D, TGlVoxelsData.voxeltexture);
  if ARot = 0 then
    glCallList(FPrecalc[AFrm])
  else
  begin
    glMatrixMode(GL_MODELVIEW);
    glPushMatrix;
    glRotatef(ARot / (ANGLE_MAX / 360.0), 0.0, 1.0, 0.0);
    glCallList(FPrecalc[AFrm]);
    glPopMatrix;
  end;
end;

//==============================================================================
// gld_InitVoxelTexture
//
// JVAL
//  Create the palette texture, 512x512
//
//==============================================================================
class procedure TGlVoxelLocalRoutines.gld_InitVoxelTexture;
var
  LBuffer: PLongWordArray;
  LR, LG, LB: integer;
  LDest: PLongWord;
begin
  LBuffer := TDelphiRoutines.malloc(512 * 512 * SizeOf(Cardinal));
  LDest := @LBuffer[0];
  for LR := 0 to 63 do
    for LG := 0 to 63 do
      for LB := 0 to 63 do
      begin
        LDest^ := 255 shl 24 + (LR * 4 + 2) shl 16 + (LG * 4 + 2) shl 8 + (LB * 4 + 2);
        inc(LDest);
      end;

  glGenTextures(1, @TGlVoxelsData.voxeltexture);
  glBindTexture(GL_TEXTURE_2D, TGlVoxelsData.voxeltexture);

  glTexImage2D(GL_TEXTURE_2D, 0, TGlDefsState.gl_tex_format,
               512, 512,
               0, GL_RGBA, GL_UNSIGNED_BYTE, LBuffer);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);

  TDelphiRoutines.memfree(pointer(LBuffer), 512 * 512 * SizeOf(Cardinal));
end;

//==============================================================================
//
// gld_InitVoxels
//
//==============================================================================
class procedure TGlVoxelRoutines.gld_InitVoxels;
var
  LSize: integer;
begin
  LSize := SizeOf(voxelbuffer_t);

  TGlVoxelLocalRoutines.gld_InitVoxelTexture;
  TGlVoxelsData.vx_membuffer := TDelphiRoutines.malloc(LSize);
  TVoxelRoutines.VX_InitVoxels;
  TDelphiRoutines.memfree(TGlVoxelsData.vx_membuffer, LSize);
end;

//==============================================================================
//
// gld_VoxelsDone
//
//==============================================================================
class procedure TGlVoxelRoutines.gld_VoxelsDone;
begin
  TVoxelRoutines.VX_VoxelsDone;
  glDeleteTextures(1, @TGlVoxelsData.voxeltexture);
end;

end.
