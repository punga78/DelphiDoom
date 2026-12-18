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
  ///   The renderer of the client stops on the same object: a frame left open is dropped. Difference from the C:
  ///   re.Shutdown frees the tables of shaders, images and models and R_Init makes them again; here the tables and
  ///   the context stay (the handles of the shaders keep their numbers) and what changes is made again by cgame,
  ///   which loads its world and with it the textures and the lightmaps (TQ3Backend.SetWorld)
  /// </summary>
  TQ3RendererRestart = class(TInterfacedObject, IQ3Restartable)
  strict private
    FFrames: IQ3RenderFrames;
  public
    /// <summary>AFrames may be nil (a renderer without frames)</summary>
    constructor Create(const AFrames: IQ3RenderFrames);
    /// <summary>CL_ShutdownRef: an open frame is dropped</summary>
    procedure Shutdown;
    /// <summary>CL_InitRef and CL_InitRenderer: nothing to make again (see the class)</summary>
    procedure Startup;
  end;

implementation

constructor TQ3RendererRestart.Create(const AFrames: IQ3RenderFrames);
begin
  inherited Create;
  FFrames := AFrames;
end;

procedure TQ3RendererRestart.Shutdown;
begin
  if Assigned(FFrames) then
    FFrames.AbortFrame;
end;

procedure TQ3RendererRestart.Startup;
begin
  // the tables stay: see the summary of the class
end;

end.
