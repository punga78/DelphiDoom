{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the full screen pages of Heretic and Hexen with the    }
{  software renderer                                                           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Pages;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.Pages.Intf;

type
  /// <summary>
  ///   IEngineRendererPages of the software renderer: the text of the branch without OPENGL of V_PageDrawer
  ///   (v_video.pas, Heretic and Hexen)
  /// </summary>
  TEngineRendererPages = class(TInterfacedObject, IEngineRendererPages)
  public
    /// <summary>V_PageDrawerSoftware of v_video</summary>
    procedure DrawPage(const APageName: string);
  end;

implementation

uses
  v_video;

{ TEngineRendererPages }

procedure TEngineRendererPages.DrawPage(const APageName: string);
begin
  TVideoRoutines.V_PageDrawerSoftware(APageName);
end;

end.
