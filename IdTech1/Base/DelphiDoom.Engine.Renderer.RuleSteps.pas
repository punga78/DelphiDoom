{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the renderer rules with the software renderer          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.RuleSteps;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.RuleSteps.Intf;

type
  /// <summary>
  ///   IEngineRendererRuleSteps of the software renderer: the text of the branches without OPENGL of
  ///   ViewHeights in the renderer rules of the games. The heights are rows of the screen of the
  ///   program (V_PreserveY), in steps of a tenth of the status bar
  /// </summary>
  TEngineRendererRuleSteps = class(TInterfacedObject, IEngineRendererRuleSteps)
  public
    /// <summary>V_PreserveY of AStatusBarY, twice, and 10</summary>
    procedure ViewHeights(const AStatusBarY: Integer; out AFullViewHeight, ABlockBase, ABlockDivisor: Integer);
    /// <summary>SCREENHEIGHT less V_PreserveY of AStatusBarHeight, V_PreserveY of AStatusBarY and 10</summary>
    procedure ViewHeightsAboveStatusBar(const AStatusBarY, AStatusBarHeight: Integer;
      out AFullViewHeight, ABlockBase, ABlockDivisor: Integer);
    /// <summary>TRendererDraw.R_PlayerViewBlanc with aprox_black (R_AdjustChaseCamera of r_camera)</summary>
    procedure BlankBehindChaseCamera;
  end;

implementation

uses
  doomdef,
  r_data,
  r_draw,
  v_video;

{ TEngineRendererRuleSteps }

procedure TEngineRendererRuleSteps.ViewHeights(const AStatusBarY: Integer;
  out AFullViewHeight, ABlockBase, ABlockDivisor: Integer);
begin
  AFullViewHeight := TVideoRoutines.V_PreserveY(AStatusBarY);
  ABlockBase := TVideoRoutines.V_PreserveY(AStatusBarY);
  ABlockDivisor := 10;
end;

procedure TEngineRendererRuleSteps.ViewHeightsAboveStatusBar(const AStatusBarY, AStatusBarHeight: Integer;
  out AFullViewHeight, ABlockBase, ABlockDivisor: Integer);
begin
  AFullViewHeight := TGameDefState.SCREENHEIGHT - TVideoRoutines.V_PreserveY(AStatusBarHeight);
  ABlockBase := TVideoRoutines.V_PreserveY(AStatusBarY);
  ABlockDivisor := 10;
end;

procedure TEngineRendererRuleSteps.BlankBehindChaseCamera;
begin
  TRendererDraw.R_PlayerViewBlanc(TRendererData.aprox_black);
end;

end.
