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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit gl_sky;

{$I Doom32.inc}

interface

uses
  r_sky;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface
  /// </summary>
  TGlSkyRoutines = class sealed
  public
    /// <summary>Builds the display list of the sky dome</summary>
    class procedure gld_CalculateSky(const ASize : Double); static;
    /// <summary>Draws the sky dome</summary>
    class procedure gld_DrawSky(const AUp, ADown: boolean); static;
    /// <summary>Releases the display list of the sky</summary>
    class procedure gld_SkyDone; static;
  end;


implementation

uses
  d_delphi,
  dglOpenGL,
  gl_tex,
  gl_defs;

const
  COMPLEXITY = 64;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TGlSkyData = class sealed
  public
    class var
      fSkyListUpper: GLuint;
      fSkyListLower: GLuint;
  end;

//==============================================================================
//
// gld_CalculateSky
//
//==============================================================================
class procedure TGlSkyRoutines.gld_CalculateSky(const ASize : Double);
{$IFDEF STRIFE}
    (*
    --------------------------
    |\                     / |
    |  \                 /   |
    |    \             /     |
    |      \ _______ /       |
    |       |       |        |
    |       |       |        |
    |       |       |        |
    |       |_______|        |
    |      /         \       |
    |    /             \     |
    |  /                 \   |
    |/                     \ |
    --------------------------
    *)

const
  DUX = 0.5;
  DUY = 1.0;
