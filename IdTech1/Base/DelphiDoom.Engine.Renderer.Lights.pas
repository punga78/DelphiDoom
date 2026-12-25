{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the light boost tables with the software renderer      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Lights;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.Lights.Intf;

type
  /// <summary>
  ///   IEngineRendererLights of the software renderer: the text of the branches without OPENGL of
  ///   R_InitLightBoost (r_lights.pas) and R_InitHiRes (r_hires.pas)
  /// </summary>
  TEngineRendererLights = class(TInterfacedObject, IEngineRendererLights)
  public
    /// <summary>TRendererLights.lightboostfactor, the option of the .ini and of the console</summary>
    function LightBoostFactor: Cardinal;
    /// <summary>TRendererSoftLights.R_InitLightTexture</summary>
    procedure InitLightTexture;
  end;

implementation

uses
  r_lights,
  r_softlights;

{ TEngineRendererLights }

function TEngineRendererLights.LightBoostFactor: Cardinal;
begin
  Result := TRendererLights.lightboostfactor;
end;

procedure TEngineRendererLights.InitLightTexture;
begin
  TRendererSoftLights.R_InitLightTexture;
end;

end.
