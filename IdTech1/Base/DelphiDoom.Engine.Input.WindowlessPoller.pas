{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the input poller of a run without a window             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Input.WindowlessPoller;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Input.Intf;

type
  /// <summary>
  ///   The input poller of a run without a window (-nowindow, issue #47): it never opens the keyboard, the mouse
  ///   or the joystick (the real poller moves the cursor to the centre of the screen and captures the joystick
  ///   when it starts, even with its gate closed) and never posts an event. The commands of the player come
  ///   from a demo, from -autodemo or from -autoscript, as with the gate of the parity tools closed
  /// </summary>
  TEngineWindowlessInputPoller = class(TInterfacedObject, IInputPoller)
  strict private
    FInitialized: Boolean;
  public
    /// <summary>Marks the poller as started; no device is opened</summary>
    procedure Initialize;
    /// <summary>Marks the poller as stopped</summary>
    procedure Shutdown;
    /// <summary>Posts nothing</summary>
    procedure Process;
    /// <summary>Nothing to do: there is no window that gains or loses the focus</summary>
    procedure Synchronize(AActive: Boolean);
    /// <summary>True between Initialize and Shutdown, as the real poller</summary>
    function IsInitialized: Boolean;
    /// <summary>Nothing to do: there is no mouse</summary>
    procedure SetMouseClicks(AValue: Integer);
    /// <summary>Always False: there is no keyboard</summary>
    function IsCapsLockOn: Boolean;
  end;

implementation

{ TEngineWindowlessInputPoller }

procedure TEngineWindowlessInputPoller.Initialize;
begin
  FInitialized := True;
end;

procedure TEngineWindowlessInputPoller.Shutdown;
begin
  FInitialized := False;
end;

procedure TEngineWindowlessInputPoller.Process;
begin
  // no device: the commands come from the demo or from the pilot of the parity tools
end;

procedure TEngineWindowlessInputPoller.Synchronize(AActive: Boolean);
begin
  // no window, no focus
end;

function TEngineWindowlessInputPoller.IsInitialized: Boolean;
begin
  Result := FInitialized;
end;

procedure TEngineWindowlessInputPoller.SetMouseClicks(AValue: Integer);
begin
  // no mouse
end;

function TEngineWindowlessInputPoller.IsCapsLockOn: Boolean;
begin
  Result := False;
end;

end.
