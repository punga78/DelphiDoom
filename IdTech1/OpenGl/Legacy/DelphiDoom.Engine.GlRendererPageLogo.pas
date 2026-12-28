{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the pages of the demos in the OpenGL renderer          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererPageLogo;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.PageLogo.Intf;

type
  /// <summary>
  ///   IEngineRendererPageLogo of the OpenGL renderer: it has no FULLHD logo (D_PageDrawer had no
  ///   branch with OPENGL)
  /// </summary>
  TEngineGlRendererPageLogo = class(TInterfacedObject, IEngineRendererPageLogo)
  public
    /// <summary>Nothing</summary>
    procedure DrawOverPage(const ADemoSequence: Integer);
  end;

implementation

{ TEngineGlRendererPageLogo }

procedure TEngineGlRendererPageLogo.DrawOverPage(const ADemoSequence: Integer);
begin
  // nothing
end;

end.
