{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the stretch of the status bar with the OpenGL          }
{  renderer                                                                    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererStatusBar;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.StatusBar.Intf;

type
  /// <summary>
  ///   IEngineRendererStatusBar of the OpenGL renderer: the text of the branch with OPENGL of
  ///   V_StatusBarStretch (v_video.pas, Doom)
  /// </summary>
  TEngineGlRendererStatusBar = class(TInterfacedObject, IEngineRendererStatusBar)
  public
    /// <summary>V_StatusBarStretchGl of v_video</summary>
    procedure StretchStatusBar;
    /// <summary>True: the branch with OPENGL of ST_Drawer exits after the palette with the bar off</summary>
    function SkipsHiddenStatusBar: Boolean;
  end;

implementation

uses
  v_video;

{ TEngineGlRendererStatusBar }

procedure TEngineGlRendererStatusBar.StretchStatusBar;
begin
  TVideoRoutines.V_StatusBarStretchGl;
end;

function TEngineGlRendererStatusBar.SkipsHiddenStatusBar: Boolean;
begin
  Result := True;
end;

end.
