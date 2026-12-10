{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - when the cgame of the client starts         }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                 }
{  CL_InitCGame and CL_CGameRendering as CL_Frame calls them (cl_main.c).      }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.ClientGameDriver;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.ClientState, DelphiDoom.Q3Host.ClientGame.Intf;

type
  /// <summary>
  ///   Looks at the state of the client after the messages of the server were read: a new gamestate (a new level)
  ///   starts cgame again, a new valid snapshot is drawn once
  /// </summary>
  TQ3ClientGameDriver = class
  strict private
    FState: TQ3ClientState;
    FGame: IQ3ClientGame;
    FGamestate: Integer;
    FLastSnapshot: Integer;
    FStarts: Integer;
    FDraws: Integer;
  public
    /// <summary>The state is not owned: it must live as long as the driver</summary>
    constructor Create(const AState: TQ3ClientState; const AGame: IQ3ClientGame);
    /// <summary>AServerMessageNumber is the number of the last message of the server that was read</summary>
    procedure Update(AServerMessageNumber: Integer);
    /// <summary>How many times cgame was started</summary>
    property Starts: Integer read FStarts;
    /// <summary>The frames cgame drew</summary>
    property Draws: Integer read FDraws;
  end;

implementation

{ TQ3ClientGameDriver }

constructor TQ3ClientGameDriver.Create(const AState: TQ3ClientState; const AGame: IQ3ClientGame);
begin
  inherited Create;
  if not Assigned(AState) then
    raise EArgumentNilException.Create('AState');
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  FState := AState;
  FGame := AGame;
  FLastSnapshot := -1;
end;

procedure TQ3ClientGameDriver.Update(AServerMessageNumber: Integer);
var
  LNumber, LServerTime: Integer;
begin
  if FState.GamestateCount <> FGamestate then
  begin
    FGamestate := FState.GamestateCount;
    FGame.Start(AServerMessageNumber);
    Inc(FStarts);
    FLastSnapshot := -1;
  end;
  if not FGame.IsRunning then
    Exit;
  FState.CurrentSnapshotNumber(LNumber, LServerTime);
  if FState.SnapshotValid and (LNumber <> FLastSnapshot) then
  begin
    FLastSnapshot := LNumber;
    FGame.Draw;
    Inc(FDraws);
  end;
end;

end.
