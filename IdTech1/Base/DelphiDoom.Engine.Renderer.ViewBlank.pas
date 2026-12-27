{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the blanking of the view with the software renderer    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.ViewBlank;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.ViewBlank.Intf;

type
  /// <summary>
  ///   IEngineRendererViewBlank of the software renderer: the text of the branches without OPENGL of
  ///   D_RenderPlayerView, D_CmdHOM and D_DoomMain of the four d_main.pas
  /// </summary>
  TEngineRendererViewBlank = class(TInterfacedObject, IEngineRendererViewBlank)
  strict private
    // a class field: the console command is a procedure with no instance (C_AddCmd)
    class var FHom: Boolean;
  strict private
    FBlankBeforeRender: Boolean;
    class procedure ToggleHom; static;
  public
    /// <summary>TArgvRoutines.M_CheckParm of -blancbeforerender</summary>
    procedure ReadParameters;
    /// <summary>TConsoleCommandRoutines.C_AddCmd of tnthom, hom</summary>
    procedure AddCommands;
    /// <summary>TRendererDraw.R_PlayerViewBlanc</summary>
    procedure BeforePlayerView;
  end;

implementation

uses
  DelphiDoom.Text.ConsolePrinter,
  c_cmds,
  i_system,
  m_argv,
  r_data,
  r_draw;

{ TEngineRendererViewBlank }

class procedure TEngineRendererViewBlank.ToggleHom;
begin
  FHom := not FHom;
  if FHom then
    TConsolePrinter.Printf('HOM detection enabled'#13#10)
  else
    TConsolePrinter.Printf('HOM detection disabled'#13#10);
end;

procedure TEngineRendererViewBlank.ReadParameters;
begin
  FBlankBeforeRender := TArgvRoutines.M_CheckParm('-blancbeforerender') <> 0;
end;

procedure TEngineRendererViewBlank.AddCommands;
begin
  TConsoleCommandRoutines.C_AddCmd('tnthom, hom', @TEngineRendererViewBlank.ToggleHom);
end;

procedure TEngineRendererViewBlank.BeforePlayerView;
var
  LTime: Extended;
begin
  if FHom then
  begin
    LTime := TSystemRoutines.I_GetSysTime;
    if Round(LTime) = Trunc(LTime) then
      TRendererDraw.R_PlayerViewBlanc(TRendererData.aprox_black)
    else
      TRendererDraw.R_PlayerViewBlanc(TRendererData.aprox_red);
  end
  else if FBlankBeforeRender then
    TRendererDraw.R_PlayerViewBlanc(TRendererData.aprox_black);
end;

end.
