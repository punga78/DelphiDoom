{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - a server across the network                 }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.ServerLink.Remote;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.ClientState, DelphiDoom.Q3Host.ClientServerTime,
  DelphiDoom.Quake3.ServerLink.Intf;

type
  /// <summary>
  ///   A server whose clock is known only through its snapshots: the time of the commands and of cgame is
  ///   cl.serverTime of CL_SetCGameTime (TQ3ClientServerTime). As in the C it is 0 until the first snapshot of the
  ///   game
  /// </summary>
  TQ3RemoteServerLink = class(TInterfacedObject, IQ3ServerLink)
  strict private
    var
      FState: TQ3ClientState;
      FUserinfo: AnsiString;
      FQPort: Integer;
      FTime: TQ3ClientServerTime;
  public
    /// <summary>
    ///   The state is not owned: it is the one the messages of the server fill. ATimeNudge reads cl_timeNudge
    ///   (nil: 0)
    /// </summary>
    constructor Create(const AState: TQ3ClientState; const AUserinfo: AnsiString; AQPort: Integer;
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

constructor TQ3RemoteServerLink.Create(const AState: TQ3ClientState; const AUserinfo: AnsiString;
  AQPort: Integer; const ATimeNudge: TFunc<Integer>);
begin
  inherited Create;
  if not Assigned(AState) then
    raise EArgumentNilException.Create('AState');
  FState := AState;
  FUserinfo := AUserinfo;
  FQPort := AQPort;
  FTime := TQ3ClientServerTime.Create(AState, ATimeNudge);
end;

destructor TQ3RemoteServerLink.Destroy;
begin
  FTime.Free;
  inherited Destroy;
end;

procedure TQ3RemoteServerLink.AddRealTime(AMilliseconds: Integer);
begin
  FTime.AddRealTime(AMilliseconds);
end;

function TQ3RemoteServerLink.SetGameTime: Boolean;
begin
  Result := FTime.SetGameTime;
end;

function TQ3RemoteServerLink.IsReady: Boolean;
begin
  Result := True;
end;

// cmd->serverTime = cl.serverTime: the one of the last CL_SetCGameTime, as CL_SendCmd comes before it in CL_Frame
function TQ3RemoteServerLink.CommandTime(AMilliseconds: Integer): Integer;
begin
  Result := FState.ServerTime;
end;

function TQ3RemoteServerLink.Userinfo: AnsiString;
begin
  Result := FUserinfo;
end;

function TQ3RemoteServerLink.QPort: Integer;
begin
  Result := FQPort;
end;

end.
