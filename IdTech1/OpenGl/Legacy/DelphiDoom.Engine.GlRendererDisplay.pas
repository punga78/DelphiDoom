{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - D_Display and the OpenGL renderer                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererDisplay;

{$I Doom32.inc}

interface

uses
  SysUtils,
  DelphiDoom.Engine.Renderer.Display.Intf;

type
  /// <summary>
  ///   IEngineRendererDisplay of the OpenGL renderer: the text of the branches with OPENGL of
  ///   D_Display and D_FinishUpdate of the four d_main.pas
  /// </summary>
  TEngineGlRendererDisplay = class(TInterfacedObject, IEngineRendererDisplay)
  strict private
    FHideDiskBusy: TProc;
  public
    /// <summary>
    ///   AHideDiskBusy clears the height of the disk icon (diskbusy_height of r_draw, Doom and
    ///   Strife only); nil for the games that have none
    /// </summary>
    constructor Create(const AHideDiskBusy: TProc);
    /// <summary>TGlMainRoutines.I_FinishUpdate</summary>
    procedure FinishUpdate;
    /// <summary>Nothing: OpenGL has no drawing routines of the software renderer</summary>
    procedure BeforeFrame;
    /// <summary>The procedure given to the constructor (diskbusy_height to 0)</summary>
    procedure HideDiskBusy;
  end;

implementation

uses
  gl_main;

{ TEngineGlRendererDisplay }

constructor TEngineGlRendererDisplay.Create(const AHideDiskBusy: TProc);
begin
  inherited Create;
  FHideDiskBusy := AHideDiskBusy;
end;

procedure TEngineGlRendererDisplay.FinishUpdate;
begin
  TGlMainRoutines.I_FinishUpdate; // page flip or blit buffer
end;

procedure TEngineGlRendererDisplay.BeforeFrame;
begin
  // nothing
end;

procedure TEngineGlRendererDisplay.HideDiskBusy;
begin
  if Assigned(FHideDiskBusy) then
    FHideDiskBusy;
end;

end.
