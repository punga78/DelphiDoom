{******************************************************************************}
{                                                                              }
{  DelphiDoom: WAD library - file system of id Tech 4: a pak (pack_t)          }
{                                                                              }
{  Port of the file system of Doom 3 (id Software, GPL v3): pack_t and         }
{  LoadZipFile (framework\FileSystem.cpp). Copyright (C) 1999-2011 id          }
{  Software LLC, a ZeniMax Media company.                                      }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software). This unit is derived     }
{  from it and is therefore available under the GNU General Public License,    }
{  version 3 or (at your option) any later version, with the additional terms  }
{  of the Doom 3 Source Code License (Reference\doom3\COPYING.txt:             }
{  preservation of legal notices and trademarks, no use of the licensors'      }
{  names for publicity, warranty disclaimer). The repository as a whole is     }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Wad.Fs.Pack;

{$I DelphiDoom.Wad.inc}

interface

uses
  System.SysUtils, DelphiDoom.Wad.Zip.Intf, DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Intf;

type
  /// <summary>
  ///   A pak: the entries of a ZIP (read by TZipFileSource, not by a second ZIP reader) with the names
  ///   as the file system compares them and the hash table of the original, in which the entry added
  ///   last comes first. The checksum is the one of LoadZipFile.
  /// </summary>
  TGamePack = class(TInterfacedObject, IGamePack, IGamePackHeaderCrcs)
  strict private
    FArchive: IZipArchive;
    FLength: Int64;
    FNames: TArray<string>;
    FBuckets: array of TArray<Integer>;
    FChecksum: Cardinal;
    FHeaderCrcs: TArray<Cardinal>;
    FIsAddon: Boolean;
    FReferenced: Boolean;
    FHasAddonInfo: Boolean;
    FAddonInfo: TGameAddonInfo;
    procedure ReadAddonConfig;
  public
    /// <summary>ALength is the size of the file of the pak</summary>
    constructor Create(const AArchive: IZipArchive; ALength: Int64);
    /// <summary>
    /// Returns the name of the ZIP archive file.
    /// </summary>
    function GetFileName: string;
    /// <summary>
    /// Returns the number of entries in the archive.
    /// </summary>
    function GetEntryCount: Integer;
    /// <summary>
    /// Returns the MD4 block checksum computed in the constructor from the CRC-32 values of the
    /// non-empty entries.
    /// </summary>
    function GetChecksum: Cardinal;
    /// <summary>
    /// Returns the size of the pak file given at creation.
    /// </summary>
    function GetLength: Int64;
    /// <summary>
    /// True if the archive contains an addon.conf entry.
    /// </summary>
    function GetIsAddon: Boolean;
    /// <summary>
    /// Returns the referenced flag, false until a read marks it.
    /// </summary>
    function GetReferenced: Boolean;
    /// <summary>
    /// Marks the pak as referenced or not.
    /// </summary>
    procedure SetReferenced(AValue: Boolean);
    /// <summary>
    /// True if addon.conf was found and parsed successfully.
    /// </summary>
    function GetHasAddonInfo: Boolean;
    /// <summary>
    /// Returns the parsed addon.conf, or an empty record if there is none.
    /// </summary>
    function GetAddonInfo: TGameAddonInfo;
    /// <summary>
    /// Returns the entry name in lower case with forward slashes; no range check beyond the array's
    /// own.
    /// </summary>
    function EntryName(AIndex: Integer): string;
    /// <summary>
    /// Looks the path up in the 1024-bucket hash of the names, scanning the bucket from its last
    /// entry so that a later duplicate wins.
    /// </summary>
    /// <returns>The entry index, or -1.</returns>
    function FindEntry(const ARelativePath: string): Integer;
    /// <summary>
    /// Uncompressed size read from the archive.
    /// </summary>
    function EntrySize(AIndex: Integer): Int64;
    /// <summary>
    /// Uncompressed bytes read from the archive.
    /// </summary>
    function ReadEntry(AIndex: Integer): TBytes;
    /// <summary>IGamePackHeaderCrcs: the CRC-32 of the entries that are not empty, in the order of the ZIP</summary>
    function HeaderCrcs: TArray<Cardinal>;
  end;

implementation

uses
  DelphiDoom.Wad.Fs.Paths, DelphiDoom.Wad.Fs.AddonParser, DelphiDoom.IdLib.Hashing.Md4;

{ TGamePack }

constructor TGamePack.Create(const AArchive: IZipArchive; ALength: Int64);
var
  LIndex, LHash, LCount: Integer;
  LName: string;
  LCrcs: TArray<Cardinal>;
  LEmpty: Cardinal;
begin
  inherited Create;
  FArchive := AArchive;
  FLength := ALength;
  SetLength(FNames, AArchive.ArchiveEntryCount);
  SetLength(FBuckets, GAMEFS_FILE_HASH_SIZE);
  SetLength(LCrcs, AArchive.ArchiveEntryCount);
  LCount := 0;
  for LIndex := 0 to High(FNames) do
  begin
    LName := AArchive.ArchiveEntryName(LIndex);
    if AArchive.ArchiveEntrySize(LIndex) > 0 then
    begin
      LCrcs[LCount] := AArchive.ArchiveEntryCrc(LIndex);
      Inc(LCount);
    end;
    LHash := TGameFsPaths.HashFileName(LName);
    FNames[LIndex] := StringReplace(TGameFsPaths.ToLowerAscii(LName), '\', '/', [rfReplaceAll]);
    SetLength(FBuckets[LHash], Length(FBuckets[LHash]) + 1);
    FBuckets[LHash][High(FBuckets[LHash])] := LIndex;
  end;
  FIsAddon := FindEntry(GAMEFS_ADDON_CONFIG) >= 0;
  if FIsAddon then
    ReadAddonConfig;
  SetLength(LCrcs, LCount);
  FHeaderCrcs := Copy(LCrcs);
  if LCount > 0 then
    FChecksum := TIdMd4.BlockChecksum(LCrcs[0], 4 * LCount)
  else
  begin
    LEmpty := 0;
    FChecksum := TIdMd4.BlockChecksum(LEmpty, 0);
  end;
end;

function TGamePack.GetFileName: string;
begin
  Result := FArchive.ArchiveName;
end;

function TGamePack.GetEntryCount: Integer;
begin
  Result := Length(FNames);
end;

function TGamePack.HeaderCrcs: TArray<Cardinal>;
begin
  Result := Copy(FHeaderCrcs);
end;

function TGamePack.GetChecksum: Cardinal;
begin
  Result := FChecksum;
end;

function TGamePack.GetLength: Int64;
begin
  Result := FLength;
end;

function TGamePack.GetIsAddon: Boolean;
begin
  Result := FIsAddon;
end;

procedure TGamePack.ReadAddonConfig;
var
  LBytes: TBytes;
  LText: AnsiString;
begin
  // may be just an empty file if you don't bother about the mapDef
  LBytes := ReadEntry(FindEntry(GAMEFS_ADDON_CONFIG));
  if Length(LBytes) = 0 then
    Exit;
  SetLength(LText, Length(LBytes));
  Move(LBytes[0], LText[1], Length(LBytes));
  FHasAddonInfo := TGameAddonParser.Parse(LText, FAddonInfo);
  if not FHasAddonInfo then
    FAddonInfo := Default(TGameAddonInfo);
end;

function TGamePack.GetHasAddonInfo: Boolean;
begin
  Result := FHasAddonInfo;
end;

function TGamePack.GetAddonInfo: TGameAddonInfo;
begin
  Result := FAddonInfo;
end;

function TGamePack.GetReferenced: Boolean;
begin
  Result := FReferenced;
end;

procedure TGamePack.SetReferenced(AValue: Boolean);
begin
  FReferenced := AValue;
end;

function TGamePack.EntryName(AIndex: Integer): string;
begin
  Result := FNames[AIndex];
end;

function TGamePack.FindEntry(const ARelativePath: string): Integer;
var
  LBucket: TArray<Integer>;
  LPosition: Integer;
begin
  LBucket := FBuckets[TGameFsPaths.HashFileName(ARelativePath)];
  // the chain of the original starts with the entry added last
  for LPosition := High(LBucket) downto 0 do
    if TGameFsPaths.NamesEqual(FNames[LBucket[LPosition]], ARelativePath) then
      Exit(LBucket[LPosition]);
  Result := -1;
end;

function TGamePack.EntrySize(AIndex: Integer): Int64;
begin
  Result := FArchive.ArchiveEntrySize(AIndex);
end;

function TGamePack.ReadEntry(AIndex: Integer): TBytes;
begin
  Result := FArchive.ReadArchiveEntry(AIndex);
end;

end.
