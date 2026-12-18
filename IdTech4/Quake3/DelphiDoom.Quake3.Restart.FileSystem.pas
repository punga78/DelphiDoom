{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the file system as a service that restarts  }
{                                                                              }
{  FS_Shutdown and the FS_Startup of FS_Restart (files.c). Based on the Quake  }
{  III Arena GPL Source Code (id Software). Copyright (C) 1999-2005 Id         }
{  Software, Inc. This unit is derived from the Quake III Arena source code    }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Restart.FileSystem;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Q3Host.Pak.Intf, DelphiDoom.Q3Host.PureClient.Intf,
  DelphiDoom.Quake3.Restart.Intf;

type
  /// <summary>
  ///   The one file system of the program (the one the renderer, the sound, the writer, the sources, cgame and ui
  ///   read from) builds its search list again on the same object: the paks that came since the start are seen,
  ///   nothing is referenced and, for a pure server, its paks go first again (FS_ReorderPurePaks). The rule of the
  ///   pure server is not the file system's: it stays
  /// </summary>
  TQ3FileSystemRestart = class(TInterfacedObject, IQ3Restartable)
  strict private
    FFiles: IGameFileSystem;
    FPaks: IQ3PakChecksums;
    FPure: IQ3PureClient;
  public
    /// <summary>EArgumentNilException without the file system; the checksums and the pure client may be nil</summary>
    constructor Create(const AFiles: IGameFileSystem; const APaks: IQ3PakChecksums; const APure: IQ3PureClient);
    /// <summary>FS_Shutdown</summary>
    procedure Shutdown;
    /// <summary>FS_Startup, FS_ClearPakReferences(0) and the order of the pure paks</summary>
    procedure Startup;
  end;

implementation

constructor TQ3FileSystemRestart.Create(const AFiles: IGameFileSystem; const APaks: IQ3PakChecksums;
  const APure: IQ3PureClient);
begin
  inherited Create;
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create('AFiles');
  FFiles := AFiles;
  FPaks := APaks;
  FPure := APure;
end;

procedure TQ3FileSystemRestart.Shutdown;
begin
  FFiles.Shutdown;
end;

procedure TQ3FileSystemRestart.Startup;
begin
  FFiles.Startup;
  if Assigned(FPaks) then
    FPaks.ClearReferences(0);
  if Assigned(FPure) then
    FPure.FileSystemRestarted;
end;

end.
