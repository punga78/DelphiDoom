//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_lights;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Engine.Renderer.Lights.Intf;

const
  LIGHTBOOSTSIZE = 256;

type
  lpost_t = record // stile-ok: S06 nome storico
    topdelta: integer;
    length: integer;   // length data bytes follows
  end;

const
  LFACTORMIN = 16;
  LFACTORMAX = 1024;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererLights = class sealed // stile-ok: S05 record storici della unit
  public
    // issue #277: the former unit variables, the initialized one as a writable typed constant ({$J+} of Doom32.inc)
    const
      lightboostfactor: Cardinal = 128;
    class var
      uselightboost: boolean;
      uselightboostgodmode: boolean;
  public
    /// <summary>Allocates the light boost tables</summary>
    class procedure R_InitLightBoost; static;
    /// <summary>Frees the light boost tables</summary>
    class procedure R_ShutDownLightBoost; static;
    /// <summary>Console command of the light boost factor</summary>
    class procedure R_CmdLightBoostFactor(const AParm1: string = ''); static;
    /// <summary>
    ///   Receives what the light boost tables ask the renderer of the program (issue #252, slice 3):
    ///   given by the composition root, before the renderer starts
    /// </summary>
    class procedure R_ConfigureRendererLights(const ARendererLights: IEngineRendererLights); static;
    /// <summary>
    ///   What the light boost tables ask the renderer of the program (R_ConfigureRendererLights);
    ///   I_Error if ComposeEngine did not give it
    /// </summary>
    class function R_RendererLights: IEngineRendererLights; static;
  end;

type
  /// <summary>Global state of the unit (issue #266, wave 8)</summary>
  TRendererLightsState = class sealed
  public
    class var
      lighboostlookup: array[0..LIGHTBOOSTSIZE - 1] of lpost_t;
      lightboost: PLongWordArray;
      // given by the composition root (R_ConfigureRendererLights)
      renderer_lights: IEngineRendererLights;
  end;

implementation

uses
  i_system;

//==============================================================================
//
// R_ConfigureRendererLights
//
//==============================================================================
class procedure TRendererLights.R_ConfigureRendererLights(const ARendererLights: IEngineRendererLights);
begin
  TRendererLightsState.renderer_lights := ARendererLights;
end;

//==============================================================================
//
// R_RendererLights
//
//==============================================================================
class function TRendererLights.R_RendererLights: IEngineRendererLights;
begin
  if not Assigned(TRendererLightsState.renderer_lights) then
    I_Error('R_RendererLights(): the lights of the renderer are not configured (ComposeEngine was not called)');
  Result := TRendererLightsState.renderer_lights;
end;

//==============================================================================
//
// R_InitLightBoost
//
//==============================================================================
class procedure TRendererLights.R_InitLightBoost;
var
  LI, LJ: integer;
  LDist: double;
  LC: Cardinal;
  LFactor: Cardinal;
begin
  // the option lightboostfactor in software, GL_LIGHTBOOSTFACTOR in OpenGL: asked once, not per entry
  LFactor := R_RendererLights.LightBoostFactor;
  if not Assigned(TRendererLightsState.lightboost) then
    TRendererLightsState.lightboost := PLongWordArray(TDelphiRoutines.malloc(LIGHTBOOSTSIZE * LIGHTBOOSTSIZE * SizeOf(Cardinal)));
  for LI := 0 to LIGHTBOOSTSIZE - 1 do
  begin
    TRendererLightsState.lighboostlookup[LI].topdelta := MAXINT;
    TRendererLightsState.lighboostlookup[LI].length := 0;
    for LJ := 0 to LIGHTBOOSTSIZE - 1 do
    begin
      LDist := sqrt(sqr(LI - (LIGHTBOOSTSIZE shr 1)) + sqr(LJ - (LIGHTBOOSTSIZE shr 1)));
      if LDist <= (LIGHTBOOSTSIZE shr 1) then
      begin
        inc(TRendererLightsState.lighboostlookup[LI].length);
        LC := round(LDist * 2);
        if LC > 255 then
          LC := 0
        else
          LC := 255 - LC;
        TRendererLightsState.lightboost[LI * LIGHTBOOSTSIZE + LJ] := $10000 + LC * LFactor;
        if LJ < TRendererLightsState.lighboostlookup[LI].topdelta then
          TRendererLightsState.lighboostlookup[LI].topdelta := LJ;
      end
      else
        TRendererLightsState.lightboost[LI * LIGHTBOOSTSIZE + LJ] := $10000;
    end;
  end;
end;

//==============================================================================
//
// R_ShutDownLightBoost
//
//==============================================================================
class procedure TRendererLights.R_ShutDownLightBoost;
begin
  if Assigned(TRendererLightsState.lightboost) then
    TDelphiRoutines.memfree(pointer(TRendererLightsState.lightboost), LIGHTBOOSTSIZE * LIGHTBOOSTSIZE * SizeOf(Cardinal));
end;

//==============================================================================
//
// R_CmdLightBoostFactor
//
//==============================================================================
class procedure TRendererLights.R_CmdLightBoostFactor(const AParm1: string = '');
var
  LNewfactor: Cardinal;
begin
  if AParm1 = '' then
  begin
    TConsolePrinter.Printf('Current setting: lightboostfactor = %d'#13#10, [TRendererLights.lightboostfactor]);
    exit;
  end;

  LNewfactor := TDelphiRoutines.atoi(AParm1, TRendererLights.lightboostfactor);
  if LNewfactor <> TRendererLights.lightboostfactor then
  begin
    if (LNewfactor >= LFACTORMIN) and (LNewfactor <= LFACTORMAX) then
    begin
      TRendererLights.lightboostfactor := LNewfactor;
      R_InitLightBoost;
    end
    else
    begin
      TConsolePrinter.Printf('Please specify a value in range [%d..%d]'#13#10, [LFACTORMIN, LFACTORMAX]);
      exit;
    end;
  end;

  R_CmdLightBoostFactor;
end;

end.
