{******************************************************************************}
{                                                                              }
{  DelphiDoom: renderer library - search of a flat name                        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
//
// The search of R_FlatNumForName and R_SafeFlatNumForName (issue #266)

unit DelphiDoom.Renderer.FlatNameSearch;

{$I DelphiDoom.Renderer.inc}

interface

uses
  DelphiDoom.MathCore.Intf,
  DelphiDoom.MathCore.StringHashTable.Intf,
  DelphiDoom.Renderer.Types;

type
  /// <summary>Looks among the flats for the one of a lump that is not between F_START and F_END</summary>
  TRendererFlatNameSearch = class sealed
  strict private
    class function HasLump(const AFlat: Pointer; const ALumpOffset: NativeInt;
      const ALump: Integer): Boolean; static;
  public
    /// <summary>
    ///   The number of the flat of ALump, or -1: the caller has to append it. ATable is asked for
    ///   AUpperName first; the number it remembers wins when that flat has ALump. Otherwise the
    ///   flats are read from the last one and the number found is remembered. ALumpOffset is the
    ///   offset of the lump (an Integer) in the record of a flat of the engine
    /// </summary>
    class function Find(const AUpperName: string; const ALump: Integer; const AFlats: PRendererFlatList;
      const ACount: Integer; const ALumpOffset: NativeInt; const ATable: IStringHashTable): Integer; static;
  end;

implementation

{ TRendererFlatNameSearch }

class function TRendererFlatNameSearch.HasLump(const AFlat: Pointer; const ALumpOffset: NativeInt;
  const ALump: Integer): Boolean;
begin
  Result := PInteger(PByte(AFlat) + ALumpOffset)^ = ALump;
end;

class function TRendererFlatNameSearch.Find(const AUpperName: string; const ALump: Integer;
  const AFlats: PRendererFlatList; const ACount: Integer; const ALumpOffset: NativeInt;
  const ATable: IStringHashTable): Integer;
var
  LIndex: Integer;
begin
  // the table is shared with the textures: its number is only a hint
  Result := ATable.IndexOf(AUpperName);
  if (Result >= 0) and (Result < ACount) and HasLump(AFlats[Result], ALumpOffset, ALump) then
    Exit;

  for LIndex := ACount - 1 downto 0 do
    if HasLump(AFlats[LIndex], ALumpOffset, ALump) then
    begin
      ATable.Update(AUpperName, LIndex);
      Exit(LIndex);
    end;

  Result := -1;
end;

end.
