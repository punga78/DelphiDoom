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
  System.SysUtils, DelphiDoom.Q3Host.Server, DelphiDoom.Quake3.ServerLink.Intf;

type
  /// <summary>
  ///   The client of the server in the same process: it connects when a level runs and takes the time of the
  ///   server itself
  /// </summary>
  TQ3LocalServerLink = class(TInterfacedObject, IQ3ServerLink)
  strict private
    FServer: TQ3Server;
  public
    const
      // cl_guid: OpenArena refuses a connect without one
      USERINFO_TEXT = '\name\Dummy\model\sarge\rate\25000\cl_voip\0\cl_guid\0123456789ABCDEF0123456789ABCDEF';
      LOCAL_QPORT = 1234;
    /// <summary>The server is not owned</summary>
    constructor Create(const AServer: TQ3Server);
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

constructor TQ3LocalServerLink.Create(const AServer: TQ3Server);
begin
  inherited Create;
  if not Assigned(AServer) then
    raise EArgumentNilException.Create('AServer');
  FServer := AServer;
end;

procedure TQ3LocalServerLink.AddRealTime(AMilliseconds: Integer);
begin
  // the client takes the time of the server itself
end;

function TQ3LocalServerLink.SetGameTime: Boolean;
begin
  // cgame draws at the time of the snapshot
  Result := True;
end;

function TQ3LocalServerLink.IsReady: Boolean;
begin
  Result := FServer.IsRunning;
end;

function TQ3LocalServerLink.CommandTime(AMilliseconds: Integer): Integer;
begin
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
