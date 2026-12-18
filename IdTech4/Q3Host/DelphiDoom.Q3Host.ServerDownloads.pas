{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the downloads a server serves          }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): sv_client.c     }
{  (SV_CloseDownload, SV_StopDownload_f, SV_NextDownload_f,                    }
{  SV_BeginDownload_f, SV_WriteDownloadToClient). Copyright (C) 1999-2005 Id   }
{  Software, Inc. This unit is derived from the Quake III Arena source code    }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ServerDownloads;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.Net.Q3.Message,
  DelphiDoom.Q3Host.Download.Intf;

type
  /// <summary>What the downloads of a server are given</summary>
  TQ3ServerDownloadSettings = record
    /// <summary>The files below fs_homepath and fs_basepath; nil: nothing is served</summary>
    Files: IQ3DownloadFiles;
    /// <summary>
    ///   sv_allowDownload->integer with the bits of ioquake3: the file is served only with bit 1 and without bit 4
    ///   (DLF_NO_UDP: only over HTTP, sv_dlURL); nil: 0, not allowed
    /// </summary>
    AllowDownload: TFunc<Integer>;
    /// <summary>sv_pure: only changes the text of the refusal</summary>
    IsPure: TFunc<Boolean>;
    /// <summary>sv_maxRate (0: no limit)</summary>
    MaxRate: TFunc<Integer>;
    /// <summary>
    ///   sv_referencedPakNames, the paks "folder/name" of the level that runs, separated by spaces. A file that is not
    ///   one of them (with ".pk3") is not served, as ioquake3 does; nil: any ".pk3" below the folders is served
    /// </summary>
    ReferencedNames: TFunc<AnsiString>;
    /// <summary>The folders whose pak0..pak8 are the ones of the game and are never sent (FS_idPak)</summary>
    IdPakFolders: TArray<string>;
    /// <summary>Com_Printf</summary>
    Print: TProc<AnsiString>;
    /// <summary>MAX_DOWNLOAD_BLKSIZE; 0: 1024 (ioquake3; Quake III 1.32 has 2048)</summary>
    BlockSize: Integer;
    /// <summary>MAX_DOWNLOAD_WINDOW: the blocks that may be sent before the client acknowledges; 0: 48 (ioquake3; 1.32 has 8)</summary>
    Window: Integer;
  end;

  /// <summary>
  ///   The file a client asks for, in blocks: "download name" opens it, every packet of the client carries a part of it
  ///   (WriteTo, at the end of the message of a snapshot) and "nextdl n" acknowledges a block. A block that is not
  ///   acknowledged for a second is sent again; a block of size 0 ends the file. The state of every slot is its own;
  ///   nothing here knows the server. Differences from the C: only the paks the server lists in sv_referencedPakNames
  ///   are served (1.32 serves any path); the names of the id paks are compared without the ".pk3" (1.32 compares
  ///   "baseq3/pak0.pk3" with "baseq3/pak0" and never matches); the block size and the window are the ones of ioquake3
  /// </summary>
  // stile-ok: S05 il record delle impostazioni e' usato solo da questa classe
  TQ3ServerDownloads = class
  strict private
    const
      DEFAULT_BLOCK_SIZE = 1024;
      DEFAULT_WINDOW = 48;
      MAX_QPATH = 64;
      RESEND_MILLISECONDS = 1000;
      MIN_MAX_RATE = 1000;
    type
      TSlot = class
      public
        Name: string;
        Stream: TStream;
        Size: Int64;
        Count: Int64;
        ClientBlock: Integer;
        CurrentBlock: Integer;
        XmitBlock: Integer;
        Blocks: TArray<TBytes>;
        EndOfFile: Boolean;
        SendTime: Integer;
        destructor Destroy; override;
      end;
    var
      FSettings: TQ3ServerDownloadSettings;
      FSlots: TObjectDictionary<Integer, TSlot>;
    function SlotOf(AClient: Integer): TSlot;
    function IsIdPak(const AName: string): Boolean;
    function IsReferenced(const AName: string): Boolean;
    function MissionPackName(const AName: string): Boolean;
    procedure Say(const AText: AnsiString);
    procedure Refuse(AMessage: TQ3Message; const AText: string);
    function Open(AClient: Integer; ASlot: TSlot; AMessage: TQ3Message): Boolean;
    procedure ReadBlocks(ASlot: TSlot);
    function BlocksPerSnapshot(ARate, ASnapshotMsec: Integer): Integer;
  public
    /// <summary>EArgumentNilException when the settings have no Files</summary>
    constructor Create(const ASettings: TQ3ServerDownloadSettings);
    destructor Destroy; override;
    /// <summary>SV_BeginDownload_f: AName is Cmd_Argv(1); the file is opened by the next WriteTo</summary>
    procedure Request(AClient: Integer; const AName: string);
    /// <summary>SV_StopDownload_f</summary>
    procedure Stop(AClient: Integer);
    /// <summary>
    ///   SV_NextDownload_f: the client acknowledged block ABlock. False when it is not the block the server waits for
    ///   (the C drops the client with "broken download")
    /// </summary>
    function Acknowledge(AClient, ABlock, ATime: Integer): Boolean;
    /// <summary>SV_CloseDownload: the file is closed and the blocks forgotten (a client dropped, a new connection)</summary>
    procedure Close(AClient: Integer);
    /// <summary>A file is being sent to the client</summary>
    function IsDownloading(AClient: Integer): Boolean;
    /// <summary>
    ///   SV_WriteDownloadToClient: opens the file if a name is waiting (or writes the refusal) and appends the blocks
    ///   that fit in a snapshot at the rate of the client to AMessage. ARate is cl->rate, ASnapshotMsec the
    ///   interval of its snapshots, ATime svs.time
    /// </summary>
    procedure WriteTo(AClient: Integer; AMessage: TQ3Message; ATime, ARate, ASnapshotMsec: Integer);
  end;

