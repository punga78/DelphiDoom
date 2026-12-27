{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - "record", "stoprecord" and "demo"           }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): CL_Record_f,    }
{  CL_StopRecord_f, CL_DemoFilename, CL_PlayDemo_f, CL_WalkDemoExt,            }
{  CL_DemoCompleted and CL_NextDemo of cl_main.c (with the walk of ioquake3:   }
{  com_protocol first). Copyright (C) 1999-2005 Id                             }
{  Software, Inc. This unit is derived from the Quake III Arena source code    }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.DemoSession;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Net.Q3.Intf,
  DelphiDoom.Net.Q3.ProtocolProfile, DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.ClientDemo.Intf,
  DelphiDoom.Quake3.DummyClient;

type
  /// <summary>What the demo session works with</summary>
  TQ3DemoSessionSettings = record
    /// <summary>The arguments of the console the commands are registered on</summary>
    Arguments: IQ3CommandArguments;
    /// <summary>The console with "timedemo", "nextdemo" and "ui_recordSPDemo"</summary>
    CVars: IQ3CVarSystem;
    /// <summary>Where "nextdemo" goes when a demo ends</summary>
    Buffer: IQ3CommandBuffer;
    Print: IQ3HostConsole;
    /// <summary>The files the demos are read from (the written ones included, through fs_homepath)</summary>
    Files: IGameFileSystem;
    /// <summary>The client of the process (not owned)</summary>
    Client: TQ3DummyClient;
    Coder: IQ3HuffmanCoder;
    /// <summary>The time of the machine, for the report of a timedemo</summary>
    Milliseconds: TFunc<Integer>;
    /// <summary>Ends the game in progress, local, remote or demo (CL_Disconnect)</summary>
    Leave: TProc;
    /// <summary>
    ///   com_protocol: the extension of a new demo and the first one tried for a name without it (not
    ///   supported or not given: 68)
    /// </summary>
    Protocol: TQ3ProtocolProfile;
  end;

  /// <summary>
  ///   The demos of the client. "record" and "stoprecord" act at once; "demo" only notes what is asked and Frame
  ///   does it, outside any module. The recording itself is the client's (it stops whenever it disconnects)
  /// </summary>
  // stile-ok: S05 record dei parametri usato solo da questa classe
  TQ3DemoSession = class
  strict private
    const
      MAXIMUM_NAME_LENGTH = 63;
      LAST_DEMO_NUMBER = 9999;
    var
      FSettings: TQ3DemoSessionSettings;
      FRequest: string;
      FStopRequested: Boolean;
    procedure Print(const AText: string);
    function FreeName: string;
    function TryOpenByProtocol(const AName: string; out AData: TBytes): Boolean;
    function TryOpen(const AName: string; out AData: TBytes): Boolean;
    function SynchronousClients: Boolean;
    function IsTimedemo: Boolean;
    function TimeNudge: Integer;
    procedure Play(const AName: string);
    procedure Complete(const ADemo: IQ3ClientDemoPlayback);
    procedure PrintTimedemo(const ADemo: IQ3ClientDemoPlayback);
    procedure NextDemo;
  public
    /// <summary>EArgumentNilException when something of the settings is missing</summary>
    constructor Create(const ASettings: TQ3DemoSessionSettings);
    /// <summary>Adds "record", "stoprecord" and "demo"</summary>
    procedure Register(const ACommands: IQ3CommandRegistry);
    /// <summary>The command "record [name]"</summary>
    procedure RecordDemo;
    /// <summary>The command "stoprecord"</summary>
    procedure StopRecord;
    /// <summary>The command "demo name"</summary>
    procedure PlayDemo;
    /// <summary>The demo is played at the next Frame</summary>
    procedure Request(const AName: string);
    /// <summary>The demo is left at the next Frame ("disconnect", a key); nextdemo does not run</summary>
    procedure RequestStop;
    /// <summary>ERR_DROP of a demo: the reason is printed and the demo is left at the next Frame</summary>
    procedure Drop(const AReason: string);
    /// <summary>A stage of the main loop: what was asked, and the end of the demo</summary>
    procedure Frame;
    /// <summary>True while the client plays a demo</summary>
    function IsPlaying: Boolean;
    /// <summary>True from the request of a demo until it is left</summary>
    function IsActive: Boolean;
    /// <summary>True while a timedemo plays: the frames are then as fast as they can be</summary>
    function IsTiming: Boolean;
  end;

implementation

uses
  DelphiDoom.Net.Q3.Types, DelphiDoom.Net.Q3.InfoString, DelphiDoom.Q3Host.Types,
  DelphiDoom.Q3Host.GameFiles, DelphiDoom.Q3Host.ClientDemoPlayer;

const
  CS_SYSTEMINFO = 1;

