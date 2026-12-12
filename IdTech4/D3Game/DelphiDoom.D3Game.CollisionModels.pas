{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the collision models by name                     }
{                                                                              }
{  Over a collision manager and the file system of the game.                   }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.CollisionModels;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.Collision.Intf, DelphiDoom.D3Game.CollisionModels.Intf;

type
  /// <summary><c>ID3CollisionModels</c> over a collision manager: <c>.cm</c> files only</summary>
  TD3CollisionModels = class(TInterfacedObject, ID3CollisionModels)
  strict private
    FManager: ICollisionModelManager;
    FFiles: IIdLibFileSystem;
  public
    /// <summary>Creates the object</summary>
    constructor Create(const AManager: ICollisionModelManager; const AFiles: IIdLibFileSystem);
    /// <summary>The handle of the model of that name, 0 if it cannot be loaded</summary>
    function LoadModel(const AName: AnsiString): Integer;
  end;

implementation

uses
  System.SysUtils, System.Classes;

const
  SModelFileExtension = '.cm';

constructor TD3CollisionModels.Create(const AManager: ICollisionModelManager; const AFiles: IIdLibFileSystem);
begin
  inherited Create;
  FManager := AManager;
  FFiles := AFiles;
end;

function TD3CollisionModels.LoadModel(const AName: AnsiString): Integer;
var
  LFile: TIdLibFileData;
  LStream: TBytesStream;
  LFileName: AnsiString;
  LHandle: Integer;
begin
  if AName = '' then
    Exit(0);

  LHandle := FManager.FindModel(string(AName));
  if LHandle < 0 then
  begin
    LFileName := AnsiString(ChangeFileExt(string(AName), SModelFileExtension));
    if FFiles.TryReadFile(LFileName, False, LFile) then
    begin
      LStream := TBytesStream.Create(LFile.Data);
      try
        FManager.LoadModelFile(LStream);
      finally
        LStream.Free;
      end;
      LHandle := FManager.FindModel(string(AName));
    end;
  end;

  // handle 0 is the world: not a model of its own
  if LHandle < 0 then
    Result := 0
  else
    Result := LHandle;
end;

end.
