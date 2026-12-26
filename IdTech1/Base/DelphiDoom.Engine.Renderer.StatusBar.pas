{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the stretch of the status bar with the software        }
{  renderer                                                                    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.StatusBar;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.StatusBar.Intf;

type
  /// <summary>
  ///   IEngineRendererStatusBar of the software renderer: the text of the branch without OPENGL of
  ///   V_StatusBarStretch (v_video.pas, Doom)
  /// </summary>
  TEngineRendererStatusBar = class(TInterfacedObject, IEngineRendererStatusBar)
  public
    /// <summary>V_StatusBarStretchSoftware of v_video</summary>
    procedure StretchStatusBar;
    /// <summary>False: ST_Drawer has no early exit with the bar off in software</summary>
    function SkipsHiddenStatusBar: Boolean;
  end;

implementation

uses
  v_video;

{ TEngineRendererStatusBar }

procedure TEngineRendererStatusBar.StretchStatusBar;
begin
  TVideoRoutines.V_StatusBarStretchSoftware;
end;

function TEngineRendererStatusBar.SkipsHiddenStatusBar: Boolean;
begin
  Result := False;
end;

end.