resourcestring
  SRecordUsage = 'record <demoname>';
  SAlreadyRecording = 'Already recording.';
  SNotInLevel = 'You must be in a level to record.';
  SSynchronousWarning = '^3WARNING: You should set ''g_synchronousClients 1'' for smoother demo recording';
  SRecordingTo = 'recording to %s.';
  SNotOpened = 'ERROR: couldn''t open.';
  SNotRecording = 'Not recording a demo.';
  SPlayUsage = 'playdemo <demoname>';
  SProtocolNotSupported = 'Protocol %d not supported for demos';
  SDemoFile = 'Demo file: %s';
  SDemoNotFound = 'Not found: %s';
  SCouldNotOpen = 'couldn''t open %s';
  STruncated = 'Demo file was truncated.';
  STimeWentBack = 'cl.snap.serverTime < cl.oldFrameServerTime';
  STimedemo = '%d frames, %3.1f seconds: %3.1f fps';

{ TQ3DemoSession }

constructor TQ3DemoSession.Create(const ASettings: TQ3DemoSessionSettings);
begin
  inherited Create;
  if not Assigned(ASettings.Arguments) or not Assigned(ASettings.CVars) or not Assigned(ASettings.Buffer) or
    not Assigned(ASettings.Print) or not Assigned(ASettings.Files) or not Assigned(ASettings.Client) or
    not Assigned(ASettings.Coder) or not Assigned(ASettings.Milliseconds) or not Assigned(ASettings.Leave) then
    raise EArgumentNilException.Create('ASettings');
  FSettings := ASettings;
  if not TQ3ProtocolProfile.IsSupported(FSettings.Protocol.Version) then
    FSettings.Protocol := TQ3ProtocolProfile.Default;
  // CL_Init
  FSettings.CVars.Get('timedemo', '0', 0);
end;

