{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the texture space of a gui surface        }
{                                                                              }
{  Port of R_SurfaceToTextureAxis and of the matrix of R_RenderGuiSurf         }
{  (tr_guisurf.cpp) of the Doom 3 GPL Source Code. Copyright (C) 1999-2011 id  }
{  Software LLC, a ZeniMax Media company.                                      }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.GuiSurfaceAxis;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Models.Static.Types, DelphiDoom.D3Render.Types;

type
  /// <summary>The three axes of R_SurfaceToTextureAxis: world S, world T and the normal of the surface</summary>
  TD3GuiTextureAxis = array[0..2] of TIdVec3;

  /// <summary>The texture space of the surface a gui is drawn on (static methods)</summary>
  TD3GuiSurfaceAxis = class sealed
  public
    /// <summary>
    ///   R_SurfaceToTextureAxis: two axes such that a point dotted against them gives 0.0 to 1.0 in S and T inside the
    ///   gui surface, from the first triangle; the origin is the first vertex moved to the floor of the middle of the
    ///   bounds of the texture coordinates. A first triangle with no area in texture space gives zero axes and leaves
    ///   the origin as it was given (the original leaves the uninitialized origin of R_RenderGuiSurf); with no
    ///   indexes nothing changes. Raises ED3RenderException when an index of the first triangle is out of the vertexes
    /// </summary>
    class procedure SurfaceToTextureAxis(const AVerts: array of TStaticDrawVert; const AIndexes: array of Integer;
      var AOrigin: TIdVec3; out AAxis: TD3GuiTextureAxis); static;
    /// <summary>
    ///   The guiModelMatrix of R_RenderGuiSurf (the S axis over 640, the T axis over 480, the normal, the origin) times
    ///   the model matrix of the surface (myGlMultMatrix): the space the gui model is emitted in
    /// </summary>
    class function GuiModelMatrix(const AOrigin: TIdVec3; const AAxis: TD3GuiTextureAxis;
      const ASurfaceModelMatrix: TD3Matrix4): TD3Matrix4; static;
  end;

implementation

uses
  DelphiDoom.Geometry.Plane, DelphiDoom.D3Render.MatrixProduct, DelphiDoom.D3Render.GuiModel.Types;

const
  SBadGuiIndex = 'The first triangle of a gui surface has the index %d out of %d vertexes';
  BOUNDS_START = 999999;

{ TD3GuiSurfaceAxis }

class procedure TD3GuiSurfaceAxis.SurfaceToTextureAxis(const AVerts: array of TStaticDrawVert;
  const AIndexes: array of Integer; var AOrigin: TIdVec3; out AAxis: TD3GuiTextureAxis);
var
  LBounds: array[0..1, 0..1] of Single;
  LBoundsOrg: array[0..1] of Single;
  LD0, LD1: array[0..4] of Single;
  LA, LB, LC: TStaticDrawVert;
  LIndex, LAxis: Integer;
  LValue, LArea, LInverse, LLeft, LRight, LScale: Single;
  LPlane: TGeoPlane;
  LPointA, LPointB, LPointC: TIdVec3;
