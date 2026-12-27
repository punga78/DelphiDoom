{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - what Com_GameRestart of ioquake3 does       }
{                                                                              }
{  The steps of Com_GameRestart (code/qcommon/common.c) of ioquake3. Based on  }
{  the ioquake3 source code (https://ioquake3.org). Copyright (C) 1999-2005    }
{  Id Software, Inc. and the ioquake3 contributors. Licensed under the GNU     }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.GameRestart.Intf;
{$I DelphiDoom.Quake3.inc}

interface

type
  /// <summary>The parts of the program that a change of mod stops and starts again, in the order of the C</summary>
  IQ3GameRestartSteps = interface
    ['{91C7E3A4-2B58-4F0D-86A1-D4E52B79C036}']
    /// <summary>com_sv_running</summary>
    function ServerRunning: Boolean;
    /// <summary>SV_Shutdown( AReason )</summary>
    procedure ShutdownServer(const AReason: AnsiString);
    /// <summary>com_cl_running</summary>
    function ClientRunning: Boolean;
    /// <summary>CL_Disconnect( qfalse )</summary>
    procedure DisconnectClient;
    /// <summary>CL_Shutdown( AReason, ADisconnect, qfalse )</summary>
    procedure ShutdownClient(const AReason: AnsiString; ADisconnect: Boolean);
    /// <summary>FS_Restart( AChecksumFeed ) on fs_game</summary>
    procedure RestartFileSystem(AChecksumFeed: Integer);
    /// <summary>Cvar_Restart( qtrue ): the variables of the user and of the modules go, the others to the default</summary>
    procedure RestartVariables;
    /// <summary>Com_ExecuteCfg: default.cfg, then q3config.cfg and autoexec.cfg unless "safe"</summary>
    procedure ExecuteConfig;
    /// <summary>NET_Restart_f</summary>
    procedure RestartNetwork;
    /// <summary>CL_Init and CL_StartHunkUsers( qfalse )</summary>
    procedure InitClient;
    /// <summary>Cvar_Set( "fs_game", AGame ) of Com_GameRestart_f</summary>
    procedure SetGame(const AGame: AnsiString);
  end;

implementation

end.