procedure TQ3DemoSession.Print(const AText: string);
begin
  FSettings.Print.Print(AnsiString(AText + #10));
end;

procedure TQ3DemoSession.Register(const ACommands: IQ3CommandRegistry);
begin
  if not Assigned(ACommands) then
    raise EArgumentNilException.Create('ACommands');
  ACommands.AddCommand('record', RecordDemo);
  ACommands.AddCommand('stoprecord', StopRecord);
  ACommands.AddCommand('demo', PlayDemo);
end;

// the scan of CL_Record_f; CL_DemoFilename gives demo0000 to demo9999
function TQ3DemoSession.FreeName: string;
var
  LNumber: Integer;
begin
  for LNumber := 0 to LAST_DEMO_NUMBER do
  begin
    Result := FSettings.Protocol.RecordFileName(Format('demo%.4d', [LNumber]), FSettings.Client.Compat);
    if FSettings.Files.FileLength(Result) <= 0 then
      Exit;
  end;
end;

// the systeminfo of the server is what sets the cvar of a client
function TQ3DemoSession.SynchronousClients: Boolean;
var
  LValue: string;
begin
  LValue := string(TQ3InfoString.ValueForKey(FSettings.Client.State.ConfigString(CS_SYSTEMINFO),
    'g_synchronousClients'));
  Result := StrToIntDef(LValue, 0) <> 0;
end;

procedure TQ3DemoSession.RecordDemo;
var
  LName: string;
begin
  if FSettings.Arguments.Count > 2 then
  begin
    Print(SRecordUsage);
    Exit;
  end;
  if FSettings.Client.IsRecording then
  begin
    // the single player game records on its own and says nothing
    if FSettings.CVars.VariableValue('ui_recordSPDemo') = 0 then
      Print(SAlreadyRecording);
    Exit;
  end;
  if not FSettings.Client.CanRecord then
  begin
    Print(SNotInLevel);
    Exit;
  end;
  if not SynchronousClients then
    Print(SSynchronousWarning);
  if FSettings.Arguments.Count = 2 then
    // CL_Record_f of ioquake3: a connection on the channel of 1.32 names the demo with com_legacyprotocol
    LName := FSettings.Protocol.RecordFileName(Copy(string(FSettings.Arguments.Argv(1)), 1,
      MAXIMUM_NAME_LENGTH), FSettings.Client.Compat)
  else
    LName := FreeName;
  Print(Format(SRecordingTo, [LName]));
  if not TQ3GameHostFiles.IsWritableName(AnsiString(LName)) or not FSettings.Client.StartRecording(LName) then
    Print(SNotOpened);
end;

procedure TQ3DemoSession.StopRecord;
begin
  if not FSettings.Client.IsRecording then
    Print(SNotRecording)
  else
    FSettings.Client.StopRecording;
end;

procedure TQ3DemoSession.PlayDemo;
begin
  if FSettings.Arguments.Count <> 2 then
    Print(SPlayUsage)
  else
    Request(string(FSettings.Arguments.Argv(1)));
end;

procedure TQ3DemoSession.Request(const AName: string);
begin
  FRequest := AName;
end;

procedure TQ3DemoSession.RequestStop;
begin
  FRequest := '';
  if IsPlaying then
    FStopRequested := True;
end;

procedure TQ3DemoSession.Drop(const AReason: string);
begin
  Print(AReason);
  RequestStop;
end;

function TQ3DemoSession.IsPlaying: Boolean;
begin
  Result := Assigned(FSettings.Client.Demo);
end;

function TQ3DemoSession.IsActive: Boolean;
begin
  Result := IsPlaying or (FRequest <> '');
end;

function TQ3DemoSession.IsTimedemo: Boolean;
begin
  Result := FSettings.CVars.VariableIntegerValue('timedemo') <> 0;
end;

function TQ3DemoSession.IsTiming: Boolean;
begin
  Result := IsPlaying and IsTimedemo;
end;

function TQ3DemoSession.TimeNudge: Integer;
begin
  Result := FSettings.CVars.VariableIntegerValue('cl_timeNudge');
end;

// CL_WalkDemoExt: the order of the profile (of 1.32 for 68, com_protocol first for 70 and 71)
function TQ3DemoSession.TryOpenByProtocol(const AName: string; out AData: TBytes): Boolean;
var
  LProtocol: Integer;
  LFileName: string;
begin
  for LProtocol in FSettings.Protocol.DemoWalkOrder do
  begin
    LFileName := TQ3ProtocolProfile.DemoFileName(AName, LProtocol);
    if FSettings.Files.ReadFile(LFileName, AData) then
    begin
      Print(Format(SDemoFile, [LFileName]));
      Exit(True);
    end;
    Print(Format(SDemoNotFound, [LFileName]));
  end;
  Result := False;
end;

// the name may come with its extension ".dm_NN"
function TQ3DemoSession.TryOpen(const AName: string; out AData: TBytes): Boolean;
var
  LProtocol: Integer;
begin
  if not TQ3ProtocolProfile.TryDemoExtension(AName, LProtocol) then
    Exit(TryOpenByProtocol(AName, AData));
  if TQ3ProtocolProfile.CanPlayDemo(LProtocol) then
    Exit(FSettings.Files.ReadFile(TQ3ProtocolProfile.DEMO_FOLDER + AName, AData));
  Print(Format(SProtocolNotSupported, [LProtocol]));
  Result := TryOpenByProtocol(Copy(AName, 1, Length(AName) - 6), AData);
end;

// CL_PlayDemo_f: the game in progress ends first, also when the demo is not there
procedure TQ3DemoSession.Play(const AName: string);
var
  LData: TBytes;
  LDemo: IQ3ClientDemoPlayback;
begin
  FSettings.Leave();
  if not TryOpen(AName, LData) then
  begin
    Print(Format(SCouldNotOpen, [AName]));
    Exit;
  end;
  // ioquake3 reads svc_voip* whatever clc.compat says
  LDemo := TQ3ClientDemoPlayer.Create(FSettings.Client.State, FSettings.Coder, LData, FSettings.Milliseconds,
    IsTimedemo, TimeNudge, FSettings.Protocol.IsIoquake3);
  try
    if not FSettings.Client.PlayDemo(LDemo) then
      Complete(LDemo);
  except
    on E: EQ3NetException do
    begin
      Print(E.Message);
      FSettings.Leave();
    end;
    on E: EQ3HostException do
    begin
      Print(E.Message);
      FSettings.Leave();
    end;
  end;
end;

procedure TQ3DemoSession.PrintTimedemo(const ADemo: IQ3ClientDemoPlayback);
var
  LTime: Integer;
begin
  LTime := ADemo.TimedemoMilliseconds;
  if not IsTimedemo or (LTime <= 0) then
    Exit;
  Print(Format(STimedemo, [ADemo.TimedemoFrames, LTime / 1000, ADemo.TimedemoFrames * 1000 / LTime],
    TFormatSettings.Invariant));
end;

// CL_NextDemo
procedure TQ3DemoSession.NextDemo;
var
  LNext: AnsiString;
begin
  LNext := FSettings.CVars.VariableString('nextdemo');
  if LNext = '' then
    Exit;
  FSettings.CVars.SetValueText('nextdemo', '');
  FSettings.Buffer.AddText(LNext + #10);
end;

// CL_DemoCompleted
procedure TQ3DemoSession.Complete(const ADemo: IQ3ClientDemoPlayback);
begin
  PrintTimedemo(ADemo);
  if ADemo.IsTruncated then
    Print(STruncated);
  FSettings.Leave();
  NextDemo;
end;

procedure TQ3DemoSession.Frame;
var
  LRequest: string;
  LDemo: IQ3ClientDemoPlayback;
begin
  if FStopRequested then
  begin
    FStopRequested := False;
    if IsPlaying then
      FSettings.Leave();
  end;
  if FRequest <> '' then
  begin
    LRequest := FRequest;
    FRequest := '';
    Play(LRequest);
  end;
  LDemo := FSettings.Client.Demo;
  if not Assigned(LDemo) or not LDemo.IsFinished then
    Exit;
  if LDemo.TimeWentBack then
  begin
    Print(STimeWentBack);
    FSettings.Leave();
  end
  else
    Complete(LDemo);
end;

end.