begin
  AAxis[0] := TIdVec3.Create(0, 0, 0);
  AAxis[1] := TIdVec3.Create(0, 0, 0);
  AAxis[2] := TIdVec3.Create(0, 0, 0);
  if Length(AIndexes) < 3 then
    Exit;
  for LIndex := 0 to 2 do
    if (AIndexes[LIndex] < 0) or (AIndexes[LIndex] >= Length(AVerts)) then
      raise ED3RenderException.CreateFmt(SBadGuiIndex, [AIndexes[LIndex], Length(AVerts)]);

  // find the bounds of the texture
  LBounds[0][0] := BOUNDS_START;
  LBounds[0][1] := BOUNDS_START;
  LBounds[1][0] := -BOUNDS_START;
  LBounds[1][1] := -BOUNDS_START;
  for LIndex := 0 to High(AVerts) do
    for LAxis := 0 to 1 do
    begin
      LValue := AVerts[LIndex].St[LAxis];
      if LValue < LBounds[0][LAxis] then
        LBounds[0][LAxis] := LValue;
      if LValue > LBounds[1][LAxis] then
        LBounds[1][LAxis] := LValue;
    end;

  // use the floor of the midpoint as the origin of the surface, which will prevent a slight misalignment from
  // throwing it an entire cycle off: the sum is a float, the half and the floor are doubles
  for LAxis := 0 to 1 do
  begin
    LValue := LBounds[0][LAxis] + LBounds[1][LAxis];
    LBoundsOrg[LAxis] := Int(Double(LValue) * 0.5);
    if LBoundsOrg[LAxis] > Double(LValue) * 0.5 then
      LBoundsOrg[LAxis] := LBoundsOrg[LAxis] - 1;
  end;

  // determine the world S and T vectors from the first drawSurf triangle
  LA := AVerts[AIndexes[0]];
  LB := AVerts[AIndexes[1]];
  LC := AVerts[AIndexes[2]];
  LD0[0] := LB.Xyz.X - LA.Xyz.X;
  LD0[1] := LB.Xyz.Y - LA.Xyz.Y;
  LD0[2] := LB.Xyz.Z - LA.Xyz.Z;
  LD0[3] := LB.St.X - LA.St.X;
  LD0[4] := LB.St.Y - LA.St.Y;
  LD1[0] := LC.Xyz.X - LA.Xyz.X;
  LD1[1] := LC.Xyz.Y - LA.Xyz.Y;
  LD1[2] := LC.Xyz.Z - LA.Xyz.Z;
  LD1[3] := LC.St.X - LA.St.X;
  LD1[4] := LC.St.Y - LA.St.Y;

  LLeft := LD0[3] * LD1[4];
  LRight := LD0[4] * LD1[3];
  LArea := LLeft - LRight;
  if LArea = 0 then
    Exit; // degenerate
  LInverse := 1.0 / Double(LArea);

  for LAxis := 0 to 2 do
  begin
    LLeft := LD0[LAxis] * LD1[4];
    LRight := LD0[4] * LD1[LAxis];
    LValue := LLeft - LRight;
    AAxis[0][LAxis] := LValue * LInverse;
    LLeft := LD0[3] * LD1[LAxis];
    LRight := LD0[LAxis] * LD1[3];
    LValue := LLeft - LRight;
    AAxis[1][LAxis] := LValue * LInverse;
  end;

  LPointA := TIdVec3.Create(LA.Xyz.X, LA.Xyz.Y, LA.Xyz.Z);
  LPointB := TIdVec3.Create(LB.Xyz.X, LB.Xyz.Y, LB.Xyz.Z);
  LPointC := TIdVec3.Create(LC.Xyz.X, LC.Xyz.Y, LC.Xyz.Z);
  LPlane.FromPoints(LPointA, LPointB, LPointC);
  AAxis[2] := TIdVec3.Create(LPlane.A, LPlane.B, LPlane.C);

  // take point 0 and project the vectors to the texture origin
  LScale := LBoundsOrg[0] - LA.St.X;
  for LAxis := 0 to 2 do
  begin
    LValue := AAxis[0][LAxis] * LScale;
    AOrigin[LAxis] := LPointA[LAxis] + LValue;
  end;
  LScale := LBoundsOrg[1] - LA.St.Y;
  for LAxis := 0 to 2 do
  begin
    LValue := AAxis[1][LAxis] * LScale;
    AOrigin[LAxis] := AOrigin[LAxis] + LValue;
  end;
end;

class function TD3GuiSurfaceAxis.GuiModelMatrix(const AOrigin: TIdVec3; const AAxis: TD3GuiTextureAxis;
  const ASurfaceModelMatrix: TD3Matrix4): TD3Matrix4;
var
  LGuiMatrix: TD3Matrix4;
  LAxis: Integer;
begin
  // the divisions are doubles, rounded once to a float
  for LAxis := 0 to 2 do
  begin
    LGuiMatrix[LAxis] := Double(AAxis[0][LAxis]) / D3_GUI_SCREEN_WIDTH;
    LGuiMatrix[4 + LAxis] := Double(AAxis[1][LAxis]) / D3_GUI_SCREEN_HEIGHT;
    LGuiMatrix[8 + LAxis] := AAxis[2][LAxis];
    LGuiMatrix[12 + LAxis] := AOrigin[LAxis];
  end;
  LGuiMatrix[3] := 0;
  LGuiMatrix[7] := 0;
  LGuiMatrix[11] := 0;
  LGuiMatrix[15] := 1;
  Result := TD3MatrixProduct.Multiply(LGuiMatrix, ASurfaceModelMatrix);
end;

end.
