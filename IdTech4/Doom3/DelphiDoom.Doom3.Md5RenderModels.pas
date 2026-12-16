{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the render models of the MD5 meshes   }
{                                                                              }
{  Written for this repository. It links the units of IdTech4\D3Render that    }
{  are derived from the Doom 3 GPL Source Code (TD3RenderModelFactory), so it  }
{  is available under the GNU General Public License, version 3 or (at your    }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt), like them. The repository as a  }
{  whole is GPL v2 or later.                                                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.Md5RenderModels;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Core.Intf, DelphiDoom.Models.Md5.Intf, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Game.RenderModels.Intf;

type
  /// <summary>
  ///   The render model of every MD5 mesh the game poses (renderModelManager->FindModel for an md5mesh), made once
  ///   by <c>TD3RenderModelFactory</c> with the materials of the render world and kept for the same mesh
  /// </summary>
  TD3Md5RenderModels = class(TInterfacedObject, ID3RenderModels)
  strict private
    FLog: IIdLibLog;
    FModels: TDictionary<NativeInt, ID3RenderModel>;
    FMeshes: TList<IMd5Model>;
  public
    /// <summary>The log (warnings of the meshes) may be nil</summary>
    constructor Create(const ALog: IIdLibLog);
    destructor Destroy; override;
    /// <summary>The render model of the mesh, made the first time</summary>
    function Md5Model(const AModel: IMd5Model; const AMaterials: ID3RenderMaterials): ID3RenderModel;
  end;

implementation

uses
  DelphiDoom.D3Render.ModelFactory;

{ TD3Md5RenderModels }

constructor TD3Md5RenderModels.Create(const ALog: IIdLibLog);
begin
  inherited Create;
  FLog := ALog;
  FModels := TDictionary<NativeInt, ID3RenderModel>.Create;
  FMeshes := TList<IMd5Model>.Create;
end;

destructor TD3Md5RenderModels.Destroy;
begin
  FModels.Free;
  FMeshes.Free;
  inherited Destroy;
end;

function TD3Md5RenderModels.Md5Model(const AModel: IMd5Model; const AMaterials: ID3RenderMaterials): ID3RenderModel;
var
  LKey: NativeInt;
begin
  if not Assigned(AModel) then
    Exit(nil);
  // the key is the address of the mesh: the mesh is kept here so that the address is not reused
  LKey := NativeInt(Pointer(AModel));
  if FModels.TryGetValue(LKey, Result) then
    Exit;
  Result := TD3RenderModelFactory.CreateMd5Model(AModel, AMaterials, FLog);
  FModels.Add(LKey, Result);
  FMeshes.Add(AModel);
end;

end.
