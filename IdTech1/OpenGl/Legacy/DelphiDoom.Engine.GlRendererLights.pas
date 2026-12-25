{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the light boost tables with the OpenGL renderer        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererLights;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.Lights.Intf;

type
  /// <summary>
  ///   IEngineRendererLights of the OpenGL renderer: the text of the branches with OPENGL of
  ///   R_InitLightBoost (r_lights.pas) and R_InitHiRes (r_hires.pas)
  /// </summary>
  TEngineGlRendererLights = class(TInterfacedObject, IEngineRendererLights)
  public
    /// <summary>
    ///   GL_LIGHTBOOSTFACTOR of gl_lights: the option lightboostfactor does not change the table in
    ///   OpenGL
    /// </summary>
    function LightBoostFactor: Cardinal;
    /// <summary>Nothing: gl_lights builds its light texture when it loads the textures</summary>
    procedure InitLightTexture;
  end;

implementation

uses
  gl_lights;

{ TEngineGlRendererLights }

function TEngineGlRendererLights.LightBoostFactor: Cardinal;
begin
  Result := GL_LIGHTBOOSTFACTOR;
end;

procedure TEngineGlRendererLights.InitLightTexture;
begin
  // nothing: the branch with OPENGL of R_InitHiRes had no light texture
end;

end.
