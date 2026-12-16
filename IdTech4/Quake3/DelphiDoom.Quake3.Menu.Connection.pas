{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the connection ui is told about             }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): GetClientState  }
{  (cl_ui.c). Copyright (C) 1999-2005 Id Software, Inc. This unit is derived   }
{  from the Quake III Arena source code and is therefore available under the   }
{  GNU General Public License, version 2 or (at your option) any later         }
{  version.                                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Menu.Connection;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Q3Host.Client.Types, DelphiDoom.Q3Host.ClientState,
  DelphiDoom.Quake3.DummyClient;

type
  /// <summary>
  ///   uiClientState_t of the client of the process: the phase as a connstate_t and the client number. The server is
  ///   "localhost" and there is nothing to report about updates or refusals
  /// </summary>
  TQ3MenuConnection = class(TInterfacedObject, IQ3HostUiConnection)
  strict private
    const
      // connstate_t
      CA_DISCONNECTED = 1;
      CA_CONNECTING = 3;
      CA_CHALLENGING = 4;
      CA_LOADING = 6;
      CA_ACTIVE = 8;
    var
      FState: TQ3ClientState;
      FPhase: TFunc<TQ3DummyClientPhase>;
      FMapLoading: TFunc<Boolean>;
  public
    /// <summary>
    ///   The state is not owned. AMapLoading (optional) is True while a level the client asked for is being loaded:
    ///   a client that still waits is then challenging (CL_MapLoading). EArgumentNilException if one of the others
    ///   is nil
    /// </summary>
    constructor Create(const AState: TQ3ClientState; const APhase: TFunc<TQ3DummyClientPhase>;
      const AMapLoading: TFunc<Boolean> = nil);
    /// <inheritdoc/>
    function GetClientState: TQ3HostUiClientState;
  end;

implementation

{ TQ3MenuConnection }

constructor TQ3MenuConnection.Create(const AState: TQ3ClientState; const APhase: TFunc<TQ3DummyClientPhase>;
  const AMapLoading: TFunc<Boolean>);
begin
  inherited Create;
  if not Assigned(AState) then
    raise EArgumentNilException.Create('AState');
  if not Assigned(APhase) then
    raise EArgumentNilException.Create('APhase');
  FState := AState;
  FPhase := APhase;
  FMapLoading := AMapLoading;
end;

function TQ3MenuConnection.GetClientState: TQ3HostUiClientState;
const
  STATES: array[TQ3DummyClientPhase] of Integer = (CA_DISCONNECTED, CA_CONNECTING, CA_LOADING, CA_ACTIVE,
    CA_DISCONNECTED);
begin
  Result := Default(TQ3HostUiClientState);
  Result.ConnectionState := STATES[FPhase()];
  if (Result.ConnectionState = CA_DISCONNECTED) and Assigned(FMapLoading) and FMapLoading() then
    Result.ConnectionState := CA_CHALLENGING;
  Result.ClientNumber := FState.ConnectedClientNumber;
  Result.ServerName := 'localhost';
end;

end.
