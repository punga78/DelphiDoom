{******************************************************************************}
{                                                                              }
{  DelphiDoom: video library - the factory: the composition root                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Video.Factory;

interface

uses
  System.SysUtils,
  DelphiDoom.CommandLine.Intf,
  DelphiDoom.Palette.Intf,
  DelphiDoom.Video.Types,
  DelphiDoom.Video.Intf,
  DelphiDoom.Video.ModeChanger.Intf,
  DelphiDoom.Video.PageDrawer.Intf;

type
  /// <summary>The only place that knows the classes behind the video contracts</summary>
  TVideoFactory = class
  public
    class function CreatePaletteConverter: IPaletteConverter; static;
    class function CreateSizeLimiter(const AMetrics: IDisplayMetrics): ISizeLimiter; static;
    class function CreateMemoryStallHack: IMemoryStallHack; static;
    class function CreateWindowsDisplayMetrics: IDisplayMetrics; static;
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
  end;

implementation

uses
  DelphiDoom.Palette.Converter, DelphiDoom.Video.SizeLimiter,
  DelphiDoom.Video.MemoryStallHack, DelphiDoom.Video.WindowsDisplayMetrics,
  DelphiDoom.Video.Services, DelphiDoom.Video.DisplayModeCatalog,
  DelphiDoom.Video.WindowsDisplayModeSource, DelphiDoom.Video.ScreenSizeResolver,
  DelphiDoom.Video.DeferredNotifications, DelphiDoom.Video.ModeChanger,
  DelphiDoom.Video.PageDrawer, DelphiDoom.Video.TileScreen;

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

end.
