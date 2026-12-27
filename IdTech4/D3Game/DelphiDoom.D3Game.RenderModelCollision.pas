{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - converting a render model                 }
{                                                                              }
{  Port of Doom 3 (id Software): idCollisionModelManagerLocal::LoadRenderModel }
{  (cm\CollisionModel_load.cpp) and the part of                                }
{  idRenderModelStatic::InitFromFile (renderer\Model.cpp) it goes through.     }
{                                                                              }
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
unit DelphiDoom.D3Game.RenderModelCollision;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.IdLib.IdLibFileData, DelphiDoom.Logging.Intf, DelphiDoom.Collision.Intf,
  DelphiDoom.Collision.Model, DelphiDoom.Collision.Types,
  DelphiDoom.Models.Static.Intf,
  DelphiDoom.Models.StaticModelLoader.Intf, DelphiDoom.Models.Static.MaterialInfo.Intf,
  DelphiDoom.D3Game.RenderModelCollision.Intf;

type
  /// <summary>
  ///   <c>ID3RenderModelCollision</c> over the loaders of <c>Framework\Formati\Models</c>: the file is read and finished as
  ///   the renderer does (no renderer: only the geometry and the material names), then the collision library builds
  ///   the model of its triangles.
  /// </summary>
  TD3RenderModelCollision = class(TInterfacedObject, ID3RenderModelCollision)
  strict private
    FFiles: IIdLibFileSystem;
    FCatalog: ICollisionMaterialCatalog;
    FMaterials: IStaticMaterialInfo;
    FLog: IIdLibLog;
    FCollisionLog: ILog;
    function LoadRenderModel(const AName: AnsiString; const AData: TBytes): IStaticModel;
    function SurfacesOf(const AModel: IStaticModel): TArray<TCollisionRenderSurface>;
    procedure Warn(const AText: string);
  public
    /// <summary>
    ///   The files are the ones of the game, the catalog names the collision materials and must outlive the models;
    ///   <c>ALog</c> receives the warnings, <c>ACollisionLog</c> may be nil
    /// </summary>
    constructor Create(const AFiles: IIdLibFileSystem; const ACatalog: ICollisionMaterialCatalog;
      const AMaterials: IStaticMaterialInfo; const ALog: IIdLibLog; const ACollisionLog: ILog = nil);
    /// <summary>The model of the file, nil if it cannot be loaded. The caller owns it</summary>
    function Build(const AName: AnsiString): TCollisionModel;
  end;

implementation

uses
  DelphiDoom.IdLib.Core.Exceptions, DelphiDoom.Models.Static.Types, DelphiDoom.Models.Static.Factory,
  DelphiDoom.Models.Static.Ase.Types, DelphiDoom.Models.Static.Triangles,
  DelphiDoom.Models.Static.ModelFinisher, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Collision.Builder,
  DelphiDoom.Collision.Factory, DelphiDoom.D3Game.ModelPathResolver;

const
  SAseExtension = '.ase';
  SLwoExtension = '.lwo';
  SMaExtension = '.ma';
  SModelNotLoaded = 'Couldn''t load model: ''%s''';

constructor TD3RenderModelCollision.Create(const AFiles: IIdLibFileSystem; const ACatalog: ICollisionMaterialCatalog;
  const AMaterials: IStaticMaterialInfo; const ALog: IIdLibLog; const ACollisionLog: ILog);
begin
  inherited Create;
  FFiles := AFiles;
  FCatalog := ACatalog;
  FMaterials := AMaterials;
  FLog := ALog;
  FCollisionLog := ACollisionLog;
end;

procedure TD3RenderModelCollision.Warn(const AText: string);
begin
  if Assigned(FLog) then
    FLog.Warning(AText);
end;

function TD3RenderModelCollision.LoadRenderModel(const AName: AnsiString; const AData: TBytes): IStaticModel;
var
  LExtension: string;
  LResolver: TStaticPathResolver;
  LLoader: IStaticModelLoader;
  LLog: IIdLibLog;
begin
  LExtension := ExtractFileExt(string(AName));
  LLog := FLog;
  LResolver :=
    function(const APath: AnsiString): AnsiString
    begin
      Result := TD3ModelPaths.RelativePath(APath, LLog);
    end;
  if SameText(LExtension, SAseExtension) then
    LLoader := TStaticModelFactory.CreateAseLoader(TStaticLoadOptions.Default, LResolver)
  else if SameText(LExtension, SMaExtension) then
    LLoader := TStaticModelFactory.CreateMaLoader(TStaticLoadOptions.Default, LResolver)
  else
    LLoader := TStaticModelFactory.CreateLwoLoader(TStaticLoadOptions.Default);
  Result := TStaticModelFinisher.Finish(LLoader.Load(AData, string(AName)), FMaterials, False);
end;

function TD3RenderModelCollision.SurfacesOf(const AModel: IStaticModel): TArray<TCollisionRenderSurface>;
var
  LIndex: Integer;
  LVertex: Integer;
  LSurface: TStaticSurface;
begin
  SetLength(Result, AModel.NumSurfaces);
  for LIndex := 0 to High(Result) do
  begin
    LSurface := AModel.Surfaces[LIndex];
    Result[LIndex].Material := FCatalog.FindMaterial(string(LSurface.MaterialName));
    Result[LIndex].Indexes := LSurface.Triangles.Indexes;
    SetLength(Result[LIndex].Positions, LSurface.Triangles.NumVerts);
    for LVertex := 0 to LSurface.Triangles.NumVerts - 1 do
      Result[LIndex].Positions[LVertex] := TIdVec3.Create(LSurface.Triangles.Verts[LVertex].Xyz.X,
        LSurface.Triangles.Verts[LVertex].Xyz.Y, LSurface.Triangles.Verts[LVertex].Xyz.Z);
  end;
end;

function TD3RenderModelCollision.Build(const AName: AnsiString): TCollisionModel;
var
  LExtension: string;
  LFile: TIdLibFileData;
  LModel: IStaticModel;
  LWarning: string;
  LBuilder: TCollisionModelBuilder;
begin
  Result := nil;
  // only ASE, LWO and MA models are converted
  LExtension := ExtractFileExt(string(AName));
  if not (SameText(LExtension, SAseExtension) or SameText(LExtension, SLwoExtension)
    or SameText(LExtension, SMaExtension)) then
    Exit;

  if not FFiles.TryReadFile(AName, False, LFile) then
  begin
    Warn(Format(SModelNotLoaded, [string(AName)]));
    Exit;
  end;

  // a damaged file gives the default model in the renderer, which CheckModel does not accept
  try
    LModel := LoadRenderModel(AName, LFile.Data);
  except
    on E: EStaticModelException do
    begin
      Warn(E.Message);
      Warn(Format(SModelNotLoaded, [string(AName)]));
      Exit;
    end;
    on E: EIdLibException do
    begin
      Warn(E.Message);
      Warn(Format(SModelNotLoaded, [string(AName)]));
      Exit;
    end;
  end;
  for LWarning in LModel.Warnings do
    Warn(LWarning);

  LBuilder := TCollisionFactory.CreateBuilder(FCollisionLog);
  try
    Result := LBuilder.BuildFromRenderModel(string(AName), LModel.Bounds, SurfacesOf(LModel));
  finally
    LBuilder.Free;
  end;
end;

end.