begin
  TGlSkyData.fSkyListUpper := glGenLists(1);

  glNewList(TGlSkyData.fSkyListUpper, GL_COMPILE);

    glColor4fv(@gl_whitecolor);

    glBegin(GL_QUADS);

    glTexCoord2f(0.0 * DUX, 0.0 * DUY);
    glVertex3f(-ASize, 0.0, -ASize);
    glTexCoord2f(0.6666 * DUX, 0.6666 * DUY);
    glVertex3f(-ASize / 3, ASize / 8, -ASize / 3);
    glTexCoord2f(1.3333 * DUX, 0.6666 * DUY);
    glVertex3f(ASize / 3, ASize / 8, -ASize / 3);
    glTexCoord2f(2.0 * DUX, 0.0 * DUY);
    glVertex3f(ASize, 0, -ASize);

    glTexCoord2f(0.0 * DUX, 0.0 * DUY);
    glVertex3f(-ASize, 0.0, -ASize);
    glTexCoord2f(0.6666 * DUX, 0.6666 * DUY);
    glVertex3f(-ASize / 3, ASize / 8, -ASize / 3);
    glTexCoord2f(0.6666 * DUX, 1.3333 * DUY);
    glVertex3f(-ASize / 3, ASize / 8, ASize / 3);
    glTexCoord2f(0.0 * DUX, 2.0 * DUY);
    glVertex3f(-ASize, 0, ASize);

    glTexCoord2f(0.6666 * DUX, 1.3333 * DUY);
    glVertex3f(-ASize / 3, ASize / 8, ASize / 3);
    glTexCoord2f(0.0 * DUX, 2.0 * DUY);
    glVertex3f(-ASize, 0, ASize);
    glTexCoord2f(2.0 * DUX, 2.0 * DUY);
    glVertex3f(ASize, 0, ASize);
    glTexCoord2f(1.3333 * DUX, 1.3333 * DUY);
    glVertex3f(ASize / 3, ASize / 8, ASize / 3);

    glTexCoord2f(2.0 * DUX, 2.0 * DUY);
    glVertex3f(ASize, 0, ASize);
    glTexCoord2f(1.3333 * DUX, 1.3333 * DUY);
    glVertex3f(ASize / 3, ASize / 8, ASize / 3);
    glTexCoord2f(1.3333 * DUX, 0.6666 * DUY);
    glVertex3f(ASize / 3, ASize / 8, -ASize / 3);
    glTexCoord2f(2.0 * DUX, 0.0 * DUY);
    glVertex3f(ASize, 0, -ASize);

    glTexCoord2f(1.3333 * DUX, 1.3333 * DUY);
    glVertex3f(ASize / 3, ASize / 8, ASize / 3);
    glTexCoord2f(1.3333 * DUX, 0.6666 * DUY);
    glVertex3f(ASize / 3, ASize / 8, -ASize / 3);
    glTexCoord2f(0.6666 * DUX, 0.6666 * DUY);
    glVertex3f(-ASize / 3, ASize / 8, -ASize / 3);
    glTexCoord2f(0.6666 * DUX, 1.3333 * DUY);
    glVertex3f(-ASize / 3, ASize / 8, ASize / 3);

    glEnd;

  glEndList;

  TGlSkyData.fSkyListLower := glGenLists(1);

  glNewList(TGlSkyData.fSkyListLower, GL_COMPILE);

    glColor4fv(@gl_whitecolor);

    glBegin(GL_QUADS);

    glTexCoord2f(0.0 * DUX, 0.0 * DUY);
    glVertex3f(-ASize, 0.0, -ASize);
    glTexCoord2f(0.6666 * DUX, 0.6666 * DUY);
    glVertex3f(-ASize / 3, -ASize / 8, -ASize / 3);
    glTexCoord2f(1.3333 * DUX, 0.6666 * DUY);
    glVertex3f(ASize / 3, -ASize / 8, -ASize / 3);
    glTexCoord2f(2.0 * DUX, 0.0 * DUY);
    glVertex3f(ASize, 0, -ASize);

    glTexCoord2f(0.0 * DUX, 0.0 * DUY);
    glVertex3f(-ASize, 0.0, -ASize);
    glTexCoord2f(0.6666 * DUX, 0.6666 * DUY);
    glVertex3f(-ASize / 3, -ASize / 8, -ASize / 3);
    glTexCoord2f(0.6666 * DUX, 1.3333 * DUY);
    glVertex3f(-ASize / 3, -ASize / 8, ASize / 3);
    glTexCoord2f(0.0 * DUX, 2.0 * DUY);
    glVertex3f(-ASize, 0, ASize);

    glTexCoord2f(0.6666 * DUX, 1.3333 * DUY);
    glVertex3f(-ASize / 3, -ASize / 8, ASize / 3);
    glTexCoord2f(0.0 * DUX, 2.0 * DUY);
    glVertex3f(-ASize, 0, ASize);
    glTexCoord2f(2.0 * DUX, 2.0 * DUY);
    glVertex3f(ASize, 0, ASize);
    glTexCoord2f(1.3333 * DUX, 1.3333 * DUY);
    glVertex3f(ASize / 3, -ASize / 8, ASize / 3);

    glTexCoord2f(2.0 * DUX, 2.0 * DUY);
    glVertex3f(ASize, 0, ASize);
    glTexCoord2f(1.3333 * DUX, 1.3333 * DUY);
    glVertex3f(ASize / 3, -ASize / 8, ASize / 3);
    glTexCoord2f(1.3333 * DUX, 0.6666 * DUY);
    glVertex3f(ASize / 3, -ASize / 8, -ASize / 3);
    glTexCoord2f(2.0 * DUX, 0.0 * DUY);
    glVertex3f(ASize, 0, -ASize);

    glTexCoord2f(1.3333 * DUX, 1.3333 * DUY);
    glVertex3f(ASize / 3, -ASize / 8, ASize / 3);
    glTexCoord2f(1.3333 * DUX, 0.6666 * DUY);
    glVertex3f(ASize / 3, -ASize / 8, -ASize / 3);
    glTexCoord2f(0.6666 * DUX, 0.6666 * DUY);
    glVertex3f(-ASize / 3, -ASize / 8, -ASize / 3);
    glTexCoord2f(0.6666 * DUX, 1.3333 * DUY);
    glVertex3f(-ASize / 3, -ASize / 8, ASize / 3);

    glEnd;

  glEndList;

end;
{$ELSE}
var
  LIRotationStep: double;
  LIRotationZ, LIRotationY: double;
  LIStartPoint, LITemp: TGLVectorf3;
  LII, LIJ, LIX, LIY: Integer;
  LIUStep: Double;
  LIMatrix: TGLMatrixf4;
  LIVertices: array[0..(COMPLEXITY div 4 + 1) * (COMPLEXITY + 1) - 1] of TGLVectorf3;
  LIUVCoords: array[0..(COMPLEXITY div 4 + 1) * (COMPLEXITY + 1) - 1] of TGLVectorf2;
  LIpos: integer;
