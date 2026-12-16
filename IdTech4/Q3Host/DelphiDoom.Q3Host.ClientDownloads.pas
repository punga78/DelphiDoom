{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the downloads of a client              }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cl_main.c       }
{  (CL_DownloadsComplete, CL_BeginDownload, CL_NextDownload,                   }
{  CL_InitDownloads), cl_parse.c (CL_ParseDownload) and files.c                }
{  (FS_ComparePaks). Copyright (C) 1999-2005 Id Software, Inc. This unit is    }
{  derived from the Quake III Arena source code and is therefore available     }
{  under the GNU General Public License, version 2 or (at your option) any     }
{  later version.                                                              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ClientDownloads;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.Wad.Fs.Intf,
  DelphiDoom.Q3Host.Download.Intf, DelphiDoom.Q3Host.Pak.Intf, DelphiDoom.Q3Host.PureClient.Intf;

type
  /// <summary>What the downloads of a client are given</summary>
  TQ3ClientDownloadSettings = record
    /// <summary>The files below fs_homepath: where the paks are written</summary>
    Files: IQ3DownloadFiles;
    /// <summary>The file system, restarted after the paks arrive, and the paks it has now</summary>
    FileSystem: IGameFileSystem;
    /// <summary>What the gamestate said about the paks of the server (the paks referenced)</summary>
    Pure: IQ3PureClient;
    /// <summary>The references of the paks, which a restart of the file system forgets; nil: nothing to forget</summary>
    Paks: IQ3PakChecksums;
    /// <summary>Opens a downloaded file to see that it is a pak and which checksum it has</summary>
    PackLoader: IGamePackLoader;
    /// <summary>cl_allowDownload; nil: not allowed</summary>
    AllowDownload: TFunc<Boolean>;
    /// <summary>CL_AddReliableCommand</summary>
    SendCommand: TProc<AnsiString>;
    /// <summary>Com_Printf</summary>
    Print: TProc<AnsiString>;
    /// <summary>The folders whose pak0..pak8 are never downloaded (FS_idPak)</summary>
    IdPakFolders: TArray<string>;
  end;

  /// <summary>
  ///   The paks a server references and the client lacks, asked for one by one ("download name", then "nextdl n" for every
  ///   block, "stopdl" when something is wrong). Each file is written as "name.tmp" and renamed when it is whole; when
  ///   the last one is in, the file system starts again to see the new paks and "donedl" asks the server for the
  ///   gamestate again, which tells the client that it has what it needs. Differences from the C, which trusts
  ///   whatever arrives: a file whose size is not the one of block 0, that is not a pak, or whose checksum is not the
  ///   one the server gave, is deleted and the download fails (a client that is cheated by a wrong checksum would
  ///   otherwise ask again for ever); a pak that was fetched and is still missing at the next gamestate fails too;
  ///   a failure prints "Download failed: ..." and the owner has to leave the server; the progress variables
  ///   (cl_downloadName, cl_downloadSize, cl_downloadCount, cl_downloadTime) are not kept
  /// </summary>
  // stile-ok: S05 il record delle impostazioni e' usato solo da questa classe
  TQ3ClientDownloads = class(TInterfacedObject, IQ3ClientDownloads, IQ3ClientDownloadBlocks)
  strict private
    type
      TNeeded = record
        Remote: string;
        Local: string;
        Checksum: Integer;
      end;
    var
      FSettings: TQ3ClientDownloadSettings;
      FQueue: TList<TNeeded>;
      FFetched: TList<string>;
      FCurrent: TNeeded;
      FHasCurrent: Boolean;
      FStream: TStream;
      FBlock: Integer;
      FCount: Int64;
      FSize: Int64;
      FBusy: Boolean;
      FRestart: Boolean;
      FFailed: Boolean;
    function Compare(ADownloadList: Boolean; out AMissing: string): TArray<TNeeded>;
    function HasPak(AChecksum: Integer): Boolean;
    procedure Say(const AText: string);
    procedure Send(const ACommand: AnsiString);
    procedure BeginDownload(const ANeeded: TNeeded);
    procedure NextDownload;
    procedure DownloadsComplete;
    procedure Finish;
    procedure Fail(const AReason: string);
    procedure CloseCurrent(ADiscard: Boolean);
    function PakChecksumOf(const ALocalName: string; out AChecksum: Integer): Boolean;
  public
    /// <summary>EArgumentNilException when a service the downloads cannot do without is not given</summary>
    constructor Create(const ASettings: TQ3ClientDownloadSettings);
    destructor Destroy; override;
    /// <summary>CL_InitDownloads</summary>
    function Start: Boolean;
    /// <summary>A download runs, or the client waits for the gamestate that "donedl" asks for</summary>
    function IsActive: Boolean;
    /// <summary>A download failed: the owner has to leave the server</summary>
    function HasFailed: Boolean;
    /// <summary>The server said no: Com_Error(ERR_DROP) of the C, here the download fails with the text</summary>
    procedure Refused(const AServerText: string);
    /// <summary>CL_Disconnect: the file that was coming is dropped and the lists forgotten</summary>
    procedure Cancel;
    /// <summary>CL_ParseDownload</summary>
    procedure Block(ABlock, ATotalSize: Integer; const AData: TBytes);
  end;

implementation

uses
  DelphiDoom.Q3Host.IdPaks;

resourcestring
  SNoServices = 'TQ3ClientDownloads.Create: %s is nil';
  SMissingWarning = #10'WARNING: You are missing some files referenced by the server:'#10'%s' +
    'You might not be able to join the game'#10'Go to the setting menu to turn on autodownload, or get the file elsewhere'#10#10;
  SNeedPaks = 'Need paks: %s'#10;
  SNoRequest = 'Server sending download, but no download was requested'#10;
  SCouldNotCreate = 'Could not create %s'#10;
  SFailed = 'Download failed: %s'#10;
  SWrongSize = 'the file "%s" is %d bytes long and the server said %d';
  SNotAPak = 'the file "%s" is not a pak';
  SWrongChecksum = 'the pak "%s" has the checksum %d and the server said %d';
  SCannotRename = 'the file "%s" cannot be put in place';
  SStillMissing = 'the pak "%s" is still missing after it was downloaded';

constructor TQ3ClientDownloads.Create(const ASettings: TQ3ClientDownloadSettings);
begin
  inherited Create;
  if not Assigned(ASettings.Files) then
    raise EArgumentNilException.CreateFmt(SNoServices, ['Files']);
  if not Assigned(ASettings.FileSystem) then
    raise EArgumentNilException.CreateFmt(SNoServices, ['FileSystem']);
  if not Assigned(ASettings.Pure) then
    raise EArgumentNilException.CreateFmt(SNoServices, ['Pure']);
  if not Assigned(ASettings.PackLoader) then
    raise EArgumentNilException.CreateFmt(SNoServices, ['PackLoader']);
  if not Assigned(ASettings.SendCommand) then
    raise EArgumentNilException.CreateFmt(SNoServices, ['SendCommand']);
  FSettings := ASettings;
  FQueue := TList<TNeeded>.Create;
  FFetched := TList<string>.Create;
end;

destructor TQ3ClientDownloads.Destroy;
begin
  CloseCurrent(True);
  FFetched.Free;
  FQueue.Free;
  inherited Destroy;
end;

procedure TQ3ClientDownloads.Say(const AText: string);
begin
  if Assigned(FSettings.Print) then
    FSettings.Print(AnsiString(AText));
end;

procedure TQ3ClientDownloads.Send(const ACommand: AnsiString);
begin
  FSettings.SendCommand(ACommand);
end;

function TQ3ClientDownloads.HasPak(AChecksum: Integer): Boolean;
var
  LChecksum: Cardinal;
begin
  for LChecksum in FSettings.FileSystem.PackChecksums do
    if Integer(LChecksum) = AChecksum then
      Exit(True);
  Result := False;
end;

// FS_ComparePaks: the paks of the server that the search list lacks. The list for the download is
// "@remote@local..." in the C; here the items themselves. The text for people is only the names
function TQ3ClientDownloads.Compare(ADownloadList: Boolean; out AMissing: string): TArray<TNeeded>;
var
  LChecksums: TArray<Integer>;
  LNames: TArray<string>;
  LIndex: Integer;
  LItem: TNeeded;
  LList: TList<TNeeded>;
begin
  AMissing := '';
  LChecksums := FSettings.Pure.ReferencedChecksums;
  LNames := FSettings.Pure.ReferencedNames;
  LList := TList<TNeeded>.Create;
  try
    for LIndex := 0 to High(LChecksums) do
    begin
      // never autodownload any of the paks of the game
      if (LIndex <= High(LNames)) and TQ3IdPaks.Matches(LNames[LIndex], FSettings.IdPakFolders) then
        Continue;
      if HasPak(LChecksums[LIndex]) or (LIndex > High(LNames)) or (LNames[LIndex] = '') then
        Continue;
      LItem.Remote := LNames[LIndex] + '.pk3';
      LItem.Checksum := LChecksums[LIndex];
      // do we have one with the same name? it has to go to another name, with the checksum in it
      if FSettings.Files.Exists(LItem.Remote) then
      begin
        LItem.Local := Format('%s.%s.pk3', [LNames[LIndex], LowerCase(IntToHex(LChecksums[LIndex], 8))]);
        AMissing := AMissing + LItem.Remote + ' (local file exists with wrong checksum)'#10;
      end
      else
      begin
        LItem.Local := LItem.Remote;
        AMissing := AMissing + LItem.Remote + #10;
      end;
      LList.Add(LItem);
    end;
    if ADownloadList then
      Result := LList.ToArray
    else
      Result := nil;
  finally
    LList.Free;
  end;
end;

function TQ3ClientDownloads.Start: Boolean;
var
  LMissing: string;
  LNeeded: TArray<TNeeded>;
  LItem: TNeeded;
begin
  // a new gamestate: what "donedl" asked for is here
  FBusy := False;
  FRestart := False;
  FQueue.Clear;
  Result := False;
  if not Assigned(FSettings.AllowDownload) or not FSettings.AllowDownload() then
  begin
    // autodownload is disabled on the client, but it is possible that some referenced files on the server are missing
    Compare(False, LMissing);
    if LMissing <> '' then
      Say(Format(SMissingWarning, [LMissing]));
    Exit;
  end;
  LNeeded := Compare(True, LMissing);
  if Length(LNeeded) = 0 then
    Exit;
  FBusy := True;
  // a pak that was fetched and is not in the search list at once would be asked for again and again
  for LItem in LNeeded do
    if FFetched.Contains(LItem.Remote) then
    begin
      Fail(Format(SStillMissing, [LItem.Remote]));
      Exit(True);
    end;
  Say(Format(SNeedPaks, [StringReplace(Trim(LMissing), #10, ' ', [rfReplaceAll])]));
  FQueue.AddRange(LNeeded);
  NextDownload;
  Result := True;
end;

function TQ3ClientDownloads.IsActive: Boolean;
begin
  Result := FBusy;
end;

function TQ3ClientDownloads.HasFailed: Boolean;
begin
  Result := FFailed;
end;

// CL_BeginDownload
procedure TQ3ClientDownloads.BeginDownload(const ANeeded: TNeeded);
begin
  FCurrent := ANeeded;
  FHasCurrent := True;
  // starting a new file
  FBlock := 0;
  FCount := 0;
  FSize := 0;
  Send(AnsiString('download ' + ANeeded.Remote));
end;

// CL_NextDownload: a download completed or failed
procedure TQ3ClientDownloads.NextDownload;
var
  LNeeded: TNeeded;
begin
  if FQueue.Count > 0 then
  begin
    LNeeded := FQueue[0];
    FQueue.Delete(0);
    BeginDownload(LNeeded);
    // we possibly download a pak: the file system starts again at the end
    FRestart := True;
    Exit;
  end;
  DownloadsComplete;
end;

// CL_DownloadsComplete: here only the part that follows a download; nothing to load otherwise (the owner goes on)
procedure TQ3ClientDownloads.DownloadsComplete;
begin
  if not FRestart then
    Exit;
  FRestart := False;
  // we possibly downloaded a pak: restart the file system to load it; the paks of the server go first again and
  // nothing is referenced
  FSettings.FileSystem.Restart;
  FSettings.Pure.FileSystemRestarted;
  if Assigned(FSettings.Paks) then
    FSettings.Paks.ClearReferences(0);
  // inform the server so we get new gamestate info; the client waits for it (FBusy stays set)
  Send('donedl');
end;

procedure TQ3ClientDownloads.CloseCurrent(ADiscard: Boolean);
begin
  FreeAndNil(FStream);
  if ADiscard and FHasCurrent then
    FSettings.Files.Discard(FCurrent.Local);
  FHasCurrent := False;
end;

procedure TQ3ClientDownloads.Fail(const AReason: string);
begin
  Say(Format(SFailed, [AReason]));
  CloseCurrent(True);
  FQueue.Clear;
  FRestart := False;
  FFailed := True;
  // the server stops sending
  Send('stopdl');
end;

procedure TQ3ClientDownloads.Refused(const AServerText: string);
begin
  if FFailed then
    Exit;
  Fail(Trim(AServerText));
end;

procedure TQ3ClientDownloads.Cancel;
begin
  CloseCurrent(True);
  FQueue.Clear;
  FFetched.Clear;
  FBusy := False;
  FRestart := False;
  FFailed := False;
end;

// the checksum a pak has (pack_t.checksum); False if the file is not a pak. The pak is let go before the file is moved
function TQ3ClientDownloads.PakChecksumOf(const ALocalName: string; out AChecksum: Integer): Boolean;
var
  LPack: IGamePack;
begin
  AChecksum := 0;
  LPack := FSettings.PackLoader.Load(FSettings.Files.TemporaryPath(ALocalName));
  Result := Assigned(LPack);
  if Result then
    AChecksum := Integer(LPack.Checksum);
end;

// a zero length block is the end of the file: the file is checked and put in place
procedure TQ3ClientDownloads.Finish;
var
  LChecksum: Integer;
  LItem: TNeeded;
begin
  LItem := FCurrent;
  FreeAndNil(FStream);
  if FCount <> FSize then
  begin
    Fail(Format(SWrongSize, [LItem.Remote, FCount, FSize]));
    Exit;
  end;
  if not PakChecksumOf(LItem.Local, LChecksum) then
  begin
    Fail(Format(SNotAPak, [LItem.Remote]));
    Exit;
  end;
  if LChecksum <> LItem.Checksum then
  begin
    Fail(Format(SWrongChecksum, [LItem.Remote, LChecksum, LItem.Checksum]));
    Exit;
  end;
  // FS_SV_Rename
  if not FSettings.Files.Commit(LItem.Local) then
  begin
    Fail(Format(SCannotRename, [LItem.Remote]));
    Exit;
  end;
  FHasCurrent := False;
  FFetched.Add(LItem.Remote);
  // get another file if needed
  NextDownload;
end;

procedure TQ3ClientDownloads.Block(ABlock, ATotalSize: Integer; const AData: TBytes);
begin
  // block zero is special, contains the size of the file
  if ABlock = 0 then
    FSize := ATotalSize;
  if FFailed or (ABlock <> FBlock) then
    Exit;
  // open the file if not opened yet
  if not Assigned(FStream) then
  begin
    if not FHasCurrent then
    begin
      Say(SNoRequest);
      Send('stopdl');
      Exit;
    end;
    FStream := FSettings.Files.CreateTemporary(FCurrent.Local);
    if not Assigned(FStream) then
    begin
      Say(Format(SCouldNotCreate, [FCurrent.Local + '.tmp']));
      Send('stopdl');
      FHasCurrent := False;
      NextDownload;
      Exit;
    end;
  end;
  if Length(AData) > 0 then
    FStream.WriteBuffer(AData[0], Length(AData));
  Send(AnsiString('nextdl ' + IntToStr(FBlock)));
  Inc(FBlock);
  Inc(FCount, Length(AData));
  if Length(AData) = 0 then
    Finish;
end;

end.
