{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the cvars the renderer reads when it starts }
{                                                                              }
{  R_Register and AssertCvarRange (renderer\tr_init.c) and the limits that     }
{  R_SetColorMappings (tr_image.c) writes back, for the cvars this program     }
{  gives to IdTech4\Q3Render. Based on the Quake III Arena GPL Source Code     }
{  (id Software). Copyright (C) 1999-2005 Id Software, Inc. This unit is       }
{  derived from the Quake III Arena source code and is therefore available     }
{  under the GNU General Public License, version 2 or (at your option) any     }
{  later version.                                                              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Renderer.Cvars;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Render.Texture.Types,
  DelphiDoom.Q3Render.Scene.Types;

type
  /// <summary>
  ///   r_picmip, r_overBrightBits, r_intensity and r_gamma as R_Register gets them at every R_Init (a latched value
  ///   is applied there: set r_picmip 0 changes nothing until vid_restart), cg_shadows (r_shadows) read at every
  ///   frame, and the card of this program: a window
  ///   that never touches the ramp of the screen, or without a screen the full screen of the goldens
  /// </summary>
  TQ3RendererCvars = class sealed
  strict private
    class procedure AssertRange(const ACVars: IQ3CVarSystem; const APrint: IQ3HostConsole; const AName: AnsiString;
      AMinimum, AMaximum: Single); static;
    class procedure Warn(const APrint: IQ3HostConsole; const AText: string); static;
    class function ShadowsOf(const ACVars: IQ3CVarSystem): TFunc<Integer>; static;
    class function FlaresOf(const ACVars: IQ3CVarSystem): TFunc<TQ3FlareSettings>; static;
  public
    /// <summary>R_Register: the cvars with their defaults and flags; a cvar the files already set keeps its value</summary>
    class procedure Register(const ACVars: IQ3CVarSystem); static;
    /// <summary>
    ///   R_Register and R_SetColorMappings: the cvars are got again (a latched value now applies), r_picmip is kept in
    ///   0..16, r_intensity and r_gamma are written back inside their limits, and the values are given to the renderer.
    ///   APrint may be nil (the warnings of AssertCvarRange are not written); AWindowed is a window that never touches
    ///   the ramp of the screen, otherwise the full screen of the goldens
    /// </summary>
    class function Read(const ACVars: IQ3CVarSystem; const APrint: IQ3HostConsole;
      AWindowed: Boolean): TQ3RenderStartup; static;
  end;

implementation

uses
  DelphiDoom.Console.Q3.Types, DelphiDoom.Console.Q3.CVar, DelphiDoom.Q3Render.Texture.ColorMappings;

const
  MAX_PICMIP = 16;
  // glConfig.colorBits of the pixel format the context asks for
  COLOR_BITS = 32;

resourcestring
  SNotIntegral = 'WARNING: cvar ''%s'' must be integral (%s)'#10;
  SBelowRange = 'WARNING: cvar ''%s'' out of range (%s < %s)'#10;
  SAboveRange = 'WARNING: cvar ''%s'' out of range (%s > %s)'#10;

function FloatText(AValue: Single): string;
begin
  // the %f of va: six decimals
  Result := FormatFloat('0.000000', AValue, TFormatSettings.Invariant);
end;

class procedure TQ3RendererCvars.Register(const ACVars: IQ3CVarSystem);
begin
  ACVars.Get('r_picmip', '1', Q3_CVAR_ARCHIVE or Q3_CVAR_LATCH);
  ACVars.Get('r_overBrightBits', '1', Q3_CVAR_ARCHIVE or Q3_CVAR_LATCH);
  ACVars.Get('r_intensity', '1', Q3_CVAR_LATCH);
  ACVars.Get('r_gamma', '1', Q3_CVAR_ARCHIVE);
  // r_shadows is the cvar of cgame: 0 none, 1 blobs (marks of cgame), 2 stencil, 3 projection
  ACVars.Get('cg_shadows', '1', 0);
  // the light flares
  ACVars.Get('r_flares', '0', Q3_CVAR_ARCHIVE);
  ACVars.Get('r_flareSize', '40', Q3_CVAR_CHEAT);
  ACVars.Get('r_flareFade', '7', Q3_CVAR_CHEAT);
end;

class function TQ3RendererCvars.FlaresOf(const ACVars: IQ3CVarSystem): TFunc<TQ3FlareSettings>;
var
  LCVars: IQ3CVarSystem;
begin
  LCVars := ACVars;
  Result :=
    function: TQ3FlareSettings
    begin
      Result.Enabled := LCVars.VariableIntegerValue('r_flares') <> 0;
      Result.Size := LCVars.VariableValue('r_flareSize');
      Result.Fade := LCVars.VariableValue('r_flareFade');
    end;
end;

class function TQ3RendererCvars.ShadowsOf(const ACVars: IQ3CVarSystem): TFunc<Integer>;
var
  LCVars: IQ3CVarSystem;
begin
  LCVars := ACVars;
  Result :=
    function: Integer
    begin
      Result := LCVars.VariableIntegerValue('cg_shadows');
    end;
end;

class procedure TQ3RendererCvars.Warn(const APrint: IQ3HostConsole; const AText: string);
begin
  if Assigned(APrint) then
    APrint.Print(AnsiString(AText));
end;

class procedure TQ3RendererCvars.AssertRange(const ACVars: IQ3CVarSystem; const APrint: IQ3HostConsole;
  const AName: AnsiString; AMinimum, AMaximum: Single);
var
  LVar: TQ3CVar;
begin
  LVar := ACVars.Find(AName);
  // shouldBeIntegral: (int)cv->value against cv->integer, the atoi of the text
  if Trunc(LVar.Value) <> LVar.IntegerValue then
  begin
    Warn(APrint, Format(SNotIntegral, [string(AName), FloatText(LVar.Value)]));
    ACVars.Set2(AName, AnsiString(IntToStr(LVar.IntegerValue)), True);
  end;
  if LVar.Value < AMinimum then
  begin
    Warn(APrint, Format(SBelowRange, [string(AName), FloatText(LVar.Value), FloatText(AMinimum)]));
    ACVars.Set2(AName, AnsiString(FloatText(AMinimum)), True);
  end
  else if LVar.Value > AMaximum then
  begin
    Warn(APrint, Format(SAboveRange, [string(AName), FloatText(LVar.Value), FloatText(AMaximum)]));
    ACVars.Set2(AName, AnsiString(FloatText(AMaximum)), True);
  end;
end;

class function TQ3RendererCvars.Read(const ACVars: IQ3CVarSystem; const APrint: IQ3HostConsole;
  AWindowed: Boolean): TQ3RenderStartup;
var
  LMappings: TQ3ColorMappingsResult;
begin
  if not Assigned(ACVars) then
    raise EArgumentNilException.Create('ACVars');
  Register(ACVars);
  // the size of the picture stays unsaid: the video gives it
  Result := Default(TQ3RenderStartup);
  AssertRange(ACVars, APrint, 'r_picmip', 0, MAX_PICMIP);
  if AWindowed then
    Result.ColorMappings := TQ3ColorMappingsInput.Windowed(ACVars.VariableValue('r_gamma'),
      ACVars.VariableValue('r_intensity'))
  else
  begin
    Result.ColorMappings := TQ3ColorMappingsInput.Defaults;
    Result.ColorMappings.Gamma := ACVars.VariableValue('r_gamma');
    Result.ColorMappings.Intensity := ACVars.VariableValue('r_intensity');
  end;
  Result.ColorMappings.OverBrightBits := ACVars.VariableIntegerValue('r_overBrightBits');
  Result.ColorMappings.ColorBits := COLOR_BITS;
  // R_SetColorMappings: the limits go back into the cvars (Cvar_Set, forced)
  LMappings := TQ3ColorMappings.Compute(Result.ColorMappings);
  if LMappings.IntensityReset then
    ACVars.Set2('r_intensity', '1', True);
  if LMappings.GammaText <> '' then
    ACVars.Set2('r_gamma', LMappings.GammaText, True);
  Result.ColorMappings.Gamma := ACVars.VariableValue('r_gamma');
  Result.ColorMappings.Intensity := ACVars.VariableValue('r_intensity');
  Result.PicMip := ACVars.VariableIntegerValue('r_picmip');
  // read at every frame, as the C reads r_shadows where it needs it
  Result.ShadowsOf := ShadowsOf(ACVars);
  Result.FlaresOf := FlaresOf(ACVars);
end;

end.
