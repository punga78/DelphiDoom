{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the composition root                        }
{                                                                              }
{  The one place that knows the concrete classes of the dedicated server:      }
{  the console, the file system on the paks, the host of qagame with the       }
{  botlib, the server in memory, the network on a wire in memory, the client   }
{  without a screen and the main loop. The order of sv_banFile and            }
{  "rehashbans" (SV_Init), of NET_SetMulticast6 and of "game_restart"          }
{  follows ioquake3 (GPL v2 or later, issue #295).                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Factory;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Quake3.Clock.Intf, DelphiDoom.Quake3.Types, DelphiDoom.Quake3.DedicatedServer,
  DelphiDoom.Q3Host.Intf, DelphiDoom.Qvm.Types, DelphiDoom.Quake3.Screen.Intf,
  DelphiDoom.Quake3.DummyClient, DelphiDoom.Console.Q3.Intf,
  DelphiDoom.Platform.Clipboard.Intf, DelphiDoom.GameHost.Audio.Intf, DelphiDoom.Q3Host.ClientUi.Intf,
  DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Net.Q3.Intf, DelphiDoom.Q3Host.Server, DelphiDoom.Quake3.LocalGame.Intf,
  DelphiDoom.Net.Datagram.Intf, DelphiDoom.Net.Datagram6.Intf, DelphiDoom.Q3Host.PeerAddressTable,
  DelphiDoom.Q3Host.PacketChannel.Intf, DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Host.ClientRoqCinematics,
  DelphiDoom.Quake3.Sound.Intf, DelphiDoom.Net.Q3.ProtocolProfile, DelphiDoom.Q3Host.Download.Intf,
  DelphiDoom.Net.Http.Intf, DelphiDoom.Q3Render.Texture.Types, DelphiDoom.Quake3.GameFolder.Intf,
  DelphiDoom.Wad.Fs.GameFolder.Intf, DelphiDoom.Q3Host.MasterAddress.Types, DelphiDoom.Q3Host.DualDatagramSocket,
  DelphiDoom.Q3Host.ServerCache.Intf, DelphiDoom.Q3Host.ClientGame.Intf, DelphiDoom.Q3Host.MasterHeartbeat.Intf,
  DelphiDoom.Quake3.Video.Intf, DelphiDoom.Quake3.Joystick.Intf, DelphiDoom.Q3Host.ServerBans.Intf,
  DelphiDoom.Q3Host.Multicast6;

type
  /// <summary>Assembles a dedicated server of Quake III from the command line, a clock and a place to write to</summary>
  TQuake3Factory = class sealed
  public
    /// <summary>
    ///   The "set" lines of the command line run first (Com_StartupVariable: the latched variables like g_gametype
    ///   and sv_maxclients take the value from the start, fs_basepath and fs_game say where the paks are); then the
    ///   file system, the server and the rest are made, and the other lines wait in the command buffer. Raises
    ///   EQ3ProgramException when the folder of the game is not there. With "-glwindow" the screen comes from
    ///   AScreenOpener (EQ3ProgramException without it) and cgame is drawn in its context. With a window and
    ///   ASoundOutput the sound effects and the music of cgame are played on it, unless s_initsound is 0; without ASoundOutput
    ///   nothing is heard. With a window and AJoystick the joystick of win_input.c is read when in_joystick is 1
    /// </summary>
    class function CreateDedicatedServer(const AOptions: TQ3ProgramOptions; const AClock: IQ3Clock;
      const AWriter: TProc<string>; const AScreenOpener: TQ3ScreenOpener = nil;
      const AClipboard: IClipboardText = nil;
      const ASoundOutput: IGameHostPcmOutput = nil; const AUdp: INetUdp = nil;
      const AHttp: INetHttp = nil; const AUdp6: INetUdp6 = nil;
      const AJoystick: IQ3JoystickSystem = nil): TQ3DedicatedServer; static;
  strict private
    class procedure AddClientSound(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole;
      const AOutput: IGameHostPcmOutput); static;
    class function MusicWarningOf(const APrint: IQ3HostConsole): TProc<string>; static;
    class procedure AddClientConsole(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole;
      const ALog: IQ3ConsoleLog); static;
    class procedure AddClientGame(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole;
      const ALimits: TQvmLimits); static;
    class function ProtocolOf(const ACVars: IQ3CVarSystem;
      const APrint: IQ3HostConsole): TQ3ProtocolProfile; static;
    class function MillisecondsOf(const AClock: IQ3Clock): TFunc<Integer>; static;
    class function IntegerCVarOf(const ACVars: IQ3CVarSystem; const AName: AnsiString): TFunc<Integer>; static;
    class function NotifySecondsOf(const ACVars: IQ3CVarSystem): TFunc<Single>; static;
    class function PhaseOf(const AServer: TQ3DedicatedServer): TFunc<TQ3DummyClientPhase>; static;
    class function ReliableCommandOf(const AServer: TQ3DedicatedServer): TProc<AnsiString>; static;
    class function DownloadCommandOf(const AServer: TQ3DedicatedServer): TProc<AnsiString>; static;
    class function PrintOf(const APrint: IQ3HostConsole): TProc<AnsiString>; static;
    class function ServerInfoOf(const AServer: TQ3DedicatedServer): TFunc<AnsiString>; static;
    class procedure AddDownloads(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole;
      const AFiles: IQ3DownloadFiles; const ACVars: IQ3CVarSystem; const AIdPakFolders: TArray<string>); static;
    class function CrosshairPlayerOf(const AServer: TQ3DedicatedServer): TFunc<Integer>; static;
    class function LastAttackerOf(const AServer: TQ3DedicatedServer): TFunc<Integer>; static;
    class function ClientUiOf(const AServer: TQ3DedicatedServer): TFunc<IQ3ClientUi>; static;
    class function ClientGameInputOf(const AServer: TQ3DedicatedServer): TFunc<IQ3ClientGameInput>; static;
    class function KeyStateOf(const AServer: TQ3DedicatedServer): TProc<Integer, Boolean>; static;
    class function IsPaused(const AServer: TQ3DedicatedServer): Boolean; static;
    class function IsRemote(const AServer: TQ3DedicatedServer): Boolean; static;
    class function IsDemo(const AServer: TQ3DedicatedServer): Boolean; static;
    class function ForwardPhaseOf(const AServer: TQ3DedicatedServer): TFunc<TQ3DummyClientPhase>; static;
    class function DemoPlayingOf(const AServer: TQ3DedicatedServer): TFunc<Boolean>; static;
    class function StopDemoOf(const AServer: TQ3DedicatedServer): TProc; static;
    class procedure AddDemoSession(const AServer: TQ3DedicatedServer; const ASettings: TQ3ServerSettings;
      const ACoder: IQ3HuffmanCoder; const APrint: IQ3HostConsole); static;
    class function RemoteActiveOf(const AServer: TQ3DedicatedServer): TFunc<Boolean>; static;
    class function LeaveRemoteOf(const AServer: TQ3DedicatedServer): TProc; static;
    class procedure AddRemoteSession(const AServer: TQ3DedicatedServer; const ASettings: TQ3ServerSettings;
      const ACoder: IQ3HuffmanCoder; const APrint: IQ3HostConsole); static;
    class procedure AddRconClient(const AServer: TQ3DedicatedServer; const AArguments: IQ3CommandArguments;
      const ACVars: IQ3CVarSystem; const ACommands: IQ3CommandRegistry; const APrint: IQ3HostConsole); static;
    class procedure AddServerBrowser(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole;
      const ACache: IQ3ServerCacheStore); static;
    class function MasterNameOf(const ACVars: IQ3CVarSystem): TFunc<string>; static;
    class function PeerTextOf(const APeers: TQ3PeerAddressTable): TQ3NetAddressText; static;
    class function MasterSendOf(const ASocket: TQ3DualDatagramSocket): TQ3MasterAddressSend; static;
    class procedure AddIpv6Listener(const AServer: TQ3DedicatedServer; const AOutput: IQ3HostConsole;
      var ASettings: TQ3ServerSettings); static;
    class function MaxPingOf(const ACVars: IQ3CVarSystem): TFunc<Integer>; static;
    class function ServerRunningOf(const AServer: TQ3DedicatedServer): TFunc<Boolean>; static;
    class function LevelExistsOf(const AFiles: IGameFileSystem): TFunc<AnsiString, Boolean>; static;
    class function MapLoadingOf(const AServer: TQ3DedicatedServer): TFunc<Boolean>; static;
    class function ShowConnectingOf(const AServer: TQ3DedicatedServer): TProc; static;
    class function QuitOf(const AServer: TQ3DedicatedServer): TProc; static;
    class procedure AddServer(const AServer: TQ3DedicatedServer; const ASettings: TQ3ServerSettings;
      const ACoder: IQ3HuffmanCoder); static;
    class procedure AddServerCommands(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole;
      const ASettings: TQ3ServerSettings); static;
    class function BanSendOf(const AServer: TQ3DedicatedServer): TQ3HeartbeatSend; static;
    class procedure AddBans(const AServer: TQ3DedicatedServer; const AOutput: IQ3HostConsole;
      var ASettings: TQ3ServerSettings; const AHomePath, ABasePath, ABaseGame: string); static;
    class function PeerAddressOf(const AServer: TQ3DedicatedServer): TQ3PeerAddressOf; static;
    class function GroupSocketOf(const AMulticast: TQ3Multicast6): TFunc<INetDatagramSocket6>; static;
    class procedure AddGameRestart(const AServer: TQ3DedicatedServer); static;
    class function ClientRunningOf(const AServer: TQ3DedicatedServer): TFunc<Boolean>; static;
    class function ProgramRestartOf(const AServer: TQ3DedicatedServer): TProc<string>; static;
    class function MulticastEnabledOf(const ACVars: IQ3CVarSystem): TFunc<Boolean>; static;
    class procedure AddRemoteConsole(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole); static;
    class procedure AddKillServer(const AServer: TQ3DedicatedServer; const ASettings: TQ3ServerSettings;
      const ACoder: IQ3HuffmanCoder; const APrint: IQ3HostConsole); static;
    class procedure AddLocalGame(const AServer: TQ3DedicatedServer; const ASettings: TQ3ServerSettings;
      const ACoder: IQ3HuffmanCoder; const APrint: IQ3HostConsole); static;
    class procedure DisconnectGame(const AServer: TQ3DedicatedServer; const ASettings: TQ3ServerSettings;
      const ACoder: IQ3HuffmanCoder; const APrint: IQ3HostConsole); static;
    class procedure AddClientUi(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole;
      const ALimits: TQvmLimits; const ASound: IQ3HostSound); static;
    class function StopCinematicOf(const AServer: TQ3DedicatedServer): TProc; static;
    class function CinematicDrawOf(const ARaw: IQ3RenderRawImage;
      const AVideo: IQ3VideoOutput): TQ3CinematicDraw; static;
    class function StopSoundsOf(const ASound: IQ3ClientRawSound): TProc; static;
    class procedure AddCinematic(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole); static;
    class procedure AddCinematicTable(const AServer: TQ3DedicatedServer); static;
    class function ModuleCinematicsOf(const AServer: TQ3DedicatedServer): IQ3HostCinematics; static;
    class procedure AddVideoRestart(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole;
      const AGame, ABaseGame: string; const AGameFolder: IQ3GameFolderRestarter); static;
    class function MayWriteOf(const AHomePath, ASavePath, ABasePath, AGameBase: string): TFunc<string, Boolean>; static;
    class function FollowServerGameOf(const AServer: TQ3DedicatedServer): TProc<AnsiString>; static;
    class function GameFolderOf(const AServer: TQ3DedicatedServer; const ASelection: IGameFolderSelection;
      const AStartGame, ABaseGame: string; ASafe: Boolean; const AMayWrite: TFunc<string, Boolean>;
      const APrint: IQ3HostConsole): IQ3GameFolderRestarter; static;
    class procedure AddRestarts(const AServer: TQ3DedicatedServer; const AFiles: IGameFileSystem); static;
    class procedure AddRestartServices(const AServer: TQ3DedicatedServer); static;
    class function RenderStartupOf(const ACVars: IQ3CVarSystem; const APrint: IQ3HostConsole;
      const AVideo: IQ3VideoOutput): TFunc<TQ3RenderStartup>; static;
  end;

implementation

uses
  System.IOUtils, System.Math, DelphiDoom.Net.LoopbackTransport, DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Factory,
  DelphiDoom.Quake3.FramePacing,
  DelphiDoom.Console.Q3.Types, DelphiDoom.Console.Q3.Factory,
  DelphiDoom.Console.Q3.UnhandledCommands, DelphiDoom.Console.Q3.GameFileSystem, DelphiDoom.Quake3.DeferredFiles,
  DelphiDoom.Scanner.Q3.GlobalDefines, DelphiDoom.Scanner.Q3.SourceHandles,
  DelphiDoom.Scanner.Q3.ScriptLoader, DelphiDoom.Net.Q3.Factory,
  DelphiDoom.Net.Q3.ConsoleInfoWriter, DelphiDoom.Qvm.Intf, DelphiDoom.Qvm.Factory, DelphiDoom.Q3Host.Opcodes,
  DelphiDoom.Q3Host.ClientGame, DelphiDoom.Q3Host.ClientRecordingRenderer,
  DelphiDoom.Q3Host.ClientNullSound, DelphiDoom.Q3Host.ClientNullCinematics, DelphiDoom.Q3Host.ClientNullSystem,
  DelphiDoom.Q3Host.ClientKeys, DelphiDoom.Q3Host.GameFiles, DelphiDoom.Q3Host.ClipMap,
  DelphiDoom.Q3Host.MapLoader, DelphiDoom.Quake3.ClientGameDriver,
  DelphiDoom.Q3Host.ClientScriptFiles, DelphiDoom.Q3Host.ServerNetwork, DelphiDoom.Q3Host.PakChecksums,
  DelphiDoom.Q3Host.PakReferencingFiles, DelphiDoom.Q3Host.PureClientPaks, DelphiDoom.Wad.Fs.Search.Intf,
  DelphiDoom.Quake3.ConsoleOutput, DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.BotCvars,
  DelphiDoom.Quake3.Calendar, DelphiDoom.Quake3.HostTime, DelphiDoom.Quake3.ServerCommands,
  DelphiDoom.Quake3.DedicatedLoop, DelphiDoom.Quake3.ConsoleLogSink, DelphiDoom.Q3Host.PrintRedirect.Intf,
  DelphiDoom.Q3Host.RemoteConsole,
  DelphiDoom.Quake3.Input.Intf, DelphiDoom.Quake3.Input.State, DelphiDoom.Quake3.Input.UserCmdBuilder,
  DelphiDoom.Quake3.Input.Cvars, DelphiDoom.Quake3.Input.CenterViewCommand, DelphiDoom.Quake3.WriteFolder, DelphiDoom.Quake3.Config.Writer,
  DelphiDoom.GameHost.Events.Intf, DelphiDoom.GameHost.EventFanOut, DelphiDoom.Quake3.Input.KeyBindings,
  DelphiDoom.Quake3.Input.BindCommands, DelphiDoom.Quake3.Input.ButtonSet, DelphiDoom.Quake3.Input.StartupConfig,
  DelphiDoom.Quake3.CommandForwarder, DelphiDoom.Q3Render.Factory, DelphiDoom.Quake3.Joystick.Input,
  DelphiDoom.Quake3.Joystick.BallMouse, DelphiDoom.Logging.Intf, DelphiDoom.Logging.Factory,
  DelphiDoom.Decl.Q3Shader.Calc.FloatMask, DelphiDoom.Q3Render.Backend.Gl,
  DelphiDoom.Q3Render.Backend.Gl.DispatchSink, DelphiDoom.Q3Render.Backend.Gl.CountingSink,
  DelphiDoom.Q3Render.Context.Intf, DelphiDoom.Q3Render.Context.PresentingFrames,
  DelphiDoom.Q3Render.Texture.Intf, DelphiDoom.Q3Render.Scene.Types, DelphiDoom.Quake3.Console.Intf,
  DelphiDoom.Quake3.Console.Input, DelphiDoom.Quake3.Console.Drawer, DelphiDoom.Quake3.Console.HostCanvas,
  DelphiDoom.Quake3.Console.ScrollBuffer, DelphiDoom.Quake3.Console.Completer, DelphiDoom.Quake3.Chat.Input,
  DelphiDoom.Audio.Q3.SoundSystem, DelphiDoom.Audio.Q3.Factory, DelphiDoom.Sound.Factory,
  DelphiDoom.Audio.Q3.BackgroundTrack, DelphiDoom.Audio.Q3.Intf, DelphiDoom.Sndfile.Intf,
  DelphiDoom.Q3Host.ClientSoundAdapter, DelphiDoom.Quake3.Sound.Device,
  DelphiDoom.Quake3.Sound.Clock, DelphiDoom.Quake3.Sound.PakFiles, DelphiDoom.Quake3.Sound.Client,
  DelphiDoom.Q3Host.ClientUi, DelphiDoom.Q3Host.ClientCdKey, DelphiDoom.Q3Host.UiLanServers,
  DelphiDoom.Quake3.Menu.Intf, DelphiDoom.Quake3.Menu.Input, DelphiDoom.Quake3.Menu.Connection,
  DelphiDoom.Quake3.LocalGame, DelphiDoom.Quake3.LocalGame.CvarMirror, DelphiDoom.Quake3.Net.Listener,
  DelphiDoom.Quake3.Remote.Session, DelphiDoom.Quake3.RconClient, DelphiDoom.Q3Host.PacketChannel.Node,
  DelphiDoom.Quake3.Net.Browser, DelphiDoom.Q3Host.UiPingList,
  DelphiDoom.Q3Host.Types, DelphiDoom.Net.Q3.Types,
  DelphiDoom.Q3Host.PacketChannel.Udp, DelphiDoom.Q3Host.PacketChannel.Merged, DelphiDoom.Q3Host.ServerSnapshots,
  DelphiDoom.Q3Host.PacketChannel.Dual, DelphiDoom.Q3Host.PeerPins,
  DelphiDoom.Quake3.Net.Ip6MasterResolver, DelphiDoom.Net.Q3.AddressEx.Types, DelphiDoom.Net.Transport.Types,
  DelphiDoom.Quake3.DemoSession, DelphiDoom.Q3Host.ClientDemoRecorder, DelphiDoom.Cinematic.Intf,
  DelphiDoom.Cinematic.RoqPlayerImage,
  DelphiDoom.Quake3.Cinematic.Session, DelphiDoom.Quake3.Cinematic.Audio, DelphiDoom.Q3Host.ModList,
  DelphiDoom.Wad.Fs.Disk, DelphiDoom.Quake3.VideoRestart, DelphiDoom.Wad.Fs.PackLoader,
  DelphiDoom.Q3Host.Download.DiskFiles, DelphiDoom.Q3Host.ClientDownloads, DelphiDoom.Quake3.Restart.Intf,
  DelphiDoom.Quake3.Restart.Registry, DelphiDoom.Quake3.Restart.Client, DelphiDoom.Quake3.Restart.Condition,
  DelphiDoom.Quake3.Restart.FileSystem, DelphiDoom.Quake3.Restart.Ui, DelphiDoom.Quake3.Restart.ClientGame,
  DelphiDoom.Quake3.Restart.Renderer, DelphiDoom.Quake3.Restart.Sound, DelphiDoom.Quake3.Renderer.Cvars,
  DelphiDoom.Quake3.GameFolderRestart, DelphiDoom.Quake3.Net.MasterResolver, DelphiDoom.Quake3.Cgame.Input,
  DelphiDoom.Q3Host.AuthorizeBan,
  DelphiDoom.Q3Render.Backend.Gl.Api, DelphiDoom.Q3Host.ServerCache.DiskStore, DelphiDoom.Net.Q3.InfoString,
  DelphiDoom.Quake3.Video.Output, DelphiDoom.Quake3.Video.Mode, DelphiDoom.Q3Host.ServerBans,
  DelphiDoom.Q3Host.ServerBans.DiskFile, DelphiDoom.Q3Host.ServerAdmin, DelphiDoom.Net.Datagram6.Types,
  DelphiDoom.Quake3.GameRestart, DelphiDoom.Quake3.GameRestart.Steps;

resourcestring
  SNoNetwork = 'This program cannot open sockets (-listen)';
  SNoBasePath = 'The folder fs_basepath "%s" does not exist';
  SNoSearchControl = 'The file system cannot limit its search list (IGameSearchControl)';
  SNoCgameFile = 'vm/cgame.qvm is not in the game folder';
  SHomeInData = 'Quake3Server: fs_homepath is in the data of the game: writing in %s';
  SProtocolNotSupported = 'Quake3Server: com_protocol %d is not supported (68, 70 or 71): the protocol is 68';
  SNoUiFile = 'vm/ui.qvm is not in the game folder';
  SNoScreen = 'This program cannot open a window (-glwindow)';
  SScreenOpened = 'Quake3Server: window of %dx%d, %s';
  SSoundOpened = 'Quake3Server: sound effects at %d Hz and music (+set s_initsound 0 turns the sound off)';
  SSoundNotInitializing = 'Quake3Server: sound not initializing (s_initsound 0)';
  SSoundNoDevice = 'Quake3Server: no sound device: the game goes on without sound';
  SControls = 'Quake3Server: W A S D move, mouse look, Space jump, C crouch, Ctrl or left button fire, ' +
    'Shift walk, 1-9 0 or wheel weapon, key below Esc console (/kill, /say text; Enter runs, Esc closes), ' +
    'T chat (Enter sends, Esc cancels), Esc menu of the game, /quit or closing the window leaves';

{ TQuake3Factory }

// com_protocol of ioquake3 (CVAR_INIT: only the command line gives it), read after the set lines; the variable
// "protocol" of the server and of the client says the same number. com_legacyprotocol (CVAR_INIT too) is 0 by
// default, unlike ioquake3 (68): "+set com_protocol 71 +set com_legacyprotocol 68" is ioquake3, com_protocol 71
// alone OpenArena, which has no such variable
class function TQuake3Factory.ProtocolOf(const ACVars: IQ3CVarSystem;
  const APrint: IQ3HostConsole): TQ3ProtocolProfile;
var
  LVersion, LLegacy: Integer;
begin
  ACVars.Get('com_protocol', AnsiString(IntToStr(TQ3ProtocolProfile.QUAKE3_VERSION)), Q3_CVAR_INIT);
  ACVars.Get('com_legacyprotocol', '0', Q3_CVAR_INIT);
  LVersion := ACVars.VariableIntegerValue('com_protocol');
  LLegacy := ACVars.VariableIntegerValue('com_legacyprotocol');
  if not TQ3ProtocolProfile.TryForVersions(LVersion, LLegacy, Result) then
  begin
    APrint.Print(AnsiString(Format(SProtocolNotSupported, [LVersion]) + #10));
    ACVars.Set2('com_protocol', AnsiString(IntToStr(Result.Version)), True);
    ACVars.Set2('com_legacyprotocol', '0', True);
  end;
end;

// a function of its own: the closure holds the clock and nothing else of the caller
class function TQuake3Factory.MillisecondsOf(const AClock: IQ3Clock): TFunc<Integer>;
begin
  Result :=
    function: Integer
    begin
      Result := AClock.Milliseconds;
    end;
end;

// con_notifytime of Con_Init
class function TQuake3Factory.NotifySecondsOf(const ACVars: IQ3CVarSystem): TFunc<Single>;
begin
  ACVars.Get('con_notifytime', '3', 0);
  Result :=
    function: Single
    begin
      Result := ACVars.VariableValue('con_notifytime');
    end;
end;

// functions of their own too: the forwarder holds these closures, and the frame of AddClientConsole holds the
// forwarder (a cycle if they were its closures)
class function TQuake3Factory.PhaseOf(const AServer: TQ3DedicatedServer): TFunc<TQ3DummyClientPhase>;
begin
  Result :=
    function: TQ3DummyClientPhase
    begin
      Result := AServer.Parts.Dummy.Phase;
    end;
end;

class function TQuake3Factory.ReliableCommandOf(const AServer: TQ3DedicatedServer): TProc<AnsiString>;
begin
  Result :=
    procedure(AText: AnsiString)
    begin
      // CL_ForwardCommandToServer: nothing goes to a demo
      if not IsDemo(AServer) then
        AServer.Parts.Dummy.State.AddReliableCommand(AText);
    end;
end;

// the commands of the downloads go to the server like any reliable command
class function TQuake3Factory.DownloadCommandOf(const AServer: TQ3DedicatedServer): TProc<AnsiString>;
begin
  Result :=
    procedure(AText: AnsiString)
    begin
      AServer.Parts.Dummy.State.AddReliableCommand(AText);
    end;
end;

class function TQuake3Factory.PrintOf(const APrint: IQ3HostConsole): TProc<AnsiString>;
begin
  Result :=
    procedure(AText: AnsiString)
    begin
      APrint.Print(AText);
    end;
end;

// CS_SERVERINFO of the last gamestate; a function of its own: the closure holds the program and nothing else
class function TQuake3Factory.ServerInfoOf(const AServer: TQ3DedicatedServer): TFunc<AnsiString>;
begin
  Result :=
    function: AnsiString
    begin
      Result := AServer.Parts.Dummy.State.ConfigString(0);
    end;
end;

// CL_InitDownloads: cl_allowDownload (archived, 0 as in the C) and the paks of the server that the client lacks
class procedure TQuake3Factory.AddDownloads(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole;
  const AFiles: IQ3DownloadFiles; const ACVars: IQ3CVarSystem; const AIdPakFolders: TArray<string>);
var
  LSettings: TQ3ClientDownloadSettings;
begin
  ACVars.Get('cl_allowDownload', '0', Q3_CVAR_ARCHIVE);
  LSettings := Default(TQ3ClientDownloadSettings);
  LSettings.Files := AFiles;
  LSettings.FileSystem := AServer.Parts.Files;
  LSettings.Pure := AServer.Parts.PureClient;
  LSettings.Paks := AServer.Parts.Paks;
  LSettings.PackLoader := TZipPackLoader.Create(TGameDisk.Create);
  LSettings.AllowDownload := IntegerCVarOf(ACVars, 'cl_allowDownload');
  // sv_allowDownload and sv_dlURL of the server: HTTP with the web the program was given
  LSettings.ServerInfo := ServerInfoOf(AServer);
  LSettings.Http := AServer.Parts.Http;
  LSettings.SendCommand := DownloadCommandOf(AServer);
  LSettings.Print := PrintOf(APrint);
  LSettings.IdPakFolders := AIdPakFolders;
  AServer.Parts.Dummy.Downloads := TQ3ClientDownloads.Create(LSettings);
end;

// the phase as the forwarder sees it: a demo is not a server that takes commands
class function TQuake3Factory.ForwardPhaseOf(const AServer: TQ3DedicatedServer): TFunc<TQ3DummyClientPhase>;
begin
  Result :=
    function: TQ3DummyClientPhase
    begin
      Result := AServer.Parts.Dummy.Phase;
      if IsDemo(AServer) then
        Result := TQ3DummyClientPhase.Waiting;
    end;
end;

class function TQuake3Factory.IsDemo(const AServer: TQ3DedicatedServer): Boolean;
begin
  Result := Assigned(AServer.Parts.Demo) and AServer.Parts.Demo.IsPlaying;
end;

// the demo session and the cinematic are made after the input chain: a key ends either (CL_KeyEvent, "clc.demoplaying
// || cls.state == CA_CINEMATIC")
class function TQuake3Factory.DemoPlayingOf(const AServer: TQ3DedicatedServer): TFunc<Boolean>;
begin
  Result :=
    function: Boolean
    begin
      Result := IsDemo(AServer) or (Assigned(AServer.Parts.Cinematic) and AServer.Parts.Cinematic.IsPlaying);
    end;
end;

class function TQuake3Factory.StopDemoOf(const AServer: TQ3DedicatedServer): TProc;
begin
  Result :=
    procedure
    begin
      if Assigned(AServer.Parts.Cinematic) and AServer.Parts.Cinematic.IsPlaying then
      begin
        // the key is Esc out of a game: CL_Disconnect_f (SCR_StopCinematic), S_StopAllSounds, the main menu; the
        // nextmap of the cinematic runs after it
        AServer.Parts.Cinematic.Stop;
        if Assigned(AServer.Parts.ClientUi) and AServer.Parts.ClientUi.IsRunning then
          AServer.Parts.ClientUi.OpenMenu(Q3_UIMENU_MAIN);
      end
      else if Assigned(AServer.Parts.Demo) then
        AServer.Parts.Demo.RequestStop;
    end;
end;

// cgame is made after the chat line: it is looked for when the command runs
class function TQuake3Factory.CrosshairPlayerOf(const AServer: TQ3DedicatedServer): TFunc<Integer>;
begin
  Result :=
    function: Integer
    begin
      Result := -1;
      if Assigned(AServer.Parts.ClientGame) then
        Result := AServer.Parts.ClientGame.CrosshairPlayer;
    end;
end;

class function TQuake3Factory.LastAttackerOf(const AServer: TQ3DedicatedServer): TFunc<Integer>;
begin
  Result :=
    function: Integer
    begin
      Result := -1;
      if Assigned(AServer.Parts.ClientGame) then
        Result := AServer.Parts.ClientGame.LastAttacker;
    end;
end;

// ui is made after the input chain: it is looked for when an event or a command comes
class function TQuake3Factory.ClientUiOf(const AServer: TQ3DedicatedServer): TFunc<IQ3ClientUi>;
begin
  Result :=
    function: IQ3ClientUi
    begin
      Result := AServer.Parts.ClientUi;
    end;
end;

// NET_OutOfBandPrint( NS_SERVER, ... ) through the network the server has when the command runs
class function TQuake3Factory.BanSendOf(const AServer: TQ3DedicatedServer): TQ3HeartbeatSend;
begin
  Result :=
    procedure(const AAddress: TQ3NetAddress; const AText: AnsiString)
    begin
      if Assigned(AServer.Parts.ServerNetworkIntf) then
        AServer.Parts.ServerNetworkIntf.SendOutOfBand(AAddress, AText);
    end;
end;

// cgame is made after the input chain: it is looked for when an event comes
class function TQuake3Factory.ClientGameInputOf(const AServer: TQ3DedicatedServer): TFunc<IQ3ClientGameInput>;
begin
  Result :=
    function: IQ3ClientGameInput
    begin
      if not Supports(AServer.Parts.ClientGame, IQ3ClientGameInput, Result) or
        not AServer.Parts.ClientGame.IsRunning then
        Result := nil;
    end;
end;

// keys[].down, which Key_IsDown of the modules reads
class function TQuake3Factory.KeyStateOf(const AServer: TQ3DedicatedServer): TProc<Integer, Boolean>;
begin
  Result :=
    procedure(AKey: Integer; ADown: Boolean)
    begin
      (AServer.Parts.ClientKeys as TQ3ClientKeys).SetDown(AKey, ADown);
    end;
end;

// SV_CheckPaused and CL_SendCmd: the menu of the game sets cl_paused; the game stops only when the only player
// is the one of the process
class function TQuake3Factory.IsPaused(const AServer: TQ3DedicatedServer): Boolean;
var
  LIndex, LCount: Integer;
begin
  Result := Assigned(AServer.Parts.ClientUi) and
    (AServer.Parts.ClientConsole.CVars.VariableIntegerValue('cl_paused') <> 0) and not IsRemote(AServer) and
    not IsDemo(AServer);
  if not Result or not Assigned(AServer.Parts.Server) or not AServer.Parts.Server.IsRunning then
    Exit;
  LCount := 0;
  for LIndex := 0 to AServer.Parts.Server.ServerState.MaxClients - 1 do
    if (AServer.Parts.Server.ClientPhase[LIndex] >= TQ3ServerClientPhase.Connected) and
      not AServer.Parts.Server.ClientIsBot[LIndex] then
      Inc(LCount);
  Result := LCount <= 1;
end;

class function TQuake3Factory.IsRemote(const AServer: TQ3DedicatedServer): Boolean;
begin
  Result := Assigned(AServer.Parts.Remote) and AServer.Parts.Remote.IsActive;
end;

class function TQuake3Factory.RemoteActiveOf(const AServer: TQ3DedicatedServer): TFunc<Boolean>;
begin
  Result :=
    function: Boolean
    begin
      // for the local game a demo is as a server elsewhere: not the one of the process
      Result := IsRemote(AServer) or (Assigned(AServer.Parts.Demo) and AServer.Parts.Demo.IsActive);
    end;
end;

class function TQuake3Factory.LeaveRemoteOf(const AServer: TQ3DedicatedServer): TProc;
begin
  Result :=
    procedure
    begin
      if Assigned(AServer.Parts.Remote) then
        AServer.Parts.Remote.RequestLeave;
      if Assigned(AServer.Parts.Demo) then
        AServer.Parts.Demo.RequestStop;
    end;
end;

// "record", "stoprecord" and "demo" on the console of the client, on the one of the server without it
class procedure TQuake3Factory.AddDemoSession(const AServer: TQ3DedicatedServer;
  const ASettings: TQ3ServerSettings; const ACoder: IQ3HuffmanCoder; const APrint: IQ3HostConsole);
var
  LSettings: TQ3DemoSessionSettings;
  LConsole: TQ3Console;
begin
  LConsole := AServer.Parts.Console;
  if Assigned(AServer.Parts.ClientConsole) then
  begin
    LConsole := AServer.Parts.ClientConsole;
    // the menu of the demos of ui.qvm lists demos/*.dm_<protocol>
    LConsole.CVars.Get('protocol', AnsiString(IntToStr(ASettings.Protocol)), Q3_CVAR_ROM);
  end;
  AServer.Parts.Dummy.Recorder := TQ3ClientDemoRecorder.Create(AServer.Parts.Dummy.State, AServer.Parts.Writer,
    ACoder, APrint);
  LSettings := Default(TQ3DemoSessionSettings);
  LSettings.Arguments := LConsole.Arguments;
  LSettings.CVars := LConsole.CVars;
  LSettings.Buffer := LConsole.Buffer;
  LSettings.Print := APrint;
  LSettings.Files := AServer.Parts.Files;
  LSettings.Client := AServer.Parts.Dummy;
  LSettings.Coder := ACoder;
  LSettings.Milliseconds := MillisecondsOf(AServer.Parts.Clock);
  LSettings.Leave :=
    procedure
    begin
      if IsRemote(AServer) then
        AServer.Parts.Remote.LeaveImmediately
      else
        DisconnectGame(AServer, ASettings, ACoder, APrint);
    end;
  TQ3ProtocolProfile.TryForVersions(ASettings.Protocol, ASettings.LegacyProtocol, LSettings.Protocol);
  AServer.Parts.Demo := TQ3DemoSession.Create(LSettings);
  AServer.Parts.Demo.Register(LConsole.Commands);
end;

// "connect" of the client: the game in progress ends with DisconnectGame, as "Leave arena"
class procedure TQuake3Factory.AddRemoteSession(const AServer: TQ3DedicatedServer;
  const ASettings: TQ3ServerSettings; const ACoder: IQ3HuffmanCoder; const APrint: IQ3HostConsole);
var
  LSettings: TQ3RemoteSessionSettings;
  LConsole: TQ3Console;
begin
  LConsole := AServer.Parts.Console;
  if Assigned(AServer.Parts.ClientConsole) then
    LConsole := AServer.Parts.ClientConsole;
  LSettings := Default(TQ3RemoteSessionSettings);
  LSettings.Udp := AServer.Parts.Udp;
  LSettings.Udp6 := AServer.Parts.Udp6;
  LSettings.Arguments := LConsole.Arguments;
  LSettings.CVars := LConsole.CVars;
  LSettings.Print := APrint;
  LSettings.Client := AServer.Parts.Dummy;
  LSettings.Milliseconds := MillisecondsOf(AServer.Parts.Clock);
  LSettings.Leave :=
    procedure
    begin
      DisconnectGame(AServer, ASettings, ACoder, APrint);
    end;
  AServer.Parts.Remote := TQ3RemoteSession.Create(LSettings);
  // with a window "disconnect" is of the local game, which hands it over
  AServer.Parts.Remote.Register(LConsole.Commands, not Assigned(AServer.Parts.Screen));
  AddRconClient(AServer, LConsole.Arguments, LConsole.CVars, LConsole.Commands, APrint);
end;

// CL_Rcon_f: to the server that was joined, or to "rconAddress"
class procedure TQuake3Factory.AddRconClient(const AServer: TQ3DedicatedServer; const AArguments: IQ3CommandArguments;
  const ACVars: IQ3CVarSystem; const ACommands: IQ3CommandRegistry; const APrint: IQ3HostConsole);
var
  LSettings: TQ3RconClientSettings;
begin
  LSettings := Default(TQ3RconClientSettings);
  LSettings.Udp := AServer.Parts.Udp;
  LSettings.Udp6 := AServer.Parts.Udp6;
  LSettings.Arguments := AArguments;
  LSettings.CVars := ACVars;
  LSettings.Print := APrint;
  LSettings.SendToServer :=
    function(AData: TBytes): Boolean
    begin
      Result := AServer.Parts.Remote.SendToServer(AData);
    end;
  AServer.Parts.Rcon := TQ3RconClient.Create(LSettings);
  AServer.Parts.Rcon.Register(ACommands);
end;

// cl_maxPing of CL_Init; not archived here: it is made after the configuration was read, and an archived variable
// made then would rewrite q3config.cfg with nothing changed
class function TQuake3Factory.MaxPingOf(const ACVars: IQ3CVarSystem): TFunc<Integer>;
begin
  ACVars.Get('cl_maxPing', '800', 0);
  Result :=
    function: Integer
    begin
      Result := ACVars.VariableIntegerValue('cl_maxPing');
    end;
end;

// the server lists of the menus and the search of the LAN that fills them
class procedure TQuake3Factory.AddServerBrowser(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole;
  const ACache: IQ3ServerCacheStore);
var
  LConsole: TQ3Console;
  LProfile: TQ3ProtocolProfile;
  LGroup: TNetIp6Bytes;
  LInterface: Cardinal;
  LHasGroup: Boolean;
begin
  LConsole := AServer.Parts.Console;
  if Assigned(AServer.Parts.ClientConsole) then
    LConsole := AServer.Parts.ClientConsole;
  AServer.Parts.LanServers := TQ3LanServers.Create(TQ3PingList.Create(MillisecondsOf(AServer.Parts.Clock),
    MaxPingOf(LConsole.CVars)), ACache);
  AServer.Parts.Lan := AServer.Parts.LanServers;
  AServer.Parts.Browser := TQ3ServerBrowser.Create(AServer.Parts.Udp, LConsole.Arguments, APrint,
    AServer.Parts.LanServers, AServer.Parts.Server.Protocol);
  AServer.Parts.Browser.Register(LConsole.Commands);
  if Assigned(AServer.Parts.Udp6) then
  begin
    AServer.Parts.Browser.UseIpv6(AServer.Parts.Udp6, TQ3Ip6MasterResolver.Make(AServer.Parts.Udp6));
    // NET_Config of ioquake3 (the variables of the network are of the process): the group of "localservers", read
    // once (the group of a listening server, or the variables)
    TQ3NetListener.RegisterCVars(AServer.Parts.Console.CVars);
    if Assigned(AServer.Parts.Multicast) then
    begin
      LHasGroup := AServer.Parts.Multicast.HasGroup;
      LGroup := AServer.Parts.Multicast.Group;
    end
    else
      LHasGroup := TQ3Multicast6.ReadGroup(AServer.Parts.Console.CVars, APrint, LGroup, LInterface);
    if LHasGroup then
      AServer.Parts.Browser.UseMulticast(LGroup, MulticastEnabledOf(AServer.Parts.Console.CVars));
  end;
  // the master of "globalservers" follows the protocol (a fixed name in 1.32); a variable here, as sv_master1 of
  // ioquake3
  TQ3ProtocolProfile.TryForVersion(AServer.Parts.Server.Protocol, LProfile);
  LConsole.CVars.Get('sv_master1', AnsiString(LProfile.MasterServer), 0);
  AServer.Parts.Browser.MasterName := MasterNameOf(LConsole.CVars);
end;

// a function of its own: the closure keeps only the variables
class function TQuake3Factory.MasterNameOf(const ACVars: IQ3CVarSystem): TFunc<string>;
begin
  Result :=
    function: string
    begin
      Result := string(ACVars.VariableString('sv_master1'));
    end;
end;

// a function of its own: the closure keeps only the variables
class function TQuake3Factory.IntegerCVarOf(const ACVars: IQ3CVarSystem; const AName: AnsiString): TFunc<Integer>;
begin
  Result :=
    function: Integer
    begin
      Result := ACVars.VariableIntegerValue(AName);
    end;
end;

class function TQuake3Factory.ServerRunningOf(const AServer: TQ3DedicatedServer): TFunc<Boolean>;
begin
  Result :=
    function: Boolean
    begin
      Result := Assigned(AServer.Parts.Server) and AServer.Parts.Server.IsRunning;
    end;
end;

class function TQuake3Factory.LevelExistsOf(const AFiles: IGameFileSystem): TFunc<AnsiString, Boolean>;
begin
  Result :=
    function(AName: AnsiString): Boolean
    var
      LData: TBytes;
    begin
      Result := AFiles.ReadFile('maps/' + string(AName) + '.bsp', LData);
    end;
end;

// the local game is made before ui, which asks while it draws the connection screen
class function TQuake3Factory.MapLoadingOf(const AServer: TQ3DedicatedServer): TFunc<Boolean>;
begin
  Result :=
    function: Boolean
    begin
      Result := Assigned(AServer.Parts.LocalGame) and (AServer.Parts.LocalGame.Situation = TQ3Situation.Connecting);
    end;
end;

// the driver is made after the local game: it is looked for when "map" runs
class function TQuake3Factory.ShowConnectingOf(const AServer: TQ3DedicatedServer): TProc;
begin
  Result :=
    procedure
    var
      LMask: IInterface;
    begin
      if not Assigned(AServer.Parts.ClientDriver) then
        Exit;
      LMask := TQ3FloatMask.Enter;
      AServer.Parts.ClientDriver.ShowConnecting;
    end;
end;

class function TQuake3Factory.QuitOf(const AServer: TQ3DedicatedServer): TProc;
begin
  Result :=
    procedure
    begin
      if Assigned(AServer.Parts.Loop) then
        AServer.Parts.Loop.Quit;
    end;
end;

// a function of its own: the closure keeps only the table
class function TQuake3Factory.PeerTextOf(const APeers: TQ3PeerAddressTable): TQ3NetAddressText;
begin
  Result :=
    function(const AAddress: DelphiDoom.Net.Q3.Types.TQ3NetAddress): AnsiString
    begin
      Result := APeers.Text(AAddress);
    end;
end;

// the IPv6 socket of a listening server, next to the IPv4 one: the peers of the table and the text of their address
// for the server. A machine without IPv6 leaves everything as it was
class procedure TQuake3Factory.AddIpv6Listener(const AServer: TQ3DedicatedServer; const AOutput: IQ3HostConsole;
  var ASettings: TQ3ServerSettings);
var
  LBound: TNetDatagramAddress6;
  LMulticast: TQ3Multicast6Settings;
begin
  if not Assigned(AServer.Parts.Udp6) then
    Exit;
  AServer.Parts.ListenSocket6 := TQ3NetListener.Open6(AServer.Parts.Udp6, AServer.Parts.Console.CVars, AOutput,
    LBound);
  if not Assigned(AServer.Parts.ListenSocket6) then
    Exit;
  AServer.Parts.Peers := TQ3PeerAddressTable.Create;
  AServer.Parts.DualSocket := TQ3DualDatagramSocket.Create(AServer.Parts.ListenSocket, AServer.Parts.ListenSocket6);
  // NET_SetMulticast6 of NET_Config; every server that runs joins the group (NET_JoinMulticast6)
  LMulticast := Default(TQ3Multicast6Settings);
  LMulticast.CVars := AServer.Parts.Console.CVars;
  LMulticast.Socket := AServer.Parts.ListenSocket6;
  LMulticast.Bound := LBound;
  LMulticast.Udp6 := AServer.Parts.Udp6;
  LMulticast.Print := AOutput;
  AServer.Parts.Multicast := TQ3Multicast6.Create(LMulticast);
  AServer.Parts.MulticastIntf := AServer.Parts.Multicast;
  ASettings.Multicast := AServer.Parts.MulticastIntf;
  AServer.Parts.DualSocket.GroupSocket := GroupSocketOf(AServer.Parts.Multicast);
  ASettings.AddressText := PeerTextOf(AServer.Parts.Peers);
  // a connected client is never pushed out of the table by a flood of made up addresses
  ASettings.PeerPins := TQ3PeerTablePins.Create(AServer.Parts.Peers);
  // the heartbeat reaches the IPv6 address of the masters from the same socket
  ASettings.MasterResolver6 := TQ3Ip6MasterResolver.Make(AServer.Parts.Udp6);
  ASettings.MasterSend6 := MasterSendOf(AServer.Parts.DualSocket);
end;

// multicast6_socket when it is not ip6_socket; a function of its own: the closure keeps only the group (not counted:
// the parts keep it longer than the dual socket)
class function TQuake3Factory.GroupSocketOf(const AMulticast: TQ3Multicast6): TFunc<INetDatagramSocket6>;
begin
  Result :=
    function: INetDatagramSocket6
    begin
      Result := AMulticast.Socket6;
    end;
end;

// "localservers" sends to the group while net_enabled has no NET_DISABLEMCAST (Sys_SendPacket)
class function TQuake3Factory.MulticastEnabledOf(const ACVars: IQ3CVarSystem): TFunc<Boolean>;
begin
  Result :=
    function: Boolean
    begin
      Result := ACVars.VariableIntegerValue('net_enabled') and TQ3Multicast6.NET_DISABLEMCAST = 0;
    end;
end;

// NET_OutOfBandPrint; a function of its own: the closure keeps only the socket
class function TQuake3Factory.MasterSendOf(const ASocket: TQ3DualDatagramSocket): TQ3MasterAddressSend;
begin
  Result :=
    function(const AAddress: TQ3NetAddressEx; const AText: AnsiString): Boolean
    var
      LData: TBytes;
    begin
      SetLength(LData, 4 + Length(AText));
      FillChar(LData[0], 4, $FF);
      if Length(AText) > 0 then
        Move(AText[1], LData[4], Length(AText));
      try
        Result := ASocket.Send(AAddress, LData);
      except
        // a machine with no route to IPv6 must not stop the server
        on ENetException do
          Result := False;
      end;
    end;
end;

// SV_Init: the server, and with a client the wire to it
class procedure TQuake3Factory.AddServer(const AServer: TQ3DedicatedServer; const ASettings: TQ3ServerSettings;
  const ACoder: IQ3HuffmanCoder);
var
  LChannel, LRemote: IQ3PacketChannel;
begin
  AServer.Parts.Server := TQ3Server.Create(ASettings);
  // the network of the process: the server on one end of a wire in memory, the client on the other; with -listen
  // the UDP socket as well
  LChannel := nil;
  if ASettings.ClientRunning then
  begin
    AServer.Parts.Wire := TNetLoopbackPair.Create;
    LChannel := TQ3NodePacketChannel.Create(AServer.Parts.Wire.Left, True);
  end;
  if Assigned(AServer.Parts.ListenSocket) then
  begin
    // the IPv6 socket, when the program has one, goes with the IPv4 one on the same channel
    if Assigned(AServer.Parts.DualSocket) then
      LRemote := TQ3DualPacketChannel.Create(AServer.Parts.DualSocket, AServer.Parts.Peers)
    else
      LRemote := TQ3UdpPacketChannel.Create(AServer.Parts.ListenSocket);
    if Assigned(LChannel) then
      LChannel := TQ3MergedPacketChannel.Create(LChannel, LRemote)
    else
      LChannel := LRemote;
  end;
  if not Assigned(LChannel) then
    Exit;
  // the log says which datagrams of the network were dropped
  AServer.Parts.ServerNetwork := TQ3ServerNetwork.CreateOnChannel(AServer.Parts.Server, LChannel,
    AServer.Parts.Console.Arguments, ACoder, TLogFactory.CreateLog([TQ3ConsoleLogSink.Create(ASettings.Print)], nil));
  AServer.Parts.ServerNetworkIntf := AServer.Parts.ServerNetwork;
  AServer.Parts.Server.SetOutput(AServer.Parts.ServerNetworkIntf);
end;

// "say" is a command of a dedicated server only (com_dedicated)
class procedure TQuake3Factory.AddServerCommands(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole;
  const ASettings: TQ3ServerSettings);
begin
  // "banUser" reaches the authorize server as the heartbeat reaches the masters: only with "-listen"
  AServer.Parts.Commands := TQ3ServerCommands.Create(AServer.Parts.Console.Commands,
    AServer.Parts.Console.Arguments, AServer.Parts.Console.CVars, AServer.Parts.Server, APrint, QuitOf(AServer),
    ASettings.EchoBroadcast, TQ3AuthorizeBan.Create(ASettings.MasterResolver, BanSendOf(AServer), APrint));
  // the list of the bans is the same for every server of the program
  if Assigned(AServer.Parts.Bans) then
    AServer.Parts.Bans.SetServer(TQ3ServerAdmin.Create(AServer.Parts.Server, AServer.Parts.Console.CVars));
  AddRemoteConsole(AServer, APrint);
end;

// SV_Init of ioquake3: sv_banFile and the commands of the bans; the server asks them first in SV_DirectConnect
class procedure TQuake3Factory.AddBans(const AServer: TQ3DedicatedServer; const AOutput: IQ3HostConsole;
  var ASettings: TQ3ServerSettings; const AHomePath, ABasePath, ABaseGame: string);
var
  LSettings: TQ3ServerBansSettings;
  LCVars: IQ3CVarSystem;
  LBaseGame: AnsiString;
  LCommands: IQ3CommandRegistry;
begin
  LCVars := AServer.Parts.Console.CVars;
  LCVars.Get('sv_banFile', 'serverbans.dat', Q3_CVAR_ARCHIVE);
  LBaseGame := AnsiString(ABaseGame);
  LSettings := Default(TQ3ServerBansSettings);
  LSettings.Arguments := AServer.Parts.Console.Arguments;
  LSettings.Print := AOutput;
  if AHomePath <> '' then
    LSettings.Files := TQ3BanDiskFile.Create(AHomePath, ABasePath, AOutput);
  LSettings.BanFileName :=
    function: AnsiString
    begin
      Result := LCVars.VariableString('sv_banFile');
    end;
  // FS_GetCurrentGameDir: fs_game, or the base game
  LSettings.GameFolder :=
    function: AnsiString
    begin
      Result := LCVars.VariableString('fs_game');
      if Result = '' then
        Result := LBaseGame;
    end;
  // net_enabled exists in the C from the start; here only with -listen, and the default of the client is 3
  LSettings.NetEnabled :=
    function: Integer
    begin
      if Assigned(LCVars.Find('net_enabled')) then
        Result := LCVars.VariableIntegerValue('net_enabled')
      else
        Result := TQ3NetListener.NET_ENABLEV4 or TQ3NetListener.NET_ENABLEV6;
    end;
  LSettings.PeerAddress := PeerAddressOf(AServer);
  AServer.Parts.Bans := TQ3ServerBans.Create(LSettings);
  AServer.Parts.BansIntf := AServer.Parts.Bans;
  ASettings.Bans := AServer.Parts.BansIntf;
  LCommands := AServer.Parts.Console.Commands;
  LCommands.AddCommand('rehashbans', AServer.Parts.Bans.RehashBans);
  LCommands.AddCommand('listbans', AServer.Parts.Bans.ListBans);
  LCommands.AddCommand('banaddr', AServer.Parts.Bans.BanAddress);
  LCommands.AddCommand('exceptaddr', AServer.Parts.Bans.ExceptAddress);
  LCommands.AddCommand('bandel', AServer.Parts.Bans.BanDelete);
  LCommands.AddCommand('exceptdel', AServer.Parts.Bans.ExceptDelete);
  LCommands.AddCommand('flushbans', AServer.Parts.Bans.FlushBans);
end;

// "game_restart" on the console where the commands are typed (the client's, or the server's without one)
class procedure TQuake3Factory.AddGameRestart(const AServer: TQ3DedicatedServer);
var
  LSettings: TQ3ProgramGameRestartSettings;
  LConsole: TQ3Console;
begin
  LConsole := AServer.Parts.Console;
  if Assigned(AServer.Parts.ClientConsole) then
    LConsole := AServer.Parts.ClientConsole;
  LSettings := Default(TQ3ProgramGameRestartSettings);
  LSettings.ServerRunning := ServerRunningOf(AServer);
  LSettings.ClientRunning := ClientRunningOf(AServer);
  LSettings.CVars := LConsole.CVars;
  LSettings.Restart := ProgramRestartOf(AServer);
  AServer.Parts.GameRestart := TQ3GameRestart.Create(TQ3ProgramGameRestartSteps.Create(LSettings),
    LConsole.Arguments);
  AServer.Parts.GameRestart.Register(LConsole.Commands);
  AServer.Parts.GameRestart.FullyInitialized := True;
end;

// com_cl_running: the program has a client of its own
class function TQuake3Factory.ClientRunningOf(const AServer: TQ3DedicatedServer): TFunc<Boolean>;
begin
  Result :=
    function: Boolean
    begin
      Result := Assigned(AServer.Parts.Dummy);
    end;
end;

// the program ends its loop and TQ3Application.Run starts it again on the game folder
class function TQuake3Factory.ProgramRestartOf(const AServer: TQ3DedicatedServer): TProc<string>;
begin
  Result :=
    procedure(ANewGame: string)
    begin
      AServer.Parts.RestartGame := ANewGame;
      AServer.Parts.RestartRequested := True;
      if Assigned(AServer.Parts.Loop) then
        AServer.Parts.Loop.Quit;
    end;
end;

// netchan.remoteAddress of an IPv6 peer: the table of the channel, read at every call (there is one only with IPv6)
class function TQuake3Factory.PeerAddressOf(const AServer: TQ3DedicatedServer): TQ3PeerAddressOf;
begin
  Result :=
    function(const AAddress: DelphiDoom.Net.Q3.Types.TQ3NetAddress; out AFull: TQ3NetAddressEx): Boolean
    begin
      Result := Assigned(AServer.Parts.Peers) and AServer.Parts.Peers.TryResolve(AAddress, AFull);
    end;
end;

// SVC_RemoteCommand: "rcon" from the network runs on the console of the server
class procedure TQuake3Factory.AddRemoteConsole(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole);
var
  LSettings: TQ3RemoteConsoleSettings;
begin
  if not Assigned(AServer.Parts.ServerNetwork) or not Supports(APrint, IQ3PrintRedirect, LSettings.Redirect) then
    Exit;
  LSettings.Print := APrint;
  LSettings.Milliseconds := MillisecondsOf(AServer.Parts.Clock);
  LSettings.Password :=
    function: AnsiString
    begin
      Result := AServer.Parts.Console.CVars.VariableString('rconPassword');
    end;
  LSettings.Execute :=
    procedure(ALine: AnsiString)
    begin
      AServer.Parts.Console.Commands.ExecuteString(ALine);
    end;
  LSettings.Send :=
    procedure(AAddress: TQ3NetAddress; AText: AnsiString)
    begin
      AServer.Parts.ServerNetwork.SendOutOfBand(AAddress, AText);
    end;
  LSettings.AddressText :=
    function(AAddress: TQ3NetAddress): AnsiString
    begin
      Result := AServer.Parts.Server.AddressToText(AAddress);
    end;
  AServer.Parts.ServerNetwork.RemoteConsole := TQ3RemoteConsole.Create(LSettings);
end;

// CL_Disconnect_f on the server of the process: Com_Error(ERR_DISCONNECT), that is SV_Shutdown and CL_Disconnect
class procedure TQuake3Factory.DisconnectGame(const AServer: TQ3DedicatedServer;
  const ASettings: TQ3ServerSettings; const ACoder: IQ3HuffmanCoder; const APrint: IQ3HostConsole);
var
  LMask: IInterface;
begin
  LMask := TQ3FloatMask.Enter;
  if Assigned(AServer.Parts.ClientGame) then
    AServer.Parts.ClientGame.Stop;
  if Assigned(AServer.Parts.ClientUi) then
    AServer.Parts.ClientUi.Stop;
  // S_StopAllSounds: the sounds and the music of the level
  if Assigned(AServer.Parts.Sound) then
    AServer.Parts.Sound.BeginLevel;
  // a dedicated server with no client of its own ("-noclient") can be told to "killserver" too
  if Assigned(AServer.Parts.Dummy) then
    AServer.Parts.Dummy.Disconnect;
  if Assigned(AServer.Parts.ServerNetwork) then
    AServer.Parts.ServerNetwork.Farewell;
  // a server that was shut down is not used again: a new one waits for the next "map"
  FreeAndNil(AServer.Parts.Commands);
  AServer.Parts.Server.SetOutput(nil);
  AServer.Parts.ServerNetworkIntf := nil;
  AServer.Parts.ServerNetwork := nil;
  AServer.Parts.Server.Shutdown;
  FreeAndNil(AServer.Parts.Server);
  FreeAndNil(AServer.Parts.Wire);
  AddServer(AServer, ASettings, ACoder);
  if Assigned(AServer.Parts.Dummy) then
    AServer.Parts.Dummy.Connect(AServer.Parts.Server, AServer.Parts.Wire.Right);
  AddServerCommands(AServer, APrint, ASettings);
end;

// "killserver" (SV_Shutdown and CL_Disconnect): the server goes and a new one waits for the next "map". A function
// of its own: the closure must not keep the frame of the composition
class procedure TQuake3Factory.AddKillServer(const AServer: TQ3DedicatedServer; const ASettings: TQ3ServerSettings;
  const ACoder: IQ3HuffmanCoder; const APrint: IQ3HostConsole);
var
  LSettings: TQ3ServerSettings;
begin
  LSettings := ASettings;
  AServer.Parts.Loop.AddStage(
    procedure(AMilliseconds: Integer)
    begin
      if Assigned(AServer.Parts.Commands) and AServer.Parts.Commands.TakeKillRequest then
        DisconnectGame(AServer, LSettings, ACoder, APrint);
    end);
end;

class procedure TQuake3Factory.AddLocalGame(const AServer: TQ3DedicatedServer; const ASettings: TQ3ServerSettings;
  const ACoder: IQ3HuffmanCoder; const APrint: IQ3HostConsole);
var
  LSettings: TQ3LocalGameSettings;
  LUi: TBytes;
begin
  LSettings := Default(TQ3LocalGameSettings);
  LSettings.Arguments := AServer.Parts.ClientConsole.Arguments;
  LSettings.ClientCVars := AServer.Parts.ClientConsole.CVars;
  LSettings.ServerCVars := AServer.Parts.Console.CVars;
  LSettings.ServerBuffer := AServer.Parts.Console.Buffer;
  LSettings.Print := APrint;
  LSettings.Ui := ClientUiOf(AServer);
  LSettings.Phase := PhaseOf(AServer);
  LSettings.ServerRunning := ServerRunningOf(AServer);
  LSettings.ShowConnecting := ShowConnectingOf(AServer);
  LSettings.LevelExists := LevelExistsOf(AServer.Parts.Files);
  LSettings.Shutdown :=
    procedure
    begin
      DisconnectGame(AServer, ASettings, ACoder, APrint);
    end;
  LSettings.Quit := QuitOf(AServer);
  LSettings.RemoteActive := RemoteActiveOf(AServer);
  LSettings.LeaveRemote := LeaveRemoteOf(AServer);
  LSettings.StopCinematic := StopCinematicOf(AServer);
  LSettings.HasMainMenu := AServer.Parts.Files.ReadFile('vm/ui.qvm', LUi);
  // the C has one console: the menus of the game read sv_running, bot_enable and g_gametype of the server
  LSettings.Mirror := TQ3ServerCvarMirror.Create(AServer.Parts.ClientConsole.CVars, AServer.Parts.Console.CVars,
    ServerRunningOf(AServer));
  AServer.Parts.LocalGame := TQ3LocalGame.Create(LSettings);
end;

// the cinematic is made after the local game: it is looked for when "disconnect" runs
class function TQuake3Factory.StopCinematicOf(const AServer: TQ3DedicatedServer): TProc;
begin
  Result :=
    procedure
    begin
      if Assigned(AServer.Parts.Cinematic) then
        AServer.Parts.Cinematic.Stop;
    end;
end;

// SCR_DrawCinematic: re.DrawStretchRaw with the rectangle of 640 x 480 scaled to the screen (SCR_AdjustFrom640); a
// function of its own: the closure holds the renderer, the video and nothing else
class function TQuake3Factory.CinematicDrawOf(const ARaw: IQ3RenderRawImage;
  const AVideo: IQ3VideoOutput): TQ3CinematicDraw;
const
  // MAX_VIDEO_HANDLES
  VIDEO_HANDLES = 16;
var
  LLastFrames: TArray<Integer>;
  LIndex: Integer;
begin
  // cinTable[].dirty: the image goes to the texture again only when another frame is shown
  SetLength(LLastFrames, VIDEO_HANDLES);
  for LIndex := 0 to High(LLastFrames) do
    LLastFrames[LIndex] := -1;
  Result :=
    procedure(AHandle, AX, AY, AWidth, AHeight: Integer; const AImage: TRoqPlayerImage)
    var
      LDirty: Boolean;
      LScaleX: Single;
      LScaleY: Single;
    begin
      LDirty := LLastFrames[AHandle] <> AImage.FrameIndex;
      LLastFrames[AHandle] := AImage.FrameIndex;
      LScaleX := 1;
      LScaleY := 1;
      if Assigned(AVideo) then
      begin
        LScaleX := AVideo.Width / Q3_SCREEN_WIDTH;
        LScaleY := AVideo.Height / Q3_SCREEN_HEIGHT;
      end;
      ARaw.StretchRaw(AX * LScaleX, AY * LScaleY, AWidth * LScaleX, AHeight * LScaleY, AImage.Width, AImage.Height,
        AImage.Pixels, AHandle, LDirty);
    end;
end;

// S_StopAllSounds; a function of its own: the closure holds the sound and nothing else
class function TQuake3Factory.StopSoundsOf(const ASound: IQ3ClientRawSound): TProc;
begin
  Result :=
    procedure
    begin
      ASound.StopAllSounds;
    end;
end;

// cinTable of cl_cin.c: one table of 16 handles for cgame, ui and the "cinematic" command, drawn on the renderer of
// cgame and ui (re.DrawStretchRaw) and heard on their sound (S_RawSamples). Only with a window: without one cgame and ui
// keep TQ3NullCinematics and nothing changes
class procedure TQuake3Factory.AddCinematicTable(const AServer: TQ3DedicatedServer);
var
  LCinematics: TQ3RoqCinematics;
  LRaw: IQ3RenderRawImage;
  LSound: IQ3ClientRawSound;
begin
  if not Assigned(AServer.Parts.Menu) or
    not Supports(AServer.Parts.CgameRendererIntf, IQ3RenderRawImage, LRaw) then
    Exit;
  LCinematics := TQ3RoqCinematics.Create(AServer.Parts.Files, TQ3ClockHostTime.Create(AServer.Parts.Clock));
  LCinematics.OnDraw := CinematicDrawOf(LRaw, AServer.Parts.Video);
  if Supports(AServer.Parts.Sound, IQ3ClientRawSound, LSound) then
    LCinematics.AudioSink := TQ3CinematicAudio.Create(LSound);
  AServer.Parts.Cinematics := LCinematics;
end;

// the table of the cinematics as cgame and ui get it: the shared one, or one that plays nothing
class function TQuake3Factory.ModuleCinematicsOf(const AServer: TQ3DedicatedServer): IQ3HostCinematics;
begin
  Result := AServer.Parts.Cinematics;
  if not Assigned(Result) then
    Result := TQ3NullCinematics.Create;
end;

// CL_PlayCinematic_f and the cinematic of the client, on the table of cgame and ui
class procedure TQuake3Factory.AddCinematic(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole);
var
  LSound: IQ3ClientRawSound;
  LSettings: TQ3CinematicSessionSettings;
  LSession: TQ3CinematicSession;
begin
  if not Assigned(AServer.Parts.Cinematics) then
    Exit;
  LSettings := Default(TQ3CinematicSessionSettings);
  if Supports(AServer.Parts.Sound, IQ3ClientRawSound, LSound) then
    LSettings.StopSounds := StopSoundsOf(LSound);
  LSettings.Cinematics := AServer.Parts.Cinematics;
  LSettings.Arguments := AServer.Parts.ClientConsole.Arguments;
  LSettings.CVars := AServer.Parts.ClientConsole.CVars;
  LSettings.Buffer := AServer.Parts.ClientConsole.Buffer;
  LSettings.Print := APrint;
  LSettings.CloseMenu :=
    procedure
    begin
      if Assigned(AServer.Parts.ClientUi) and AServer.Parts.ClientUi.IsRunning then
        AServer.Parts.ClientUi.OpenMenu(Q3_UIMENU_NONE);
    end;
  LSettings.CloseConsole :=
    procedure
    begin
      if AServer.Parts.ConsoleLine is TQ3ConsoleInput then
        (AServer.Parts.ConsoleLine as TQ3ConsoleInput).Close;
    end;
  LSession := TQ3CinematicSession.Create(LSettings);
  AServer.Parts.Cinematic := LSession;
  LSession.Register(AServer.Parts.ClientConsole.Commands);
  AServer.Parts.ClientDriver.Cinematic := AServer.Parts.Cinematic;
end;

// a game folder may be written in place when fs_homepath is not used (the files go to the folder of the fallback) or
// when what goes below it for that folder is not in the data of the game (the rule of TQ3WriteFolder.Resolve)
class function TQuake3Factory.MayWriteOf(const AHomePath, ASavePath, ABasePath,
  AGameBase: string): TFunc<string, Boolean>;
begin
  Result :=
    function(AFolder: string): Boolean
    begin
      Result := (ASavePath <> AHomePath) or (TQ3WriteFolder.Resolve(AHomePath, ABasePath, AGameBase, AFolder, '') <> '');
    end;
end;

// FS_Restart with a new fs_game on the one file system of the program: its stage of the registry, its game folder
// and the console of the client; nil without a registry (no client)
class function TQuake3Factory.GameFolderOf(const AServer: TQ3DedicatedServer; const ASelection: IGameFolderSelection;
  const AStartGame, ABaseGame: string; ASafe: Boolean; const AMayWrite: TFunc<string, Boolean>;
  const APrint: IQ3HostConsole): IQ3GameFolderRestarter;
var
  LSettings: TQ3GameFolderRestartSettings;
begin
  if not Assigned(AServer.Parts.Restarts) or not Assigned(ASelection) or not Assigned(AServer.Parts.ClientConsole) then
    Exit(nil);
  LSettings := Default(TQ3GameFolderRestartSettings);
  LSettings.Registry := AServer.Parts.Restarts;
  LSettings.Selection := ASelection;
  LSettings.Files := AServer.Parts.Files;
  LSettings.ClientCVars := AServer.Parts.ClientConsole.CVars;
  LSettings.ServerCVars := AServer.Parts.Console.CVars;
  LSettings.Buffer := AServer.Parts.ClientConsole.Buffer;
  LSettings.Safe := ASafe;
  LSettings.BaseGame := ABaseGame;
  LSettings.StartGame := AStartGame;
  LSettings.MayWrite := AMayWrite;
  LSettings.Print := APrint;
  Result := TQ3GameFolderRestart.Create(LSettings);
end;

// "vid_restart" of the menus: a new fs_game moves the file system in place (AGameFolder), or ends the loop and
// TQ3Application.Run starts the program again on it
class procedure TQuake3Factory.AddVideoRestart(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole;
  const AGame, ABaseGame: string; const AGameFolder: IQ3GameFolderRestarter);
var
  LSettings: TQ3VideoRestartSettings;
begin
  LSettings := Default(TQ3VideoRestartSettings);
  LSettings.CVars := AServer.Parts.ClientConsole.CVars;
  LSettings.CurrentGame := AGame;
  LSettings.BaseGame := ABaseGame;
  LSettings.Print := APrint;
  LSettings.InGame :=
    function: Boolean
    begin
      Result := (Assigned(AServer.Parts.Server) and AServer.Parts.Server.IsRunning) or IsRemote(AServer) or
        IsDemo(AServer);
    end;
  LSettings.Restart :=
    procedure(ANewGame: string)
    begin
      AServer.Parts.RestartGame := ANewGame;
      AServer.Parts.RestartRequested := True;
      AServer.Parts.Loop.Quit;
    end;
  // the same fs_game: ui, cgame, the renderer (and with snd_restart the sound) start again in place
  LSettings.Registry := AServer.Parts.Restarts;
  LSettings.Client := AServer.Parts.RestartClient;
  LSettings.FileSystem := AServer.Parts.FileSystemRestarter;
  LSettings.Paks := AServer.Parts.Paks;
  LSettings.Sound := AServer.Parts.Sound;
  LSettings.GameFolder := AGameFolder;
  AServer.Parts.VideoRestart := TQ3VideoRestart.Create(LSettings);
  AServer.Parts.VideoRestart.Register(AServer.Parts.ClientConsole.Commands);
  if Assigned(AServer.Parts.Dummy) then
    AServer.Parts.Dummy.OnSystemInfo := FollowServerGameOf(AServer);
end;

// the fs_game of a server across the network; the server of the process shares the file system and a demo sets no
// variable
class function TQuake3Factory.FollowServerGameOf(const AServer: TQ3DedicatedServer): TProc<AnsiString>;
begin
  Result :=
    procedure(ASystemInfo: AnsiString)
    var
      LMask: IInterface;
      LStopped: Boolean;
    begin
      if not IsRemote(AServer) or not Assigned(AServer.Parts.VideoRestart) then
        Exit;
      LStopped := AServer.Parts.ClientConsole.Buffer.Pending <> '';
      LMask := TQ3FloatMask.Enter;
      // the "exec q3config.cfg" of FS_Restart runs before the next Com_WriteConfiguration, as with vid_restart
      if AServer.Parts.VideoRestart.FollowServerGame(string(TQ3InfoString.ValueForKey(ASystemInfo, 'fs_game'))) and
        not LStopped then
        AServer.Parts.ClientConsole.Buffer.Execute;
    end;
end;

// the registry of the services that restart, with the one file system of the program (AFiles: the one every piece
// reads from) and FS_ConditionalRestart, which the client calls after each gamestate
class procedure TQuake3Factory.AddRestarts(const AServer: TQ3DedicatedServer; const AFiles: IGameFileSystem);
begin
  AServer.Parts.Restarts := TQ3RestartRegistry.Create;
  AServer.Parts.Restarts.Add(TQ3RestartStage.FileSystem, TQ3FileSystemRestart.Create(AFiles, AServer.Parts.Paks,
    AServer.Parts.PureClient));
  AServer.Parts.FileSystemRestarter := TQ3FileSystemCondition.Create(AServer.Parts.Restarts, AServer.Parts.Paks);
  AServer.Parts.RestartClient := TQ3DummyRestartClient.Create(AServer.Parts.Dummy);
  AServer.Parts.Dummy.FileSystemRestarter := AServer.Parts.FileSystemRestarter;
end;

// R_Register of every R_Init, in a function of its own: the closure keeps only the cvars and the console
class function TQuake3Factory.RenderStartupOf(const ACVars: IQ3CVarSystem; const APrint: IQ3HostConsole;
  const AVideo: IQ3VideoOutput): TFunc<TQ3RenderStartup>;
begin
  Result :=
    function: TQ3RenderStartup
    begin
      // a video only with a screen: without one the tables are those of a full screen of 640 x 480
      Result := TQ3RendererCvars.Read(ACVars, APrint, Assigned(AVideo));
      if Assigned(AVideo) then
        AVideo.Apply(Result);
    end;
end;

// ui, cgame, the renderer and the sound of the client, when they are there, on the same objects
class procedure TQuake3Factory.AddRestartServices(const AServer: TQ3DedicatedServer);
var
  LRenderRestart: IQ3RenderRestart;
begin
  // the renderer makes its tables again on the same object (nil: they stay)
  if not Supports(AServer.Parts.CgameRendererIntf, IQ3RenderRestart, LRenderRestart) then
    LRenderRestart := nil;
  if Assigned(AServer.Parts.ClientUi) then
    AServer.Parts.Restarts.Add(TQ3RestartStage.Ui, TQ3UiRestart.Create(AServer.Parts.ClientUi,
      AServer.Parts.RestartClient));
  if Assigned(AServer.Parts.ClientGame) then
    AServer.Parts.Restarts.Add(TQ3RestartStage.ClientGame, TQ3ClientGameRestart.Create(AServer.Parts.ClientGame,
      AServer.Parts.RestartClient));
  if Assigned(AServer.Parts.CgameRendererIntf) then
    AServer.Parts.Restarts.Add(TQ3RestartStage.Renderer, TQ3RendererRestart.Create(AServer.Parts.CgameFrames,
      LRenderRestart));
  if Assigned(AServer.Parts.Sound) then
    AServer.Parts.Restarts.Add(TQ3RestartStage.Sound, TQ3SoundRestart.Create(AServer.Parts.Sound));
end;

// CL_InitUI: the module starts with the first gamestate (TQ3ClientGameDriver)
class procedure TQuake3Factory.AddClientUi(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole;
  const ALimits: TQvmLimits; const ASound: IQ3HostSound);
var
  LSettings: TQ3ClientUiSettings;
  LFiles: IGameFileSystem;
  LLimits: TQvmLimits;
  LUiFiles: TQ3GameHostFiles;
begin
  LFiles := AServer.Parts.Files;
  LLimits := ALimits;
  AServer.Parts.CdKey := TQ3ClientCdKey.Create;
  LSettings := Default(TQ3ClientUiSettings);
  LSettings.State := AServer.Parts.Dummy.State;
  LSettings.Connection := TQ3MenuConnection.Create(AServer.Parts.Dummy.State, PhaseOf(AServer),
    MapLoadingOf(AServer));
  LSettings.CVars := AServer.Parts.ClientConsole.CVars;
  LSettings.Arguments := AServer.Parts.ClientConsole.Arguments;
  LSettings.Buffer := AServer.Parts.ClientConsole.Buffer;
  LSettings.Commands := AServer.Parts.ClientConsole.Commands;
  LUiFiles := TQ3GameHostFiles.Create(LFiles, AServer.Parts.Writer);
  // "$modlist" of the menu Mods
  LUiFiles.Mods := AServer.Parts.ModList;
  LSettings.Files := LUiFiles;
  // one renderer, sound and key table for cgame and ui, as in the C
  LSettings.Renderer := AServer.Parts.CgameRendererIntf;
  LSettings.Sound := ASound;
  LSettings.Cinematics := ModuleCinematicsOf(AServer);
  LSettings.ClientSystem := TQ3NullClientSystem.Create;
  LSettings.Keys := AServer.Parts.ClientKeys;
  if Assigned(AServer.Parts.Lan) then
    LSettings.Lan := AServer.Parts.Lan
  else
    LSettings.Lan := TQ3LanServers.Create;
  LSettings.CdKey := AServer.Parts.CdKey;
  LSettings.Sources := AServer.Parts.Sources;
  LSettings.Print := APrint;
  LSettings.Time := TQ3ClockHostTime.Create(AServer.Parts.Clock);
  LSettings.Calendar := TQ3SystemCalendar.Create;
  LSettings.Loader :=
    function(const AHost: IQvmHost): IQvmMachine
    var
      LData: TBytes;
    begin
      if not LFiles.ReadFile('vm/ui.qvm', LData) then
        raise EQ3ProgramException.Create(SNoUiFile);
      Result := TQvmFactory.CreateMachine('ui', LData, AHost, LLimits);
    end;
  AServer.Parts.ClientUi := TQ3ClientUi.Create(LSettings);
end;

// a client that runs cgame has cvars and commands of its own, as a client in another process: the commands cgame
// registers (addbot, say ...) must not hide the ones of the server
class procedure TQuake3Factory.AddClientConsole(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole;
  const ALog: IQ3ConsoleLog);
var
  LForwarder: IQ3CommandForwarder;
  LForwarderObject: TQ3CommandForwarder;
  LUnhandled: IQ3UnhandledCommands;
begin
  // the end of Cmd_ExecuteString: CL_GameCommand, UI_GameCommand, then CL_ForwardCommandToServer (no server game)
  LUnhandled := TQ3UnhandledCommands.Create(
    function: Boolean
    begin
      Result := True;
    end,
    nil,
    function: Boolean
    begin
      Result := Assigned(AServer.Parts.ClientGame) and AServer.Parts.ClientGame.ConsoleCommand;
    end,
    nil,
    function: Boolean
    begin
      Result := Assigned(AServer.Parts.ClientUi) and AServer.Parts.ClientUi.ConsoleCommand;
    end,
    procedure(AText: AnsiString)
    begin
      LForwarder.Forward(AText);
    end);
  // "exec" of the client reads from the same game folder
  AServer.Parts.ClientConsole := TQ3Console.Create(ALog, TQ3GameFileSystem.Create(AServer.Parts.Files), LUnhandled,
    TQ3ConsoleInfoWriter.Create);
  AServer.Parts.ClientConsole.Init;
  LForwarderObject := TQ3CommandForwarder.Create(AServer.Parts.ClientConsole.Arguments, APrint,
    ForwardPhaseOf(AServer), ReliableCommandOf(AServer));
  LForwarder := LForwarderObject;
  // a command function is a method of an object: LForwarder keeps it alive as long as the console
  AServer.Parts.ClientConsole.Commands.AddCommand('cmd', LForwarderObject.ForwardArguments);
  // CL_InitKeyCommands: one table for the commands, the keys of the window and cgame
  AServer.Parts.ClientKeys := TQ3ClientKeys.Create(AServer.Parts.ClientConsole.CVars);
  AServer.Parts.BindCommands := TQ3BindCommands.Create(AServer.Parts.ClientConsole.Arguments,
    AServer.Parts.ClientKeys, APrint);
  AServer.Parts.BindCommands.Register(AServer.Parts.ClientConsole.Commands);
end;

// the lines of the background track; a function of its own: the closure holds the console and nothing else
class function TQuake3Factory.MusicWarningOf(const APrint: IQ3HostConsole): TProc<string>;
begin
  Result :=
    procedure(AText: string)
    begin
      APrint.Print(AnsiString(AText + #10));
    end;
end;

// S_Init of snd_dma.c with the device of the program
class procedure TQuake3Factory.AddClientSound(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole;
  const AOutput: IGameHostPcmOutput);
var
  LCVars: IQ3CVarSystem;
  LDevice: IQ3OutputSoundDevice;
  LClock: IQ3ClientSoundClock;
  LSystem: TQ3SoundSystem;
  LSndfile: ISndfile;
  LFiles: IQ3SoundFileSource;
  LSound: TQ3ClientSound;
begin
  LCVars := AServer.Parts.ClientConsole.CVars;
  TQ3ClientSound.RegisterVariables(LCVars);
  LCVars.Get('s_initsound', '1', 0);
  if LCVars.VariableIntegerValue('s_initsound') = 0 then
  begin
    APrint.Print(AnsiString(SSoundNotInitializing + #10));
    Exit;
  end;
  LDevice := TQ3PcmSoundDevice.Create(AOutput);
  if not LDevice.Open then
  begin
    APrint.Print(AnsiString(SSoundNoDevice + #10));
    Exit;
  end;
  LClock := TQ3ClientSoundClock.Create(AServer.Parts.Clock);
  LSndfile := TSoundFactory.CreateEngine;
  LFiles := TQ3PakSoundFiles.Create(AServer.Parts.Files);
  LSystem := TQ3SoundSystemFactory.CreateSoundSystem(LDevice, LClock, LSndfile, LFiles);
  // the client sound owns the system from here
  LSound := TQ3ClientSound.Create(LSystem, LDevice, LClock, LCVars, TQ3SoundSystemAdapter.Create(LSystem));
  AServer.Parts.Sound := LSound;
  LSystem.UseBackgroundMusic(TQ3BackgroundTrack.Create(LSystem.State, LSystem.Raw, LSndfile, LFiles,
    MusicWarningOf(APrint)));
  LSound.RegisterCommands(AServer.Parts.ClientConsole.Commands, AServer.Parts.ClientConsole.Arguments, APrint);
  APrint.Print(AnsiString(Format(SSoundOpened, [Q3_SOUND_SPEED]) + #10));
end;

class procedure TQuake3Factory.AddClientGame(const AServer: TQ3DedicatedServer; const APrint: IQ3HostConsole;
  const ALimits: TQvmLimits);
var
  LSettings: TQ3ClientGameSettings;
  LFiles: IGameFileSystem;
  LLimits: TQvmLimits;
  LRecorder: IQ3HostRenderer;
  LLog: ILog;
  LContext: IQ3GlContext;
  LSink: IQ3GlSink;
  LApi: IQ3GlApi;
  LOverlay: IQ3ConsoleOverlay;
  LCVars: IQ3CVarSystem;
  LWindowed: Boolean;
begin
  LFiles := AServer.Parts.Files;
  LLimits := ALimits;
  // the renderer of Q3Render (shaders, images, models and the world are loaded for real; front end and backend
  // run on every frame, the GL calls are counted and, with a screen, made in its context) over the recorder,
  // which keeps giving the handles and counting the calls of cgame
  AServer.Parts.CgameRenderer := TQ3RecordingRenderer.Create;
  LRecorder := AServer.Parts.CgameRenderer;
  LLog := TLogFactory.CreateLog([TQ3ConsoleLogSink.Create(APrint)], nil);
  AServer.Parts.CgameGlCalls := TQ3RenderFactory.CreateGlCallCounter;
  LContext := nil;
  LSink := nil;
  LApi := nil;
  // R_SetColorMappings: no overbright in a window and the gamma in the texels; without a screen the full screen of
  // the goldens
  LWindowed := Assigned(AServer.Parts.Screen);
  if LWindowed then
  begin
    LContext := AServer.Parts.Screen.GetContext;
    LApi := LContext.GetApi;
    LSink := TQ3GlCountingSink.Create(TQ3GlDispatchSink.Create(LApi), AServer.Parts.CgameGlCalls);
  end;
  LCVars := AServer.Parts.ClientConsole.CVars;
  if LWindowed then
    AServer.Parts.Video := TQ3VideoOutput.Create(AServer.Parts.Screen, LCVars, APrint);
  // R_Init: the cvars are read and the tables made now, and again at every vid_restart
  AServer.Parts.CgameRendererIntf := TQ3RenderFactory.CreateRestartingHostRenderer(LRecorder, LFiles,
    AServer.Parts.CgameGlCalls, RenderStartupOf(LCVars, APrint, AServer.Parts.Video), LLog,
    MillisecondsOf(AServer.Parts.Clock),
    LSink, LApi);
  AServer.Parts.CgameFrames := AServer.Parts.CgameRendererIntf as IQ3RenderFrames;
  // SwapBuffers after the backend has drawn the frame
  if Assigned(LContext) then
    AServer.Parts.CgameFrames := TQ3PresentingFrames.Create(AServer.Parts.CgameFrames, LContext);
  // before cgame and ui: they share it with the "cinematic" command
  AddCinematicTable(AServer);
  LSettings := Default(TQ3ClientGameSettings);
  LSettings.State := AServer.Parts.Dummy.State;
  LSettings.CVars := AServer.Parts.ClientConsole.CVars;
  LSettings.Arguments := AServer.Parts.ClientConsole.Arguments;
  LSettings.Buffer := AServer.Parts.ClientConsole.Buffer;
  LSettings.Commands := AServer.Parts.ClientConsole.Commands;
  LSettings.Files := TQ3GameHostFiles.Create(LFiles, AServer.Parts.Writer);
  // the client has a clipmap of its own: the one of the server is inside the server
  LSettings.ClipMap := TQ3HostClipMap.Create(TQ3HostMapLoader.Create(LFiles));
  LSettings.Renderer := AServer.Parts.CgameRendererIntf;
  if Assigned(AServer.Parts.Sound) then
    LSettings.Sound := AServer.Parts.Sound.Host
  else
    LSettings.Sound := TQ3NullSound.Create;
  LSettings.Cinematics := ModuleCinematicsOf(AServer);
  LSettings.ClientSystem := TQ3NullClientSystem.Create;
  LSettings.Keys := AServer.Parts.ClientKeys;
  // one table of sources for the botlib and the client, as in the C
  LSettings.Sources := AServer.Parts.Sources;
  LSettings.Print := APrint;
  LSettings.Time := TQ3ClockHostTime.Create(AServer.Parts.Clock);
  LSettings.Calendar := TQ3SystemCalendar.Create;
  LSettings.Loader :=
    function(const AHost: IQvmHost): IQvmMachine
    var
      LData: TBytes;
    begin
      if not LFiles.ReadFile('vm/cgame.qvm', LData) then
        raise EQ3ProgramException.Create(SNoCgameFile);
      Result := TQvmFactory.CreateMachine('cgame', LData, AHost, LLimits);
    end;
  AServer.Parts.ClientGame := TQ3ClientGame.Create(LSettings);
  // the menus need the keys and the mouse of a window
  if Assigned(AServer.Parts.Menu) then
    AddClientUi(AServer, APrint, ALimits, LSettings.Sound);
  LOverlay := nil;
  if Assigned(AServer.Parts.ConsoleLine) then
    LOverlay := TQ3ConsoleDrawer.Create(AServer.Parts.ConsoleLine,
      TQ3ConsoleHostCanvas.Create(AServer.Parts.CgameRendererIntf,
      AServer.Parts.CgameRendererIntf as IQ3Render2DColor, AServer.Parts.Video), AServer.Parts.ConsoleText,
      MillisecondsOf(AServer.Parts.Clock), NotifySecondsOf(AServer.Parts.ClientConsole.CVars),
      AServer.Parts.ChatLine);
  AServer.Parts.ClientDriver := TQ3ClientGameDriver.Create(AServer.Parts.Dummy.State, AServer.Parts.ClientGame,
    AServer.Parts.CgameFrames, LOverlay, AServer.Parts.ConsoleText, AServer.Parts.Sound, AServer.Parts.ClientUi,
    AServer.Parts.LocalGame);
  // the cinematics of the menus need the window (a key stops them)
  if Assigned(AServer.Parts.Menu) then
    AddCinematic(AServer, APrint);
end;

class function TQuake3Factory.CreateDedicatedServer(const AOptions: TQ3ProgramOptions; const AClock: IQ3Clock;
  const AWriter: TProc<string>; const AScreenOpener: TQ3ScreenOpener;
  const AClipboard: IClipboardText; const ASoundOutput: IGameHostPcmOutput;
  const AUdp: INetUdp; const AHttp: INetHttp; const AUdp6: INetUdp6;
  const AJoystick: IQ3JoystickSystem): TQ3DedicatedServer;
var
  LServerName: string;
  LDemoName: string;
  LServer: TQ3DedicatedServer;
  LOutput: TQ3ConsoleOutput;
  LUnhandled: IQ3UnhandledCommands;
  LCoder: IQ3HuffmanCoder;
  LClientArguments: IQ3CommandArguments;
  LFsSettings: TGameFsSettings;
  LDiskFiles: IGameFileSystem;
  LInspector: IGameFileSystemInspector;
  LPaks: TQ3PakChecksums;
  LDownloadFiles: IQ3DownloadFiles;
  LIdPakFolders: TArray<string>;
  LClientCVars: IQ3CVarSystem;
  LPure: TQ3PureClientPaks;
  LControl: IGameSearchControl;
  LSelection: IGameFolderSelection;
  LSettings: TQ3ServerSettings;
  LLines: TArray<AnsiString>;
  LLine: AnsiString;
  LBasePath, LHomePath, LGame: string;
  LCount: Integer;
  LInputState: TQ3InputState;
  LButtons: TQ3ButtonSet;
  LMask: IInterface;
  LEvents: IGameHostEventSink;
  LCommandSource: IQ3UserCmdSource;
  LCenterView: TQ3CenterViewCommand;
  LSafe: Boolean;
  LConsoleInput: TQ3ConsoleInput;
  LChatInput: TQ3ChatInput;
  LMenuInput: TQ3MenuInput;
  LMenuState: IQ3MenuState;
  LCgameInput: TQ3CgameInput;
  LCgameCatcher: IQ3CgameCatcher;
  LScrollBuffer: TQ3ConsoleScrollBuffer;
  LScrolling: IQ3ConsoleScrolling;
  LTranscript: IQ3ConsoleTranscript;
  LExecFiles: TQ3DeferredFiles;
  LExecFilesIntf: IQ3FileSystem;
  LMaxPackets, LTimeNudge: TFunc<Integer>;
  LModPaths: TQ3ModListPaths;
  LProfile: TQ3ProtocolProfile;
  LJoystick: TQ3JoystickInput;
begin
  if AOptions.GlWindow and not Assigned(AScreenOpener) then
    raise EQ3ProgramException.Create(SNoScreen);
  if AOptions.Listen and not Assigned(AUdp) then
    raise EQ3ProgramException.Create(SNoNetwork);
  LMenuState := nil;
  LJoystick := nil;
  LServer := TQ3DedicatedServer.Create;
  try
    // the console of the window shows what is printed from the start
    LTranscript := nil;
    LScrolling := nil;
    LScrollBuffer := nil;
    if AOptions.GlWindow and AOptions.Cgame and not AOptions.NoClient then
    begin
      LScrollBuffer := TQ3ConsoleScrollBuffer.Create(MillisecondsOf(AClock));
      LTranscript := LScrollBuffer;
      LScrolling := LScrollBuffer;
      LServer.Parts.ConsoleText := LScrollBuffer;
    end;
    LOutput := TQ3ConsoleOutput.Create(AWriter, LTranscript);
    // the interface keeps the output alive; every other holder takes its own reference
    LServer.Parts.Print := LOutput;
    LServer.Parts.Clock := AClock;
    LServer.Parts.Udp := AUdp;
    // IPv6 is a second network of a program that has the first
    if Assigned(AUdp) then
      LServer.Parts.Udp6 := AUdp6;
    LServer.Parts.Http := AHttp;

    // Cmd_ExecuteString ends here for a line that is not a command: the game of the server may take it ("addbot")
    LUnhandled := TQ3UnhandledCommands.Create(nil,
      function: Boolean
      begin
        Result := Assigned(LServer.Parts.Server) and LServer.Parts.Server.IsRunning;
      end,
      nil,
      function: Boolean
      begin
        Result := Assigned(LServer.Parts.Server.Game) and (LServer.Parts.Server.Game.Call(GAME_CONSOLE_COMMAND, []) <> 0);
      end,
      nil, nil);
    // "exec" reads from the game folder, which the "set" lines below still have to say
    LExecFiles := TQ3DeferredFiles.Create;
    LExecFilesIntf := LExecFiles;
    LServer.Parts.Console := TQ3Console.Create(LOutput, LExecFilesIntf, LUnhandled,
      TQ3ConsoleInfoWriter.Create);
    LServer.Parts.Console.Init;
    TQ3BotCvars.Register(LServer.Parts.Console.CVars);

    // Com_StartupVariable: the set lines run before the server makes its variables
    LCount := 0;
    LSafe := False;
    SetLength(LLines, Length(AOptions.Commands));
    for LLine in AOptions.Commands do
      if TQ3CommandLine.IsSetCommand(LLine) then
        LServer.Parts.Console.Commands.ExecuteString(LLine)
      // Com_SafeMode: the first one is taken off the command line
      else if AOptions.GlWindow and not LSafe and TQ3CommandLine.IsSafeCommand(LLine) then
        LSafe := True
      else
      begin
        LLines[LCount] := LLine;
        Inc(LCount);
      end;
    SetLength(LLines, LCount);
    LServer.Parts.StartupLines := LLines;

    // FS_InitFilesystem
    LBasePath := string(LServer.Parts.Console.CVars.VariableString('fs_basepath'));
    if LBasePath = '' then
      LBasePath := GetCurrentDir;
    if not TDirectory.Exists(LBasePath) then
      raise EQ3ProgramException.CreateFmt(SNoBasePath, [LBasePath]);
    LGame := string(LServer.Parts.Console.CVars.VariableString('fs_game'));
    if LGame = '' then
      LGame := 'baseoa';
    LFsSettings := Default(TGameFsSettings);
    LFsSettings.BasePath := LBasePath;
    LFsSettings.GameBase := 'baseoa';
    LFsSettings.Game := LGame;
    // nothing is written in the data of the game
    LHomePath := string(LServer.Parts.Console.CVars.VariableString('fs_homepath'));
    LFsSettings.SavePath := TQ3WriteFolder.Resolve(LHomePath, LBasePath, LFsSettings.GameBase, LGame,
      TPath.Combine(TPath.GetTempPath, 'Quake3Server'));
    if (LHomePath <> '') and (LFsSettings.SavePath <> LHomePath) then
      LOutput.Print(AnsiString(Format(SHomeInData, [LFsSettings.SavePath]) + #10));
    LFsSettings.PakExtension := '.pk3';
    LDiskFiles := TGameFileSystemFactory.CreateOnDisk(LFsSettings);
    LDiskFiles.Startup;
    // the pure paks: every file the program reads marks the pak it comes from as referenced (fs_fakeChkSum is random)
    Supports(LDiskFiles, IGameFileSystemInspector, LInspector);
    LPaks := TQ3PakChecksums.Create(LInspector, LFsSettings.GameBase, '',
      function: Integer
      begin
        Result := 1 + Random(MaxInt - 1);
      end);
    LServer.Parts.Paks := LPaks;
    // a pure server limits the search list to its paks (FS_PureServerSetLoadedPaks); the file system does not own the rule
    if not Supports(LDiskFiles, IGameSearchControl, LControl) then
      raise EQ3ProgramException.Create(SNoSearchControl);
    LPure := TQ3PureClientPaks.Create(LControl, LPaks);
    LServer.Parts.PureClient := LPure;
    LControl.SetFilter(LPure);
    LPaks.Filter := LPure;
    LServer.Parts.Files := TQ3ReferencingFileSystem.Create(LDiskFiles, LServer.Parts.Paks);
    // FS_FOpenFileWrite and FS_FOpenFileAppend write below fs_homepath and the game folder, never the data
    LServer.Parts.Writer := TGameFileSystemFactory.CreateWriterOnDisk(LDiskFiles, LFsSettings);
    LExecFiles.Connect(TQ3GameFileSystem.Create(LServer.Parts.Files));
    // FS_GetModList for the menu Mods: the folders of fs_homepath and fs_basepath
    if AOptions.GlWindow then
    begin
      LModPaths := Default(TQ3ModListPaths);
      LModPaths.HomePath := LFsSettings.SavePath;
      LModPaths.BasePath := LBasePath;
      LModPaths.BaseGame := LFsSettings.GameBase;
      LServer.Parts.ModList := TQ3ModList.Create(TGameDisk.Create, LModPaths);
    end;

    // the precompiler of the botlib reads its scripts from the paks
    LServer.Parts.Globals := TQ3GlobalDefines.Create;
    LServer.Parts.Sources := TQ3SourceHandles.Create(
      TQ3ScriptLoader.Create(TQ3HostScriptFiles.Create(LServer.Parts.Files), nil), nil, LServer.Parts.Globals);

    LCoder := TQ3NetFactory.CreateMessageHuffman;

    // SV_Init: the server and the host of qagame
    LSettings := Default(TQ3ServerSettings);
    LSettings.Files := LServer.Parts.Files;
    LSettings.Writer := LServer.Parts.Writer;
    LSettings.Console := LServer.Parts.Console;
    LSettings.Print := LOutput;
    LSettings.Calendar := TQ3SystemCalendar.Create;
    LSettings.Time := TQ3ClockHostTime.Create(AClock);
    LSettings.Limits := TQvmLimits.Default;
    // OpenArena runs on ioquake3: the qagame of a bot copies a literal that does not start on a dword
    LSettings.Limits.UnalignedBlockCopy := True;
    LSettings.Sources := LServer.Parts.Sources;
    LProfile := ProtocolOf(LServer.Parts.Console.CVars, LOutput);
    LSettings.Protocol := LProfile.Version;
    LSettings.LegacyProtocol := LProfile.LegacyVersion;
    // sv_master1 of the server is the one of the browser; the heartbeat goes out only on a program that listens on the
    // network (and, as in the C, only with "dedicated 2")
    LSettings.MasterServer := AnsiString(LProfile.MasterServer);
    if AOptions.Listen then
      LSettings.MasterResolver := TQ3UdpMasterResolver.Create(AUdp);
    LPaks.DemoExtension := '.dm_' + IntToStr(LSettings.Protocol);
    LPure.DemoExtension := LPaks.DemoExtension;
    LSettings.Paks := LServer.Parts.Paks;
    // the paks a client may ask for ("download"): below fs_homepath, then fs_basepath
    LDownloadFiles := TQ3DownloadDiskFiles.Create(LFsSettings.SavePath, LBasePath);
    LSettings.Downloads := LDownloadFiles;
    LIdPakFolders := ['baseq3', 'missionpack', LFsSettings.GameBase];
    LSettings.DownloadIdPakFolders := LIdPakFolders;
    LSettings.ClientRunning := not AOptions.NoClient;
    // the echo is of a dedicated server (com_dedicated): in a window cgame prints those messages itself
    LSettings.EchoBroadcast := not AOptions.GlWindow;
    LSettings.CalcPings := True;
    if AOptions.Listen then
    begin
      LServer.Parts.ListenSocket := TQ3NetListener.Open(AUdp, LServer.Parts.Console.CVars, LOutput);
      AddIpv6Listener(LServer, LOutput, LSettings);
    end;
    AddBans(LServer, LOutput, LSettings, LFsSettings.SavePath, LBasePath, LFsSettings.GameBase);
    AddServer(LServer, LSettings, LCoder);

    if not AOptions.NoClient then
    begin
      LClientArguments := LServer.Parts.Console.Arguments;
      if AOptions.Cgame then
      begin
        AddClientConsole(LServer, LOutput, LOutput);
        LClientArguments := LServer.Parts.ClientConsole.Arguments;
      end;
      // with a window the player moves with its keys and mouse; without, the client walks and turns on its own
      LCommandSource := nil;
      if AOptions.GlWindow then
      begin
        LInputState := TQ3InputState.Create;
        LServer.Parts.Input := LInputState;
        LEvents := LInputState;
        // the bindings run in the console of the client ("-glwindow" has one: it needs cgame), whose line stands
        // before them all
        if Assigned(LServer.Parts.ClientConsole) then
        begin
          // CL_InitInput
          LButtons := TQ3ButtonSet.Create(LServer.Parts.ClientConsole.Arguments, LOutput);
          LServer.Parts.Buttons := LButtons;
          LButtons.Register(LServer.Parts.ClientConsole.Commands);
          LEvents := TGameHostEventFanOut.Create([LEvents,
            TQ3KeyBindings.Create(LServer.Parts.ClientConsole.Buffer, LServer.Parts.ClientKeys)]);
          // CL_KeyEvent: the menus come after the console and before the game
          // CL_KeyEvent: cgame comes after ui and before the bindings
          LCgameInput := TQ3CgameInput.Create(LEvents, ClientGameInputOf(LServer), LServer.Parts.ClientKeys);
          LCgameCatcher := LCgameInput;
          LEvents := LCgameInput;
          LMenuInput := TQ3MenuInput.Create(LEvents, ClientUiOf(LServer), PhaseOf(LServer), KeyStateOf(LServer),
            DemoPlayingOf(LServer), StopDemoOf(LServer), LCgameCatcher);
          LServer.Parts.Menu := LMenuInput;
          LMenuState := LMenuInput;
          LEvents := LMenuInput;
          // Con_Init: "clear"; the text of the window is there with the console of the client
          if Assigned(LScrollBuffer) then
            LServer.Parts.ClientConsole.Commands.AddCommand('clear', LScrollBuffer.Clear);
          // Tab sees the commands and the cvars of the client, those of cgame among them
          LConsoleInput := TQ3ConsoleInput.Create(LEvents, LServer.Parts.ClientConsole.Buffer, LOutput,
            PhaseOf(LServer), LServer.Parts.ConsoleText, LScrolling,
            TQ3ConsoleCompleter.Create(LServer.Parts.ClientConsole.Arguments, LServer.Parts.ClientConsole.Commands,
            LServer.Parts.ClientConsole.CVars, LOutput), AClipboard);
          LServer.Parts.ConsoleLine := LConsoleInput;
          LEvents := LConsoleInput;
          // CL_KeyEvent: Esc closes the chat line before the console, which takes the other keys first
          LChatInput := TQ3ChatInput.Create(LEvents, LServer.Parts.ClientKeys, LServer.Parts.ConsoleLine,
            PhaseOf(LServer), ReliableCommandOf(LServer), AClipboard, CrosshairPlayerOf(LServer),
            LastAttackerOf(LServer));
          LServer.Parts.ChatLine := LChatInput;
          LEvents := LChatInput;
          // Con_Init
          LServer.Parts.ClientConsole.Commands.AddCommand('messagemode', LChatInput.MessageMode);
          LServer.Parts.ClientConsole.Commands.AddCommand('messagemode2', LChatInput.MessageModeTeam);
          LServer.Parts.ClientConsole.Commands.AddCommand('messagemode3', LChatInput.MessageModeCrosshair);
          LServer.Parts.ClientConsole.Commands.AddCommand('messagemode4', LChatInput.MessageModeAttacker);
        end;
        LServer.Parts.Screen := AScreenOpener(LEvents);
        LServer.Parts.Mouse := LServer.Parts.Screen.GetMouseLook;
        // IN_JoyMove: the keys of the joystick go where those of the window go (CL_KeyEvent), its trackball adds to
        // the mouse
        if Assigned(AJoystick) then
        begin
          LJoystick := TQ3JoystickInput.Create(AJoystick, LEvents, LServer.Parts.ClientConsole.CVars, LOutput);
          LServer.Parts.Joystick := LJoystick;
          LServer.Parts.Mouse := TQ3BallMouseLook.Create(LServer.Parts.Mouse, LJoystick);
        end;
        // CL_InitInput: "centerview"
        LCenterView := TQ3CenterViewCommand.Create;
        LServer.Parts.CenterView := LCenterView;
        LServer.Parts.ClientConsole.Commands.AddCommand('centerview', LCenterView.CenterView);
        LCommandSource := TQ3UserCmdBuilder.Create(LServer.Parts.Input, LServer.Parts.Buttons,
          LServer.Parts.Mouse, LServer.Parts.ConsoleLine, LServer.Parts.ChatLine,
          TQ3InputCvars.Create(LServer.Parts.ClientConsole.CVars), LServer.Parts.CenterView, LMenuState,
          LCgameCatcher);
        LOutput.Print(AnsiString(Format(SScreenOpened, [Q3_SCREEN_WIDTH, Q3_SCREEN_HEIGHT,
          LServer.Parts.Screen.GetContext.Describe]) + #10));
        LOutput.Print(AnsiString(SControls + #10));
      end;
      // with a window the client goes faster than the server (com_maxfps)
      LMaxPackets := nil;
      LTimeNudge := nil;
      if AOptions.GlWindow then
      begin
        LMaxPackets := IntegerCVarOf(LServer.Parts.ClientConsole.CVars, 'cl_maxpackets');
        LTimeNudge := IntegerCVarOf(LServer.Parts.ClientConsole.CVars, 'cl_timeNudge');
      end;
      LServer.Parts.Dummy := TQ3DummyClient.Create(LServer.Parts.Server, LServer.Parts.Wire.Right,
        LClientArguments, LCoder, LCommandSource, LMaxPackets, LTimeNudge);
      LServer.Parts.Dummy.Protocol := LSettings.Protocol;
      LServer.Parts.Dummy.LegacyProtocol := LSettings.LegacyProtocol;
      // CL_Connect_f of ioquake3: ((rand() << 16) ^ rand()) ^ Com_Milliseconds()
      LServer.Parts.Dummy.ClientChallenge := ((Random(32768) shl 16) xor Random(32768)) xor AClock.Milliseconds;
      // CL_SendPureChecksums after every gamestate
      LServer.Parts.Dummy.Paks := LServer.Parts.Paks;
      LServer.Parts.Dummy.PureClient := LServer.Parts.PureClient;
      // FS_ConditionalRestart after every gamestate, on the one file system of the program
      AddRestarts(LServer, LServer.Parts.Files);
      // CL_InitDownloads after every gamestate; cl_allowDownload is a variable of the client
      LClientCVars := LServer.Parts.Console.CVars;
      if Assigned(LServer.Parts.ClientConsole) then
        LClientCVars := LServer.Parts.ClientConsole.CVars;
      AddDownloads(LServer, LOutput, LDownloadFiles, LClientCVars, LIdPakFolders);
      // Com_Init: the configuration files, after the client is there (a line that is no command asks for its phase)
      // and before cgame registers its variables
      if AOptions.GlWindow then
      begin
        LMask := TQ3FloatMask.Enter;
        TQ3StartupConfig.Run(LServer.Parts.ClientConsole.Buffer, LSafe);
        // Com_StartupVariable again: the command line wins over the files
        for LLine in AOptions.Commands do
          if TQ3CommandLine.IsSetCommand(LLine) then
            LServer.Parts.ClientConsole.Commands.ExecuteString(LLine);
        LMask := nil;
        // R_Register: the cvars of the tables of the renderer, read again at every R_Init (vid_restart)
        TQ3RendererCvars.Register(LServer.Parts.ClientConsole.CVars);
        TQ3VideoMode.Register(LServer.Parts.ClientConsole.CVars);
        // Sys_Init: IN_Init after the configuration files (in_joystick is latched); "in_restart" starts it again
        if Assigned(LServer.Parts.Joystick) then
        begin
          LServer.Parts.Joystick.Init;
          LServer.Parts.ClientConsole.Commands.AddCommand('in_restart', LJoystick.Init);
        end
        else
          TQ3JoystickInput.Register(LServer.Parts.ClientConsole.CVars);
        // Com_Init and CL_Init: how fast the client goes and how often it writes to a server elsewhere
        LServer.Parts.ClientConsole.CVars.Get('com_maxfps', TQ3FramePacing.DEFAULT_MAX_FPS, Q3_CVAR_ARCHIVE);
        LServer.Parts.ClientConsole.CVars.Get('cl_maxpackets', '30', Q3_CVAR_ARCHIVE);
        // CL_Init: S_Init, after the files and the command line have said s_initsound and s_volume
        if Assigned(ASoundOutput) then
        begin
          LMask := TQ3FloatMask.Enter;
          AddClientSound(LServer, LOutput, ASoundOutput);
          LMask := nil;
        end;
        // Com_WriteConfiguration: only what changes from here on is written, in fs_homepath
        LServer.Parts.Config := TQ3ConfigWriter.Create(LServer.Parts.ClientConsole.CVars, LServer.Parts.ClientKeys,
          LServer.Parts.Writer, LServer.Parts.ClientConsole.Arguments, LOutput);
        LServer.Parts.Config.ForgetChanges;
        LServer.Parts.Config.Register(LServer.Parts.ClientConsole.Commands);
      end;
      if Assigned(AUdp) then
      begin
        AddRemoteSession(LServer, LSettings, LCoder, LOutput);
        // servercache.dat: at the root of the folder that may be written, read there and then in the data
        AddServerBrowser(LServer, LOutput, TQ3ServerCacheDiskStore.Create(LFsSettings.SavePath, LBasePath, LOutput));
      end;
      AddDemoSession(LServer, LSettings, LCoder, LOutput);
      // the main menu and "map" from the menus need the window and the console of the client
      if Assigned(LServer.Parts.Screen) then
        AddLocalGame(LServer, LSettings, LCoder, LOutput);
      if AOptions.Cgame then
        AddClientGame(LServer, LOutput, LSettings.Limits);
      // vid_restart and snd_restart start them again in place
      AddRestartServices(LServer);
    end;

    AddServerCommands(LServer, LOutput, LSettings);
    // SV_Init: Cbuf_AddText( "rehashbans\n" ), which runs before the commands of the command line
    LServer.Parts.Bans.RehashBans;
    // Com_Init: "game_restart"; com_fullyInitialized at its end (the commands of the command line run later)
    AddGameRestart(LServer);

    // Com_Frame: the network of the client, the packets of the server, SV_Frame, the packets for the client
    LServer.Parts.Loop := TQ3DedicatedLoop.Create(AClock, LServer.Parts.Console.Buffer, LOutput,
      function: Integer
      begin
        // Com_Frame: a timedemo is not held to com_maxfps
        if Assigned(LServer.Parts.Demo) and LServer.Parts.Demo.IsTiming then
          Result := 1
        else if Assigned(LServer.Parts.Screen) then
          Result := TQ3FramePacing.ClientMinMilliseconds(
            LServer.Parts.ClientConsole.CVars.VariableIntegerValue('com_maxfps'))
        else
          Result := TQ3FramePacing.ServerMinMilliseconds(LServer.Parts.Console.CVars.VariableIntegerValue('sv_fps'));
      end, AOptions.Frames);
    if Assigned(LServer.Parts.Screen) then
      LServer.Parts.Loop.ClientClamp :=
        function: Integer
        begin
          Result := TQ3FramePacing.ClientClampMilliseconds(
            Assigned(LServer.Parts.Server) and LServer.Parts.Server.IsRunning);
        end;
    // Com_Frame: "write config file if anything changed" comes first
    if Assigned(LServer.Parts.Config) then
      LServer.Parts.Loop.AddStage(
        procedure(AMilliseconds: Integer)
        begin
          LServer.Parts.Config.WriteConfiguration;
        end);
    // "quit" typed in the window or in the menus; "map", "spmap", "addbot" and "disconnect" of the local game, which
    // come after the configuration files: a "map" written in them does not start a level
    if Assigned(LServer.Parts.Screen) then
    begin
      LServer.Parts.ClientConsole.Commands.AddCommand('quit', LServer.Parts.Loop.Quit);
      LServer.Parts.LocalGame.Register(LServer.Parts.ClientConsole.Commands);
      // FS_Restart on a new fs_game moves the one file system (not the wrapper that references the paks) in place
      if not Supports(LDiskFiles, IGameFolderSelection, LSelection) then
        LSelection := nil;
      AddVideoRestart(LServer, LOutput, string(LServer.Parts.Console.CVars.VariableString('fs_game')),
        LFsSettings.GameBase, GameFolderOf(LServer, LSelection,
        string(LServer.Parts.Console.CVars.VariableString('fs_game')), LFsSettings.GameBase, LSafe,
        MayWriteOf(LHomePath, LFsSettings.SavePath, LBasePath, LFsSettings.GameBase), LOutput));
    end;
    // the messages of the window; closing it ends the loop after this frame (as Esc does out of a game)
    if Assigned(LServer.Parts.Screen) then
      LServer.Parts.Loop.AddStage(
        procedure(AMilliseconds: Integer)
        var
          LMask: IInterface;
          LOpen: Boolean;
        begin
          // IN_Frame runs before Com_Frame: the keys of the joystick are in the queue before the messages of the window
          if Assigned(LServer.Parts.Joystick) then
          begin
            LMask := TQ3FloatMask.Enter;
            LServer.Parts.Joystick.Frame;
            LMask := nil;
          end;
          LOpen := LServer.Parts.Screen.Pump;
          // the events of the menus run in ui.qvm, after the window procedure has returned
          if Assigned(LServer.Parts.Menu) then
          begin
            LMask := TQ3FloatMask.Enter;
            LServer.Parts.Menu.Deliver(LServer.Parts.Mouse);
            LMask := nil;
          end;
          if not LOpen or LServer.Parts.Input.IsQuitRequested then
            LServer.Parts.Loop.Quit;
          // Com_Frame: Cbuf_Execute after the events, before the command of the client is made
          if Assigned(LServer.Parts.ClientConsole) then
          begin
            LMask := TQ3FloatMask.Enter;
            LServer.Parts.ClientConsole.Buffer.Execute;
          end;
        end);
    // vid_restart and snd_restart asked while the commands ran (cgame and ui may have asked from their own call):
    // before the command of the client, so that "vdr" and "cp" leave with it
    if Assigned(LServer.Parts.VideoRestart) then
      LServer.Parts.Loop.AddStage(
        procedure(AMilliseconds: Integer)
        var
          LMask: IInterface;
          LStopped: Boolean;
        begin
          if not LServer.Parts.VideoRestart.IsPending then
            Exit;
          // a buffer with text left was stopped by a wait: the C would run what the restart adds only after it
          LStopped := Assigned(LServer.Parts.ClientConsole) and (LServer.Parts.ClientConsole.Buffer.Pending <> '');
          LMask := TQ3FloatMask.Enter;
          LServer.Parts.VideoRestart.Frame;
          // vid_restart is a command of Cbuf_Execute in the C: the "exec q3config.cfg" FS_Restart adds (and what ui
          // adds when it starts) runs in the same Cbuf_Execute, before the next Com_WriteConfiguration; run later, the
          // writer would put the variables of the game of before in the q3config.cfg of the new fs_game first
          if Assigned(LServer.Parts.ClientConsole) and not LStopped then
            LServer.Parts.ClientConsole.Buffer.Execute;
        end);
    // "disconnect" asked while the commands ran
    if Assigned(LServer.Parts.LocalGame) then
      LServer.Parts.Loop.AddStage(
        procedure(AMilliseconds: Integer)
        begin
          LServer.Parts.LocalGame.Frame;
        end);
    AddKillServer(LServer, LSettings, LCoder, LOutput);
    // "connect" and "disconnect" asked while the commands ran
    if Assigned(LServer.Parts.Remote) then
      LServer.Parts.Loop.AddStage(
        procedure(AMilliseconds: Integer)
        var
          LMask: IInterface;
        begin
          LMask := TQ3FloatMask.Enter;
          LServer.Parts.Remote.Frame;
          LServer.Parts.Rcon.Frame;
          LServer.Parts.Browser.Frame;
        end);
    // "demo" asked while the commands ran, and the end of a demo
    if Assigned(LServer.Parts.Demo) then
      LServer.Parts.Loop.AddStage(
        procedure(AMilliseconds: Integer)
        var
          LMask: IInterface;
        begin
          LMask := TQ3FloatMask.Enter;
          LServer.Parts.Demo.Frame;
        end);
    if Assigned(LServer.Parts.Dummy) then
      LServer.Parts.Loop.AddStage(
        procedure(AMilliseconds: Integer)
        begin
          if not IsPaused(LServer) then
            LServer.Parts.Dummy.SendFrame(AMilliseconds);
        end);
    if Assigned(LServer.Parts.ServerNetwork) then
      LServer.Parts.Loop.AddStage(
        procedure(AMilliseconds: Integer)
        begin
          LServer.Parts.ServerNetwork.Poll;
        end);
    LServer.Parts.Loop.AddStage(
      procedure(AMilliseconds: Integer)
      begin
        if not IsPaused(LServer) then
          LServer.Parts.Server.Frame(AMilliseconds);
      end);
    if Assigned(LServer.Parts.Dummy) then
      LServer.Parts.Loop.AddStage(
        procedure(AMilliseconds: Integer)
        begin
          try
            LServer.Parts.Dummy.ReceiveFrame;
          except
            // a broken message of a server elsewhere is ERR_DROP, not the end of the program
            on E: EQ3NetException do
              if IsRemote(LServer) then
                LServer.Parts.Remote.Drop(E.Message)
              else if IsDemo(LServer) then
                LServer.Parts.Demo.Drop(E.Message)
              else
                raise;
            on E: EQ3HostException do
              if IsDemo(LServer) then
                LServer.Parts.Demo.Drop(E.Message)
              else
                raise;
          end;
        end);
    // CL_Frame ends with the screen: cgame draws what came
    if Assigned(LServer.Parts.ClientDriver) then
      LServer.Parts.Loop.AddStage(
        procedure(AMilliseconds: Integer)
        var
          LMask: IInterface;
        begin
          // the renderer of Quake III never traps on an infinity or a NaN (the patches of some maps give them)
          LMask := TQ3FloatMask.Enter;
          try
            LServer.Parts.ClientDriver.Update(LServer.Parts.Dummy.ServerMessageSequence);
          except
            // Com_Error(ERR_DROP): the server said "disconnect", or its level is not here
            on E: EQ3HostException do
              if IsRemote(LServer) then
                LServer.Parts.Remote.Drop(E.Message)
              else if IsDemo(LServer) then
                LServer.Parts.Demo.Drop(E.Message)
              else
                raise;
          end;
        end);
    // CL_Frame: S_Update comes after the screen
    if Assigned(LServer.Parts.Sound) then
      LServer.Parts.Loop.AddStage(
        procedure(AMilliseconds: Integer)
        var
          LMask: IInterface;
        begin
          // a loop sound that moves can have an infinite doppler scale
          LMask := TQ3FloatMask.Enter;
          LServer.Parts.Sound.Update;
        end);

    // Com_AddStartupCommands: the commands of the command line run in the first frame
    for LLine in LServer.Parts.StartupLines do
      // "connect", "localservers" and "demo" are of the client, which the console of the server does not know
      if Assigned(LServer.Parts.Demo) and TQ3CommandLine.IsDemoCommand(LLine, LDemoName) then
        LServer.Parts.Demo.Request(LDemoName)
      else if Assigned(LServer.Parts.Remote) and TQ3CommandLine.IsConnectCommand(LLine, LServerName) then
        LServer.Parts.Remote.Request(LServerName)
      else if Assigned(LServer.Parts.Browser) and SameText(string(LLine), 'localservers') then
        LServer.Parts.Browser.LocalServers
      else
        LServer.Parts.Console.Buffer.AddText(LLine + #10);
  except
    LServer.Free;
    raise;
  end;
  Result := LServer;
end;

end.
