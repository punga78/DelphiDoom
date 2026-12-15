{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the video of the OpenGL build                          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlDisplayOutput;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Engine.Video.DisplayOutput.Intf;

type
  /// <summary>
  ///   IEngineDisplayOutput over gl_main.pas
  /// </summary>
  TEngineGlDisplayOutput = class(TInterfacedObject, IEngineDisplayOutput)
  public
    /// <summary>I_SetPalette of the OpenGL window</summary>
    procedure SetPalette(const APalette: PByteArray);
    /// <summary>I_ReadScreen32: glReadPixels of the OpenGL window</summary>
    procedure ReadScreen32(const ADestination: Pointer);
    /// <summary>True: glReadPixels starts from the bottom row</summary>
    function IsScreenBottomUp: Boolean;
    /// <summary>I_ShutDownGraphics of the OpenGL window</summary>
    procedure ShutDownGraphics;
  end;

implementation

uses
  gl_main;

{ TEngineGlDisplayOutput }

procedure TEngineGlDisplayOutput.SetPalette(const APalette: PByteArray);
begin
  TGlMainRoutines.I_SetPalette(APalette);
end;

procedure TEngineGlDisplayOutput.ReadScreen32(const ADestination: Pointer);
begin
  TGlMainRoutines.I_ReadScreen32(ADestination);
end;

function TEngineGlDisplayOutput.IsScreenBottomUp: Boolean;
begin
  Result := True;
end;

procedure TEngineGlDisplayOutput.ShutDownGraphics;
begin
  TGlMainRoutines.I_ShutDownGraphics;
end;

end.
