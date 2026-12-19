{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the start of the game with the software renderer       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Startup;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Scanner.Preprocessor.Intf,
  DelphiDoom.Scanner.ScriptGameDefines.Intf,
  DelphiDoom.Engine.Renderer.Startup.Intf;

type
  /// <summary>
  ///   IEngineRendererStartup of the software renderer: the text of the branches without OPENGL
  ///   of the four d_main.pas
  /// </summary>
  TEngineRendererStartup = class(TInterfacedObject, IEngineRendererStartup)
  public
    /// <summary>soft_fullscreen: FULLSCREEN_SHARED with -fullscreen, FULLSCREEN_OFF with -nofullscreen or -windowed</summary>
    procedure ReadFullScreenParameters;
    /// <summary>usefake3d: -fake3d and -nofake3d</summary>
    procedure ReadRendererParameters;
    /// <summary>The window has the size of the screen (WINDOWWIDTH, WINDOWHEIGHT)</summary>
    procedure ApplyScreenSize(const AWidth, AHeight: Integer);
    /// <summary>No define: the scripts see OPENGL only in OpenGL</summary>
    procedure AddScriptDefines(const ADefines: IScriptGameDefines);
    /// <summary>Empty: the software renderer does not read the GL nodes of the files added at startup</summary>
    function GlNodesFile(const AWadFile: string): string;
    /// <summary>I_InitGraphics of i_video.pas</summary>
    procedure InitGraphics;
  end;

implementation

uses
  doomdef,
  m_argv,
  i_video,
  r_fake3d,
  DelphiDoom.Video.Types;

{ TEngineRendererStartup }

procedure TEngineRendererStartup.ReadFullScreenParameters;
var
  LParameter: Integer;
begin
  LParameter := TArgvRoutines.M_CheckParm('-fullscreen');
  if (LParameter <> 0) and (LParameter <= TArgvRoutines.myargc - 1) then
    TGameDefState.soft_fullscreen := FULLSCREEN_SHARED;

  LParameter := TArgvRoutines.M_CheckParm('-nofullscreen');
  if LParameter = 0 then
    LParameter := TArgvRoutines.M_CheckParm('-windowed');
  if (LParameter <> 0) and (LParameter <= TArgvRoutines.myargc - 1) then
    TGameDefState.soft_fullscreen := FULLSCREEN_OFF;
end;

procedure TEngineRendererStartup.ReadRendererParameters;
var
  LParameter: Integer;
begin
  LParameter := TArgvRoutines.M_CheckParm('-fake3d');
  if (LParameter <> 0) and (LParameter <= TArgvRoutines.myargc - 1) then
    TRendererFake3D.usefake3d := True;

  LParameter := TArgvRoutines.M_CheckParm('-nofake3d');
  if (LParameter <> 0) and (LParameter <= TArgvRoutines.myargc - 1) then
    TRendererFake3D.usefake3d := False;
end;

procedure TEngineRendererStartup.ApplyScreenSize(const AWidth, AHeight: Integer);
begin
  TGameDefState.WINDOWWIDTH := AWidth;
  TGameDefState.WINDOWHEIGHT := AHeight;
end;

procedure TEngineRendererStartup.AddScriptDefines(const ADefines: IScriptGameDefines);
begin
  // nothing: the software renderer has no define of its own
end;

function TEngineRendererStartup.GlNodesFile(const AWadFile: string): string;
begin
  Result := '';
end;

procedure TEngineRendererStartup.InitGraphics;
begin
  TVideoOutputRoutines.I_InitGraphics;
end;

end.
