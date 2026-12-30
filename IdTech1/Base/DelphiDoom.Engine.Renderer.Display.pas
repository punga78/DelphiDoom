{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - D_Display and the software renderer                    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Display;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.Display.Intf;

type
  /// <summary>
  ///   IEngineRendererDisplay of the software renderer: the text of the branches without OPENGL
  ///   of D_Display and D_FinishUpdate of the four d_main.pas. It has the last value of
  ///   usemultithread (oldusemultithread, before a variable of each d_main)
  /// </summary>
  TEngineRendererDisplay = class(TInterfacedObject, IEngineRendererDisplay)
  strict private
    FOldUseMultiThread: Boolean;
  public
    /// <summary>Nothing: the software renderer has no work before the frame</summary>
    procedure StartFrame;
    /// <summary>False: the view goes on the screen after the status bar</summary>
    function DrawsViewFirst: Boolean;
    /// <summary>False: D_Display makes the wipe</summary>
    function WipesInUpdate: Boolean;
    /// <summary>TVideoOutputRoutines.I_FinishUpdate</summary>
    procedure FinishUpdate;
    /// <summary>TRendererMain.R_SetRenderingFunctions when usemultithread has changed</summary>
    procedure BeforeFrame;
    /// <summary>Nothing</summary>
    procedure HideDiskBusy;
  end;

implementation

uses
  i_system,
  i_video,
  r_main;

{ TEngineRendererDisplay }

procedure TEngineRendererDisplay.StartFrame;
begin
  // nothing
end;

function TEngineRendererDisplay.DrawsViewFirst: Boolean;
begin
  Result := False;
end;

function TEngineRendererDisplay.WipesInUpdate: Boolean;
begin
  Result := False;
end;

procedure TEngineRendererDisplay.FinishUpdate;
begin
  TVideoOutputRoutines.I_FinishUpdate; // page flip or blit buffer
end;

procedure TEngineRendererDisplay.BeforeFrame;
begin
  if FOldUseMultiThread <> TSystemRoutines.usemultithread then
  begin
    TRendererMain.R_SetRenderingFunctions;
    FOldUseMultiThread := TSystemRoutines.usemultithread;
  end;
end;

procedure TEngineRendererDisplay.HideDiskBusy;
begin
  // nothing: the software renderer draws the patch over the frame, there is nothing to hide
end;

end.
