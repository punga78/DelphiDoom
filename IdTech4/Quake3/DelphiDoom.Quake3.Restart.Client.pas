{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the client as vid_restart sees it          }
{                                                                              }
{  cls.state and clc as CL_Vid_Restart_f and CL_InitUI read them (cl_main.c,   }
{  cl_ui.c). Based on the Quake III Arena GPL Source Code (id Software).       }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Restart.Client;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Quake3.DummyClient, DelphiDoom.Quake3.Restart.Intf;

type
  /// <summary>
  ///   IQ3RestartClient over the client of the program, which it does not own (it must live as long as this object
  ///   is used: the registry is cleared before the client goes)
  /// </summary>
  TQ3DummyRestartClient = class(TInterfacedObject, IQ3RestartClient)
  strict private
    FClient: TQ3DummyClient;
  public
    /// <summary>EArgumentNilException without the client</summary>
    constructor Create(AClient: TQ3DummyClient);
    /// <summary>IQ3RestartClient.IsLoading: connecting or waiting for the gamestate</summary>
    function IsLoading: Boolean;
    /// <summary>IQ3RestartClient.IsInGame: playing, on a server or in a demo</summary>
    function IsInGame: Boolean;
    /// <summary>IQ3RestartClient.ServerMessageSequence</summary>
    function ServerMessageSequence: Integer;
    /// <summary>IQ3RestartClient.ChecksumFeed</summary>
    function ChecksumFeed: Integer;
    /// <summary>IQ3RestartClient.ResetPureAtServer</summary>
    procedure ResetPureAtServer;
    /// <summary>IQ3RestartClient.SendPureChecksums</summary>
    procedure SendPureChecksums;
  end;

implementation

constructor TQ3DummyRestartClient.Create(AClient: TQ3DummyClient);
begin
  inherited Create;
  if not Assigned(AClient) then
    raise EArgumentNilException.Create('AClient');
  FClient := AClient;
end;

function TQ3DummyRestartClient.IsLoading: Boolean;
begin
  Result := FClient.Phase in [TQ3DummyClientPhase.Connecting, TQ3DummyClientPhase.Loading];
end;

function TQ3DummyRestartClient.IsInGame: Boolean;
begin
  Result := FClient.Phase = TQ3DummyClientPhase.Playing;
end;

function TQ3DummyRestartClient.ServerMessageSequence: Integer;
begin
  Result := FClient.ServerMessageSequence;
end;

function TQ3DummyRestartClient.ChecksumFeed: Integer;
begin
  Result := FClient.State.ChecksumFeed;
end;

procedure TQ3DummyRestartClient.ResetPureAtServer;
begin
  FClient.ResetPureAtServer;
end;

procedure TQ3DummyRestartClient.SendPureChecksums;
begin
  FClient.SendPureChecksumsNow;
end;

end.
