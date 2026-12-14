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

unit r_precalc;

{$I Doom32.inc}

//
// JVAL
//  Precalculate as much as possible :)
//

interface

uses
  d_delphi,
  m_fixed,
  DelphiDoom.Palette.Intf;

//==============================================================================
//
// R_ConfigurePrecalc
// The precalculated tables of Framework\Palette, given by the composition root
//
//==============================================================================
procedure R_ConfigurePrecalc(const ATables: IPrecalcTables);

//==============================================================================
//
// R_InitPrecalc
//
//==============================================================================
procedure R_InitPrecalc;

//==============================================================================
//
// R_ShutDownPrecalc
//
//==============================================================================
procedure R_ShutDownPrecalc;

{$IFDEF HEXEN}
{$ENDIF}

var
  // Invert colormap precalc
  precal32_ic: array[0..767] of LongWord;
  precal8_tolong: array[0..255] of LongWord;
  precal8_toword: array[0..255] of LongWord;
  precalc_fog_r: array[0..255] of PIntegerArray;
  precalc_fog_g: array[0..255] of PIntegerArray;
  precalc_fog_b: array[0..255] of PIntegerArray;
  average_byte: array[0..511] of Byte;
  average_r: array[0..511] of LongWord;
  average_g: array[0..511] of LongWord;
  average_b: array[0..511] of LongWord;
  add32_c: array[0..511] of Byte;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererPrecalc = class sealed
  public
    /// <summary>Takes the builder of the precalculated tables</summary>
    class procedure R_ConfigurePrecalc(const ATables: IPrecalcTables); static;
    /// <summary>Builds the 32 bit precalculated colour tables</summary>
    class procedure R_InitPrecalc; static;
    /// <summary>Frees the precalculated colour tables</summary>
    class procedure R_ShutDownPrecalc; static;
    //==============================================================================
    //
    // R_GetPrecalc32Tables
    //
    //==============================================================================
    /// <summary>Precalculated colour table of a light level</summary>
    class procedure R_GetPrecalc32Tables(const AF: fixed_t; var ATr, ATg, ATb: PIntegerArray; const AFog: boolean); static;
{$IFDEF HEXEN}
    //==============================================================================
    //
    // R_GetFogPrecalc32Tables
    //
    //==============================================================================
    /// <summary>Precalculated fog table of a light level</summary>
    class procedure R_GetFogPrecalc32Tables(const AF: fixed_t; var ATr, ATg, ATb: PIntegerArray); static;
{$ENDIF}
  private // not strict: the unit reaches them outside the class too
    class procedure CopyRows(const AValues: TArray<Integer>; var ARows: array of PIntegerArray); static;
  end;

implementation

uses
  i_system;

var
  precalc32_r: array[0..255] of PIntegerArray;
  precalc32_g: array[0..255] of PIntegerArray;
  precalc32_b: array[0..255] of PIntegerArray;
  precalc_tables: IPrecalcTables = nil;

procedure R_ConfigurePrecalc(const ATables: IPrecalcTables);
begin
  TRendererPrecalc.R_ConfigurePrecalc(ATables);
end;

procedure R_InitPrecalc;
begin
  TRendererPrecalc.R_InitPrecalc;
end;

procedure R_ShutDownPrecalc;
begin
  TRendererPrecalc.R_ShutDownPrecalc;
end;

//==============================================================================
//
// R_ConfigurePrecalc
//
//==============================================================================
class procedure TRendererPrecalc.R_ConfigurePrecalc(const ATables: IPrecalcTables);
begin
  precalc_tables := ATables;
end;

//==============================================================================
//
// CopyRows
// Gives each light level its own row of 256 values, like the engine reads them
//
//==============================================================================
class procedure TRendererPrecalc.CopyRows(const AValues: TArray<Integer>; var ARows: array of PIntegerArray);
var
  LI: integer;
  LP: PIntegerArray;
begin
  for LI := 0 to 255 do
  begin
    LP := malloc(256 * SizeOf(Integer));
    TDelphiRoutines.memcpy(LP, @AValues[LI * 256], 256 * SizeOf(Integer));
    ARows[LI] := LP;
  end;