implementation

uses
  System.Math, System.StrUtils, DelphiDoom.Net.Q3.Types, DelphiDoom.Wad.Fs.Paths, DelphiDoom.Q3Host.IdPaks;

resourcestring
  SNoFiles = 'TQ3ServerDownloads.Create: no files';
  SMissionPack = 'Cannot autodownload Team Arena file "%s"'#10'The Team Arena mission pack can be found in your local game store.';
  SIdPak = 'Cannot autodownload id pk3 file "%s"';
  SDisabledPure = 'Could not download "%s" because autodownloading is disabled on the server.'#10#10 +
    'You will need to get this file elsewhere before you can connect to this pure server.'#10;
  SDisabled = 'Could not download "%s" because autodownloading is disabled on the server.'#10#10 +
    'The server you are connecting to is not a pure server, set autodownload to No in your settings and you might be able to join the game anyway.'#10;
  SNotFound = 'File "%s" not found on server for autodownloading.'#10;

{ TQ3ServerDownloads.TSlot }

destructor TQ3ServerDownloads.TSlot.Destroy;
begin
  Stream.Free;
  inherited Destroy;
end;

{ TQ3ServerDownloads }

constructor TQ3ServerDownloads.Create(const ASettings: TQ3ServerDownloadSettings);
begin
  inherited Create;
  if not Assigned(ASettings.Files) then
    raise EArgumentNilException.Create(SNoFiles);
  FSettings := ASettings;
  if FSettings.BlockSize <= 0 then
    FSettings.BlockSize := DEFAULT_BLOCK_SIZE;
  if FSettings.Window <= 0 then
    FSettings.Window := DEFAULT_WINDOW;
  FSlots := TObjectDictionary<Integer, TSlot>.Create([doOwnsValues]);
end;

destructor TQ3ServerDownloads.Destroy;
begin
  FSlots.Free;
  inherited Destroy;
end;

procedure TQ3ServerDownloads.Say(const AText: AnsiString);
begin
  if Assigned(FSettings.Print) then
    FSettings.Print(AText);
end;

function TQ3ServerDownloads.SlotOf(AClient: Integer): TSlot;
begin
  if not FSlots.TryGetValue(AClient, Result) then
  begin
    Result := TSlot.Create;
    SetLength(Result.Blocks, FSettings.Window);
    FSlots.Add(AClient, Result);
  end;
end;

function TQ3ServerDownloads.IsIdPak(const AName: string): Boolean;
begin
  Result := TQ3IdPaks.Matches(AName, FSettings.IdPakFolders);
end;

