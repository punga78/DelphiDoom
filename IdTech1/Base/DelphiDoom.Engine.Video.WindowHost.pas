{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the host of the messages of the game window            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Video.WindowHost;

{$I Doom32.inc}

interface

uses
  Winapi.Windows,
  DelphiDoom.Input.Intf,
  DelphiDoom.Video.WindowHost.Intf;

type
  /// <summary>
  ///   What the messages of the game window do to the engine: the globals of i_system (the end of the game,
  ///   InBackground, I_Destroy) and the input poller, that has to know when the focus is lost
  /// </summary>
  TEngineVideoWindowHost = class(TInterfacedObject, IVideoWindowHost)
  strict private
    FPoller: IInputPoller;
  public
    /// <summary>APoller is required: EArgumentNilException when nil</summary>
    constructor Create(const APoller: IInputPoller);
    /// <summary>See IVideoWindowHost</summary>
    function IsGameFinished: Boolean;
    /// <summary>See IVideoWindowHost</summary>
    procedure HideCursor;
    /// <summary>See IVideoWindowHost</summary>
    procedure SetInBackground(const AInBackground: Boolean);
    /// <summary>See IVideoWindowHost</summary>
    procedure HideWindow(const AWindow: HWND);
    /// <summary>See IVideoWindowHost</summary>
    procedure Quit;
  end;

implementation

uses
  System.SysUtils,
  i_system;

const
  SNilPoller = 'The input poller of the window host is nil';

{ TEngineVideoWindowHost }

constructor TEngineVideoWindowHost.Create(const APoller: IInputPoller);
begin
  inherited Create;
  if not Assigned(APoller) then
    raise EArgumentNilException.Create(SNilPoller);
  FPoller := APoller;
end;

function TEngineVideoWindowHost.IsGameFinished: Boolean;
begin
  Result := TSystemRoutines.I_GameFinished;
end;

procedure TEngineVideoWindowHost.HideCursor;
begin
  SetCursor(0);
end;

procedure TEngineVideoWindowHost.SetInBackground(const AInBackground: Boolean);
begin
  TSystemRoutines.InBackground := AInBackground;
  FPoller.Synchronize(not AInBackground);
end;

procedure TEngineVideoWindowHost.HideWindow(const AWindow: HWND);
begin
  ShowWindow(AWindow, SW_HIDE);
end;

procedure TEngineVideoWindowHost.Quit;
begin
  TSystemRoutines.I_Destroy(0);
end;

end.