end;

//==============================================================================
//
// R_InitPrecalc
//
//==============================================================================
class procedure TRendererPrecalc.R_InitPrecalc;
var
  LI: integer;
  LLongs, LWords: TArray<Cardinal>;
  LInverse: TArray<Cardinal>;
  LByteavg, LRavg, LGavg, LBavg: TArray<Cardinal>;
  LAddclamp: TArray<Byte>;
begin
  if not Assigned(precalc_tables) then
    I_Error('R_InitPrecalc(): the precalculated tables are not configured (ComposeEngine was not called)');

  CopyRows(precalc_tables.Multiply(0), precalc32_r);
  CopyRows(precalc_tables.Multiply(1), precalc32_g);
  CopyRows(precalc_tables.Multiply(2), precalc32_b);
  CopyRows(precalc_tables.Fog(0), precalc_fog_r);
  CopyRows(precalc_tables.Fog(1), precalc_fog_g);
  CopyRows(precalc_tables.Fog(2), precalc_fog_b);

  LLongs := precalc_tables.ByteToLong;
  LWords := precalc_tables.ByteToWord;
  for LI := 0 to 255 do
  begin
    precal8_tolong[LI] := LLongs[LI];
    precal8_toword[LI] := LWords[LI];
  end;

  LInverse := precalc_tables.InverseColor;
  for LI := 0 to 767 do
    precal32_ic[LI] := LInverse[LI];

  LByteavg := precalc_tables.Average(0);
  LRavg := precalc_tables.Average(1);
  LGavg := precalc_tables.Average(2);
  LBavg := precalc_tables.Average(3);
  LAddclamp := precalc_tables.AddClamp;
  for LI := 0 to 511 do
  begin
    average_byte[LI] := LByteavg[LI];
    average_r[LI] := LRavg[LI];
    average_g[LI] := LGavg[LI];
    average_b[LI] := LBavg[LI];
    add32_c[LI] := LAddclamp[LI];
  end;

end;
//==============================================================================
//
// R_ShutDownPrecalc
//
//==============================================================================
class procedure TRendererPrecalc.R_ShutDownPrecalc;
var
  LI: integer;
begin
  for LI := 0 to 255 do
  begin
    memfree(pointer(precalc32_r[LI]), 256 * SizeOf(Integer));
    memfree(pointer(precalc32_g[LI]), 256 * SizeOf(Integer));
    memfree(pointer(precalc32_b[LI]), 256 * SizeOf(Integer));
    memfree(pointer(precalc_fog_r[LI]), 256 * SizeOf(Integer));
    memfree(pointer(precalc_fog_g[LI]), 256 * SizeOf(Integer));
    memfree(pointer(precalc_fog_b[LI]), 256 * SizeOf(Integer));
  end;
end;

//==============================================================================
//
// R_GetPrecalc32Tables
//
//==============================================================================
class procedure TRendererPrecalc.R_GetPrecalc32Tables(const AF: fixed_t; var ATr, ATg, ATb: PIntegerArray; const AFog: boolean);  // JVAL: Mars fog sectors
var
  LLf: Integer;
begin
  LLf := AF shr 8;
  if LLf > 255 then
    LLf := 255;
  if AFog then
  begin
    ATr := precalc_fog_r[LLf];
    ATg := precalc_fog_g[LLf];
    ATb := precalc_fog_b[LLf];
  end
  else
  begin
    ATr := precalc32_r[LLf];
    ATg := precalc32_g[LLf];
    ATb := precalc32_b[LLf];
  end;
end;

{$IFDEF HEXEN}

//==============================================================================
//
// R_GetFogPrecalc32Tables
//
//==============================================================================
class procedure TRendererPrecalc.R_GetFogPrecalc32Tables(const AF: fixed_t; var ATr, ATg, ATb: PIntegerArray);
var
  LLf: Integer;
begin
  LLf := AF shr 8;
  if LLf > 255 then
    LLf := 255;
  ATr := precalc_fog_r[LLf];
  ATg := precalc_fog_g[LLf];
  ATb := precalc_fog_b[LLf];
end;
{$ENDIF}

end.