function TQ3ServerDownloads.MissionPackName(const AName: string): Boolean;
begin
  Result := StartsText('missionpack/', AName) or StartsText('missionpack\', AName);
end;

function TQ3ServerDownloads.IsReferenced(const AName: string): Boolean;
var
  LName, LItem: string;
  LList: TArray<string>;
begin
  if not Assigned(FSettings.ReferencedNames) then
    Exit(True);
  LName := AName;
  if (Length(LName) > 4) and SameText(Copy(LName, Length(LName) - 3, 4), '.pk3') then
    SetLength(LName, Length(LName) - 4)
  else
    Exit(False);
  LList := string(FSettings.ReferencedNames()).Split([' '], TStringSplitOptions.ExcludeEmpty);
  for LItem in LList do
    if TGameFsPaths.NamesEqual(LItem, LName) then
      Exit(True);
  Result := False;
end;

procedure TQ3ServerDownloads.Request(AClient: Integer; const AName: string);
var
  LSlot: TSlot;
begin
  // kill any existing download
  Close(AClient);
  // downloadName is not empty now: WriteTo sees it and opens the file itself
  LSlot := SlotOf(AClient);
  LSlot.Name := Copy(AName, 1, MAX_QPATH - 1);
end;

procedure TQ3ServerDownloads.Close(AClient: Integer);
var
  LSlot: TSlot;
  LIndex: Integer;
begin
  if not FSlots.TryGetValue(AClient, LSlot) then
    Exit;
  FreeAndNil(LSlot.Stream);
  LSlot.Name := '';
  for LIndex := 0 to High(LSlot.Blocks) do
    LSlot.Blocks[LIndex] := nil;
  LSlot.Size := 0;
  LSlot.Count := 0;
  LSlot.ClientBlock := 0;
  LSlot.CurrentBlock := 0;
  LSlot.XmitBlock := 0;
  LSlot.EndOfFile := False;
end;

procedure TQ3ServerDownloads.Stop(AClient: Integer);
var
  LSlot: TSlot;
begin
  if FSlots.TryGetValue(AClient, LSlot) and (LSlot.Name <> '') then
    Say(AnsiString(Format('clientDownload: %d : file "%s" aborted'#10, [AClient, LSlot.Name])));
  Close(AClient);
end;

function TQ3ServerDownloads.IsDownloading(AClient: Integer): Boolean;
var
  LSlot: TSlot;
begin
  Result := FSlots.TryGetValue(AClient, LSlot) and (LSlot.Name <> '');
end;

function TQ3ServerDownloads.Acknowledge(AClient, ABlock, ATime: Integer): Boolean;
var
  LSlot: TSlot;
begin
  LSlot := SlotOf(AClient);
  if ABlock <> LSlot.ClientBlock then
    Exit(False);
  Result := True;
  // find out if we are done: a block of length 0 is the end of the file
  if Length(LSlot.Blocks[LSlot.ClientBlock mod FSettings.Window]) = 0 then
  begin
    Say(AnsiString(Format('clientDownload: %d : file "%s" completed'#10, [AClient, LSlot.Name])));
    Close(AClient);
    Exit;
  end;
  LSlot.SendTime := ATime;
  Inc(LSlot.ClientBlock);
end;

procedure TQ3ServerDownloads.Refuse(AMessage: TQ3Message; const AText: string);
begin
  AMessage.WriteByte(Q3_SVC_DOWNLOAD);
  // the client expects block zero
  AMessage.WriteShort(0);
  // illegal file size
  AMessage.WriteLong(-1);
  AMessage.WriteString(AnsiString(AText));
end;

// returns False when the file cannot be sent (the refusal is written)
function TQ3ServerDownloads.Open(AClient: Integer; ASlot: TSlot; AMessage: TQ3Message): Boolean;
var
  LIdPak, LMissionPack: Boolean;
  LText: string;
  LAllowed: Boolean;
  LFlags: Integer;
begin
  Say(AnsiString(Format('clientDownload: %d : begining "%s"'#10, [AClient, ASlot.Name])));
  LMissionPack := MissionPackName(ASlot.Name) and IsIdPak(ASlot.Name);
  LIdPak := LMissionPack or IsIdPak(ASlot.Name);
  LFlags := 0;
  if Assigned(FSettings.AllowDownload) then
    LFlags := FSettings.AllowDownload();
  // ioquake3: DLF_ENABLE, and not DLF_NO_UDP
  LAllowed := ((LFlags and 1) <> 0) and ((LFlags and 4) = 0);
  if not LAllowed or LIdPak or not IsReferenced(ASlot.Name) then
  begin
    if LIdPak then
    begin
      Say(AnsiString(Format('clientDownload: %d : "%s" cannot download id pk3 files'#10, [AClient, ASlot.Name])));
      if LMissionPack then
        LText := Format(SMissionPack, [ASlot.Name])
      else
        LText := Format(SIdPak, [ASlot.Name]);
    end
    else if not LAllowed then
    begin
      Say(AnsiString(Format('clientDownload: %d : "%s" download disabled', [AClient, ASlot.Name])));
      if Assigned(FSettings.IsPure) and FSettings.IsPure() then
        LText := Format(SDisabledPure, [ASlot.Name])
      else
        LText := Format(SDisabled, [ASlot.Name]);
    end
    else
    begin
      Say(AnsiString(Format('clientDownload: %d : "%s" file not found on server'#10, [AClient, ASlot.Name])));
      LText := Format(SNotFound, [ASlot.Name]);
    end;
    Refuse(AMessage, LText);
    ASlot.Name := '';
    Exit(False);
  end;
  ASlot.Stream := FSettings.Files.OpenRead(ASlot.Name, ASlot.Size);
  if not Assigned(ASlot.Stream) or (ASlot.Size <= 0) then
  begin
    FreeAndNil(ASlot.Stream);
    // NOTE of the C: this is not supposed to happen unless there is a bug in the file system scheme
    Say(AnsiString(Format('clientDownload: %d : "%s" file not found on server'#10, [AClient, ASlot.Name])));
    Refuse(AMessage, Format(SNotFound, [ASlot.Name]));
    ASlot.Name := '';
    Exit(False);
  end;
  // init
  ASlot.CurrentBlock := 0;
  ASlot.ClientBlock := 0;
  ASlot.XmitBlock := 0;
  ASlot.Count := 0;
  ASlot.EndOfFile := False;
  Result := True;
end;

// perform any reads that we need to, and add the block that ends the file
procedure TQ3ServerDownloads.ReadBlocks(ASlot: TSlot);
var
  LIndex, LRead: Integer;
  LBuffer: TBytes;
begin
  while (ASlot.CurrentBlock - ASlot.ClientBlock < FSettings.Window) and (ASlot.Size <> ASlot.Count) do
  begin
    LIndex := ASlot.CurrentBlock mod FSettings.Window;
    SetLength(LBuffer, FSettings.BlockSize);
    LRead := ASlot.Stream.Read(LBuffer[0], FSettings.BlockSize);
    if LRead <= 0 then
    begin
      // EOF right now
      ASlot.Count := ASlot.Size;
      Break;
    end;
    SetLength(LBuffer, LRead);
    ASlot.Blocks[LIndex] := LBuffer;
    Inc(ASlot.Count, LRead);
    // load in next block
    Inc(ASlot.CurrentBlock);
  end;
  // check to see if we have eof condition and add the EOF block
  if (ASlot.Count = ASlot.Size) and not ASlot.EndOfFile and
    (ASlot.CurrentBlock - ASlot.ClientBlock < FSettings.Window) then
  begin
    ASlot.Blocks[ASlot.CurrentBlock mod FSettings.Window] := nil;
    Inc(ASlot.CurrentBlock);
    // we have added the EOF block
    ASlot.EndOfFile := True;
  end;
end;

// based on the rate, how many blocks fit in the snapMsec time of the client
function TQ3ServerDownloads.BlocksPerSnapshot(ARate, ASnapshotMsec: Integer): Integer;
var
  LMaxRate: Integer;
begin
  if Assigned(FSettings.MaxRate) then
  begin
    LMaxRate := FSettings.MaxRate();
    if LMaxRate <> 0 then
    begin
      // the C sets sv_MaxRate to 1000 when it is less
      LMaxRate := Max(LMaxRate, MIN_MAX_RATE);
      if LMaxRate < ARate then
        ARate := LMaxRate;
    end;
  end;
  if ARate = 0 then
    Exit(1);
  Result := ((ARate * ASnapshotMsec) div 1000 + FSettings.BlockSize) div FSettings.BlockSize;
  if Result < 0 then
    Result := 1;
end;

procedure TQ3ServerDownloads.WriteTo(AClient: Integer; AMessage: TQ3Message; ATime, ARate, ASnapshotMsec: Integer);
var
  LSlot: TSlot;
  LIndex, LBlocks: Integer;
begin
  // nothing being downloaded
  if not FSlots.TryGetValue(AClient, LSlot) or (LSlot.Name = '') then
    Exit;
  // we open the file here
  if not Assigned(LSlot.Stream) and not Open(AClient, LSlot, AMessage) then
    Exit;
  ReadBlocks(LSlot);
  LBlocks := BlocksPerSnapshot(ARate, ASnapshotMsec);
  while LBlocks > 0 do
  begin
    Dec(LBlocks);
    // write out the next section of the file; if we have already reached our window, start retransmitting
    if LSlot.ClientBlock = LSlot.CurrentBlock then
      // nothing to transmit
      Exit;
    if LSlot.XmitBlock = LSlot.CurrentBlock then
    begin
      // we have transmitted the complete window: the C has a hardcoded second for lost blocks
      if ATime - LSlot.SendTime > RESEND_MILLISECONDS then
        LSlot.XmitBlock := LSlot.ClientBlock
      else
        Exit;
    end;
    // send current block
    LIndex := LSlot.XmitBlock mod FSettings.Window;
    AMessage.WriteByte(Q3_SVC_DOWNLOAD);
    AMessage.WriteShort(LSlot.XmitBlock);
    // block zero is special, contains file size
    if LSlot.XmitBlock = 0 then
      AMessage.WriteLong(Integer(LSlot.Size));
    AMessage.WriteShort(Length(LSlot.Blocks[LIndex]));
    if Length(LSlot.Blocks[LIndex]) > 0 then
      AMessage.WriteData(LSlot.Blocks[LIndex], Length(LSlot.Blocks[LIndex]));
    // move on to the next block: it will get sent with the next snapshot, the rate keeps us in line
    Inc(LSlot.XmitBlock);
    LSlot.SendTime := ATime;
  end;
end;

end.
