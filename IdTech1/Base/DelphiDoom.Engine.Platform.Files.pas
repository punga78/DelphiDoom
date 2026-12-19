{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - whole files over the store of Framework\Sistema\Platform }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Platform.Files;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Platform.Intf,
  DelphiDoom.Zone.Intf,
  DelphiDoom.Engine.Shutdown.Intf,
  DelphiDoom.Engine.Platform.Intf;

type
  /// <summary>
  ///   M_WriteFile, M_AppendFile and M_ReadFile of the old m_misc.pas over the IFileStore of
  ///   Framework\Sistema\Platform: what is read goes to the zone memory, a file that can not be read is an
  ///   I_Error
  /// </summary>
  TEngineFiles = class(TInterfacedObject, IEngineFiles)
  strict private
    FStore: IFileStore;
    FZone: IZoneAllocator;
    FShutdown: IEngineShutdown;
  public
    /// <summary>
    ///   Receives the file store, the zone allocator that holds what ReadFile reads, and the shutdown service used to
    ///   report unreadable files as I_Error. Raises EArgumentNilException when one is nil.
    /// </summary>
    /// <param name="AZone">Holds what ReadFile reads</param>
    /// <param name="AShutdown">Stops the game when a file can not be read (I_Error)</param>
    /// <remarks>Raises EArgumentNilException if AStore, AZone or AShutdown is nil</remarks>
    constructor Create(const AStore: IFileStore; const AZone: IZoneAllocator;
      const AShutdown: IEngineShutdown);
    /// <summary>
    ///   Writes ALength bytes from ASource to the file AName through the file store, replacing it; returns True on
    ///   success. Replaces M_WriteFile.
    /// </summary>
    function WriteFile(const AName: string; const ASource: Pointer; const ALength: Integer): Boolean;
    /// <summary>
    ///   Appends ALength bytes from ASource to the file AName through the file store and returns the value the store
    ///   gives. Replaces M_AppendFile.
    /// </summary>
    function AppendFile(const AName: string; const ASource: Pointer; const ALength: Integer): Integer;
    /// <summary>
    ///   Reads the whole file AName into a block allocated in the zone (static tag) and returns its length in
    ///   ABuffer; the caller frees it with Z_Free. A file that cannot be read stops the game with an I_Error.
    /// </summary>
    function ReadFile(const AName: string; var ABuffer: Pointer): Integer;
  end;

implementation

uses
  DelphiDoom.Zone.Types,
  DelphiDoom.Platform.Types;

const
  SStoreIsNil = 'TEngineFiles: the store of the files is nil';
  SReadFailed = 'M_ReadFile(): Could not read file %s';

{ TEngineFiles }

constructor TEngineFiles.Create(const AStore: IFileStore; const AZone: IZoneAllocator;
  const AShutdown: IEngineShutdown);
begin
  inherited Create;
  if not Assigned(AShutdown) then
    raise EArgumentNilException.Create('AShutdown');
  FShutdown := AShutdown;
  if not Assigned(AStore) then
    raise EArgumentNilException.Create(SStoreIsNil);
  if not Assigned(AZone) then
    raise EArgumentNilException.Create('AZone');
  FStore := AStore;
  FZone := AZone;
end;

function TEngineFiles.WriteFile(const AName: string; const ASource: Pointer;
  const ALength: Integer): Boolean;
begin
  Result := FStore.Write(AName, ASource, ALength);
end;

function TEngineFiles.AppendFile(const AName: string; const ASource: Pointer;
  const ALength: Integer): Integer;
begin
  Result := FStore.Append(AName, ASource, ALength);
end;

function TEngineFiles.ReadFile(const AName: string; var ABuffer: Pointer): Integer;
var
  LData: TBytes;
begin
  try
    LData := FStore.Read(AName);
  except
    on EPlatformException do
      FShutdown.Fail(Format(SReadFailed, [AName]));
  end;

  Result := Length(LData);
  // the callers free it with Z_Free (the zone is the one of z_zone)
  ABuffer := FZone.Allocate(Result, ZONE_TAG_STATIC, nil);
  if Result > 0 then
    Move(LData[0], ABuffer^, Result);
end;

end.