begin
  LIRotationStep := 2 * __glPi / COMPLEXITY;
  LIStartPoint[0] := ASize;
  LIStartPoint[1] := 0.0;
  LIStartPoint[2] := 0.0;

  LIUStep := - 4 / (COMPLEXITY);
  LIRotationZ := 0;
  LIpos := 0;
  for LII := (COMPLEXITY div 4) downto 0 do
  begin
    LIRotationY := 0;
    for LIJ := 0 to COMPLEXITY do
    begin
      ZeroMemory(@LIMatrix, SizeOf(LIMatrix));
      LIMatrix[0, 0] := cos(LIRotationY);
      LIMatrix[0, 2] := sin(LIRotationY);
      LIMatrix[1, 1] := 1.0;
      LIMatrix[2, 0] := -sin(LIRotationY);
      LIMatrix[2, 2] := cos(LIRotationY);
      LIMatrix[3, 3] := 1.0;

      LITemp[0] := LIStartPoint[0] * LIMatrix[0, 0] + LIStartPoint[1] * LIMatrix[1, 0] + LIStartPoint[2] * LIMatrix[2, 0] + LIMatrix[3, 0];
      LITemp[1] := LIStartPoint[0] * LIMatrix[0, 1] + LIStartPoint[1] * LIMatrix[1, 1] + LIStartPoint[2] * LIMatrix[2, 1] + LIMatrix[3, 1];
      LITemp[2] := LIStartPoint[0] * LIMatrix[0, 2] + LIStartPoint[1] * LIMatrix[1, 2] + LIStartPoint[2] * LIMatrix[2, 2] + LIMatrix[3, 2];

      LIVertices[LIpos] := LITemp;

      LIUVCoords[LIpos][0] := LIJ * LIUStep;
      LIUVCoords[LIpos][1] := -(LITemp[1] / ASize * 1.2 + 0.01);
      if LIUVCoords[LIpos][1] < -1.0 then
        LIUVCoords[LIpos][1] := - 2 - LIUVCoords[LIpos][1];
      inc(LIpos);
      LIRotationY := LIRotationY + LIRotationStep;
    end;
    LIStartPoint[0] := ASize;
    LIStartPoint[1] := 0.0;
    LIStartPoint[2] := 0.0;
    LIRotationZ := LIRotationZ - LIRotationStep;
    ZeroMemory(@LIMatrix, SizeOf(LIMatrix));
    LIMatrix[0, 0] := cos(LIRotationZ);
    LIMatrix[1, 0] := sin(LIRotationZ);
    LIMatrix[0, 1] := -sin(LIRotationZ);
    LIMatrix[1, 1] := cos(LIRotationZ);
    LITemp[0] := LIStartPoint[0] * LIMatrix[0, 0] + LIStartPoint[1] * LIMatrix[1, 0] + LIStartPoint[2] * LIMatrix[2, 0] + LIMatrix[3, 0];
    LITemp[1] := LIStartPoint[0] * LIMatrix[0, 1] + LIStartPoint[1] * LIMatrix[1, 1] + LIStartPoint[2] * LIMatrix[2, 1] + LIMatrix[3, 1];
    LITemp[2] := LIStartPoint[0] * LIMatrix[0, 2] + LIStartPoint[1] * LIMatrix[1, 2] + LIStartPoint[2] * LIMatrix[2, 2] + LIMatrix[3, 2];
    LIStartPoint := LITemp;
  end;

  TGlSkyData.fSkyListUpper := glGenLists(1);

  glNewList(TGlSkyData.fSkyListUpper, GL_COMPILE);

  glColor4fv(@gl_whitecolor);
  for LII := 0 to (COMPLEXITY div 4) - 1 do
  begin
    glBegin(GL_TRIANGLE_STRIP);
    for LIJ := 0 to COMPLEXITY do
    begin
      LIX := LIJ + (LII * (COMPLEXITY + 1));
      LIY := LIJ + ((LII + 1) * (COMPLEXITY + 1));

      if LIVertices[LIY][1] > ASize / 1.8 then
        glColor4f(1 - (LIVertices[LIY][1] - ASize / 1.6)/ LIVertices[LIY][1] * 4.8,
                  1 - (LIVertices[LIY][1] - ASize / 1.6)/ LIVertices[LIY][1] * 4.8,
                  1 - (LIVertices[LIY][1] - ASize / 1.6)/ LIVertices[LIY][1] * 4.8, 1.0);
      glTexCoord2fv(@LIUVCoords[LIY]);
      glVertex3fv(@LIVertices[LIY]);

      if LIVertices[LIX][1] > ASize / 1.8 then
        glColor4f(1 - (LIVertices[LIX][1] - ASize / 1.6)/ LIVertices[LIX][1] * 4.8,
                  1 - (LIVertices[LIX][1] - ASize / 1.6)/ LIVertices[LIX][1] * 4.8,
                  1 - (LIVertices[LIX][1] - ASize / 1.6)/ LIVertices[LIX][1] * 4.8, 1.0);
      glTexCoord2fv(@LIUVCoords[LIX]);
      glVertex3fv(@LIVertices[LIX]);
    end;
    glEnd;
  end;

  glEndList;

  for LII := 0 to (COMPLEXITY div 4 + 1) * (COMPLEXITY + 1) - 1 do
    LIVertices[LII][1] := 1.0 -LIVertices[LII][1];

  TGlSkyData.fSkyListLower := glGenLists(1);

  glNewList(TGlSkyData.fSkyListLower, GL_COMPILE);

  glColor4fv(@gl_whitecolor);
  for LII := 0 to (COMPLEXITY div 4) - 1 do
  begin
    glBegin(GL_TRIANGLE_STRIP);
    for LIJ := 0 to COMPLEXITY do
    begin
      LIX := LIJ + (LII * (COMPLEXITY + 1));
      LIY := LIJ + ((LII + 1) * (COMPLEXITY + 1));

      if LIVertices[LIY][1] < -ASize / 1.8 then
        glColor4f(1 + (-LIVertices[LIY][1] - ASize / 1.6)/ LIVertices[LIY][1] * 4.8,
                  1 + (-LIVertices[LIY][1] - ASize / 1.6)/ LIVertices[LIY][1] * 4.8,
                  1 + (-LIVertices[LIY][1] - ASize / 1.6)/ LIVertices[LIY][1] * 4.8, 1.0);
      glTexCoord2fv(@LIUVCoords[LIY]);
      glVertex3fv(@LIVertices[LIY]);

      if LIVertices[LIX][1] < -ASize / 1.8 then
        glColor4f(1 + (-LIVertices[LIX][1] - ASize / 1.6)/ LIVertices[LIX][1] * 4.8,
                  1 + (-LIVertices[LIX][1] - ASize / 1.6)/ LIVertices[LIX][1] * 4.8,
                  1 + (-LIVertices[LIX][1] - ASize / 1.6)/ LIVertices[LIX][1] * 4.8, 1.0);
      glTexCoord2fv(@LIUVCoords[LIX]);
      glVertex3fv(@LIVertices[LIX]);
    end;
    glEnd;
  end;

  glEndList;

end;
{$ENDIF}

//==============================================================================
//
// gld_DrawSky
//
//==============================================================================
class procedure TGlSkyRoutines.gld_DrawSky(const AUp, ADown: boolean);
var
  LStex: PGLTexture;
begin
  TGlTextureRoutines.gld_ResetLastTexture;
  LStex := TGlTextureRoutines.gld_RegisterTexture(TRendererSky.skytexture, false);
  TGlTextureRoutines.gld_BindTexture(LStex);
  if AUp then
    glCallList(TGlSkyData.fSkyListUpper);
  if ADown then
    glCallList(TGlSkyData.fSkyListLower);
end;

//==============================================================================
//
// gld_SkyDone
//
//==============================================================================
class procedure TGlSkyRoutines.gld_SkyDone;
begin
  glDeleteLists(TGlSkyData.fSkyListLower, 1);
  glDeleteLists(TGlSkyData.fSkyListUpper, 1);
end;

end.

