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
//  Smart pointer list
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit m_smartpointerlist;

{$I Doom32.inc}

interface

uses
  d_delphi;

type
  /// <summary>
  ///   A list of pointers that grows in steps and moves the items it finds towards the front, so that the next
  ///   search of the same item is shorter
  /// </summary>
  TSmartPointerList = class(TObject)
  private
    FList: PPointerArray;
    FNumItems: integer;
    FRealSize: integer;
  public
    /// <summary>An empty list</summary>
    constructor Create; virtual;
    destructor Destroy; override;
    /// <summary>Appends the pointer (the list does not check if it is already there)</summary>
    procedure AddItem(const AValue: pointer);
    /// <summary>Removes the pointer, putting the last item in its place; false when it is not in the list</summary>
    function DeleteItem(const AItem: pointer): boolean;
    /// <summary>True when the pointer is in the list; a found item is swapped with the first one</summary>
    function ItemExists(const AValue: pointer): boolean;
    /// <summary>Empties the list and frees its memory</summary>
    procedure Clear;
    /// <summary>Swaps the item with that index with the one at half the index</summary>
    procedure Priority(const AIndex: integer);
    /// <summary>The items, from 0 to Count - 1</summary>
    property List: PPointerArray read FList;
    /// <summary>The number of items</summary>
    property Count: integer read FNumItems;
  end;

implementation

//==============================================================================
// TSmartPointerList.Create
//
// TSmartPointerList
//
//==============================================================================
constructor TSmartPointerList.Create;
begin
  FList := nil;
  FNumItems := 0;
  FRealSize := 0;
  inherited;
end;

//==============================================================================
//
// TSmartPointerList.Destroy
//
//==============================================================================
destructor TSmartPointerList.Destroy;
begin
  Clear;
  inherited;
end;

//==============================================================================
//
// TSmartPointerList.AddItem
//
//==============================================================================
procedure TSmartPointerList.AddItem(const AValue: pointer);
var
  LNewSize: integer;
begin
  if FNumItems >= FRealSize then
  begin
    if FRealSize < 16 then
      LNewSize := FRealSize + 4
    else if FRealSize < 128 then
      LNewSize := FRealSize + 16
    else if FRealSize < 1024 then
      LNewSize := FRealSize + 128
    else
      LNewSize := FRealSize + 256;
    TDelphiRoutines.realloc(pointer(FList), FRealSize * SizeOf(pointer), LNewSize * SizeOf(pointer));
    FRealSize := LNewSize;
  end;
  FList[FNumItems] := AValue;
  Inc(FNumItems);
end;

//==============================================================================
//
// TSmartPointerList.DeleteItem
//
//==============================================================================
function TSmartPointerList.DeleteItem(const AItem: pointer): boolean;
var
  LI: integer;
begin
  for LI := 0 to FNumItems - 1 do
    if FList[LI] = AItem then
    begin
      FList[LI] := FList[FNumItems - 1];
      dec(FNumItems);
      Result := True;
      Exit;
    end;

  Result := False;
end;

//==============================================================================
//
// TSmartPointerList.ItemExists
//
//==============================================================================
function TSmartPointerList.ItemExists(const AValue: pointer): boolean;
var
  LI: integer;
  LP: pointer;
begin
  for LI := 0 to FNumItems - 1 do
    if FList[LI] = AValue then
    begin
      if LI > 0 then
      begin
        LP := FList[LI];
        FList[LI] := FList[0];
        FList[0] := LP;
      end;
      Result := True;
      Exit;
    end;
  Result := False;
end;

//==============================================================================
//
// TSmartPointerList.Clear
//
//==============================================================================
procedure TSmartPointerList.Clear;
begin
  TDelphiRoutines.realloc(pointer(FList), FNumItems * SizeOf(pointer), 0);
  FList := nil;
  FNumItems := 0;
  FRealSize := 0;
end;

//==============================================================================
//
// TSmartPointerList.Priority
//
//==============================================================================
procedure TSmartPointerList.Priority(const AIndex: integer);
var
  LNewIndex: integer;
  LP: pointer;
begin
  if AIndex > 0 then
    if AIndex < FNumItems then
    begin
      LNewIndex := AIndex div 2;
      LP := FList[AIndex];
      FList[AIndex] := FList[LNewIndex];
      FList[LNewIndex] := LP;
    end;
end;

end.

