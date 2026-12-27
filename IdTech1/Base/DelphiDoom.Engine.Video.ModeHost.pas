{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the host of the change of the video mode (software)    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Video.ModeHost;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Video.Intf,
  DelphiDoom.Video.ModeChanger.Intf,
  DelphiDoom.Engine.RunMode.Intf,
  DelphiDoom.Engine.Video.FramePresenter.Intf;

type
  /// <summary>
  ///   What the sequences of DelphiDoom.Video.ModeChanger need from the engine (software video): the window of the
  ///   game (i_mainwindow), the sizes of the window and of the screen (doomdef), the display modes and the resolution
  ///   of the desktop (given by the composition root). The routines of the window that i_video had are here
  /// </summary>
  TEngineVideoModeHost = class(TInterfacedObject, IVideoModeHost)
  strict private
    FModes: IDisplayModeCatalog;
    FResolution: IEngineDisplayResolution;
    FFixStallHack: TFunc<Boolean>;
    FRunMode: IEngineRunMode;
    FAltTabDisabled: Boolean;
    FDpi: Integer;
  public
    /// <summary>
    ///   AModes, AResolution, AFixStallHack (it tells, at the time of the call, whether the memory stall hack is
    ///   on: a setting that the user can change) and ARunMode (without a window Alt+Tab is never taken) are
    ///   required: EArgumentNilException when nil
    /// </summary>
    constructor Create(const AModes: IDisplayModeCatalog; const AResolution: IEngineDisplayResolution;
      const AFixStallHack: TFunc<Boolean>; const ARunMode: IEngineRunMode);
    /// <summary>
    ///   Returns the window width of the game (WINDOWWIDTH of the game definitions).
    /// </summary>
    function GetWindowWidth: Integer;
    /// <summary>
    ///   Returns the window height of the game (WINDOWHEIGHT of the game definitions).
    /// </summary>
    function GetWindowHeight: Integer;
    /// <summary>
    ///   Stores AWidth and AHeight as the window size of the game (WINDOWWIDTH and WINDOWHEIGHT).
    /// </summary>
    procedure SetWindowSize(const AWidth, AHeight: Integer);
    /// <summary>
    ///   Returns the width of the game screen (SCREENWIDTH of the game definitions).
    /// </summary>
    function GetScreenWidth: Integer;
    /// <summary>
    ///   Returns the height of the game screen (SCREENHEIGHT of the game definitions).
    /// </summary>
    function GetScreenHeight: Integer;
    /// <summary>
    ///   Chooses the window size for the display mode AMode and stores it in WINDOWWIDTH and WINDOWHEIGHT: the native
    ///   size for shared full screen, else the exact or nearest mode of the catalog for the screen size, else the
    ///   size of the desktop.
    /// </summary>
    procedure FindWindowSize(const AMode: Integer);
    /// <summary>
    ///   Limits the window size to what the video services allow (the size limiter), changing WINDOWWIDTH and
    ///   WINDOWHEIGHT in place.
    /// </summary>
    procedure AdjustWindowMode;
    /// <summary>
    ///   Puts the main window back for the mode AMode: in windowed mode it sets the window style, saved position and
    ///   the size plus the border; in full screen it sets the full screen style at 0,0 with the window size.
    /// </summary>
    procedure RestoreWindowPosition(const AMode: Integer);
    /// <summary>
    ///   Turns off Alt+Tab, by registering the hot key (Windows NT) or setting the screen saver flag (older Windows),
    ///   so it cannot leave the game in full screen. Does nothing if already disabled, or without a window
    ///   (-nowindow: the keyboard belongs to whoever uses the computer).
    /// </summary>
    procedure DisableAltTab;
    /// <summary>
    ///   Gives Alt+Tab back, by unregistering the hot key or clearing the screen saver flag. Does nothing if it was
    ///   not disabled.
    /// </summary>
    procedure EnableAltTab;
    /// <summary>
    ///   Changes the resolution of the desktop to AWidth by AHeight through the resolution service; returns whether
    ///   it worked.
    /// </summary>
    function ChangeResolution(const AWidth, AHeight: Integer): Boolean;
    /// <summary>
    ///   Puts back the resolution of the desktop that ChangeResolution replaced.
    /// </summary>
    procedure RestoreResolution;
    /// <summary>
    ///   Applies the memory stall hack for the current screen width, when the user setting is on: a screen of 1024
    ///   pixels is made two pixels narrower to avoid a slow access pattern. Returns the result of the hack.
    /// </summary>
    function ApplyMemoryStallHack: Boolean;
    /// <summary>
    ///   Rebuilds the screen buffers with V_ReInit after a size or mode change.
    /// </summary>
    procedure ReinitializeScreens;
    /// <summary>
    ///   Reads the DPI of the main window again and keeps it in the Dpi property.
    /// </summary>
    procedure RefreshDpi;
    /// <summary>
    ///   Reports AMessage as a warning of the engine (I_Warning).
    /// </summary>
    procedure Warn(const AMessage: string);
    /// <summary>
    ///   Prints AMessage with printf, to the console and startup output.
    /// </summary>
    procedure Print(const AMessage: string);
    /// <summary>The DPI of the window, as RefreshDpi saw it last</summary>
    property Dpi: Integer read FDpi;
  end;

implementation

uses
  Windows,
  d_delphi,
  doomdef,
  i_system,
  i_main,
  i_mainwindow,
  v_video,
  DelphiDoom.Video.Types;

const
  SNilModes = 'The display modes of the video mode host are nil';
  SNilResolution = 'The resolution of the video mode host is nil';
  SNilStallHack = 'The memory stall hack setting of the video mode host is nil';
  SNilRunMode = 'The run mode of the video mode host is nil';

{ TEngineVideoModeHost }

constructor TEngineVideoModeHost.Create(const AModes: IDisplayModeCatalog;
  const AResolution: IEngineDisplayResolution; const AFixStallHack: TFunc<Boolean>; const ARunMode: IEngineRunMode);
begin
  inherited Create;
  if not Assigned(AModes) then
    raise EArgumentNilException.Create(SNilModes);
  if not Assigned(AResolution) then
    raise EArgumentNilException.Create(SNilResolution);
  if not Assigned(AFixStallHack) then
    raise EArgumentNilException.Create(SNilStallHack);
  if not Assigned(ARunMode) then
    raise EArgumentNilException.Create(SNilRunMode);
  FModes := AModes;
  FResolution := AResolution;
  FFixStallHack := AFixStallHack;
  FRunMode := ARunMode;
end;

function TEngineVideoModeHost.GetWindowWidth: Integer;
begin
  Result := TGameDefState.WINDOWWIDTH;
end;

function TEngineVideoModeHost.GetWindowHeight: Integer;
begin
  Result := TGameDefState.WINDOWHEIGHT;
end;

procedure TEngineVideoModeHost.SetWindowSize(const AWidth, AHeight: Integer);
begin
  TGameDefState.WINDOWWIDTH := AWidth;
  TGameDefState.WINDOWHEIGHT := AHeight;
end;

function TEngineVideoModeHost.GetScreenWidth: Integer;
begin
  Result := TGameDefState.SCREENWIDTH;
end;

function TEngineVideoModeHost.GetScreenHeight: Integer;
begin
  Result := TGameDefState.SCREENHEIGHT;
end;

// The window of a mode: the exact or nearest mode of the catalog, else the screen
procedure TEngineVideoModeHost.FindWindowSize(const AMode: Integer);
var
  LWidth: Integer;
  LHeight: Integer;
begin
  if AMode = FULLSCREEN_SHARED then
  begin
    TGameDefState.WINDOWWIDTH := TEntryPointRoutines.NATIVEWIDTH;
    TGameDefState.WINDOWHEIGHT := TEntryPointRoutines.NATIVEHEIGHT;
    Exit;
  end;

  if FModes.FindWindowSize(TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT, LWidth, LHeight) then
  begin
    TGameDefState.WINDOWWIDTH := LWidth;
    TGameDefState.WINDOWHEIGHT := LHeight;
    Exit;
  end;

  TGameDefState.WINDOWWIDTH := GetSystemMetrics(SM_CXSCREEN);
  TGameDefState.WINDOWHEIGHT := GetSystemMetrics(SM_CYSCREEN);
end;

procedure TEngineVideoModeHost.AdjustWindowMode;
begin
  TSystemRoutines.I_VideoServices.SizeLimiter.Limit(TGameDefState.WINDOWWIDTH, TGameDefState.WINDOWHEIGHT);
end;

procedure TEngineVideoModeHost.RestoreWindowPosition(const AMode: Integer);
var
  LDeltaWidth: Integer;
  LDeltaHeight: Integer;
begin
  if AMode = FULLSCREEN_OFF then
  begin
    SetWindowLong(TGameWindowRoutines.hMainWnd, GWL_STYLE, Integer(WINDOW_STYLE_W));
    SetWindowPos(TGameWindowRoutines.hMainWnd, HWND_TOP, TGameWindowRoutines.windowxpos, TGameWindowRoutines.windowypos, TGameDefState.WINDOWWIDTH, TGameDefState.WINDOWHEIGHT, SWP_SHOWWINDOW);
    TGameWindowRoutines.I_GetWindowClientOffset(LDeltaWidth, LDeltaHeight);
    SetWindowPos(TGameWindowRoutines.hMainWnd, HWND_TOP, TGameWindowRoutines.windowxpos, TGameWindowRoutines.windowypos, TGameDefState.WINDOWWIDTH + LDeltaWidth,
      TGameDefState.WINDOWHEIGHT + LDeltaHeight, SWP_SHOWWINDOW);
  end
  else
  begin
    SetWindowLong(TGameWindowRoutines.hMainWnd, GWL_STYLE, WINDOW_STYLE_FS);
    SetWindowPos(TGameWindowRoutines.hMainWnd, HWND_TOP, 0, 0, TGameDefState.WINDOWWIDTH, TGameDefState.WINDOWHEIGHT, SWP_SHOWWINDOW);
  end;
end;

procedure TEngineVideoModeHost.DisableAltTab;
var
  LOld: Boolean;
begin
  // without a window the exclusive full screen is only pretended (TEngineWindowlessResolution): the hot key of
  // Alt+Tab would be taken from the desktop for the whole run
  if FAltTabDisabled or FRunMode.IsWindowless then
    Exit;

  if Win32Platform = VER_PLATFORM_WIN32_NT then
  begin
    if isLibrary then
      RegisterHotKey(0, $C000, MOD_ALT, VK_TAB)
    else
      RegisterHotKey(0, 0, MOD_ALT, VK_TAB)
  end
  else
    SystemParametersInfo(SPI_SCREENSAVERRUNNING, 1, @LOld, 0);

  FAltTabDisabled := True;
end;

procedure TEngineVideoModeHost.EnableAltTab;
var
  LOld: Boolean;
begin
  if FAltTabDisabled then
  begin
    if Win32Platform = VER_PLATFORM_WIN32_NT then
    begin
      if isLibrary then
        UnregisterHotKey(0, $C000)
      else
        UnregisterHotKey(0, 0)
    end
    else
      SystemParametersInfo(SPI_SCREENSAVERRUNNING, 0, @LOld, 0);

    FAltTabDisabled := False;
  end;
end;

function TEngineVideoModeHost.ChangeResolution(const AWidth, AHeight: Integer): Boolean;
begin
  Result := FResolution.Change(AWidth, AHeight);
end;

procedure TEngineVideoModeHost.RestoreResolution;
begin
  FResolution.Restore;
end;

// Memory stall can dramatically reduce performance in the inc operation of the esi register of value 4096 and the
// like: a screen of 1024 pixels is made 2 narrower (see IMemoryStallHack)
function TEngineVideoModeHost.ApplyMemoryStallHack: Boolean;
begin
  Result := TSystemRoutines.I_VideoServices.StallHack.Apply(TGameDefState.SCREENWIDTH, FFixStallHack());
end;

procedure TEngineVideoModeHost.ReinitializeScreens;
begin
  TVideoRoutines.V_ReInit;
end;

procedure TEngineVideoModeHost.RefreshDpi;
begin
  FDpi := TSystemRoutines.I_GetWindowDPI(TGameWindowRoutines.hMainWnd);
end;

procedure TEngineVideoModeHost.Warn(const AMessage: string);
begin
  I_Warning(AMessage);
end;

procedure TEngineVideoModeHost.Print(const AMessage: string);
begin
  TConsolePrinter.Printf(AMessage);
end;

end.
