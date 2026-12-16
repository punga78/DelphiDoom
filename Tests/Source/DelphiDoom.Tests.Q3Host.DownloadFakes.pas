{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the fakes of the files    }
{  of a download (a disk in memory, a loader of paks that knows two files)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.DownloadFakes;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Intf,
  DelphiDoom.Q3Host.Download.Intf;

type
  TFakeDownloadDisk = class;

  /// <summary>The stream of a temporary file: what is written goes to the disk when it is closed</summary>
  TFakeTemporaryStream = class(TMemoryStream)
  strict private
    FDisk: TFakeDownloadDisk;
    FName: string;
  public
    /// <summary>Creates the object</summary>
    constructor Create(const ADisk: TFakeDownloadDisk; const AName: string);
    destructor Destroy; override;
  end;

  /// <summary>IQ3DownloadFiles with the files in memory; the names are compared as they are written</summary>
  // stile-ok: S05 finti dei test usati solo da questa unit
  TFakeDownloadDisk = class(TInterfacedObject, IQ3DownloadFiles)
  strict private
    FFiles: TDictionary<string, TBytes>;
    FTemporary: TDictionary<string, TBytes>;
    FRefuseTemporary: Boolean;
    FRefuseCommit: Boolean;
  public
    /// <summary>Creates the object</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>IQ3DownloadFiles.OpenRead</summary>
    function OpenRead(const AName: string; out ASize: Int64): TStream;
    /// <summary>IQ3DownloadFiles.CreateTemporary</summary>
    function CreateTemporary(const ALocalName: string): TStream;
    /// <summary>IQ3DownloadFiles.TemporaryPath</summary>
    function TemporaryPath(const ALocalName: string): string;
    /// <summary>IQ3DownloadFiles.Exists</summary>
    function Exists(const ALocalName: string): Boolean;
    /// <summary>IQ3DownloadFiles.Commit</summary>
    function Commit(const ALocalName: string): Boolean;
    /// <summary>IQ3DownloadFiles.Discard</summary>
    procedure Discard(const ALocalName: string);
    /// <summary>A file of the disk, by name</summary>
    procedure Put(const AName: string; const AData: TBytes);
    /// <summary>A temporary file as it was written</summary>
    procedure StoreTemporary(const AName: string; const AData: TBytes);
    /// <summary>The bytes of a file or of a temporary file; nil when there is none</summary>
    function Contents(const AName: string): TBytes;
    /// <summary>There is a temporary file with this name</summary>
    function HasTemporary(const AName: string): Boolean;
    /// <summary>The files that are not temporary</summary>
    function FileCount: Integer;
    /// <summary>The temporary file cannot be created</summary>
    property RefuseTemporary: Boolean read FRefuseTemporary write FRefuseTemporary;
    /// <summary>The rename of the temporary file fails</summary>
    property RefuseCommit: Boolean read FRefuseCommit write FRefuseCommit;
  end;

  /// <summary>
  ///   A loader of paks that knows the temporary files by the bytes they hold: the checksum of a file is the one it was
  ///   told for those bytes, a file it does not know is not a pak
  /// </summary>
  TFakePackLoader = class(TInterfacedObject, IGamePackLoader)
  strict private
    FDisk: TFakeDownloadDisk;
    FKnown: TList<TPair<TBytes, Cardinal>>;
  public
    /// <summary>Creates the object</summary>
    constructor Create(const ADisk: TFakeDownloadDisk);
    destructor Destroy; override;
    /// <summary>Tells the loader the checksum a file with these bytes has</summary>
    procedure Know(const AData: TBytes; AChecksum: Cardinal);
    /// <summary>IGamePackLoader.Load</summary>
    function Load(const AFileName: string): IGamePack;
  end;

  /// <summary>A pak that is only a checksum</summary>
  TFakeDownloadPack = class(TInterfacedObject, IGamePack)
  strict private
    FChecksum: Cardinal;
  public
    /// <summary>Creates the object</summary>
    constructor Create(AChecksum: Cardinal);
    /// <summary>IGamePack.GetFileName</summary>
    function GetFileName: string;
    /// <summary>IGamePack.GetEntryCount</summary>
    function GetEntryCount: Integer;
    /// <summary>IGamePack.GetChecksum</summary>
    function GetChecksum: Cardinal;
    /// <summary>IGamePack.GetLength</summary>
    function GetLength: Int64;
    /// <summary>IGamePack.GetIsAddon</summary>
    function GetIsAddon: Boolean;
    /// <summary>IGamePack.GetReferenced</summary>
    function GetReferenced: Boolean;
    /// <summary>IGamePack.SetReferenced</summary>
    procedure SetReferenced(AValue: Boolean);
    /// <summary>IGamePack.GetHasAddonInfo</summary>
    function GetHasAddonInfo: Boolean;
    /// <summary>IGamePack.GetAddonInfo</summary>
    function GetAddonInfo: TGameAddonInfo;
    /// <summary>IGamePack.EntryName</summary>
    function EntryName(AIndex: Integer): string;
    /// <summary>IGamePack.FindEntry</summary>
    function FindEntry(const ARelativePath: string): Integer;
    /// <summary>IGamePack.EntrySize</summary>
    function EntrySize(AIndex: Integer): Int64;
    /// <summary>IGamePack.ReadEntry</summary>
    function ReadEntry(AIndex: Integer): TBytes;
  end;

implementation

const
  TEMPORARY_PREFIX = 'mem:';

{ TFakeTemporaryStream }

constructor TFakeTemporaryStream.Create(const ADisk: TFakeDownloadDisk; const AName: string);
begin
  inherited Create;
  FDisk := ADisk;
  FName := AName;
end;

destructor TFakeTemporaryStream.Destroy;
var
  LBytes: TBytes;
begin
  SetLength(LBytes, Size);
  if Size > 0 then
    Move(Memory^, LBytes[0], Size);
  FDisk.StoreTemporary(FName, LBytes);
  inherited Destroy;
end;

{ TFakeDownloadDisk }

constructor TFakeDownloadDisk.Create;
begin
  inherited Create;
  FFiles := TDictionary<string, TBytes>.Create;
  FTemporary := TDictionary<string, TBytes>.Create;
end;

destructor TFakeDownloadDisk.Destroy;
begin
  FTemporary.Free;
  FFiles.Free;
  inherited Destroy;
end;

procedure TFakeDownloadDisk.Put(const AName: string; const AData: TBytes);
begin
  FFiles.AddOrSetValue(AName, AData);
end;

procedure TFakeDownloadDisk.StoreTemporary(const AName: string; const AData: TBytes);
begin
  FTemporary.AddOrSetValue(AName, AData);
end;

function TFakeDownloadDisk.Contents(const AName: string): TBytes;
begin
  if not FFiles.TryGetValue(AName, Result) and not FTemporary.TryGetValue(AName, Result) then
    Result := nil;
end;

function TFakeDownloadDisk.HasTemporary(const AName: string): Boolean;
begin
  Result := FTemporary.ContainsKey(AName);
end;

function TFakeDownloadDisk.FileCount: Integer;
begin
  Result := FFiles.Count;
end;

function TFakeDownloadDisk.OpenRead(const AName: string; out ASize: Int64): TStream;
var
  LBytes: TBytes;
begin
  Result := nil;
  ASize := 0;
  if not FFiles.TryGetValue(AName, LBytes) then
    Exit;
  Result := TBytesStream.Create(LBytes);
  ASize := Length(LBytes);
end;

function TFakeDownloadDisk.CreateTemporary(const ALocalName: string): TStream;
begin
  if FRefuseTemporary then
    Exit(nil);
  FTemporary.AddOrSetValue(ALocalName, nil);
  Result := TFakeTemporaryStream.Create(Self, ALocalName);
end;

function TFakeDownloadDisk.TemporaryPath(const ALocalName: string): string;
begin
  Result := TEMPORARY_PREFIX + ALocalName;
end;

function TFakeDownloadDisk.Exists(const ALocalName: string): Boolean;
begin
  Result := FFiles.ContainsKey(ALocalName);
end;

function TFakeDownloadDisk.Commit(const ALocalName: string): Boolean;
var
  LBytes: TBytes;
begin
  Result := not FRefuseCommit and FTemporary.TryGetValue(ALocalName, LBytes);
  if Result then
  begin
    FFiles.AddOrSetValue(ALocalName, LBytes);
    FTemporary.Remove(ALocalName);
  end;
end;

procedure TFakeDownloadDisk.Discard(const ALocalName: string);
begin
  FTemporary.Remove(ALocalName);
end;

{ TFakePackLoader }

constructor TFakePackLoader.Create(const ADisk: TFakeDownloadDisk);
begin
  inherited Create;
  FDisk := ADisk;
  FKnown := TList<TPair<TBytes, Cardinal>>.Create;
end;

destructor TFakePackLoader.Destroy;
begin
  FKnown.Free;
  inherited Destroy;
end;

procedure TFakePackLoader.Know(const AData: TBytes; AChecksum: Cardinal);
begin
  FKnown.Add(TPair<TBytes, Cardinal>.Create(AData, AChecksum));
end;

function TFakePackLoader.Load(const AFileName: string): IGamePack;
var
  LBytes: TBytes;
  LPair: TPair<TBytes, Cardinal>;
begin
  Result := nil;
  if Copy(AFileName, 1, Length(TEMPORARY_PREFIX)) <> TEMPORARY_PREFIX then
    Exit;
  LBytes := FDisk.Contents(Copy(AFileName, Length(TEMPORARY_PREFIX) + 1, MaxInt));
  for LPair in FKnown do
    if (Length(LPair.Key) = Length(LBytes)) and CompareMem(LPair.Key, LBytes, Length(LBytes)) then
      Exit(TFakeDownloadPack.Create(LPair.Value));
end;

{ TFakeDownloadPack }

constructor TFakeDownloadPack.Create(AChecksum: Cardinal);
begin
  inherited Create;
  FChecksum := AChecksum;
end;

function TFakeDownloadPack.GetFileName: string;
begin
  Result := '';
end;

function TFakeDownloadPack.GetEntryCount: Integer;
begin
  Result := 0;
end;

function TFakeDownloadPack.GetChecksum: Cardinal;
begin
  Result := FChecksum;
end;

function TFakeDownloadPack.GetLength: Int64;
begin
  Result := 0;
end;

function TFakeDownloadPack.GetIsAddon: Boolean;
begin
  Result := False;
end;

function TFakeDownloadPack.GetReferenced: Boolean;
begin
  Result := False;
end;

procedure TFakeDownloadPack.SetReferenced(AValue: Boolean);
begin
end;

function TFakeDownloadPack.GetHasAddonInfo: Boolean;
begin
  Result := False;
end;

function TFakeDownloadPack.GetAddonInfo: TGameAddonInfo;
begin
  Result := Default(TGameAddonInfo);
end;

function TFakeDownloadPack.EntryName(AIndex: Integer): string;
begin
  Result := '';
end;

function TFakeDownloadPack.FindEntry(const ARelativePath: string): Integer;
begin
  Result := -1;
end;

function TFakeDownloadPack.EntrySize(AIndex: Integer): Int64;
begin
  Result := 0;
end;

function TFakeDownloadPack.ReadEntry(AIndex: Integer): TBytes;
begin
  Result := nil;
end;

end.
