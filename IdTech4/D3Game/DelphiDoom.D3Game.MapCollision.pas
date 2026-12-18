{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the collision models of a map             }
{                                                                              }
{  Port of Doom 3 (id Software): cm\CollisionModel_load.cpp (LoadMap,          }
{  BuildModels). The models are not written back to a .cm file.                }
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
unit DelphiDoom.D3Game.MapCollision;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.IdLib.IdLibFileData, DelphiDoom.Logging.Intf, DelphiDoom.MapFile.Map,
  DelphiDoom.MapFile.Proc.Intf, DelphiDoom.Collision.Intf, DelphiDoom.D3Game.MapCollision.Intf;

type
  /// <summary>
  ///   <c>ID3MapCollision</c> over a collision manager: the models of <c>&lt;map&gt;.cm</c> if the file is there and
  ///   was made from this geometry, else a model for every entity of the map with brushes or patches (the world,
  ///   <c>worldMap</c>, cleaned with the nodes of <c>&lt;map&gt;.proc</c> if there is one).
  /// </summary>
  TD3MapCollision = class(TInterfacedObject, ID3MapCollision)
  strict private
    FManager: ICollisionModelManager;
    FCatalog: ICollisionMaterialCatalog;
    FFiles: IIdLibFileSystem;
    FProcReader: IProcFileReader;
    FLog: ILog;
    function LoadModelFile(const AMap: TMapFile): Boolean;
    procedure BuildModels(const AMap: TMapFile);
  public
    /// <summary>
    ///   Over the manager the clip of the game uses. <c>AProcReader</c> may be nil (no polygon of the world is
    ///   removed), and so may <c>ALog</c>.
    /// </summary>
    constructor Create(const AManager: ICollisionModelManager; const ACatalog: ICollisionMaterialCatalog;
      const AFiles: IIdLibFileSystem; const AProcReader: IProcFileReader; const ALog: ILog);
    /// <summary>idCollisionModelManagerLocal::LoadMap; the map loaded before is freed (it is never kept)</summary>
    procedure LoadMap(const AMap: TMapFile);
    /// <summary>idCollisionModelManagerLocal::FreeMap</summary>
    procedure FreeMap;
  end;

implementation

uses
  DelphiDoom.MapFile.Proc.ProcFile, DelphiDoom.Collision.Types, DelphiDoom.Collision.Model,
  DelphiDoom.Collision.Builder, DelphiDoom.Collision.Builder.Chopper, DelphiDoom.Collision.Factory,
  DelphiDoom.D3Game.Types;

const
  SModelFileExtension = '.cm';
  STooManyModels = 'idCollisionModelManagerLocal::BuildModels: more than %d collision models';

constructor TD3MapCollision.Create(const AManager: ICollisionModelManager;
  const ACatalog: ICollisionMaterialCatalog; const AFiles: IIdLibFileSystem; const AProcReader: IProcFileReader;
  const ALog: ILog);
begin
  inherited Create;
  FManager := AManager;
  FCatalog := ACatalog;
  FFiles := AFiles;
  FProcReader := AProcReader;
  FLog := ALog;
end;

procedure TD3MapCollision.LoadMap(const AMap: TMapFile);
begin
  FManager.FreeMap;
  if not LoadModelFile(AMap) then
    BuildModels(AMap);
end;

procedure TD3MapCollision.FreeMap;
begin
  FManager.FreeMap;
end;

function TD3MapCollision.LoadModelFile(const AMap: TMapFile): Boolean;
var
  LFile: TIdLibFileData;
  LStream: TBytesStream;
begin
  if not FFiles.TryReadFile(AMap.Name + SModelFileExtension, False, LFile) then
    Exit(False);
  LStream := TBytesStream.Create(LFile.Data);
  try
    Result := FManager.LoadModelFile(LStream, AMap.GeometryCrc) > 0;
  finally
    LStream.Free;
  end;
end;

procedure TD3MapCollision.BuildModels(const AMap: TMapFile);
var
  LBuilder: TCollisionModelBuilder;
  LProc: TProcFile;
  LModel: TCollisionModel;
  LIndex: Integer;
  LCount: Integer;
begin
  LBuilder := TCollisionFactory.CreateBuilder(FLog);
  try
    if Assigned(FProcReader) then
    begin
      LProc := FProcReader.Parse(AMap.Name);
      if Assigned(LProc) then
        try
          LBuilder.SetProcNodes(TCollisionChopper.NodesFromProcFile(LProc));
        finally
          LProc.Free;
        end;
    end;

    LCount := 0;
    for LIndex := 0 to AMap.GetNumEntities - 1 do
    begin
      if LCount >= MAX_SUBMODELS then
        raise ED3GameException.CreateFmt(STooManyModels, [MAX_SUBMODELS]);
      LModel := LBuilder.BuildFromEntity(AMap.GetEntity(LIndex), FCatalog, LCount);
      if Assigned(LModel) then
      begin
        FManager.AddModel(LModel);
        Inc(LCount);
      end;
    end;
  finally
    LBuilder.Free;
  end;
end;

end.
