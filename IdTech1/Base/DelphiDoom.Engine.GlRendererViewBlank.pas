{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the blanking of the view with the OpenGL renderer      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererViewBlank;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.ViewBlank.Intf;

type
  /// <summary>
  ///   IEngineRendererViewBlank of the OpenGL renderer: it has no HOM detection, no
  ///   -blancbeforerender and no command for them
  /// </summary>
  TEngineGlRendererViewBlank = class(TInterfacedObject, IEngineRendererViewBlank)
  public
    /// <summary>Nothing</summary>
    procedure ReadParameters;
    /// <summary>Nothing</summary>
    procedure AddCommands;
    /// <summary>Nothing</summary>
    procedure BeforePlayerView;
  end;

implementation

{ TEngineGlRendererViewBlank }

procedure TEngineGlRendererViewBlank.ReadParameters;
begin
  // nothing: the branches without OPENGL of d_main.pas had no counterpart
end;

procedure TEngineGlRendererViewBlank.AddCommands;
begin
  // nothing
end;

procedure TEngineGlRendererViewBlank.BeforePlayerView;
begin
  // nothing
end;

end.
