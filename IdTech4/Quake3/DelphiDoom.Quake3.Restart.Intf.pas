{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the services vid_restart starts again       }
{                                                                              }
{  The parts of the client that CL_Vid_Restart_f, CL_Snd_Restart_f and         }
{  FS_ConditionalRestart (cl_main.c, files.c) shut down and start again in     }
{  place. Based on the Quake III Arena GPL Source Code (id Software).          }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Restart.Intf;
{$I DelphiDoom.Quake3.inc}

interface

type
  /// <summary>
  ///   The services of the client that start again, in the order they are shut down (CL_Vid_Restart_f: ui, cgame,
  ///   the renderer, then FS_ConditionalRestart; S_Shutdown of snd_restart comes before them all)
  /// </summary>
  {$SCOPEDENUMS ON}
  TQ3RestartStage = (Ui, ClientGame, Sound, Renderer, FileSystem);
  {$SCOPEDENUMS OFF}

  /// <summary>A set of services</summary>
  TQ3RestartStages = set of TQ3RestartStage;

  /// <summary>
  ///   A service that stops and starts again on the same object: whoever holds it keeps a valid reference across a
  ///   restart, so nothing is wired again
  /// </summary>
  IQ3Restartable = interface
    ['{4B9E2C71-0D36-4A85-B1F7-6C3E80D5A924}']
    /// <summary>CL_ShutdownUI, CL_ShutdownCGame, S_Shutdown, CL_ShutdownRef, FS_Shutdown</summary>
    procedure Shutdown;
    /// <summary>CL_InitUI, CL_InitCGame, S_Init, CL_InitRef, FS_Startup</summary>
    procedure Startup;
  end;

  /// <summary>
  ///   The services of the client by stage. Shutdown goes in the order of TQ3RestartStage; Startup in the one of
  ///   CL_Vid_Restart_f: file system, renderer, sound, ui and cgame last (CL_StartHunkUsers, then CL_InitCGame)
  /// </summary>
  // stile-ok: S05 contratti di vid_restart
  IQ3RestartRegistry = interface
    ['{E2A76D05-9C41-4F3B-8D12-57B0C9E3F468}']
    /// <summary>The service of a stage; EArgumentException when the stage has one already</summary>
    procedure Add(AStage: TQ3RestartStage; const AService: IQ3Restartable);
    /// <summary>The stage has a service</summary>
    function Has(AStage: TQ3RestartStage): Boolean;
    /// <summary>The services of the stages given are shut down; a stage without one is skipped</summary>
    procedure Shutdown(AStages: TQ3RestartStages);
    /// <summary>The services of the stages given are started; a stage without one is skipped</summary>
    procedure Startup(AStages: TQ3RestartStages);
    /// <summary>How many times the service of the stage was shut down</summary>
    function Shutdowns(AStage: TQ3RestartStage): Integer;
    /// <summary>How many times the service of the stage was started</summary>
    function Startups(AStage: TQ3RestartStage): Integer;
    /// <summary>Lets go of every service (the program frees them in its own order after this)</summary>
    procedure Clear;
  end;

  /// <summary>
  ///   FS_ConditionalRestart: the file system starts again when the checksum feed of the gamestate is not the one
  ///   the paks were opened with
  /// </summary>
  // stile-ok: S05 contratti di vid_restart
  IQ3FileSystemRestarter = interface
    ['{7D3F18A6-B254-4E09-93C1-A08E6F5B2D73}']
    /// <summary>True when the file system started again with AFeed</summary>
    function ConditionalRestart(AFeed: Integer): Boolean;
  end;

  /// <summary>What vid_restart and its services ask of the client (cls.state, clc)</summary>
  // stile-ok: S05 contratti di vid_restart
  IQ3RestartClient = interface
    ['{91C5E4B7-3A28-4D60-AF15-2E7B8C0D6A39}']
    /// <summary>cls.state from CA_AUTHORIZING to CA_PRIMED: the inGameLoad of UI_INIT</summary>
    function IsLoading: Boolean;
    /// <summary>cls.state above CA_CONNECTED and not CA_CINEMATIC: cgame starts again</summary>
    function IsInGame: Boolean;
    /// <summary>clc.serverMessageSequence, for CG_INIT</summary>
    function ServerMessageSequence: Integer;
    /// <summary>clc.checksumFeed of the last gamestate</summary>
    function ChecksumFeed: Integer;
    /// <summary>CL_ResetPureClientAtServer: "vdr" (nothing in a demo or without a server)</summary>
    procedure ResetPureAtServer;
    /// <summary>CL_SendPureChecksums: "cp" (nothing in a demo, without a server or without paks)</summary>
    procedure SendPureChecksums;
  end;

implementation

end.
