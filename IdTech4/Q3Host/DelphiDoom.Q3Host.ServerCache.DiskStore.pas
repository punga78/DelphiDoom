{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - servercache.dat on the disk            }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): files.c         }
{  (FS_SV_FOpenFileRead, FS_SV_FOpenFileWrite). Copyright (C) 1999-2005 Id     }
{  Software, Inc. This unit is derived from the Quake III Arena source code    }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ServerCache.DiskStore;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.ServerCache.Intf;

type
  /// <summary>
  ///   "servercache.dat" at the root of fs_homepath (not in the folder of a game): read there and then below
  ///   fs_basepath, written only below fs_homepath, which the program keeps out of the data of the game
  /// </summary>
  TQ3ServerCacheDiskStore = class(TInterfacedObject, IQ3ServerCacheStore)
  public
    const
      FILE_NAME = 'servercache.dat';
  strict private
    FHomePath: string;
    FBasePath: string;
    FPrint: IQ3HostConsole;
  public
    /// <summary>
    ///   AHomePath must not be empty (EArgumentException); ABasePath may be empty, APrint may be nil
    /// </summary>
    constructor Create(const AHomePath, ABasePath: string; const APrint: IQ3HostConsole);
    /// <summary>IQ3ServerCacheStore.TryRead</summary>
    function TryRead(out AData: TBytes): Boolean;
    /// <summary>IQ3ServerCacheStore.Write</summary>
    procedure Write(const AData: TBytes);
  end;

implementation

uses
  System.Classes, System.IOUtils;

resourcestring
  SNoHomePath = 'The server cache needs a folder to be written in';
  SNotWritten = 'servercache.dat was not written: %s';
  SNotRead = 'servercache.dat was not read: %s';

constructor TQ3ServerCacheDiskStore.Create(const AHomePath, ABasePath: string; const APrint: IQ3HostConsole);
begin
  inherited Create;
  if AHomePath = '' then
    raise EArgumentException.Create(SNoHomePath);
  FHomePath := AHomePath;
  FBasePath := ABasePath;
  FPrint := APrint;
end;

function TQ3ServerCacheDiskStore.TryRead(out AData: TBytes): Boolean;
var
  LPath: string;
begin
  AData := nil;
  LPath := TPath.Combine(FHomePath, FILE_NAME);
  if not TFile.Exists(LPath) and (FBasePath <> '') then
    LPath := TPath.Combine(FBasePath, FILE_NAME);
  if not TFile.Exists(LPath) then
    Exit(False);
  try
    AData := TFile.ReadAllBytes(LPath);
    Result := True;
  except
    on E: EStreamError do
    begin
      if Assigned(FPrint) then
        FPrint.Print(AnsiString(Format(SNotRead, [E.Message]) + #10));
      Result := False;
    end;
  end;
end;

procedure TQ3ServerCacheDiskStore.Write(const AData: TBytes);
begin
  try
    TDirectory.CreateDirectory(FHomePath);
    TFile.WriteAllBytes(TPath.Combine(FHomePath, FILE_NAME), AData);
  except
    on E: Exception do
    begin
      if not ((E is EStreamError) or (E is EInOutError)) then
        raise;
      if Assigned(FPrint) then
        FPrint.Print(AnsiString(Format(SNotWritten, [E.Message]) + #10));
    end;
  end;
end;

end.
