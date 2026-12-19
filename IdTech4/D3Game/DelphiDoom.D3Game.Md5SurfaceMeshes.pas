{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the meshes of the surfaces of an MD5      }
{  made for an entity                                                          }
{                                                                              }
{  Port of Doom 3 (id Software): renderer\Model_md5.cpp (the surfaceNum of    }
{  the meshes in idRenderModelMD5::InstantiateDynamicModel, read by           }
{  idRenderModelMD5::NearestJoint).                                           }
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
unit DelphiDoom.D3Game.Md5SurfaceMeshes;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Models.Md5.Intf;

type
  /// <summary>
  ///   mesh->surfaceNum: the surfaces of the model made by InstantiateDynamicModel are the meshes that are drawn, in
  ///   their order, so the n-th surface is the first mesh with the name of its material after the mesh of the
  ///   surface before it (the meshes skipped have a material that is not drawn: the name says which)
  /// </summary>
  TD3Md5SurfaceMeshes = class sealed
  public
    /// <summary>The index of the mesh of the surface <c>ASurface</c>; -1 if there is none</summary>
    class function MeshOfSurface(const AModel: IMd5Model; const ASurfaceNames: TArray<AnsiString>;
      const ASurface: Integer): Integer; static;
  end;

implementation

class function TD3Md5SurfaceMeshes.MeshOfSurface(const AModel: IMd5Model; const ASurfaceNames: TArray<AnsiString>;
  const ASurface: Integer): Integer;
var
  LMesh, LSurface: Integer;
begin
  Result := -1;
  if not Assigned(AModel) or (ASurface < 0) or (ASurface > High(ASurfaceNames)) then
    Exit;
  LMesh := 0;
  for LSurface := 0 to ASurface do
  begin
    while (LMesh < AModel.NumMeshes) and (AModel.Meshes[LMesh].ShaderName <> ASurfaceNames[LSurface]) do
      Inc(LMesh);
    if LMesh >= AModel.NumMeshes then
      Exit;
    if LSurface < ASurface then
      Inc(LMesh);
  end;
  Result := LMesh;
end;

end.
