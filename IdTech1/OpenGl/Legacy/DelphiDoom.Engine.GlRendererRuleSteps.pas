{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the renderer rules with the OpenGL renderer            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererRuleSteps;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.RuleSteps.Intf;

type
  /// <summary>
  ///   IEngineRendererRuleSteps of the OpenGL renderer: the text of the branches with OPENGL of
  ///   ViewHeights in the renderer rules of the games. The heights are scaled from 200 rows to
  ///   SCREENHEIGHT, one step per row
  /// </summary>
  TEngineGlRendererRuleSteps = class(TInterfacedObject, IEngineRendererRuleSteps)
  public
    /// <summary>AStatusBarY scaled to SCREENHEIGHT, its tenth and 1</summary>
    procedure ViewHeights(const AStatusBarY: Integer; out AFullViewHeight, ABlockBase, ABlockDivisor: Integer);
    /// <summary>As ViewHeights: AStatusBarHeight is not used</summary>
    procedure ViewHeightsAboveStatusBar(const AStatusBarY, AStatusBarHeight: Integer;
      out AFullViewHeight, ABlockBase, ABlockDivisor: Integer);
    /// <summary>Nothing: the branch with OPENGL of R_AdjustChaseCamera did not blank the view</summary>
    procedure BlankBehindChaseCamera;
  end;

implementation

uses
  doomdef;

{ TEngineGlRendererRuleSteps }

procedure TEngineGlRendererRuleSteps.ViewHeights(const AStatusBarY: Integer;
  out AFullViewHeight, ABlockBase, ABlockDivisor: Integer);
begin
  AFullViewHeight := trunc(AStatusBarY * TGameDefState.SCREENHEIGHT / 200);
  ABlockBase := trunc(AStatusBarY * TGameDefState.SCREENHEIGHT / 2000);
  ABlockDivisor := 1;
end;

procedure TEngineGlRendererRuleSteps.ViewHeightsAboveStatusBar(const AStatusBarY, AStatusBarHeight: Integer;
  out AFullViewHeight, ABlockBase, ABlockDivisor: Integer);
begin
  ViewHeights(AStatusBarY, AFullViewHeight, ABlockBase, ABlockDivisor);
end;

procedure TEngineGlRendererRuleSteps.BlankBehindChaseCamera;
begin
  // nothing: R_AdjustChaseCamera did not call R_PlayerViewBlanc in OpenGL
end;

end.
