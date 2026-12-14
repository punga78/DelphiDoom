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
  d_delphi;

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

var
  lightboostfactor: LongWord = 128;
  uselightboost: boolean;
  uselightboostgodmode: boolean;

//==============================================================================
//
// R_ShutDownLightBoost
//
//==============================================================================
procedure R_ShutDownLightBoost;

//==============================================================================
//
// R_CmdLightBoostFactor
//
//==============================================================================
procedure R_CmdLightBoostFactor(const AParm1: string = '');

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererLights = class sealed // stile-ok: S05 record storici della unit
  public
    /// <summary>Allocates the light boost tables</summary>
    class procedure R_InitLightBoost; static;
    /// <summary>Frees the light boost tables</summary>
    class procedure R_ShutDownLightBoost; static;
    /// <summary>Console command of the light boost factor</summary>
    class procedure R_CmdLightBoostFactor(const AParm1: string = ''); static;
  end;

type
  /// <summary>Global state of the unit (issue #266, wave 8)</summary>
  TRendererLightsState = class sealed
  public
    class var
      lighboostlookup: array[0..LIGHTBOOSTSIZE - 1] of lpost_t;
      lightboost: PLongWordArray;
  end;

implementation

{$IFDEF OPENGL}
uses
  gl_lights;
{$ENDIF}

procedure R_ShutDownLightBoost;
begin
  TRendererLights.R_ShutDownLightBoost;
end;

procedure R_CmdLightBoostFactor(const AParm1: string);
begin
  TRendererLights.R_CmdLightBoostFactor(AParm1);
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
  LC: LongWord;
begin
  if not Assigned(TRendererLightsState.lightboost) then
    TRendererLightsState.lightboost := PLongWordArray(malloc(LIGHTBOOSTSIZE * LIGHTBOOSTSIZE * SizeOf(LongWord)));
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
        TRendererLightsState.lightboost[LI * LIGHTBOOSTSIZE + LJ] := $10000 + LC *
{$IFDEF OPENGL}GL_LIGHTBOOSTFACTOR
{$ELSE}lightboostfactor
{$ENDIF};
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
    memfree(pointer(TRendererLightsState.lightboost), LIGHTBOOSTSIZE * LIGHTBOOSTSIZE * SizeOf(LongWord));
end;

//==============================================================================
//
// R_CmdLightBoostFactor
//
//==============================================================================
class procedure TRendererLights.R_CmdLightBoostFactor(const AParm1: string = '');
var
  LNewfactor: LongWord;
begin
  if AParm1 = '' then
  begin
    printf('Current setting: lightboostfactor = %d'#13#10, [lightboostfactor]);
    exit;
  end;

  LNewfactor := atoi(AParm1, lightboostfactor);
  if LNewfactor <> lightboostfactor then
  begin
    if (LNewfactor >= LFACTORMIN) and (LNewfactor <= LFACTORMAX) then
    begin
      lightboostfactor := LNewfactor;
      R_InitLightBoost;
    end
    else
    begin
      printf('Please specify a value in range [%d..%d]'#13#10, [LFACTORMIN, LFACTORMAX]);
      exit;
    end;
  end;

  R_CmdLightBoostFactor;
end;

end.
