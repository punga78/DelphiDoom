{******************************************************************************}
{                                                                              }
{  DelphiDoom: video library - the factory: the composition root                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Video.Factory;

{$I DelphiDoom.Video.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.CommandLine.Intf,
  DelphiDoom.Palette.Intf,
  DelphiDoom.Video.Types,
  DelphiDoom.Video.Intf,
  DelphiDoom.Video.ModeChanger.Intf,
  DelphiDoom.Video.PageDrawer.Intf,
  DelphiDoom.Video.WindowHost.Intf,
  DelphiDoom.Video.WindowMessages.Intf;

type
  /// <summary>The only place that knows the classes behind the video contracts</summary>
  TVideoFactory = class
  public
    /// <summary>The converter of the 256 colour palettes of the game</summary>
    class function CreatePaletteConverter: IPaletteConverter; static;
    /// <summary>The limiter that keeps a window inside the screen measured by AMetrics</summary>
    class function CreateSizeLimiter(const AMetrics: IDisplayMetrics): ISizeLimiter; static;
    /// <summary>The rule of the screen widths that stall the memory</summary>
    class function CreateMemoryStallHack: IMemoryStallHack; static;
    /// <summary>The measures of the screen of Windows</summary>
    class function CreateWindowsDisplayMetrics: IDisplayMetrics; static;
    /// <summary>The screen modes that Windows gives</summary>
    class function CreateWindowsDisplayModeSource: IDisplayModeSource; static;
    /// <summary>The catalog of the screen modes that ASource gives</summary>
    class function CreateDisplayModeCatalog(const ASource: IDisplayModeSource): IDisplayModeCatalog; static;
    /// <summary>
    ///   The resolver of the size of the rendering screen from the command line; AMetrics gives
    ///   the size of the desktop and AParseNumber reads a number
    /// </summary>
    class function CreateScreenSizeResolver(const ACommandLine: ICommandLine;
      const AMetrics: IDisplayMetrics; const ALimits: TScreenSizeLimits;
      const AParseNumber: TFunc<string, Integer>): IScreenSizeResolver; static;
    /// <summary>The notifications that the game loop runs between two frames</summary>
    class function CreateDeferredNotifications(const AApplier: IDisplayModeApplier): IDeferredNotifications; static;
    /// <summary>The sequences of the full screen modes of the software video, on AHost</summary>
    class function CreateModeChanger(const AHost: IVideoModeHost): IVideoModeChanger; static;
    /// <summary>The drawing of the full screen pages (Doom and Strife) on AHost</summary>
    class function CreatePageDrawer(const AHost: IVideoPageHost): IVideoPageDrawer; static;
    /// <summary>The filling of a screen with a flat or a patch on AHost</summary>
    class function CreateTileScreen(const AHost: IVideoTileHost): IVideoTileScreen; static;
    /// <summary>The services on the screen of Windows</summary>
    class function CreateServices: IVideoServices; static;
    /// <summary>The handling of the messages of the game window, with its effects on AHost</summary>
    class function CreateWindowMessages(const AHost: IVideoWindowHost): IVideoWindowMessages; static;
  end;

implementation

uses
  DelphiDoom.Palette.Converter, DelphiDoom.Video.SizeLimiter,
  DelphiDoom.Video.MemoryStallHack, DelphiDoom.Video.WindowsDisplayMetrics,
  DelphiDoom.Video.Services, DelphiDoom.Video.DisplayModeCatalog,
  DelphiDoom.Video.WindowsDisplayModeSource, DelphiDoom.Video.ScreenSizeResolver,
  DelphiDoom.Video.DeferredNotifications, DelphiDoom.Video.ModeChanger,
  DelphiDoom.Video.PageDrawer, DelphiDoom.Video.TileScreen,
  DelphiDoom.Video.WindowMessages;

{ TVideoFactory }

class function TVideoFactory.CreateScreenSizeResolver(const ACommandLine: ICommandLine;
  const AMetrics: IDisplayMetrics; const ALimits: TScreenSizeLimits;
  const AParseNumber: TFunc<string, Integer>): IScreenSizeResolver;
begin
  Result := TScreenSizeResolver.Create(ACommandLine, AMetrics, ALimits, AParseNumber);
end;

class function TVideoFactory.CreatePaletteConverter: IPaletteConverter;
begin
  Result := TPaletteConverter.Create;
end;

class function TVideoFactory.CreateSizeLimiter(const AMetrics: IDisplayMetrics): ISizeLimiter;
begin
  Result := TSizeLimiter.Create(AMetrics);
end;

class function TVideoFactory.CreateMemoryStallHack: IMemoryStallHack;
begin
  Result := TMemoryStallHack.Create;
end;

class function TVideoFactory.CreateWindowsDisplayMetrics: IDisplayMetrics;
begin
  Result := TWindowsDisplayMetrics.Create;
end;

class function TVideoFactory.CreateWindowsDisplayModeSource: IDisplayModeSource;
begin
  Result := TWindowsDisplayModeSource.Create;
end;

class function TVideoFactory.CreateDisplayModeCatalog(
  const ASource: IDisplayModeSource): IDisplayModeCatalog;
begin
  Result := TDisplayModeCatalog.Create(ASource);
end;

class function TVideoFactory.CreateDeferredNotifications(
  const AApplier: IDisplayModeApplier): IDeferredNotifications;
begin
  Result := TDeferredNotifications.Create(AApplier);
end;

class function TVideoFactory.CreateModeChanger(const AHost: IVideoModeHost): IVideoModeChanger;
begin
  Result := TVideoModeChanger.Create(AHost);
end;

class function TVideoFactory.CreatePageDrawer(const AHost: IVideoPageHost): IVideoPageDrawer;
begin
  Result := TVideoPageDrawer.Create(AHost);
end;

class function TVideoFactory.CreateTileScreen(const AHost: IVideoTileHost): IVideoTileScreen;
begin
  Result := TVideoTileScreen.Create(AHost);
end;

class function TVideoFactory.CreateServices: IVideoServices;
begin
  Result := TVideoServices.Create(CreatePaletteConverter,
    CreateSizeLimiter(CreateWindowsDisplayMetrics), CreateMemoryStallHack);
end;

class function TVideoFactory.CreateWindowMessages(const AHost: IVideoWindowHost): IVideoWindowMessages;
begin
  Result := TVideoWindowMessages.Create(AHost);
end;

end.
