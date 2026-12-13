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

// Facade (issue #185, slice 1b): the rules of an entry with several names live in
// Framework\Scanner\DelphiDoom.Scanner.TokenEntry; the list stays a TDStringList because the
// callers read statenames and the other token lists with Strings, Add and Count.

unit sc_tokens;

{$I Doom32.inc}

interface

uses
  d_delphi;

type
  /// <summary>
  ///   A list of names where one entry may carry more than one name, plus the routine that reads a token as a number
  ///   (issue #266): the old name stays as a one line delegate
  /// </summary>
  TTokenList = class(TDStringList)
  public
    /// <summary>
    ///   The index of the entry that is, or lists, the given name; -1 if there is none
    /// </summary>
    function IndexOfToken(const AText: string): Integer; virtual;
    /// <summary>
    ///   Every name of every entry with its index as object; the caller frees the list
    /// </summary>
    function AllTokensWithIndex: TDStringList;
    /// <summary>
    ///   The number written in the token, otherwise the index of the token in the names
    /// </summary>
    class function SC_EvalueateIntToken(const AToken: string; const ANames: array of string): integer; static;
  end;

//==============================================================================
//
// SC_EvalueateIntToken
//
//==============================================================================
function SC_EvalueateIntToken(const AToken: string; const ANames: array of string): integer;

implementation

uses
  DelphiDoom.Scanner.TokenEntry;

function SC_EvalueateIntToken(const AToken: string; const ANames: array of string): integer;
begin
  Result := TTokenList.SC_EvalueateIntToken(AToken, ANames);
end;

//==============================================================================
//
// TTokenList.IndexOfToken
//
//==============================================================================
function TTokenList.IndexOfToken(const AText: string): Integer;
var
  LIndex: integer;
begin
  result := IndexOf(AText);
  if result > -1 then
    exit;

  for LIndex := 0 to Count - 1 do
    if TScannerTokenEntry.ListsToken(Strings[LIndex], AText) then
    begin
      result := LIndex;
      exit;
    end;
end;

//==============================================================================
//
// TTokenList.AllTokensWithIndex
//
//==============================================================================
function TTokenList.AllTokensWithIndex: TDStringList;
var
  LIndex, LOther: integer;
  LNames: TArray<string>;
begin
  Result := TDStringList.Create;

  for LIndex := 0 to Count - 1 do
  begin
    LNames := TScannerTokenEntry.Split(Strings[LIndex]);
    for LOther := 0 to Length(LNames) - 1 do
      Result.AddObject(LNames[LOther], TInteger.Create(LIndex));
  end;
end;

//==============================================================================
//
// SC_EvalueateIntToken
//
//==============================================================================
class function TTokenList.SC_EvalueateIntToken(const AToken: string; const ANames: array of string): integer;
var
  LNumber: integer;
begin
  LNumber := atoi(AToken);
  if itoa(LNumber) = AToken then
  begin
    result := LNumber;
    exit;
  end;

  result := TScannerTokenEntry.IndexOfToken(ANames, AToken);
end;

end.
