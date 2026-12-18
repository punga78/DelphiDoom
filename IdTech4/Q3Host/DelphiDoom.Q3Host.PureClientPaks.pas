{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the search list of a pure client       }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): files.c         }
{  (FS_PakIsPure, FS_ReorderPurePaks, FS_PureServerSetLoadedPaks,              }
{  FS_PureServerSetReferencedPaks) and cl_parse.c (CL_SystemInfoChanged).      }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.PureClientPaks;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Wad.Fs.Search.Intf,
  DelphiDoom.Wad.GameSearchFilter.Intf,
  DelphiDoom.Q3Host.Pak.Intf, DelphiDoom.Q3Host.PureClient.Intf;

type
  /// <summary>
  ///   The pure client: what the server says about its paks (IQ3PureClient) and, from it, the rule the file system
  ///   follows (IGameSearchFilter). When the list of the server is not empty only the paks on it are searched, the
  ///   folders are not listed and a file of a folder is read only if it is no data (configuration, menus, game
  ///   lists, demos, the ".dat" files); the paks of the server are put first in its order. An empty list is the
  ///   client that is not pure. Differences from the C: the names and the numbers of a list are cut at spaces (the
  ///   quotes of Cmd_TokenizeString are not understood: a pak name has none); at most 4096 entries (MAX_SEARCH_PATHS)
  /// </summary>
  TQ3PureClientPaks = class(TInterfacedObject, IQ3PureClient, IGameSearchFilter)
  strict private
    const
      // MAX_SEARCH_PATHS
      MAX_SEARCH_PATHS = 4096;
    var
      // not owned: the file system and the checksums hold this object (the filter), and they must not be held back
      [weak] FControl: IGameSearchControl;
      [weak] FPaks: IQ3PakChecksums;
      FDemoExtension: string;
      FServerChecksums: TArray<Integer>;
      FServerNames: TArray<string>;
      FReferencedChecksums: TArray<Integer>;
      FReferencedNames: TArray<string>;
      FReordered: Boolean;
      FConnected: Boolean;
    class function Tokens(const AText: AnsiString): TArray<string>; static;
    class function Number(const AToken: string): Integer; static;
    class function Numbers(const AText: AnsiString): TArray<Integer>; static;
    class function EndsWith(const AName, ASuffix: string): Boolean; static;
  public
    /// <summary>
    ///   AControl is the file system (the order of the paks), APaks the references of the paks, which a restart of the
    ///   file system forgets (nil: nothing to forget). EArgumentNilException when AControl is nil
    /// </summary>
    constructor Create(const AControl: IGameSearchControl; const APaks: IQ3PakChecksums);
    /// <summary>
    ///   A file of a folder that a pure client may read, because it is no data: ".cfg", ".menu", ".game", the demos of
    ///   the protocol (ADemoExtension, as ".dm_68") and ".dat"
    /// </summary>
    class function IsConfigurationFile(const AName, ADemoExtension: string): Boolean; static;
    /// <summary>The extension of the demos of the protocol that runs, known after the paks (".dm_68")</summary>
    property DemoExtension: string read FDemoExtension write FDemoExtension;
    /// <summary>IQ3PureClient.SystemInfoChanged</summary>
    procedure SystemInfoChanged(const ASystemInfo: AnsiString);
    /// <summary>IQ3PureClient.SetLoadedPaks</summary>
    procedure SetLoadedPaks(const AChecksums, ANames: AnsiString);
    /// <summary>IQ3PureClient.SetReferencedPaks</summary>
    procedure SetReferencedPaks(const AChecksums, ANames: AnsiString);
    /// <summary>IQ3PureClient.FileSystemRestarted</summary>
    procedure FileSystemRestarted;
    /// <summary>IQ3PureClient.Disconnected</summary>
    procedure Disconnected;
    /// <summary>IQ3PureClient.ConnectedToPureServer</summary>
    function ConnectedToPureServer: Boolean;
    /// <summary>IQ3PureClient.ServerChecksums</summary>
    function ServerChecksums: TArray<Integer>;
    /// <summary>IQ3PureClient.ServerNames</summary>
    function ServerNames: TArray<string>;
    /// <summary>IQ3PureClient.ReferencedChecksums</summary>
    function ReferencedChecksums: TArray<Integer>;
    /// <summary>IQ3PureClient.ReferencedNames</summary>
    function ReferencedNames: TArray<string>;
    /// <summary>IGameSearchFilter.IsRestricted: fs_numServerPaks is not 0</summary>
    function IsRestricted: Boolean;
    /// <summary>IGameSearchFilter.AllowsPack: FS_PakIsPure</summary>
    function AllowsPack(const APack: IGamePack): Boolean;
    /// <summary>IGameSearchFilter.AllowsDirectoryFile</summary>
    function AllowsDirectoryFile(const ARelativePath: string): Boolean;
  end;

implementation

uses
  DelphiDoom.Net.Q3.InfoString;

constructor TQ3PureClientPaks.Create(const AControl: IGameSearchControl; const APaks: IQ3PakChecksums);
begin
  inherited Create;
  if not Assigned(AControl) then
    raise EArgumentNilException.Create('AControl');
  FControl := AControl;
  FPaks := APaks;
end;

class function TQ3PureClientPaks.EndsWith(const AName, ASuffix: string): Boolean;
begin
  Result := (Length(AName) >= Length(ASuffix)) and
    SameText(Copy(AName, Length(AName) - Length(ASuffix) + 1, Length(ASuffix)), ASuffix);
end;

