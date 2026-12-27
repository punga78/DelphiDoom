{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - what the console asks of the system   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.ConsoleServices;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.D3Host.Intf, DelphiDoom.D3Host.Input.Intf, DelphiDoom.D3Host.Common;

type
  /// <summary>
  ///   The services of the console over the parts of <c>idCommon</c> (not owned): the console key of an US keyboard
  ///   (<c>`</c> and <c>~</c>, the scan code 41 of <c>Sys_GetConsoleKey</c>), the clock of the event loop, the
  ///   warnings; there is no clipboard and the mouse is not grabbed here (the window grabs it)
  /// </summary>
  TD3ConsoleServices = class(TInterfacedObject, ID3ConsolePlatform, ID3EventClock, ID3WarningSink, ID3Clipboard)
  strict private
    FCommon: TD3CommonHost;
  public
    /// <summary>Over the parts of <c>idCommon</c></summary>
    constructor Create(const ACommon: TD3CommonHost);
    { ID3ConsolePlatform }
    /// <summary><c>`</c>, or <c>~</c> shifted</summary>
    function GetConsoleKey(const AShifted: Boolean): Integer;
    /// <summary>Nothing</summary>
    procedure GrabMouseCursor(const AGrab: Boolean);
    { ID3EventClock }
    /// <summary><c>eventLoop->Milliseconds</c></summary>
    function EventMilliseconds: Integer;
    { ID3WarningSink }
    /// <summary><c>common->Warning</c></summary>
    procedure Warning(const AText: AnsiString);
    { ID3Clipboard }
    /// <summary>False: no clipboard</summary>
    function GetClipboardData(out AText: AnsiString): Boolean;
  end;

implementation

const
  CONSOLE_KEY = Ord('`');
  CONSOLE_KEY_SHIFTED = Ord('~');

constructor TD3ConsoleServices.Create(const ACommon: TD3CommonHost);
begin
  inherited Create;
  FCommon := ACommon;
end;

function TD3ConsoleServices.GetConsoleKey(const AShifted: Boolean): Integer;
begin
  if AShifted then
    Result := CONSOLE_KEY_SHIFTED
  else
    Result := CONSOLE_KEY;
end;

procedure TD3ConsoleServices.GrabMouseCursor(const AGrab: Boolean);
begin
  // the window of -glwindow keeps the cursor; without a window there is nothing to grab
end;

function TD3ConsoleServices.EventMilliseconds: Integer;
begin
  Result := FCommon.EventLoop.Milliseconds;
end;

procedure TD3ConsoleServices.Warning(const AText: AnsiString);
begin
  FCommon.Diagnostics.Warning(AText);
end;

function TD3ConsoleServices.GetClipboardData(out AText: AnsiString): Boolean;
begin
  AText := '';
  Result := False;
end;

end.
