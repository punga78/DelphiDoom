{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the deferred video notifications do               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Video.DisplayModeApplier;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Video.Intf;

type
  /// <summary>
  ///   The deferred notifications of the software versions: V_SetDisplayMode
  ///   (the OpenGL versions use TEngineGlDisplayModeApplier)
  /// </summary>
  TEngineDisplayModeApplier = class(TInterfacedObject, IDisplayModeApplier)
  public
    /// <summary>Changes the display mode of the screen to this size</summary>
    procedure ApplyDisplayMode(AWidth, AHeight: Integer);
    /// <summary>Does nothing: there is no OpenGL window to tell</summary>
    procedure ApplyGLDisplayMode;
  end;

implementation

uses
  v_displaymode;

{ TEngineDisplayModeApplier }

procedure TEngineDisplayModeApplier.ApplyDisplayMode(AWidth, AHeight: Integer);
begin
  TDisplayModeRoutines.V_SetDisplayMode(AWidth, AHeight);
end;

procedure TEngineDisplayModeApplier.ApplyGLDisplayMode;
begin
  // no OpenGL window in the software versions
end;

end.
