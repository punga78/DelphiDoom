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
// DESCRIPTION:
//  Fix tutti frutti bug
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_patch;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Imaging.Intf;

//==============================================================================
//
// R_ConfigureFixedColumn
// The builder of fixed columns of Framework\Imaging, given by the composition root
//
//==============================================================================
procedure R_ConfigureFixedColumn(const ABuilder: IImagingFixedColumnBuilder);

//==============================================================================
//
// R_InitFixedColumn
//
//==============================================================================
procedure R_InitFixedColumn;

//==============================================================================
//
// R_EnableFixedColumn
//
//==============================================================================
procedure R_EnableFixedColumn;

//==============================================================================
//
// R_DisableFixedColumn
//
//==============================================================================
procedure R_DisableFixedColumn;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererFixedColumns = class sealed
  public
    /// <summary>Takes the column fixer of the composition root</summary>
    class procedure R_ConfigureFixedColumn(const ABuilder: IImagingFixedColumnBuilder); static;
    /// <summary>Creates the hash of the fixed columns</summary>
    class procedure R_InitFixedColumn; static;
    //==============================================================================
    //
    // R_GetFixedColumn
    //
    //==============================================================================
    /// <summary>Column of a texture with the transparent holes repaired</summary>
    class function R_GetFixedColumn(const ASrc: PByteArray; const ATex, ACol: integer; const AMultipatch: boolean): PByteArray; static;
    /// <summary>Turns the column repair on</summary>
    class procedure R_EnableFixedColumn; static;
    /// <summary>Turns the column repair off</summary>
    class procedure R_DisableFixedColumn; static;
  private // not strict: the unit reaches them outside the class too
    class function R_GetFixedColumnHash(const ATex, ACol: integer): LongWord; static;
  end;

implementation

uses
  i_system,
  r_data,
  z_zone,
  DelphiDoom.Imaging.Types;

const
  FIXEDCOLUMNSIZE = $10000;
  FIXEDCOLUMNMASK = FIXEDCOLUMNSIZE - 1;

type
  Pfixedcolumnitem_t = ^fixedcolumnitem_t;
  fixedcolumnitem_t = record // stile-ok: S06 nome storico
    tex, column: integer;
    size: integer;
    data: PByteArray;
    next: Pfixedcolumnitem_t;
  end;

var
  fixedcolumns: array[0..FIXEDCOLUMNSIZE - 1] of Pfixedcolumnitem_t;
  fix_col_enabled: boolean = true;
  fixed_builder: IImagingFixedColumnBuilder = nil;

procedure R_ConfigureFixedColumn(const ABuilder: IImagingFixedColumnBuilder);
begin
  TRendererFixedColumns.R_ConfigureFixedColumn(ABuilder);
end;

procedure R_InitFixedColumn;
begin
  TRendererFixedColumns.R_InitFixedColumn;
end;

procedure R_EnableFixedColumn;
begin
  TRendererFixedColumns.R_EnableFixedColumn;
end;

procedure R_DisableFixedColumn;
begin
  TRendererFixedColumns.R_DisableFixedColumn;
end;

//==============================================================================
//
// R_ConfigureFixedColumn
//
//==============================================================================
class procedure TRendererFixedColumns.R_ConfigureFixedColumn(const ABuilder: IImagingFixedColumnBuilder);
begin
  fixed_builder := ABuilder;
end;

//==============================================================================
//
// R_InitFixedColumn
//
//==============================================================================
class procedure TRendererFixedColumns.R_InitFixedColumn;
begin
  TDelphiRoutines.ZeroMemory(@fixedcolumns, SizeOf(fixedcolumns));
end;

//==============================================================================
// R_GetFixedColumnHash
//
// JVAL: Cantor pairing function (https://en.wikipedia.org/wiki/Pairing_function#Cantor_pairing_function)
//
//==============================================================================
class function TRendererFixedColumns.R_GetFixedColumnHash(const ATex, ACol: integer): LongWord;
var
  LL: LongWord;
begin
  LL := LongWord(ATex + 1) + LongWord(ACol);
  result := ((LL * (LL + 1)) div 2) and FIXEDCOLUMNMASK;
end;

