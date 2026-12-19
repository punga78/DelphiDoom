{******************************************************************************}
{                                                                              }
{  DelphiDoom: definitions library - the terrain of the flats                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Definitions.TerrainTable;

interface

uses
  System.SysUtils, DelphiDoom.Definitions.Types, DelphiDoom.Definitions.Intf;

type
  /// <summary>
  ///   P_TerrainTypeForName: the name of a flat in capitals is looked up in a list of the
  ///   game, the first one that matches wins. (There is no TERRAIN lump in the engine: the
  ///   list is compiled in)
  /// </summary>
  TTerrainTable = class(TInterfacedObject, IDefTerrainTable)
  private
    FEntries: TArray<TDefTerrainEntry>;
  public
    /// <summary>Takes a copy of the entries; the first entry that matches a name wins</summary>
    constructor Create(const AEntries: TArray<TDefTerrainEntry>);
    /// <summary>
    /// Terrain kind of the flat (name compared in capitals); Solid when the flat is not in the table
    /// </summary>
    function KindForName(const AFlatName: string): TDefTerrainKind;
    /// <summary>Number of entries in the table</summary>
    function Count: Integer;
    /// <summary>The entry at that index; the index is not range checked</summary>
    function Entry(AIndex: Integer): TDefTerrainEntry;
  end;

implementation

uses
  DelphiDoom.Scanner.Strings;

{ TTerrainTable }

constructor TTerrainTable.Create(const AEntries: TArray<TDefTerrainEntry>);
begin
  inherited Create;
  FEntries := Copy(AEntries);
end;

function TTerrainTable.KindForName(const AFlatName: string): TDefTerrainKind;
var
  LUpper: string;
  LIndex: Integer;
begin
  LUpper := TScannerStrings.UpperAscii(AFlatName);
  for LIndex := 0 to High(FEntries) do
    if FEntries[LIndex].Name = LUpper then
      Exit(FEntries[LIndex].Kind);
  Result := TDefTerrainKind.Solid;
end;

function TTerrainTable.Count: Integer;
begin
  Result := Length(FEntries);
end;

function TTerrainTable.Entry(AIndex: Integer): TDefTerrainEntry;
begin
  Result := FEntries[AIndex];
end;

end.
