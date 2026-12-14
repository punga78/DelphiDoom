{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - a server across the network                 }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.ServerLink.Remote;
{$I DelphiDoom.Quake3.inc}

// Overflow and range checks are off: the times are 32 bit ints of the C.
{$Q-}
{$R-}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.ClientState, DelphiDoom.Quake3.ServerLink.Intf;

type
  /// <summary>
  ///   A server whose clock is known only through its snapshots. A simple stand in for CL_SetCGameTime: the time
  ///   of a command is the time of the last snapshot, plus the real time passed since it arrived, plus one frame;
  ///   it never goes back within a level
  /// </summary>
  TQ3RemoteServerLink = class(TInterfacedObject, IQ3ServerLink)
  strict private
    const
      FRAME_MILLISECONDS = 50;
    var
      FState: TQ3ClientState;
      FUserinfo: AnsiString;
      FQPort: Integer;
      FGamestate: Integer;
      FSnapshot: Integer;
      FElapsed: Integer;
      FPrevious: Integer;
  public
    /// <summary>The state is not owned: it is the one the messages of the server fill</summary>
    constructor Create(const AState: TQ3ClientState; const AUserinfo: AnsiString; AQPort: Integer);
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
  AQPort: Integer);
begin
  inherited Create;
  if not Assigned(AState) then
    raise EArgumentNilException.Create('AState');
  FState := AState;
  FUserinfo := AUserinfo;
  FQPort := AQPort;
  FSnapshot := -1;
end;

function TQ3RemoteServerLink.IsReady: Boolean;
begin
  Result := True;
end;

function TQ3RemoteServerLink.CommandTime(AMilliseconds: Integer): Integer;
var
  LNumber, LServerTime: Integer;
begin
  FState.CurrentSnapshotNumber(LNumber, LServerTime);
  // a new level starts its clock again
  if FState.GamestateCount <> FGamestate then
  begin
    FGamestate := FState.GamestateCount;
    FSnapshot := -1;
    FPrevious := 0;
  end;
  if LNumber <> FSnapshot then
  begin
    FSnapshot := LNumber;
    FElapsed := 0;
  end
  else
    Inc(FElapsed, AMilliseconds);
  Result := LServerTime + FElapsed + FRAME_MILLISECONDS;
  if Result <= FPrevious then
    Result := FPrevious + 1;
  FPrevious := Result;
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
