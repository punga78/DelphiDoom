{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 host library - contracts of the life cycle               }
{                                                                              }
{  Port of Doom 3 (id Software): what framework\Common.cpp (Init, Shutdown,    }
{  InitGame, ShutdownGame, Frame, GUIFrame, SingleAsyncTic, Async) calls on    }
{  the systems of the engine.                                                  }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Host.Lifecycle.Intf;

interface

uses
  DelphiDoom.D3Host.Types, DelphiDoom.D3Host.Intf;

type
  /// <summary>A system that is started and stopped by the life cycle (the cmd system, the cvar system, the declarations...)</summary>
  ID3Subsystem = interface
    ['{4E1D7A93-B260-4C58-9F0A-D83E51C2B764}']
    /// <summary>Starts the system; called once by the life cycle in the order of idCommonLocal::Init</summary>
    procedure Init;
    /// <summary>Stops the system; called by the life cycle in the reverse order of <c>Init</c></summary>
    procedure Shutdown;
  end;

  /// <summary>The console as the life cycle uses it (the graphics are loaded by the renderer, not here)</summary>
  ID3ConsoleControl = interface
    ['{A83C5F20-9D14-4E67-B1A9-0C72E4D6F385}']
    /// <summary>Starts the console (idConsoleLocal::Init)</summary>
    procedure Init;
    /// <summary>Stops the console</summary>
    procedure Shutdown;
    /// <summary>Empties the lines shown over the game for a few seconds (idConsoleLocal::ClearNotifyLines)</summary>
    procedure ClearNotifyLines;
  end;

  /// <summary>The part of the session that the life cycle calls (UpdateScreen is ID3ScreenUpdater)</summary>
  ID3SessionLifecycle = interface
    ['{17B96E4D-C3A0-4852-8F1E-5D20A7B3C949}']
    /// <summary>Starts the session (idSessionLocal::Init)</summary>
    procedure Init;
    /// <summary>Stops the session (idSessionLocal::Shutdown)</summary>
    procedure Shutdown;
    /// <summary>
    ///   Runs the session once per frame (idSessionLocal::Frame): the game, the menus and the loading
    /// </summary>
    procedure Frame;
    /// <summary>Runs the time events of the active GUIs (idSessionLocal::GuiFrameEvents)</summary>
    procedure GuiFrameEvents;
    /// <summary>Opens the main menu; <c>APlayIntro</c> plays the intro first (idSessionLocal::StartMenu)</summary>
    procedure StartMenu(const APlayIntro: Boolean);
    /// <summary>Writes the CD key files (idSessionLocal::WriteCDKey)</summary>
    procedure WriteCDKey;
  end;

  /// <summary>The sound system as the life cycle uses it</summary>
  ID3SoundSystem = interface
    ['{D0482B7E-61F5-4A93-A8C6-3E9B17F0D254}']
    /// <summary>Starts the sound system (idSoundSystemLocal::Init)</summary>
    procedure Init;
    /// <summary>Stops the sound system</summary>
    procedure Shutdown;
    /// <summary>Clears the output buffer of the sound device</summary>
    procedure ClearBuffer;
    /// <summary>soundSystem->GetPlayingSoundWorld() is not NULL</summary>
    function HasPlayingSoundWorld: Boolean;
    /// <summary>The StopAllSounds of the playing sound world</summary>
    procedure StopAllSounds;
    /// <summary>
    ///   Mixes and sends the sound to the device for the time <c>ATime</c> (idSoundSystemLocal::AsyncUpdate)
    /// </summary>
    procedure AsyncUpdate(const ATime: Integer);
    /// <summary>
    ///   Writes the sound to the demo or the wave file for the time <c>ATime</c>
    ///   (idSoundSystemLocal::AsyncUpdateWrite)
    /// </summary>
    procedure AsyncUpdateWrite(const ATime: Integer);
  end;

  /// <summary>idAsyncNetwork as the life cycle uses it</summary>
  ID3AsyncNetwork = interface
    ['{6C9E0D35-F2B8-4A71-93D4-B58A06E1C7F2}']
    /// <summary>Starts the async network (idAsyncNetwork::Init)</summary>
    procedure Init;
    /// <summary>Stops the async network</summary>
    procedure Shutdown;
    /// <summary>Runs the server and the client once per frame (idAsyncNetwork::RunFrame)</summary>
    procedure RunFrame;
    /// <summary>True if a server or a client is running (idAsyncNetwork::IsActive)</summary>
    function IsActive: Boolean;
    /// <summary>net_serverDedicated.GetInteger: 0 no, 1 dedicated</summary>
    function ServerDedicated: Integer;
    /// <summary>Stops the server (idAsyncNetwork::server.Kill)</summary>
    procedure KillServer;
    /// <summary>Disconnects and stops the client</summary>
    procedure ShutdownClient;
    /// <summary>Opens the port the server listens on (idAsyncNetwork::InitServerPort)</summary>
    procedure InitServerPort;
  end;

  /// <summary>The file system as the life cycle uses it (reading and writing are ID3CommonFileSystem)</summary>
  ID3FileSystemSetup = interface
    ['{83A5F1C7-2E09-4D46-B7B8-9C14D6E0A532}']
    /// <summary>Starts the file system and finds the search paths (idFileSystemLocal::Init)</summary>
    procedure Init;
    /// <summary>Stops the file system; <c>AReloading</c> keeps what a restart of the game directory needs</summary>
    procedure Shutdown(const AReloading: Boolean);
    /// <summary>OpenExplicitFileRead; nil if there is no such file</summary>
    function OpenExplicitFileRead(const AOSPath: AnsiString): ID3CommonFile;
    /// <summary>The path of a file on the disk from a path relative to a base (such as 'fs_savepath')</summary>
    function RelativePathToOSPath(const ARelativePath, ABasePath: AnsiString): AnsiString;
  end;

  /// <summary>The event loop as the life cycle uses it</summary>
  ID3EventLoopControl = interface
    ['{F5B2C84A-0D71-4E39-A6C8-17E93B50D2A4}']
    /// <summary>Starts the event loop (idEventLoop::Init)</summary>
    procedure Init;
    /// <summary>Stops the event loop</summary>
    procedure Shutdown;
    /// <summary>
    ///   Dispatches the events that are waiting; with <c>ACommandExecution</c> the command buffer is run before
    ///   each event. The result is 0 in the implementation of the host.
    /// </summary>
    function RunEventLoop(const ACommandExecution: Boolean): Integer;
  end;

  /// <summary>The Sys_* calls of the life cycle, and the leak test of the memory</summary>
  ID3SystemLifecycle = interface
    ['{2A60D9E3-B4C1-4F85-8D17-E3F90A5B6C48}']
    /// <summary>Reads the machine (Sys_Init): CPU, FPU and clocks</summary>
    procedure Init;
    /// <summary>Starts the sockets (Sys_InitNetworking)</summary>
    procedure InitNetworking;
    /// <summary>
    ///   True if another copy of the game is running (Sys_AlreadyRunning); the life cycle quits unless the server is
    ///   dedicated
    /// </summary>
    function AlreadyRunning: Boolean;
    /// <summary>Stops the platform layer (Sys_Shutdown)</summary>
    procedure Shutdown;
    /// <summary>Lets the platform show a preferences dialog before the renderer starts (Sys_DoPreferences)</summary>
    procedure DoPreferences;
    /// <summary>
    ///   Reads the events of the platform into the queue (Sys_GenerateEvents), called at the start of every frame
    /// </summary>
    procedure GenerateEvents;
    /// <summary>Takes the lock that the main and the async thread share (Sys_EnterCriticalSection)</summary>
    procedure EnterCriticalSection;
    /// <summary>Releases the lock taken by <c>EnterCriticalSection</c></summary>
    procedure LeaveCriticalSection;
    /// <summary>
    ///   True if the FPU stack is empty (Sys_FPU_StackIsEmpty); the original ends the frame with a fatal error if it
    ///   is not
    /// </summary>
    function FPUStackIsEmpty: Boolean;
    /// <summary>The state of the FPU as text, printed before that fatal error (Sys_FPU_GetState)</summary>
    function FPUState: AnsiString;
    /// <summary>Starts the allocation leak test with this name (Sys_EnableLeakTest)</summary>
    procedure EnableLeakTest(const AName: AnsiString);
  end;

  /// <summary>The command line of idCommonLocal (TD3CommandLine implements it)</summary>
  ID3CommandLineControl = interface
    ['{93E7B1D6-4A02-4C58-A9F3-60D5C28E1B47}']
    /// <summary>Splits the arguments into command lines at each '+' (idCommonLocal::ParseCommandLine)</summary>
    procedure ParseCommandLine(const AArguments: TArray<AnsiString>);
    /// <summary>Forgets the parsed command lines</summary>
    procedure ClearCommandLine;
    /// <summary>
    ///   True if 'safe' is on the command line, which skips the configuration file (idCommonLocal::SafeMode)
    /// </summary>
    function SafeMode: Boolean;
    /// <summary>
    ///   Looks for the editor commands on the command line and starts the tool, if any
    ///   (idCommonLocal::CheckToolMode)
    /// </summary>
    procedure CheckToolMode;
    /// <summary>
    ///   Applies the 'set name value' lines of the command line whose name matches (all if empty); <c>AOnce</c>
    ///   removes the lines it used
    /// </summary>
    procedure StartupVariable(const AMatch: AnsiString; const AOnce: Boolean);
    /// <summary>Applies every 'set' line of the command line; <c>AOnce</c> removes them</summary>
    procedure StartupAllVariables(const AOnce: Boolean);
    /// <summary>
    ///   Queues the lines of the command line as commands; true if any of them is not a 'set' line (so the menu is
    ///   not started)
    /// </summary>
    function AddStartupCommands: Boolean;
  end;

  /// <summary>The warnings of idCommonLocal: the ones that the life cycle prints or clears</summary>
  ID3WarningControl = interface
    ['{0B8F6A42-D175-4E93-B2C0-84A7E91D3F65}']
    /// <summary>
    ///   Empties the warning list and starts a new one with the reason as its title (idCommonLocal::ClearWarnings)
    /// </summary>
    procedure ClearWarnings(const AReason: AnsiString);
    /// <summary>Prints the warnings collected so far (idCommonLocal::PrintWarnings)</summary>
    procedure PrintWarnings;
    /// <summary>warningCaption.Clear() and errorList.Clear(), as Shutdown does</summary>
    procedure ClearCaptionAndErrors;
  end;

  /// <summary>CloseLogFile of idCommonLocal</summary>
  ID3LogFileControl = interface
    ['{C41A8D07-6E93-4B52-AF18-72D0B5E3C964}']
    /// <summary>Closes the log file and says so in the console</summary>
    procedure CloseLogFile;
  end;

  /// <summary>
  ///   What idCommonLocal::Init and InitGame do that is not ported: the SIMD, the registration of the commands, the
  ///   language dictionary, the renderer start, the game module, the machine spec and the loading messages
  /// </summary>
  ID3StartupSteps = interface
    ['{5D2E93B8-A0C7-4F14-8B61-E9C3F7A04D25}']
    /// <summary>Selects the processor specific math code (idCommonLocal::InitSIMD)</summary>
    procedure InitSIMD;
    /// <summary>idCVar::RegisterStaticVars: the cvars that the classes of the engine declare</summary>
    procedure RegisterStaticVars;
    /// <summary>Registers the console commands of the common code (idCommonLocal::InitCommands)</summary>
    procedure InitCommands;
    /// <summary>Loads the strings of the language of the game (idCommonLocal::InitLanguageDict)</summary>
    procedure InitLanguageDict;
    /// <summary>Starts the renderer (idCommonLocal::InitRenderSystem)</summary>
    procedure InitRenderSystem;
    /// <summary>Loads the game module and gets its interface (idCommonLocal::LoadGameDLL)</summary>
    procedure LoadGameDLL;
    /// <summary>Releases the game module (idCommonLocal::UnloadGameDLL)</summary>
    procedure UnloadGameDLL;
    /// <summary>Chooses the quality settings from the speed of the machine (idCommonLocal::SetMachineSpec)</summary>
    procedure SetMachineSpec;
    /// <summary>Com_ExecMachineSpec_f</summary>
    procedure ExecMachineSpec;
    /// <summary>PrintLoadingMessage: the text is already looked up in the language dictionary</summary>
    procedure PrintLoadingMessage(const AText: AnsiString);
  end;

  /// <summary>What idCommonLocal::Frame does that is not ported: the writing of the configuration and the SIMD switch</summary>
  ID3FrameSteps = interface
    ['{E8C03F57-1B96-4A24-9D7E-C5A1062B8F39}']
    /// <summary>
    ///   Writes the configuration file if an archived cvar or a binding changed (idCommonLocal::WriteConfiguration)
    /// </summary>
    procedure WriteConfiguration;
    /// <summary>com_forceGenericSIMD.IsModified</summary>
    function IsSIMDModified: Boolean;
    /// <summary>Selects the processor specific math code again, after <c>com_forceGenericSIMD</c> changed</summary>
    procedure InitSIMD;
  end;

implementation

end.
