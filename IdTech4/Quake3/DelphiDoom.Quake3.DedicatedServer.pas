{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the dedicated server as a whole             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.DedicatedServer;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.LoopbackTransport, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Wad.Fs.Write.Intf, DelphiDoom.Console.Q3.Factory,
  DelphiDoom.Scanner.Q3.GlobalDefines, DelphiDoom.Scanner.Q3.SourceHandles, DelphiDoom.Q3Host.Intf,
  DelphiDoom.Q3Host.Server, DelphiDoom.Q3Host.Server.Intf, DelphiDoom.Q3Host.ServerNetwork,
  DelphiDoom.Quake3.DummyClient, DelphiDoom.Quake3.ServerCommands, DelphiDoom.Quake3.DedicatedLoop,
  DelphiDoom.Quake3.Clock.Intf, DelphiDoom.Quake3.Types, DelphiDoom.Quake3.ClientGameDriver,
  DelphiDoom.Q3Host.ClientGame.Intf, DelphiDoom.Q3Host.ClientRecordingRenderer, DelphiDoom.Q3Host.Client.Intf,
  DelphiDoom.Q3Render.Intf, DelphiDoom.Quake3.Screen.Intf, DelphiDoom.Quake3.Input.Intf,
  DelphiDoom.Quake3.Console.Intf, DelphiDoom.Quake3.Input.BindCommands, DelphiDoom.Quake3.Config.Writer,
  DelphiDoom.Quake3.Sound.Intf, DelphiDoom.Quake3.Menu.Intf, DelphiDoom.Q3Host.ClientUi.Intf,
  DelphiDoom.Q3Host.ClientCdKey, DelphiDoom.Quake3.LocalGame.Intf, DelphiDoom.Net.Datagram.Intf,
  DelphiDoom.Net.Datagram6.Intf, DelphiDoom.Q3Host.DualDatagramSocket, DelphiDoom.Q3Host.PeerAddressTable,
  DelphiDoom.Quake3.Remote.Session, DelphiDoom.Quake3.RconClient, DelphiDoom.Quake3.Net.Browser, DelphiDoom.Q3Host.UiLanServers,
  DelphiDoom.Quake3.DemoSession, DelphiDoom.Quake3.Cinematic.Intf, DelphiDoom.Q3Host.ModList.Intf,
  DelphiDoom.Quake3.VideoRestart, DelphiDoom.Q3Host.Pak.Intf,
  DelphiDoom.Q3Host.PureClient.Intf, DelphiDoom.Net.Http.Intf, DelphiDoom.Quake3.Restart.Intf,
  DelphiDoom.Quake3.Video.Intf, DelphiDoom.Quake3.Joystick.Intf, DelphiDoom.Q3Host.ServerBans.Intf,
  DelphiDoom.Q3Host.ServerBans, DelphiDoom.Q3Host.Multicast6.Intf, DelphiDoom.Q3Host.Multicast6,
  DelphiDoom.Quake3.GameRestart;

type
  /// <summary>
  ///   The pieces of a server that TQ3DedicatedServer owns and frees in the order that works. The factory fills
  ///   them one by one (a piece that is still nil when something fails is simply not freed)
  /// </summary>
  TQ3DedicatedParts = record
    Clock: IQ3Clock;
    Console: TQ3Console;
    Print: IQ3HostConsole;
    Files: IGameFileSystem;
    /// <summary>The checksums of the paks (the server and the client of the process share them); nil without pure paks</summary>
    Paks: IQ3PakChecksums;
    /// <summary>
    ///   What the client keeps of a pure server (the paks it may read from); it is also the rule of the search list of
    ///   <c>Files</c>, which does not own it: it goes before the file system and the checksums
    /// </summary>
    PureClient: IQ3PureClient;
    /// <summary>The writer of qagame, cgame, ui and of q3config.cfg: below fs_homepath and the game folder</summary>
    Writer: IGameFileWriter;
    /// <summary>With -glwindow: the mods of the menu Mods ("$modlist")</summary>
    ModList: IQ3HostModList;
    Globals: TQ3GlobalDefines;
    Sources: TQ3SourceHandles;
    Server: TQ3Server;
    Wire: TNetLoopbackPair;
    ServerNetwork: TQ3ServerNetwork;
    ServerNetworkIntf: IQ3ServerOutput;
    /// <summary>The network of the machine; nil: the program cannot open sockets</summary>
    Udp: INetUdp;
    /// <summary>The web the paks are fetched from when a server gives sv_dlURL; nil: only in band</summary>
    Http: INetHttp;
    /// <summary>The IPv6 network of the machine; nil: the program has only IPv4</summary>
    Udp6: INetUdp6;
    /// <summary>With -listen: the socket of the server</summary>
    ListenSocket: INetDatagramSocket;
    /// <summary>With -listen and an IPv6 network that opened a socket: the socket of the server on IPv6</summary>
    ListenSocket6: INetDatagramSocket6;
    /// <summary>With ListenSocket6: the two sockets as one, and the table of the IPv6 peers of the server</summary>
    DualSocket: TQ3DualDatagramSocket;
    Peers: TQ3PeerAddressTable;
    /// <summary>
    ///   The bans of ioquake3 (sv_banFile and its commands): one list for the life of the program, as the global of
    ///   the C, kept by BansIntf (the server holds it as IQ3BanCheck); every new server is given to it
    /// </summary>
    Bans: TQ3ServerBans;
    BansIntf: IQ3BanCheck;
    /// <summary>
    ///   With ListenSocket6: the IPv6 multicast group of ioquake3 (net_mcast6addr), joined by every server that runs;
    ///   kept by MulticastIntf
    /// </summary>
    Multicast: TQ3Multicast6;
    MulticastIntf: IQ3ServerMulticast;
    /// <summary>With a client and a network: "connect" to a server elsewhere</summary>
    Remote: TQ3RemoteSession;
    /// <summary>The "rcon" command of the client; nil without a network or a client</summary>
    Rcon: TQ3RconClient;
    /// <summary>With a client and a network: the search of the servers of the LAN and the list it fills</summary>
    Browser: TQ3ServerBrowser;
    LanServers: TQ3LanServers;
    Lan: IQ3HostLan;
    Dummy: TQ3DummyClient;
    /// <summary>With a client: "record", "stoprecord" and "demo"</summary>
    Demo: TQ3DemoSession;
    /// <summary>
    ///   With -cgame: the console of the client, its cgame, who drives it and its renderer. CgameRendererIntf is the
    ///   renderer without OpenGL that cgame calls, with the tables of RenderSystem; CgameRenderer is the recorder
    ///   under it, which counts the calls of cgame. CgameFrames are the frames of the same renderer and
    ///   CgameGlCalls counts the GL calls its backend makes
    /// </summary>
    ClientConsole: TQ3Console;
    /// <summary>With -cgame: the bindings of the keys (cgame reads them too) and the commands that change them</summary>
    ClientKeys: IQ3HostKeys;
    BindCommands: TQ3BindCommands;
    ClientGame: IQ3ClientGame;
    /// <summary>With -glwindow: the menus of ui and the CD key they read and write (not owned by the ui)</summary>
    ClientUi: IQ3ClientUi;
    CdKey: TQ3ClientCdKey;
    /// <summary>With -glwindow: hands the keys and the mouse of the window to the menus</summary>
    Menu: IQ3MenuPump;
    /// <summary>With -glwindow: "map" and "disconnect" of the client, and the main menu out of a game</summary>
    LocalGame: IQ3LocalGame;
    ClientDriver: TQ3ClientGameDriver;
    /// <summary>
    ///   With -glwindow: the "cinematic" command and the cinematic that takes the screen; it holds the renderer and the
    ///   sound it plays on
    /// </summary>
    Cinematic: IQ3CinematicScreen;
    /// <summary>
    ///   With -glwindow: the one table of the cinematics (cinTable of cl_cin.c) of cgame, ui and the "cinematic"
    ///   command; it holds the renderer and the sound
    /// </summary>
    Cinematics: IQ3HostCinematics;
    CgameRenderer: TQ3RecordingRenderer;
    CgameRendererIntf: IQ3HostRenderer;
    CgameFrames: IQ3RenderFrames;
    CgameGlCalls: IQ3GlCallCounter;
    /// <summary>With -glwindow: the window and the context cgame is drawn in</summary>
    Screen: IQ3Screen;
    /// <summary>r_mode, r_fullscreen and the gamma ramp of the screen (only with one)</summary>
    Video: IQ3VideoOutput;
    /// <summary>
    ///   With -glwindow, an output of the machine and s_initsound: the sound of cgame, which closes the output when
    ///   it goes. nil: cgame has the sound that plays nothing
    /// </summary>
    Sound: IQ3ClientSound;
    /// <summary>With -glwindow: the keys and buttons of the window</summary>
    Input: IQ3KeyInput;
    /// <summary>
    ///   With -glwindow: the mouse that ui, cgame and the commands read (the one of the screen, plus the trackball of
    ///   the joystick when there is one)
    /// </summary>
    Mouse: IQ3MouseLook;
    /// <summary>With -glwindow and the joystick API: IN_JoyMove; its "in_restart" is on the console of the client</summary>
    Joystick: IQ3Joystick;
    /// <summary>With -glwindow: the buttons the bindings press; its commands are on the console of the client</summary>
    Buttons: IQ3ButtonState;
    /// <summary>With -glwindow: the "centerview" command; it is on the console of the client</summary>
    CenterView: IQ3ViewCentering;
    /// <summary>With -glwindow: the console of the window and the line typed in it</summary>
    ConsoleLine: IQ3ConsoleLine;
    /// <summary>With -glwindow: the chat line; its commands are on the console of the client</summary>
    ChatLine: IQ3ChatLine;
    /// <summary>With -glwindow: the text printed in the console of the window</summary>
    ConsoleText: IQ3ConsoleLines;
    /// <summary>With -glwindow: writes q3config.cfg; "writeconfig" is on the console of the client</summary>
    Config: TQ3ConfigWriter;
    Commands: TQ3ServerCommands;
    Loop: TQ3DedicatedLoop;
    /// <summary>The lines of the command line that run in the buffer (the "set" lines already ran)</summary>
    StartupLines: TArray<AnsiString>;
    /// <summary>With -glwindow: "vid_restart" and "snd_restart"</summary>
    VideoRestart: TQ3VideoRestart;
    /// <summary>"game_restart" (Com_GameRestart of ioquake3); its method is on a console: it goes after them</summary>
    GameRestart: TQ3GameRestart;
    /// <summary>
    ///   With a client: the services that start again in place (the file system always; ui, cgame, the renderer and
    ///   the sound when they are there) and how many times each did. It holds them: it is cleared first when the
    ///   program goes
    /// </summary>
    Restarts: IQ3RestartRegistry;
    /// <summary>With a client: FS_ConditionalRestart on Restarts (the client calls it after each gamestate)</summary>
    FileSystemRestarter: IQ3FileSystemRestarter;
    /// <summary>With a client: the client as the services that restart see it</summary>
    RestartClient: IQ3RestartClient;
    /// <summary>
    ///   Set by vid_restart, which ends the loop: the program is to start again on the game folder RestartGame
    ///   (empty: the base game)
    /// </summary>
    RestartRequested: Boolean;
    RestartGame: string;
    /// <summary>
    ///   The tables of the renderer of cgame in use (nil without -cgame): vid_restart makes new ones, so they are
    ///   asked of the renderer every time
    /// </summary>
    function RenderSystem: IQ3RenderSystem;
  end;

  /// <summary>
  ///   A dedicated server of Quake III in this process, assembled by TQuake3Factory: Run executes the main loop
  ///   and turns what stops it into the exit code of the program
  /// </summary>
  // stile-ok: S05 record delle parti usato solo da questa classe
  TQ3DedicatedServer = class
  public
    /// <summary>Filled by the factory; the owner of everything in it is this object</summary>
    Parts: TQ3DedicatedParts;
    destructor Destroy; override;
    /// <summary>
    ///   Runs the loop to its end and says how it ended: Q3_EXIT_OK (the frames were done or "quit" ran),
    ///   Q3_EXIT_COM_ERROR, Q3_EXIT_UNSERVED_TRAP or Q3_EXIT_FAILURE (a map that is not there is one); the
    ///   reason goes to the console
    /// </summary>
    function Run: Integer;
    /// <summary>
    ///   The line of the summary that names the models cgame asked for and that did not load, in the order they were
    ///   asked (the registry keeps each name once); empty when there are none
    /// </summary>
    class function MissingModelsText(const ANames: TArray<string>): string; static;
  strict private
    procedure SaveConfiguration;
    procedure PrintSummary(AFrames, AMilliseconds, AExitCode: Integer);
    procedure PrintRendererSummary;
  end;

implementation

uses
  System.TypInfo, DelphiDoom.Q3Host.Types, DelphiDoom.Qvm.Types, DelphiDoom.Q3Render.Types,
  DelphiDoom.Q3Render.Host.Adapter;

{ TQ3DedicatedParts }

function TQ3DedicatedParts.RenderSystem: IQ3RenderSystem;
begin
  Result := nil;
  if CgameRendererIntf is TQ3HostRendererAdapter then
    Result := (CgameRendererIntf as TQ3HostRendererAdapter).System;
end;

resourcestring
  SComError = 'Com_Error: %s';
  SUnservedTrap = 'Fatal: %s';
  SVmFault = 'Fatal: the virtual machine stopped: %s';
  SFailure = 'Fatal: %s: %s';
  SConfigNotWritten = 'Couldn''t write q3config.cfg: %s';
  SRendererTables = 'Quake3Server: renderer loaded %d images, %d models; %d shaders (%d defective)';
  SRendererWorld = ', world of %d surfaces';
  SRendererNoWorld = ', no world';
  SRendererDrawn = '; drawn %d frames: %d drawSurfs, %d batches, %d GL calls';
  SRendererMissingModels = 'Quake3Server: %d models not found: %s';

{ TQ3DedicatedServer }

destructor TQ3DedicatedServer.Destroy;
begin
  // the registry and vid_restart hold ui, cgame, the sound and the file system: they let go first, so that the
  // order below is the one that frees them
  if Assigned(Parts.Restarts) then
    Parts.Restarts.Clear;
  if Assigned(Parts.VideoRestart) then
    Parts.VideoRestart.Detach;
  Parts.Restarts := nil;
  Parts.FileSystemRestarter := nil;
  Parts.RestartClient := nil;
  // the server lets go of its output before the output goes
  if Assigned(Parts.Server) then
    Parts.Server.SetOutput(nil);
  // cgame goes before the client whose state it reads
  Parts.ClientDriver.Free;
  // it holds the renderer and the sound: it goes before them
  Parts.Cinematic := nil;
  Parts.LocalGame := nil;
  Parts.ClientGame := nil;
  // ui uses the sound, the renderer, the keys and the console of the client: it goes before them
  Parts.ClientUi := nil;
  // cgame, ui and the cinematic of the client had it: it goes after them and before the sound and the renderer
  Parts.Cinematics := nil;
  Parts.CdKey.Free;
  // after cgame, which calls it, and before the file system it reads and the variables it looks at
  Parts.Sound := nil;
  Parts.CgameFrames := nil;
  Parts.CgameRendererIntf := nil;
  Parts.CgameGlCalls := nil;
  // the ramp of the screen goes back while the window is still there
  if Assigned(Parts.Video) then
    Parts.Video.Restore;
  Parts.Video := nil;
  // the window closes after the renderer that draws in its context
  Parts.Screen := nil;
  // it speaks through the client
  Parts.Remote.Free;
  Parts.Rcon.Free;
  // the closures of the factory ask whether it is there
  FreeAndNil(Parts.Demo);
  // before the list it fills
  Parts.Browser.Free;
  Parts.Lan := nil;
  // the builder of the client's commands (and the mouse it reads) goes with it; it does not touch the window
  Parts.Dummy.Free;
  Parts.Input := nil;
  Parts.Mouse := nil;
  // it posts to the chat line, which goes below; the console of the client holds its "in_restart"
  if Assigned(Parts.Joystick) and Assigned(Parts.ClientConsole) then
    Parts.ClientConsole.Commands.RemoveCommand('in_restart');
  Parts.Joystick := nil;
  // the chat stands before the console line
  Parts.ChatLine := nil;
  // it holds the command buffer of the console of the client and, for Tab, its arguments, commands and cvars
  Parts.ConsoleLine := nil;
  // it stands after the console line
  Parts.Menu := nil;
  Parts.ClientKeys := nil;
  // it reads the variables of the console of the client and writes through the file system
  FreeAndNil(Parts.Config);
  Parts.ClientConsole.Free;
  // the console held the methods of these three
  Parts.VideoRestart.Free;
  Parts.BindCommands.Free;
  Parts.Buttons := nil;
  Parts.CenterView := nil;
  Parts.ServerNetworkIntf := nil;
  Parts.ServerNetwork := nil;
  Parts.Wire.Free;
  Parts.ListenSocket := nil;
  Parts.ListenSocket6 := nil;
  Parts.Udp := nil;
  Parts.Udp6 := nil;
  Parts.Http := nil;
  Parts.Loop.Free;
  Parts.Commands.Free;
  Parts.Server.Free;
  // the bans read the table of the peers: they go with the server, before the table
  Parts.Bans := nil;
  Parts.BansIntf := nil;
  // the channel of the server and its address text were released with the network and the server
  Parts.DualSocket.Free;
  // the group socket is read by the dual socket: it goes after it
  Parts.Multicast := nil;
  Parts.MulticastIntf := nil;
  Parts.Peers.Free;
  Parts.Sources.Free;
  Parts.Globals.Free;
  if Assigned(Parts.Files) then
    Parts.Files.Shutdown;
  // the writer asks the file system for the game folder: it goes first
  Parts.Writer := nil;
  Parts.ModList := nil;
  Parts.PureClient := nil;
  Parts.Paks := nil;
  Parts.Files := nil;
  Parts.Console.Free;
  // registered on the console of the client or of the server
  Parts.GameRestart.Free;
  Parts.Clock := nil;
  inherited Destroy;
end;

class function TQ3DedicatedServer.MissingModelsText(const ANames: TArray<string>): string;
begin
  Result := '';
  if Length(ANames) > 0 then
    Result := Format(SRendererMissingModels, [Length(ANames), string.Join(', ', ANames)]);
end;

procedure TQ3DedicatedServer.PrintSummary(AFrames, AMilliseconds, AExitCode: Integer);
var
  LPlayers, LBots: Integer;
  LText: string;
begin
  Parts.Commands.CountClients(LPlayers, LBots);
  LText := Format('Quake3Server: %d frames in %d ms, map %s, %d players, %d bots', [AFrames, AMilliseconds,
    string(Parts.Server.MapName), LPlayers, LBots]);
  if Assigned(Parts.Dummy) then
    LText := LText + Format(', client %s (%d commands, %d snapshots, %d entities in the last)',
      [GetEnumName(TypeInfo(TQ3DummyClientPhase), Ord(Parts.Dummy.Phase)), Parts.Dummy.Frames,
      Parts.Dummy.Snapshots, Parts.Dummy.Entities]);
  if Assigned(Parts.ClientDriver) then
    LText := LText + Format(', cgame %d frames, %d scenes, %d stretch pics', [Parts.ClientDriver.Draws,
      Parts.CgameRenderer.CallCount('RenderScene'), Parts.CgameRenderer.CallCount('DrawStretchPic')]);
  Parts.Print.Print(AnsiString(LText + Format(', exit code %d'#10, [AExitCode])));
  if Assigned(Parts.CgameRendererIntf) then
    PrintRendererSummary;
end;

procedure TQ3DedicatedServer.PrintRendererSummary;
var
  LWorld: IQ3RenderWorld;
  LTotals: TQ3RenderTotals;
  LText: string;
begin
  LText := Format(SRendererTables, [Parts.RenderSystem.Images.LoadedCount, Parts.RenderSystem.Models.LoadedCount,
    Parts.RenderSystem.Shaders.RegisteredCount, Length(Parts.RenderSystem.Shaders.DefectiveNames)]);
  LWorld := (Parts.CgameRendererIntf as TQ3HostRendererAdapter).World;
  if Assigned(LWorld) then
    LText := LText + Format(SRendererWorld, [LWorld.SurfaceCount])
  else
    LText := LText + SRendererNoWorld;
  if Assigned(Parts.CgameFrames) then
  begin
    LTotals := Parts.CgameFrames.Totals;
    LText := LText + Format(SRendererDrawn, [LTotals.Frames, LTotals.DrawSurfs, LTotals.Batches,
      Parts.CgameGlCalls.CallCount]);
  end;
  Parts.Print.Print(AnsiString(LText + #10));
  LText := MissingModelsText(Parts.RenderSystem.Models.MissingNames);
  if LText <> '' then
    Parts.Print.Print(AnsiString(LText + #10));
end;

// the changes of the last frame, which the C would have written at the next one
procedure TQ3DedicatedServer.SaveConfiguration;
begin
  if not Assigned(Parts.Config) then
    Exit;
  try
    Parts.Config.WriteConfiguration;
  except
    // a disk that fails must not hide how the loop ended
    on E: Exception do
      Parts.Print.Print(AnsiString(Format(SConfigNotWritten, [Trim(E.Message)]) + #10));
  end;
end;

function TQ3DedicatedServer.Run: Integer;
var
  LFrames, LStart: Integer;
begin
  Result := Q3_EXIT_OK;
  LFrames := 0;
  LStart := Parts.Clock.Milliseconds;
  try
    LFrames := Parts.Loop.Run;
    // CL_Disconnect: the demo being recorded gets its end
    if Assigned(Parts.Dummy) then
      Parts.Dummy.StopRecording;
    // CL_Disconnect and SV_Shutdown: the other ends of the network are told
    if Assigned(Parts.Remote) then
      Parts.Remote.Quit;
    if Assigned(Parts.ServerNetwork) then
      Parts.ServerNetwork.Farewell;
    // SV_Shutdown: the masters are told the server goes (nothing without a resolver)
    if Assigned(Parts.Server) then
      Parts.Server.MasterShutdown;
    // CL_Shutdown
    if Assigned(Parts.ClientGame) then
      Parts.ClientGame.Stop;
    if Assigned(Parts.ClientUi) then
      Parts.ClientUi.Stop;
    if Assigned(Parts.Commands) and Parts.Commands.MapFailed then
      Result := Q3_EXIT_FAILURE;
  except
    on E: EQ3ModuleErrorException do
    begin
      Parts.Print.Print(AnsiString(Format(SComError, [Trim(E.Message)]) + #10));
      Result := Q3_EXIT_COM_ERROR;
    end;
    on E: EQ3UnhandledSyscallException do
    begin
      Parts.Print.Print(AnsiString(Format(SUnservedTrap, [Trim(E.Message)]) + #10));
      Result := Q3_EXIT_UNSERVED_TRAP;
    end;
    on E: EQ3UnknownSyscallException do
    begin
      Parts.Print.Print(AnsiString(Format(SUnservedTrap, [Trim(E.Message)]) + #10));
      Result := Q3_EXIT_UNSERVED_TRAP;
    end;
    on E: EQvmException do
    begin
      Parts.Print.Print(AnsiString(Format(SVmFault, [Trim(E.Message)]) + #10));
      Result := Q3_EXIT_FAILURE;
    end;
    on E: Exception do
    begin
      Parts.Print.Print(AnsiString(Format(SFailure, [E.ClassName, Trim(E.Message)]) + #10));
      Result := Q3_EXIT_FAILURE;
    end;
  end;
  // CL_Shutdown: S_Shutdown, so that the last buffer is not heard again while the summary is printed
  if Assigned(Parts.Sound) then
    Parts.Sound.Shutdown;
  SaveConfiguration;
  if Assigned(Parts.Server) and Parts.Server.IsRunning then
    PrintSummary(LFrames, Parts.Clock.Milliseconds - LStart, Result);
end;

end.
