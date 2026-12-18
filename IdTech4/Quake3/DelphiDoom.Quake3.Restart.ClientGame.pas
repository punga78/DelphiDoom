{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - cgame as a service that restarts            }
{                                                                              }
{  CL_ShutdownCGame and CL_InitCGame (cl_cgame.c) as CL_Vid_Restart_f calls    }
{  them. Based on the Quake III Arena GPL Source Code (id Software).           }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Restart.ClientGame;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.ClientGame.Intf, DelphiDoom.Quake3.Restart.Intf;

type
  /// <summary>
  ///   cgame stops and, only when the client is in a game (cls.state above CA_CONNECTED), starts again on the same
  ///   object with the last message of the server: the gamestate and the snapshots stay with the client, so the
  ///   game goes on where it was
  /// </summary>
  TQ3ClientGameRestart = class(TInterfacedObject, IQ3Restartable)
  strict private
    FGame: IQ3ClientGame;
    FClient: IQ3RestartClient;
  public
    /// <summary>EArgumentNilException without cgame or the client</summary>
    constructor Create(const AGame: IQ3ClientGame; const AClient: IQ3RestartClient);
    /// <summary>CL_ShutdownCGame</summary>
    procedure Shutdown;
    /// <summary>CL_InitCGame when the client is in a game; nothing otherwise</summary>
    procedure Startup;
  end;

implementation

constructor TQ3ClientGameRestart.Create(const AGame: IQ3ClientGame; const AClient: IQ3RestartClient);
begin
  inherited Create;
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  if not Assigned(AClient) then
    raise EArgumentNilException.Create('AClient');
  FGame := AGame;
  FClient := AClient;
end;

procedure TQ3ClientGameRestart.Shutdown;
begin
  FGame.Stop;
end;

procedure TQ3ClientGameRestart.Startup;
begin
  if FClient.IsInGame then
    FGame.Start(FClient.ServerMessageSequence);
end;

end.
