{******************************************************************************}
{                                                                              }
{  DelphiDoom: video library - the drawing of a full screen page                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Video.PageDrawer;

interface

uses
  DelphiDoom.Video.PageDrawer.Intf;

type
  /// <summary>
  ///   The sequence of V_PageDrawer of Doom and Strife: an external texture, or the patch of the page drawn on
  ///   the temporary screen (of its own size when it is oversized), copied to the screen and stretched. It
  ///   decides, the host does. Cold: once per page, no call per pixel
  /// </summary>
  TVideoPageDrawer = class(TInterfacedObject, IVideoPageDrawer)
  strict private
    FHost: IVideoPageHost;
  public
    /// <summary>AHost is required: EArgumentNilException when nil</summary>
    constructor Create(const AHost: IVideoPageHost);
    /// <summary>
    ///   Draws the page APageName: an external texture when the host has one (then stretched), otherwise the patch on the standard screen or, when oversized, on a temporary screen of its own size
    ///   that is downscaled if needed and copied to the screen. The patch is then stretched when AStretchAlways is set or the layout needs it, and released.
    /// </summary>
    procedure Draw(const APageName: string; const AStretchAlways: Boolean);
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Video.PageLayout;

const
  SNilHost = 'The host of the full screen pages is nil';

{ TVideoPageDrawer }

constructor TVideoPageDrawer.Create(const AHost: IVideoPageHost);
begin
  inherited Create;
  if not Assigned(AHost) then
    raise EArgumentNilException.Create(SNilHost);
  FHost := AHost;
end;

procedure TVideoPageDrawer.Draw(const APageName: string; const AStretchAlways: Boolean);
var
  LPatch: Pointer;
  LWidth: Integer;
  LHeight: Integer;
begin
  if FHost.TryDrawExternalTexture(APageName) then
  begin
    FHost.StretchToScreen;
    Exit;
  end;
  LPatch := FHost.CachePatch(APageName, LWidth, LHeight);
  if TVideoPageLayout.IsOversized(LWidth, LHeight) then
  begin
    FHost.OpenTemporaryPage(LWidth, LHeight);
    FHost.DrawPatchOnTemporary(LPatch);
    if TVideoPageLayout.NeedsDownscale(LWidth, LHeight, FHost.ScreenWidth, FHost.ScreenHeight) then
      FHost.ScaleTemporaryPage(LWidth, LHeight, FHost.ScreenWidth, FHost.ScreenHeight);
    FHost.CopyTemporaryPageToScreen;
    FHost.CloseTemporaryPage;
  end
  else
  begin
    FHost.DrawPatchOnTemporary(LPatch);
    FHost.CopyStandardPageToScreen;
  end;
  if AStretchAlways or TVideoPageLayout.NeedsStretch(LWidth, LHeight) then
    FHost.StretchToScreen;
  FHost.ReleasePatch(LPatch);
end;

end.
