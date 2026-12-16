{******************************************************************************}
{                                                                              }
{  DelphiDoom: video library - the messages of the game window                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Video.WindowMessages;

{$I DelphiDoom.Video.inc}

interface

uses
  Winapi.Windows,
  DelphiDoom.Video.WindowHost.Intf,
  DelphiDoom.Video.WindowMessages.Intf;

type
  /// <summary>
  ///   The rules of the game window, the same for the software and the OpenGL window: no screen saver and no
  ///   minimize, no resize by Windows, Alt+F4 does not close, the focus is told to the host, the destruction
  ///   of the window ends the program. Cold: once per window message
  /// </summary>
  TVideoWindowMessages = class(TInterfacedObject, IVideoWindowMessages)
  strict private
    FHost: IVideoWindowHost;
  public
    /// <summary>AHost is required: EArgumentNilException when nil</summary>
    constructor Create(const AHost: IVideoWindowHost);
    /// <summary>See IVideoWindowMessages</summary>
    function Handle(const AWindow: HWND; const AMessage: UINT; const AWParam: WPARAM;
      const ABlockTaskList: Boolean; out AResult: LRESULT): Boolean;
  end;

implementation

uses
  System.SysUtils,
  Winapi.Messages;

const
  SNilWindowHost = 'The host of the window messages is nil';

{ TVideoWindowMessages }

constructor TVideoWindowMessages.Create(const AHost: IVideoWindowHost);
begin
  inherited Create;
  if not Assigned(AHost) then
    raise EArgumentNilException.Create(SNilWindowHost);
  FHost := AHost;
end;

function TVideoWindowMessages.Handle(const AWindow: HWND; const AMessage: UINT; const AWParam: WPARAM;
  const ABlockTaskList: Boolean; out AResult: LRESULT): Boolean;
begin
  AResult := 0;
  Result := False;
  if FHost.IsGameFinished then
    Exit;

  case AMessage of
    WM_SETCURSOR:
      FHost.HideCursor;
    WM_SYSCOMMAND:
      // the whole wParam is compared, as the engine always did
      Result := (AWParam = SC_SCREENSAVE) or (AWParam = SC_MINIMIZE) or
        (ABlockTaskList and (AWParam = SC_TASKLIST));
    WM_SIZE,
    WM_CLOSE: // closing the window with Alt+F4 is not allowed
      Result := True;
    WM_ACTIVATE:
      FHost.SetInBackground((LoWord(AWParam) = WA_INACTIVE) or (HiWord(AWParam) <> 0));
    WM_DESTROY:
      begin
        FHost.HideWindow(AWindow);
        FHost.Quit;
        Result := True;
      end;
  end;
end;

end.
