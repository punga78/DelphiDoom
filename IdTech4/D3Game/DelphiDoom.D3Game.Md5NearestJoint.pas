{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the joint of a triangle of an MD5 mesh    }
{                                                                              }
{  Port of Doom 3 (id Software): renderer\Model_md5.cpp (idMD5Mesh::          }
{  NearestJoint, idRenderModelMD5::NearestJoint).                              }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Md5NearestJoint;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Models.Md5.Intf;

type
  /// <summary>
  ///   idMD5Mesh::NearestJoint: the joint with the largest weight on the first vertex of a triangle that is not a
  ///   duplicate of the mirror seam (0 if all three are)
  ///   <para>The defect of the original is kept: the scan of the weights stops at the last weight of the vertex
  ///   without looking at it, so the last weight of a vertex with more than one never wins.</para>
  /// </summary>
  TD3Md5NearestJoint = class sealed
  public
    /// <summary>idMD5Mesh::NearestJoint( a, b, c )</summary>
    class function OfTriangle(const AMesh: IMd5Mesh; const A, B, C: Integer): Integer; static;
    /// <summary>
    ///   The mesh of the surface of that index of the model made by idRenderModelMD5::InstantiateDynamicModel, whose
    ///   surfaces are the meshes that are drawn, in their order: the n-th surface is the n-th mesh with the name of its
    ///   material among those left after the previous ones. nil if there is none
    /// </summary>
    class function MeshOfSurface(const AModel: IMd5Model; const ASurfaceNames: TArray<AnsiString>;
      const ASurface: Integer): IMd5Mesh; static;
  end;

implementation

class function TD3Md5NearestJoint.OfTriangle(const AMesh: IMd5Mesh; const A, B, C: Integer): Integer;
var
  LVertex, LWeightVertex, LWeight, LCount: Integer;
  LBestWeight: Single;
begin
  LCount := AMesh.NumVerts;
  // duplicated vertices might not have weights
  if (A >= 0) and (A < LCount) then
    LVertex := A
  else if (B >= 0) and (B < LCount) then
    LVertex := B
  else if (C >= 0) and (C < LCount) then
    LVertex := C
  else
    // all vertices are duplicates which shouldn't happen
    Exit(0);

  // find the first weight for this vertex
  LWeightVertex := 0;
  LWeight := 0;
  while LWeightVertex < LVertex do
  begin
    if AMesh.WeightEndsVertex[LWeight] then
      Inc(LWeightVertex);
    Inc(LWeight);
  end;

  // get the joint for the largest weight
  LBestWeight := AMesh.ScaledWeights[LWeight].W;
  Result := AMesh.WeightJoints[LWeight];
  while not AMesh.WeightEndsVertex[LWeight] do
  begin
    if AMesh.ScaledWeights[LWeight].W > LBestWeight then
    begin
      LBestWeight := AMesh.ScaledWeights[LWeight].W;
      Result := AMesh.WeightJoints[LWeight];
    end;
    Inc(LWeight);
  end;
end;

class function TD3Md5NearestJoint.MeshOfSurface(const AModel: IMd5Model; const ASurfaceNames: TArray<AnsiString>;
  const ASurface: Integer): IMd5Mesh;
var
  LMesh, LSurface: Integer;
begin
  Result := nil;
  if not Assigned(AModel) or (ASurface < 0) or (ASurface > High(ASurfaceNames)) then
    Exit;
  LMesh := 0;
  for LSurface := 0 to ASurface do
  begin
    // the meshes skipped by the instantiation have a material that is not drawn: they are skipped here by name
    while (LMesh < AModel.NumMeshes) and (AModel.Meshes[LMesh].ShaderName <> ASurfaceNames[LSurface]) do
      Inc(LMesh);
    if LMesh >= AModel.NumMeshes then
      Exit;
    if LSurface < ASurface then
      Inc(LMesh);
  end;
  Result := AModel.Meshes[LMesh];
end;

end.
