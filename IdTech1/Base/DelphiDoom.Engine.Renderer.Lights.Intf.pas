{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the light boost tables as r_lights asks the renderer   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Lights.Intf;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   The part of the light boost tables (r_lights, R_InitHiRes of r_hires) that depends on the
  ///   renderer of the program (issue #252, slice 3): the factor of the table and the light texture
  ///   built on it. Cold: when the renderer starts and when the console command lightboostfactor
  ///   changes the factor
  /// </summary>
  IEngineRendererLights = interface
    ['{6A2E9D47-3C1B-4F85-9E06-B7D4C8A15F23}']
    /// <summary>
    ///   The factor of the light boost table (R_InitLightBoost): the option lightboostfactor in
    ///   software, read at each call (the console command changes it); the fixed factor of the light
    ///   texture in OpenGL
    /// </summary>
    function LightBoostFactor: Cardinal;
    /// <summary>
    ///   Builds the light texture of this renderer on the light boost table, after R_InitLightBoost
    ///   (R_InitHiRes): the one of the dynamic lights in software; nothing in OpenGL, that builds its
    ///   own when it loads the textures
    /// </summary>
    procedure InitLightTexture;
  end;

implementation

end.
