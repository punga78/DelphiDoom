{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - FS_ConditionalRestart                        }
{                                                                              }
{  FS_ConditionalRestart and FS_Restart (files.c) on the registry of the       }
{  services. Based on the Quake III Arena GPL Source Code (id Software).       }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Restart.Condition;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.Pak.Intf, DelphiDoom.Quake3.Restart.Intf;

type
  /// <summary>
  ///   The one place that decides whether the file system starts again: the feed of the gamestate is not
  ///   fs_checksumFeed. The file system stops, the feed changes (the references are forgotten) and it starts again
  ///   through the registry, which counts it. The change of fs_game is not here: the program starts again for it
  ///   (TQ3VideoRestart)
  /// </summary>
  TQ3FileSystemCondition = class(TInterfacedObject, IQ3FileSystemRestarter)
  strict private
    FRegistry: IQ3RestartRegistry;
    FPaks: IQ3PakChecksums;
  public
    /// <summary>EArgumentNilException without the registry or the checksums</summary>
    constructor Create(const ARegistry: IQ3RestartRegistry; const APaks: IQ3PakChecksums);
    /// <summary>IQ3FileSystemRestarter.ConditionalRestart</summary>
    function ConditionalRestart(AFeed: Integer): Boolean;
  end;

implementation

constructor TQ3FileSystemCondition.Create(const ARegistry: IQ3RestartRegistry; const APaks: IQ3PakChecksums);
begin
  inherited Create;
  if not Assigned(ARegistry) then
    raise EArgumentNilException.Create('ARegistry');
  if not Assigned(APaks) then
    raise EArgumentNilException.Create('APaks');
  FRegistry := ARegistry;
  FPaks := APaks;
end;

function TQ3FileSystemCondition.ConditionalRestart(AFeed: Integer): Boolean;
begin
  Result := AFeed <> FPaks.ChecksumFeed;
  if not Result then
    Exit;
  // FS_Restart: FS_Shutdown, fs_checksumFeed, FS_ClearPakReferences(0), FS_Startup
  FRegistry.Shutdown([TQ3RestartStage.FileSystem]);
  FPaks.ChecksumFeed := AFeed;
  FRegistry.Startup([TQ3RestartStage.FileSystem]);
end;

end.
