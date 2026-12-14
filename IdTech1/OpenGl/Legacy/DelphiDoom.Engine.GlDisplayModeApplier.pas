{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the deferred video notifications of the OpenGL build   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlDisplayModeApplier;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Video.Intf;

type
  /// <summary>
  ///   The deferred notifications of the OpenGL versions: GL_SetDisplayMode and GL_NotifyDisplayMode
  /// </summary>
  TEngineGlDisplayModeApplier = class(TInterfacedObject, IDisplayModeApplier)
  public
    /// <summary>Changes the display mode of the OpenGL window to this size</summary>
    procedure ApplyDisplayMode(AWidth, AHeight: Integer);
    /// <summary>Applies the full screen setting again to the OpenGL window</summary>
    procedure ApplyGLDisplayMode;
  end;

implementation

uses
  gl_main;

{ TEngineGlDisplayModeApplier }

procedure TEngineGlDisplayModeApplier.ApplyDisplayMode(AWidth, AHeight: Integer);
begin
  TGlMainRoutines.GL_SetDisplayMode(AWidth, AHeight);
end;

procedure TEngineGlDisplayModeApplier.ApplyGLDisplayMode;
begin
  TGlMainRoutines.GL_NotifyDisplayMode;
end;

end.