//==============================================================================
//
// R_GetFixedColumn
//
//==============================================================================
class function TRendererFixedColumns.R_GetFixedColumn(const ASrc: PByteArray; const ATex, ACol: integer; const AMultipatch: boolean): PByteArray;
var
  LHash: LongWord;
  LH1, LH2: integer;
  LItem: Pfixedcolumnitem_t;

  procedure _generatedata128;
  var
    LSource, LRepeated: TArray<Byte>;
  begin
    SetLength(LSource, LH1);
    TDelphiRoutines.memcpy(@LSource[0], ASrc, LH1);
    try
      LRepeated := fixed_builder.Repeat128(LSource, 0, LH1);
    except
      on E: EImagingException do
        I_Error('R_GetFixedColumn(): %s (texture %d, column %d)', [E.Message, ATex, ACol]);
    end;
    LItem.data := Z_Malloc(LH2, PU_LEVEL, nil);
    TDelphiRoutines.memcpy(LItem.data, @LRepeated[0], LH2);
  end;

  procedure _generatedataTL;
  var
    LPosts: PByteArray;
    LSize: integer;
    LColumn, LFixed: TArray<Byte>;
  begin
    // the posts end with 255 and each one takes its length plus 4 bytes
    LPosts := PByteArray(NativeInt(ASrc) - 3);
    LSize := 0;
    while LPosts[LSize] <> $FF do
      LSize := LSize + LPosts[LSize + 1] + 4;
    inc(LSize);
    SetLength(LColumn, LSize);
    TDelphiRoutines.memcpy(@LColumn[0], LPosts, LSize);
    try
      LFixed := fixed_builder.FromPosts(LColumn, 0, LH2);
    except
      on E: EImagingException do
        I_Error('R_GetFixedColumn(): %s (texture %d, column %d)', [E.Message, ATex, ACol]);
    end;
    LItem.data := Z_Malloc(LH2, PU_LEVEL, nil);
    if LH2 > 0 then
      TDelphiRoutines.memcpy(LItem.data, @LFixed[0], LH2);
  end;

begin
  if not fix_col_enabled then
  begin
    result := ASrc;
    exit;
  end;

  LH1 := textures[ATex].height;
  if LH1 = 128 then
  begin
    result := ASrc;
    exit;
  end;

  if LH1 in [2, 4, 8, 16, 32, 64] then
  begin
    LH2 := 128;
    LHash := R_GetFixedColumnHash(ATex, ACol);
    LItem := fixedcolumns[LHash];
    while Assigned(LItem) do
    begin
      if (LItem.tex = ATex) and (LItem.column = ACol) and (LItem.size = LH2) then
      begin
        if not Assigned(LItem.data) then
          _generatedata128;
        result := LItem.data;
        exit;
      end;
      LItem := LItem.next;
    end;

    LItem := Z_Malloc(SizeOf(fixedcolumnitem_t), PU_LEVEL, nil);
    LItem.tex := ATex;
    LItem.column := ACol;
    LItem.size := LH2;

    _generatedata128;

    LItem.next := fixedcolumns[LHash];
    fixedcolumns[LHash] := LItem;

    result := LItem.data;
  end
  else if not AMultipatch then
  begin
    LH2 := LH1;
    LHash := R_GetFixedColumnHash(ATex, ACol);
    LItem := fixedcolumns[LHash];
    while Assigned(LItem) do
    begin
      if (LItem.tex = ATex) and (LItem.column = ACol) and (LItem.size = LH2) then
      begin
        if not Assigned(LItem.data) then
          _generatedataTL;
        result := LItem.data;
        exit;
      end;
      LItem := LItem.next;
    end;

    LItem := Z_Malloc(SizeOf(fixedcolumnitem_t), PU_LEVEL, nil);
    LItem.tex := ATex;
    LItem.column := ACol;
    LItem.size := LH2;

    _generatedataTL;

    LItem.next := fixedcolumns[LHash];
    fixedcolumns[LHash] := LItem;

    result := LItem.data;
  end
  else
    result := ASrc;
end;

//==============================================================================
//
// R_EnableFixedColumn
//
//==============================================================================
class procedure TRendererFixedColumns.R_EnableFixedColumn;
begin
  fix_col_enabled := true;
end;

//==============================================================================
//
// R_DisableFixedColumn
//
//==============================================================================
class procedure TRendererFixedColumns.R_DisableFixedColumn;
begin
  fix_col_enabled := false;
end;

end.
