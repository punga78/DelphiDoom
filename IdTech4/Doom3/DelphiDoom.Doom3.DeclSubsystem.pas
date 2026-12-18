{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the declarations of the life cycle    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.DeclSubsystem;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf, DelphiDoom.D3Host.Lifecycle.Intf, DelphiDoom.Doom3.Files;

type
  /// <summary>
  ///   <c>declManager</c> over the files of the engine: made at <c>Init</c>, when the file system has started, with
  ///   the standard types and folders; released at <c>Shutdown</c>.
  /// </summary>
  TD3DeclSubsystem = class(TInterfacedObject, ID3Subsystem)
  strict private
    FFiles: TD3EngineFiles;
    FFilesRef: IIdLibFileSystem;
    FLog: IIdLibLog;
    FManager: IDeclManager;
  public
    /// <summary>Over the files of the engine; the manager is made by <c>Init</c></summary>
    constructor Create(const AFiles: TD3EngineFiles; const ALog: IIdLibLog);
    /// <summary><c>declManager->Init</c></summary>
    procedure Init;
    /// <summary><c>declManager->Shutdown</c></summary>
    procedure Shutdown;
    /// <summary>The manager; raises when it is not there</summary>
    function Manager: IDeclManager;
  end;

implementation

uses
  DelphiDoom.Decl.Factory, DelphiDoom.D3Host.Types;

const
  SNoDeclarations = 'the declaration manager is not initialized';

constructor TD3DeclSubsystem.Create(const AFiles: TD3EngineFiles; const ALog: IIdLibLog);
begin
  inherited Create;
  FFiles := AFiles;
  FFilesRef := AFiles;
  FLog := ALog;
end;

procedure TD3DeclSubsystem.Init;
begin
  FManager := TDeclFactory.CreateStandardManagerOnFileSystem(FFiles.FileSystem, nil, FLog);
end;

procedure TD3DeclSubsystem.Shutdown;
begin
  FManager := nil;
end;

function TD3DeclSubsystem.Manager: IDeclManager;
begin
  if not Assigned(FManager) then
    raise ED3HostException.Create(SNoDeclarations);
  Result := FManager;
end;

end.
