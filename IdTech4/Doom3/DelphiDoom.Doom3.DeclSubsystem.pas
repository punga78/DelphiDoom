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
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf, DelphiDoom.Decl.Sound.Intf,
  DelphiDoom.D3Host.Lifecycle.Intf, DelphiDoom.Doom3.Files;

type
  /// <summary>
  ///   <c>declManager</c> over the files of the engine: made at <c>Init</c>, when the file system has started, with
  ///   the standard types and folders; released at <c>Shutdown</c>. With a catalog of samples the sound shaders load
  ///   their samples when they are read, as <c>idSoundShader::Parse</c> does with the sound cache; without one they only
  ///   name them.
  /// </summary>
  TD3DeclSubsystem = class(TInterfacedObject, ID3Subsystem)
  strict private
    FFiles: TD3EngineFiles;
    FFilesRef: IIdLibFileSystem;
    FLog: IIdLibLog;
    FManager: IDeclManager;
    FSampleCatalog: ISoundSampleCatalog;
    FFileProbe: ISoundFileProbe;
  public
    /// <summary>Over the files of the engine; the manager is made by <c>Init</c></summary>
    constructor Create(const AFiles: TD3EngineFiles; const ALog: IIdLibLog);
    /// <summary>
    ///   The sound cache the sound shaders read their samples from, and the files of the language folders (may be
    ///   nil); to be given before <c>Init</c>
    /// </summary>
    procedure UseSampleCatalog(const ACatalog: ISoundSampleCatalog; const AFileProbe: ISoundFileProbe);
    /// <summary><c>declManager->Init</c></summary>
    procedure Init;
    /// <summary><c>declManager->Shutdown</c></summary>
    procedure Shutdown;
    /// <summary>The manager; raises when it is not there</summary>
    function Manager: IDeclManager;
  end;

implementation

uses
  DelphiDoom.Decl.Types, DelphiDoom.Decl.Factory, DelphiDoom.Decl.StandardTypes, DelphiDoom.Decl.Sound.Types,
  DelphiDoom.Decl.Sound.Registration, DelphiDoom.D3Host.Types;

const
  SNoDeclarations = 'the declaration manager is not initialized';

constructor TD3DeclSubsystem.Create(const AFiles: TD3EngineFiles; const ALog: IIdLibLog);
begin
  inherited Create;
  FFiles := AFiles;
  FFilesRef := AFiles;
  FLog := ALog;
end;

procedure TD3DeclSubsystem.UseSampleCatalog(const ACatalog: ISoundSampleCatalog; const AFileProbe: ISoundFileProbe);
begin
  FSampleCatalog := ACatalog;
  FFileProbe := AFileProbe;
end;

procedure TD3DeclSubsystem.Init;
begin
  if not Assigned(FSampleCatalog) then
  begin
    FManager := TDeclFactory.CreateStandardManagerOnFileSystem(FFiles.FileSystem, nil, FLog);
    Exit;
  end;
  // the sound type first, on the cache: the standard types leave its number alone
  FManager := TDeclFactory.CreateManager(TDeclFactory.CreateFileSystemSource(FFiles.FileSystem), FLog);
  TDeclSoundRegistration.Register(FManager.GetRegistry, FSampleCatalog, FFileProbe, TSoundShaderOptions.Standard);
  TDeclStandardTypes.RegisterTypes(FManager.GetRegistry, [DECL_SOUND]);
  TDeclStandardTypes.RegisterFolders(FManager.GetRegistry);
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