class function TQ3PureClientPaks.IsConfigurationFile(const AName, ADemoExtension: string): Boolean;
begin
  Result := EndsWith(AName, '.cfg') or EndsWith(AName, '.menu') or EndsWith(AName, '.game') or
    ((ADemoExtension <> '') and EndsWith(AName, ADemoExtension)) or EndsWith(AName, '.dat');
end;

// Cmd_TokenizeString: the words of the text, at most MAX_SEARCH_PATHS
class function TQ3PureClientPaks.Tokens(const AText: AnsiString): TArray<string>;
var
  LList: TList<string>;
  LStart, LIndex: Integer;
begin
  LList := TList<string>.Create;
  try
    LIndex := 1;
    while (LIndex <= Length(AText)) and (LList.Count < MAX_SEARCH_PATHS) do
    begin
      while (LIndex <= Length(AText)) and (AText[LIndex] <= ' ') do
        Inc(LIndex);
      if LIndex > Length(AText) then
        Break;
      LStart := LIndex;
      while (LIndex <= Length(AText)) and (AText[LIndex] > ' ') do
        Inc(LIndex);
      LList.Add(string(Copy(AText, LStart, LIndex - LStart)));
    end;
    Result := LList.ToArray;
  finally
    LList.Free;
  end;
end;

// atoi: a sign and digits, what follows is ignored; the 32 bit word wraps
class function TQ3PureClientPaks.Number(const AToken: string): Integer;
var
  LIndex: Integer;
  LValue: Int64;
  LNegative: Boolean;
begin
  LValue := 0;
  LNegative := False;
  LIndex := 1;
  if (LIndex <= Length(AToken)) and CharInSet(AToken[LIndex], ['-', '+']) then
  begin
    LNegative := AToken[LIndex] = '-';
    Inc(LIndex);
  end;
  while (LIndex <= Length(AToken)) and CharInSet(AToken[LIndex], ['0'..'9']) do
  begin
    LValue := (LValue * 10 + Ord(AToken[LIndex]) - Ord('0')) and $FFFFFFFF;
    Inc(LIndex);
  end;
  if LNegative then
    LValue := (-LValue) and $FFFFFFFF;
  Result := Integer(Cardinal(LValue));
end;

class function TQ3PureClientPaks.Numbers(const AText: AnsiString): TArray<Integer>;
var
  LTokens: TArray<string>;
  LIndex: Integer;
begin
  LTokens := Tokens(AText);
  SetLength(Result, Length(LTokens));
  for LIndex := 0 to High(LTokens) do
    Result[LIndex] := Number(LTokens[LIndex]);
end;

procedure TQ3PureClientPaks.SystemInfoChanged(const ASystemInfo: AnsiString);
begin
  SetLoadedPaks(TQ3InfoString.ValueForKey(ASystemInfo, 'sv_paks'), TQ3InfoString.ValueForKey(ASystemInfo, 'sv_pakNames'));
  SetReferencedPaks(TQ3InfoString.ValueForKey(ASystemInfo, 'sv_referencedPaks'),
    TQ3InfoString.ValueForKey(ASystemInfo, 'sv_referencedPakNames'));
  FConnected := Number(string(TQ3InfoString.ValueForKey(ASystemInfo, 'sv_pure'))) <> 0;
end;

procedure TQ3PureClientPaks.SetLoadedPaks(const AChecksums, ANames: AnsiString);
begin
  FServerChecksums := Numbers(AChecksums);
  if Length(FServerChecksums) = 0 then
    if FReordered then
    begin
      // "FS search reorder is required": the file system starts again, in its own order, with nothing referenced
      FReordered := False;
      FControl.ReorderPacks(nil);
      if Assigned(FPaks) then
        FPaks.ClearReferences(0);
      Exit;
    end;
  FServerNames := Tokens(ANames);
end;

procedure TQ3PureClientPaks.SetReferencedPaks(const AChecksums, ANames: AnsiString);
begin
  FReferencedChecksums := Numbers(AChecksums);
  FReferencedNames := Tokens(ANames);
end;

procedure TQ3PureClientPaks.FileSystemRestarted;
begin
  if Length(FServerChecksums) > 0 then
    FReordered := FControl.ReorderPacks(FServerChecksums)
  else
    FControl.ReorderPacks(nil);
end;

procedure TQ3PureClientPaks.Disconnected;
begin
  FConnected := False;
end;

function TQ3PureClientPaks.ConnectedToPureServer: Boolean;
begin
  Result := FConnected;
end;

function TQ3PureClientPaks.ServerChecksums: TArray<Integer>;
begin
  Result := Copy(FServerChecksums);
end;

function TQ3PureClientPaks.ServerNames: TArray<string>;
begin
  Result := Copy(FServerNames);
end;

function TQ3PureClientPaks.ReferencedChecksums: TArray<Integer>;
begin
  Result := Copy(FReferencedChecksums);
end;

function TQ3PureClientPaks.ReferencedNames: TArray<string>;
begin
  Result := Copy(FReferencedNames);
end;

function TQ3PureClientPaks.IsRestricted: Boolean;
begin
  Result := Length(FServerChecksums) > 0;
end;

// NOTE of the C: a pak with the same checksum and another name is accepted too
function TQ3PureClientPaks.AllowsPack(const APack: IGamePack): Boolean;
var
  LChecksum: Integer;
begin
  if not IsRestricted then
    Exit(True);
  for LChecksum in FServerChecksums do
    if LChecksum = Integer(APack.Checksum) then
      Exit(True);
  Result := False;
end;

function TQ3PureClientPaks.AllowsDirectoryFile(const ARelativePath: string): Boolean;
begin
  Result := not IsRestricted or IsConfigurationFile(ARelativePath, FDemoExtension);
end;

end.
