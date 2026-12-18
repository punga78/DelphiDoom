{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the renderer as a service that restarts     }
{                                                                              }
{  CL_ShutdownRef and CL_InitRef (cl_main.c) as far as this program goes.      }
{  Based on the Quake III Arena GPL Source Code (id Software). Copyright (C)   }
{  1999-2005 Id Software, Inc. This unit is derived from the Quake III Arena   }
{  source code and is therefore available under the GNU General Public         }
{  License, version 2 or (at your option) any later version.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Restart.Renderer;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Render.Intf, DelphiDoom.Quake3.Restart.Intf;

type
  /// <summary>
  ///   The renderer of the client stops and starts on the same object: re.Shutdown drops the open frame and deletes
  ///   the textures, R_Init reads r_gamma, r_intensity, r_picmip and r_overBrightBits again and makes the tables of
  ///   shaders, images, models and skins again (IQ3RenderRestart of IdTech4\Q3Render); the world comes back when
  ///   cgame loads it. Difference from the C: the window and the context stay (r_mode and r_fullscreen do not change)
  /// </summary>
  TQ3RendererRestart = class(TInterfacedObject, IQ3Restartable)
  strict private
    FFrames: IQ3RenderFrames;
    FRestart: IQ3RenderRestart;
  public
    /// <summary>AFrames and ARestart may be nil (a renderer without frames, or whose tables stay)</summary>
    constructor Create(const AFrames: IQ3RenderFrames; const ARestart: IQ3RenderRestart);
    /// <summary>CL_ShutdownRef: an open frame is dropped, then RE_Shutdown</summary>
    procedure Shutdown;
    /// <summary>CL_InitRef and CL_InitRenderer: R_Init</summary>
    procedure Startup;
  end;

implementation

constructor TQ3RendererRestart.Create(const AFrames: IQ3RenderFrames; const ARestart: IQ3RenderRestart);
begin
  inherited Create;
  FFrames := AFrames;
  FRestart := ARestart;
end;

procedure TQ3RendererRestart.Shutdown;
begin
  if Assigned(FFrames) then
    FFrames.AbortFrame;
  if Assigned(FRestart) then
    FRestart.Shutdown;
end;

procedure TQ3RendererRestart.Startup;
begin
  if Assigned(FRestart) then
    FRestart.Startup;
end;

end.
