{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of gl_render for the per-game OpenGL scene tests      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\OpenGl\Legacy\gl_render.pas in DelphiDoom.Tests.OpenGl.<Game> only: the light helpers the painters call, as lines of EventLog (floats as bits).
unit gl_render;

{$I Doom32.inc}

interface

uses
  d_delphi;

procedure gld_SetPalette(APalette: integer);
procedure gld_DrawBackgroundFrame;

/// <summary>A light that depends on the level only (the line shows the argument)</summary>
function gld_CalcLightLevel(ALightlevel: integer): float;
procedure gld_StaticLight(ALight: float);
procedure gld_StaticLightAlpha(ALight: float; AAlpha: float);

type
  /// <summary>The class of the real unit: its methods call the free routines of the shim</summary>
  TGlRenderRoutines = class sealed
  public
    // writable typed constants: initialized data, as the former variables
{$WRITEABLECONST ON}
    const
      extra_red: float = 0.0;
      extra_green: float = 0.0;
      extra_blue: float = 0.0;
      extra_alpha: float = 0.0;
{$WRITEABLECONST OFF}
    /// <summary>Calls the shim routine of the same name</summary>
    class procedure gld_SetPalette(APalette: integer); static;
    /// <summary>Calls the shim routine of the same name</summary>
    class procedure gld_DrawBackgroundFrame; static;
    /// <summary>Calls the shim routine of the same name</summary>
    class function gld_CalcLightLevel(ALightlevel: integer): float; static;
    /// <summary>Calls the shim routine of the same name</summary>
    class procedure gld_StaticLight(ALight: float); static;
    /// <summary>Calls the shim routine of the same name</summary>
    class procedure gld_StaticLightAlpha(ALight: float; AAlpha: float); static;
  end;

implementation

uses
  System.SysUtils;

function FloatBits(const AValue: Single): string;
begin
  Result := IntToHex(PCardinal(@AValue)^, 8);
end;

procedure gld_SetPalette(APalette: integer);
begin
  ShimEvent('gld_SetPalette ' + IntToStr(APalette));
end;

procedure gld_DrawBackgroundFrame;
begin
  ShimEvent('gld_DrawBackgroundFrame');
end;

function gld_CalcLightLevel(ALightlevel: integer): float;
begin
  ShimEvent('gld_CalcLightLevel ' + IntToStr(ALightlevel));
  Result := (ALightlevel and 255) / 255.0;
end;

procedure gld_StaticLight(ALight: float);
begin
  ShimEvent('gld_StaticLight ' + FloatBits(ALight));
end;

procedure gld_StaticLightAlpha(ALight: float; AAlpha: float);
begin
  ShimEvent('gld_StaticLightAlpha ' + FloatBits(ALight) + ' ' + FloatBits(AAlpha));
end;

class procedure TGlRenderRoutines.gld_SetPalette(APalette: integer);
begin
  gl_render.gld_SetPalette(APalette);
end;

class procedure TGlRenderRoutines.gld_DrawBackgroundFrame;
begin
  gl_render.gld_DrawBackgroundFrame;
end;

class function TGlRenderRoutines.gld_CalcLightLevel(ALightlevel: integer): float;
begin
  Result := gl_render.gld_CalcLightLevel(ALightlevel);
end;

class procedure TGlRenderRoutines.gld_StaticLight(ALight: float);
begin
  gl_render.gld_StaticLight(ALight);
end;

class procedure TGlRenderRoutines.gld_StaticLightAlpha(ALight: float; AAlpha: float);
begin
  gl_render.gld_StaticLightAlpha(ALight, AAlpha);
end;

end.
