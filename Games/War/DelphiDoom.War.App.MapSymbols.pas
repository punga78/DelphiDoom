{******************************************************************************}
{                                                                              }
{  DelphiDoom: war program - the names of the code in the .map file of the     }
{  linker                                                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.App.MapSymbols;

{$I DelphiDoom.War.inc}

interface

uses
  System.Generics.Collections;

type
  /// <summary>
  ///   The publics of the code segment (0001, .text) of a .map file of the Delphi linker, sorted by offset, to say in
  ///   which routine an address of the code is. The offsets are from the start of the code segment, as the .map
  ///   writes them; lines that are not publics of segment 0001 are skipped
  /// </summary>
  TWarMapSymbols = class
  strict private
    type
      TSymbol = record
        Offset: NativeUInt;
        Name: string;
      end;
    var
      FSymbols: TList<TSymbol>;
    function TryParsePublic(const ALine: string; out ASymbol: TSymbol): Boolean;
  public
    /// <summary>An empty table: Resolve finds nothing</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Reads the section "Publics by Value" of the lines of a .map file (what was read before goes)</summary>
    procedure Load(const ALines: TArray<string>);
    /// <summary>
    ///   The routine that contains the offset (the public with the largest offset not after it) and how far in it the
    ///   offset is. False if the table is empty or the offset is before the first public
    /// </summary>
    function TryResolve(AOffset: NativeUInt; out AName: string; out ADisplacement: NativeUInt): Boolean;
    /// <summary>How many publics were read</summary>
    function Count: Integer;
  end;

implementation

uses
  System.SysUtils, System.Generics.Defaults;

const
  PUBLICS_TITLE = 'Publics by Value';
  CODE_SEGMENT = '0001:';

{ TWarMapSymbols }

constructor TWarMapSymbols.Create;
begin
  inherited Create;
  FSymbols := TList<TSymbol>.Create;
end;

destructor TWarMapSymbols.Destroy;
begin
  FSymbols.Free;
  inherited Destroy;
end;

function TWarMapSymbols.TryParsePublic(const ALine: string; out ASymbol: TSymbol): Boolean;
var
  LText: string;
  LOffsetText: string;
  LOffset: Int64;
begin
  Result := False;
  LText := Trim(ALine);
  // " 0001:00012345       Unit.Routine"
  if not LText.StartsWith(CODE_SEGMENT) or (Length(LText) < Length(CODE_SEGMENT) + 9) then
    Exit;
  LOffsetText := Copy(LText, Length(CODE_SEGMENT) + 1, 8);
  if not TryStrToInt64('$' + LOffsetText, LOffset) then
    Exit;
  ASymbol.Offset := NativeUInt(LOffset);
  ASymbol.Name := Trim(Copy(LText, Length(CODE_SEGMENT) + 9, MaxInt));
  Result := ASymbol.Name <> '';
end;

procedure TWarMapSymbols.Load(const ALines: TArray<string>);
var
  LIndex: Integer;
  LInPublics: Boolean;
  LSymbol: TSymbol;
begin
  FSymbols.Clear;
  LInPublics := False;
  for LIndex := 0 to High(ALines) do
  begin
    if not LInPublics then
    begin
      LInPublics := Pos(PUBLICS_TITLE, ALines[LIndex]) > 0;
      Continue;
    end;
    // the section ends at the next title (the line numbers, the entry point)
    if (Trim(ALines[LIndex]) <> '') and not ALines[LIndex].StartsWith(' ') then
      Break;
    if TryParsePublic(ALines[LIndex], LSymbol) then
      FSymbols.Add(LSymbol);
  end;
  FSymbols.Sort(TComparer<TSymbol>.Construct(
    function(const ALeft, ARight: TSymbol): Integer
    begin
      if ALeft.Offset < ARight.Offset then
        Result := -1
      else if ALeft.Offset > ARight.Offset then
        Result := 1
      else
        Result := 0;
    end));
end;

function TWarMapSymbols.TryResolve(AOffset: NativeUInt; out AName: string; out ADisplacement: NativeUInt): Boolean;
var
  LLow: Integer;
  LHigh: Integer;
  LMiddle: Integer;
  LFound: Integer;
begin
  AName := '';
  ADisplacement := 0;
  LFound := -1;
  LLow := 0;
  LHigh := FSymbols.Count - 1;
  while LLow <= LHigh do
  begin
    LMiddle := (LLow + LHigh) div 2;
    if FSymbols[LMiddle].Offset <= AOffset then
    begin
      LFound := LMiddle;
      LLow := LMiddle + 1;
    end
    else
      LHigh := LMiddle - 1;
  end;
  Result := LFound >= 0;
  if Result then
  begin
    AName := FSymbols[LFound].Name;
    ADisplacement := AOffset - FSymbols[LFound].Offset;
  end;
end;

function TWarMapSymbols.Count: Integer;
begin
  Result := FSymbols.Count;
end;

end.
