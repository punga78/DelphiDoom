{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the server of the process                   }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.ServerLink.Local;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.Server, DelphiDoom.Q3Host.ClientState, DelphiDoom.Q3Host.ClientServerTime,
  DelphiDoom.Quake3.ServerLink.Intf;

type
  /// <summary>
  ///   The client of the server in the same process: it connects when a level runs. A client that goes at the rate
  ///   of the server (no window) takes the time of the server itself; one that goes faster is given the client
  ///   state, and its commands and cgame have cl.serverTime of CL_SetCGameTime, as in the C
  /// </summary>
  TQ3LocalServerLink = class(TInterfacedObject, IQ3ServerLink)
  strict private
    FServer: TQ3Server;
    FState: TQ3ClientState;
    FTime: TQ3ClientServerTime;
  public
    const
      // cl_guid: OpenArena refuses a connect without one
      USERINFO_TEXT = '\name\Dummy\model\sarge\rate\25000\cl_voip\0\cl_guid\0123456789ABCDEF0123456789ABCDEF';
      LOCAL_QPORT = 1234;
    /// <summary>
    ///   Neither the server nor the state is owned. With AState the time is cl.serverTime; ATimeNudge reads
    ///   cl_timeNudge (nil: 0)
    /// </summary>
    constructor Create(const AServer: TQ3Server; const AState: TQ3ClientState = nil;
      const ATimeNudge: TFunc<Integer> = nil);
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure AddRealTime(AMilliseconds: Integer);
    /// <inheritdoc/>
    function SetGameTime: Boolean;
    /// <inheritdoc/>
    function IsReady: Boolean;
    /// <inheritdoc/>
    function CommandTime(AMilliseconds: Integer): Integer;
    /// <inheritdoc/>
    function Userinfo: AnsiString;
    /// <inheritdoc/>
    function QPort: Integer;
  end;

implementation

constructor TQ3LocalServerLink.Create(const AServer: TQ3Server; const AState: TQ3ClientState;
  const ATimeNudge: TFunc<Integer>);
begin
  inherited Create;
  if not Assigned(AServer) then
    raise EArgumentNilException.Create('AServer');
  FServer := AServer;
  FState := AState;
  if Assigned(AState) then
    FTime := TQ3ClientServerTime.Create(AState, ATimeNudge);
end;

destructor TQ3LocalServerLink.Destroy;
begin
  FTime.Free;
  inherited Destroy;
end;

procedure TQ3LocalServerLink.AddRealTime(AMilliseconds: Integer);
begin
  if Assigned(FTime) then
    FTime.AddRealTime(AMilliseconds);
end;

function TQ3LocalServerLink.SetGameTime: Boolean;
begin
  // without cl.serverTime cgame draws at the time of the snapshot
  Result := not Assigned(FTime) or FTime.SetGameTime;
end;

function TQ3LocalServerLink.IsReady: Boolean;
begin
  Result := FServer.IsRunning;
end;

function TQ3LocalServerLink.CommandTime(AMilliseconds: Integer): Integer;
begin
  if Assigned(FTime) then
    // cmd->serverTime = cl.serverTime, as for a server across the network
    Result := FState.ServerTime
  else
    Result := FServer.Time + 50;
end;

function TQ3LocalServerLink.Userinfo: AnsiString;
begin
  Result := AnsiString(USERINFO_TEXT);
end;

function TQ3LocalServerLink.QPort: Integer;
begin
  Result := LOCAL_QPORT;
end;

end.
