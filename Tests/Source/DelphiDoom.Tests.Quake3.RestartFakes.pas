{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - fakes of the services that     }
{  restart and of the client vid_restart sees                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.RestartFakes;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Quake3.Restart.Intf;

type
  /// <summary>A service that writes "down NAME" and "up NAME" in the list of the test</summary>
  TQ3FakeRestartable = class(TInterfacedObject, IQ3Restartable)
  strict private
    FName: string;
    FCalls: TStrings;
  public
    /// <summary>ACalls is not owned</summary>
    constructor Create(const AName: string; ACalls: TStrings);
    /// <inheritdoc/>
    procedure Shutdown;
    /// <inheritdoc/>
    procedure Startup;
  end;

  /// <summary>A client in the state the test says; "vdr" and "cp" go in the list of the test</summary>
  // stile-ok: S05 finti usati solo dai test di vid_restart
  TQ3FakeRestartClient = class(TInterfacedObject, IQ3RestartClient)
  strict private
    FCalls: TStrings;
  public
    Loading: Boolean;
    InGame: Boolean;
    Feed: Integer;
    /// <summary>ACalls is not owned</summary>
    constructor Create(ACalls: TStrings);
    /// <inheritdoc/>
    function IsLoading: Boolean;
    /// <inheritdoc/>
    function IsInGame: Boolean;
    /// <summary>Always 42</summary>
    function ServerMessageSequence: Integer;
    /// <inheritdoc/>
    function ChecksumFeed: Integer;
    /// <inheritdoc/>
    procedure ResetPureAtServer;
    /// <inheritdoc/>
    procedure SendPureChecksums;
  end;

  /// <summary>FS_ConditionalRestart that writes "fs FEED" and never restarts</summary>
  // stile-ok: S05 finti usati solo dai test di vid_restart
  TQ3FakeFileSystemRestarter = class(TInterfacedObject, IQ3FileSystemRestarter)
  strict private
    FCalls: TStrings;
  public
    /// <summary>ACalls is not owned</summary>
    constructor Create(ACalls: TStrings);
    /// <inheritdoc/>
    function ConditionalRestart(AFeed: Integer): Boolean;
  end;

implementation

constructor TQ3FakeRestartable.Create(const AName: string; ACalls: TStrings);
begin
  inherited Create;
  FName := AName;
  FCalls := ACalls;
end;

procedure TQ3FakeRestartable.Shutdown;
begin
  FCalls.Add('down ' + FName);
end;

procedure TQ3FakeRestartable.Startup;
begin
  FCalls.Add('up ' + FName);
end;

constructor TQ3FakeRestartClient.Create(ACalls: TStrings);
begin
  inherited Create;
  FCalls := ACalls;
end;

function TQ3FakeRestartClient.IsLoading: Boolean;
begin
  Result := Loading;
end;

function TQ3FakeRestartClient.IsInGame: Boolean;
begin
  Result := InGame;
end;

function TQ3FakeRestartClient.ServerMessageSequence: Integer;
begin
  Result := 42;
end;

function TQ3FakeRestartClient.ChecksumFeed: Integer;
begin
  Result := Feed;
end;

procedure TQ3FakeRestartClient.ResetPureAtServer;
begin
  FCalls.Add('vdr');
end;

procedure TQ3FakeRestartClient.SendPureChecksums;
begin
  FCalls.Add('cp');
end;

constructor TQ3FakeFileSystemRestarter.Create(ACalls: TStrings);
begin
  inherited Create;
  FCalls := ACalls;
end;

function TQ3FakeFileSystemRestarter.ConditionalRestart(AFeed: Integer): Boolean;
begin
  FCalls.Add('fs ' + IntToStr(AFeed));
  Result := False;
end;

end.
