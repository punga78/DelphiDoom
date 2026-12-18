{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the collision models by name                     }
{                                                                              }
{  Over a collision manager and the file system of the game.                   }
{  Port of the order of idCollisionModelManagerLocal::LoadModel                }
{  (cm\CollisionModel_load.cpp), Doom 3 GPL Source Code. Copyright (C)         }
{  1999-2011 id Software LLC, a ZeniMax Media company. Based on the Doom 3     }
{  GPL Source Code (id Software). This unit is derived from the Doom 3 GPL     }
{  source code and is therefore available under the GNU General Public         }
{  License, version 3 or (at your option) any later version, with the          }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt). The repository as a whole is GPL v2 or later.}
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.CollisionModels;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.IdLib.IdLibFileData, DelphiDoom.Collision.Intf, DelphiDoom.D3Game.CollisionModels.Intf,
  DelphiDoom.D3Game.RenderModelCollision.Intf;

type
  /// <summary>
  ///   <c>ID3CollisionModels</c> over a collision manager: the <c>.cm</c> file beside the model, else the render
  ///   model converted, if a converter is given
  /// </summary>
  TD3CollisionModels = class(TInterfacedObject, ID3CollisionModels)
  strict private
    FManager: ICollisionModelManager;
    FFiles: IIdLibFileSystem;
    FRenderModels: ID3RenderModelCollision;
    procedure LoadCollisionFile(const AName: AnsiString);
  public
    /// <summary>Creates the object; with no converter only the <c>.cm</c> files are read</summary>
    constructor Create(const AManager: ICollisionModelManager; const AFiles: IIdLibFileSystem;
      const ARenderModels: ID3RenderModelCollision = nil);
    /// <summary>The handle of the model of that name, 0 if it cannot be loaded</summary>
    function LoadModel(const AName: AnsiString): Integer;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.Collision.Model;

const
  SModelFileExtension = '.cm';

constructor TD3CollisionModels.Create(const AManager: ICollisionModelManager; const AFiles: IIdLibFileSystem;
  const ARenderModels: ID3RenderModelCollision);
begin
  inherited Create;
  FManager := AManager;
  FFiles := AFiles;
  FRenderModels := ARenderModels;
end;

procedure TD3CollisionModels.LoadCollisionFile(const AName: AnsiString);
var
  LFile: TIdLibFileData;
  LStream: TBytesStream;
begin
  if not FFiles.TryReadFile(AnsiString(ChangeFileExt(string(AName), SModelFileExtension)), False, LFile) then
    Exit;
  LStream := TBytesStream.Create(LFile.Data);
  try
    FManager.LoadModelFile(LStream);
  finally
    LStream.Free;
  end;
end;

function TD3CollisionModels.LoadModel(const AName: AnsiString): Integer;
var
  LModel: TCollisionModel;
  LHandle: Integer;
begin
  if AName = '' then
    Exit(0);

  LHandle := FManager.FindModel(string(AName));
  if LHandle < 0 then
  begin
    LoadCollisionFile(AName);
    LHandle := FManager.FindModel(string(AName));
  end;
  if (LHandle < 0) and Assigned(FRenderModels) then
  begin
    LModel := FRenderModels.Build(AName);
    if Assigned(LModel) then
      LHandle := FManager.AddModel(LModel);
  end;

  // handle 0 is the world: not a model of its own
  if LHandle < 0 then
    Result := 0
  else
    Result := LHandle;
end;

end.
