{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the full screen pages of Heretic and Hexen with the    }
{  OpenGL renderer                                                             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererPages;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.Pages.Intf;

type
  /// <summary>
  ///   IEngineRendererPages of the OpenGL renderer: the text of the branch with OPENGL of V_PageDrawer
  ///   (v_video.pas, Heretic and Hexen)
  /// </summary>
  TEngineGlRendererPages = class(TInterfacedObject, IEngineRendererPages)
  public
    /// <summary>V_PageDrawerGl of v_video</summary>
    procedure DrawPage(const APageName: string);
  end;

implementation

uses
  v_video;

{ TEngineGlRendererPages }

procedure TEngineGlRendererPages.DrawPage(const APageName: string);
begin
  TVideoRoutines.V_PageDrawerGl(APageName);
end;

end.
