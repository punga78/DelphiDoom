{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the renderer library - the search of a flat name       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Renderer.FlatNameSearch;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DUnitX.TestFramework,
  DelphiDoom.MathCore.Intf,
  DelphiDoom.MathCore.StringHashTable.Intf, DelphiDoom.Renderer.Types, DelphiDoom.Renderer.FlatNameSearch;

type
  [TestFixture]
  [Category('renderer')]
  TTestRendererFlatNameSearch = class(TObject)
  private
    type
      /// <summary>Stands for flat_t of the software renderer: a pointer before the lump</summary>
      TFakeSoftwareFlat = packed record
        Name: array[0..7] of AnsiChar;
        Width: SmallInt;
        Height: SmallInt;
        Flat32: Pointer;
        TerrainType: Integer;
        Translation: Integer;
        Lump: Integer;
        Size: Integer;
      end;
      /// <summary>Stands for a flat record with no pointer (flat_t of the OpenGL renderer before
      ///   issue #252 declared flat32 in both renderers)</summary>
      TFakeGlFlat = packed record
        Name: array[0..7] of AnsiChar;
        Width: SmallInt;
        Height: SmallInt;
        TerrainType: Integer;
        Translation: Integer;
        Lump: Integer;
        Size: Integer;
      end;
  private
    FLumps: TList<Integer>;
    FSoftware: TArray<TFakeSoftwareFlat>;
    FGl: TArray<TFakeGlFlat>;
    FPointers: TArray<Pointer>;
    FOffset: NativeInt;
    FOldTable: IStringHashTable;
    FNewTable: IStringHashTable;
    FOldCalls: TList<string>;
    FNewCalls: TList<string>;
    procedure Fill(const ALumps: array of Integer; const ASoftware: Boolean);
    procedure Seed(const AName: string; const AIndex: Integer);
    function Find(const AName: string; const ALump: Integer): Integer;
    function OldTail(const AName: string; const ALump: Integer; const AFlats: TList<Integer>): Integer;
    function NewTail(const AName: string; const ALump: Integer; const AFlats: TList<Integer>): Integer;
    procedure Compare(const AName: string; const ALump: Integer; const ASoftware: Boolean);
    procedure CompareStrangeCases(const ASoftware: Boolean);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure DovrebbeCercareDallUltimoFlatERicordareIlNumero;
    [Test]
    procedure DovrebbePreferireIlNumeroRicordatoSeHaQuelLump;
    [Test]
    procedure DovrebbeIgnorareUnNumeroRicordatoCheNonValePiu;
    [Test]
    procedure DovrebbeDareMenoUnoSenzaAggiornareLaTabellaSeIlLumpMancaTraIFlat;
    [Test]
    procedure DovrebbeFareComeIlVecchioCodiceNeiCasiStrani;
    [Test]
    procedure DovrebbeFareComeIlVecchioCodiceSuNomiELumpCasuali;
  end;

implementation

type
  TFakeFlatHashTable = class(TInterfacedObject, IStringHashTable)
  strict private
    FIndexes: TDictionary<string, Integer>;
    FCalls: TList<string>;
  public
    constructor Create(const ACalls: TList<string>);
    destructor Destroy; override;
    function IndexOf(const AText: string): Integer;
    procedure Update(const AText: string; const AIndex: Integer);
  end;

// The old code of d_delphi.strupper, copied as it was
function OldStrUpper(const AText: string): string;
var
  LIndex: Integer;
  LChar: Char;
begin
  SetLength(Result, Length(AText));
  for LIndex := 1 to Length(AText) do
  begin
    LChar := AText[LIndex];
    if (LChar >= 'a') and (LChar <= 'z') then
      Dec(LChar, 32);
    Result[LIndex] := LChar;
  end;
end;

{ TFakeFlatHashTable }

constructor TFakeFlatHashTable.Create(const ACalls: TList<string>);
begin
  inherited Create;
  FCalls := ACalls;
  FIndexes := TDictionary<string, Integer>.Create;
end;

destructor TFakeFlatHashTable.Destroy;
begin
  FIndexes.Free;
  inherited Destroy;
end;

function TFakeFlatHashTable.IndexOf(const AText: string): Integer;
begin
  FCalls.Add('I:' + AText);
  if not FIndexes.TryGetValue(AText, Result) then
    Result := 0;
end;

procedure TFakeFlatHashTable.Update(const AText: string; const AIndex: Integer);
begin
  FCalls.Add(Format('U:%s=%d', [AText, AIndex]));
  FIndexes.AddOrSetValue(AText, AIndex);
end;

{ TTestRendererFlatNameSearch }

procedure TTestRendererFlatNameSearch.Setup;
begin
  FLumps := TList<Integer>.Create;
  FOldCalls := TList<string>.Create;
  FNewCalls := TList<string>.Create;
  FOldTable := TFakeFlatHashTable.Create(FOldCalls);
  FNewTable := TFakeFlatHashTable.Create(FNewCalls);
  Fill([100, 101, 102, 101, 500], True);
end;

procedure TTestRendererFlatNameSearch.TearDown;
begin
  FOldTable := nil;
  FNewTable := nil;
  FLumps.Free;
  FOldCalls.Free;
  FNewCalls.Free;
end;

procedure TTestRendererFlatNameSearch.Fill(const ALumps: array of Integer; const ASoftware: Boolean);
var
  LIndex: Integer;
begin
  FLumps.Clear;
  SetLength(FSoftware, Length(ALumps));
  SetLength(FGl, Length(ALumps));
  SetLength(FPointers, Length(ALumps));
  for LIndex := 0 to High(ALumps) do
  begin
    FLumps.Add(ALumps[LIndex]);
    // every other field has a value that is not a lump of the tests
    FillChar(FSoftware[LIndex], SizeOf(TFakeSoftwareFlat), $7F);
    FillChar(FGl[LIndex], SizeOf(TFakeGlFlat), $7F);
    FSoftware[LIndex].Lump := ALumps[LIndex];
    FGl[LIndex].Lump := ALumps[LIndex];
    if ASoftware then
      FPointers[LIndex] := @FSoftware[LIndex]
    else
      FPointers[LIndex] := @FGl[LIndex];
  end;
  if ASoftware then
    FOffset := NativeInt(@TFakeSoftwareFlat(nil^).Lump)
  else
    FOffset := NativeInt(@TFakeGlFlat(nil^).Lump);
end;

procedure TTestRendererFlatNameSearch.Seed(const AName: string; const AIndex: Integer);
begin
  FOldTable.Update(AName, AIndex);
  FNewTable.Update(AName, AIndex);
end;

function TTestRendererFlatNameSearch.Find(const AName: string; const ALump: Integer): Integer;
begin
  Result := TRendererFlatNameSearch.Find(AName, ALump, PRendererFlatList(FPointers), Length(FPointers), FOffset,
    FNewTable);
end;

// the text that R_FlatNumForName and R_SafeFlatNumForName had after the lookup of the lump;
// AFlats stands for flats[] and numflats
function TTestRendererFlatNameSearch.OldTail(const AName: string; const ALump: Integer;
  const AFlats: TList<Integer>): Integer;
var
  LText: string;
begin
  LText := OldStrUpper(AName);
  Result := FOldTable.IndexOf(LText);
  if Result >= 0 then
    if Result < AFlats.Count then
      if AFlats[Result] = ALump then
        Exit;

  Result := AFlats.Count;
  while Result > 0 do
  begin
    Dec(Result);
    if AFlats[Result] = ALump then
    begin
      FOldTable.Update(LText, Result);
      Exit;
    end;
  end;

  // JVAL: Found a flat outside F_START, F_END
  Result := AFlats.Count;
  AFlats.Add(ALump);
  FOldTable.Update(LText, Result);
end;

// what R_FindOrAppendFlat does with the answer of the library
function TTestRendererFlatNameSearch.NewTail(const AName: string; const ALump: Integer;
  const AFlats: TList<Integer>): Integer;
var
  LText: string;
begin
  LText := OldStrUpper(AName);
  Result := Find(LText, ALump);
  if Result < 0 then
  begin
    Result := AFlats.Count;
    AFlats.Add(ALump);
    FNewTable.Update(LText, Result);
  end;
end;

procedure TTestRendererFlatNameSearch.Compare(const AName: string; const ALump: Integer; const ASoftware: Boolean);
var
  LOldFlats: TList<Integer>;
  LNewFlats: TList<Integer>;
  LOld: Integer;
  LNew: Integer;
  LMessage: string;
begin
  LMessage := Format('"%s" lump %d', [AName, ALump]);
  LOldFlats := TList<Integer>.Create;
  LNewFlats := TList<Integer>.Create;
  try
    LOldFlats.AddRange(FLumps.ToArray);
    LNewFlats.AddRange(FLumps.ToArray);
    LOld := OldTail(AName, ALump, LOldFlats);
    LNew := NewTail(AName, ALump, LNewFlats);
    Assert.AreEqual(LOld, LNew, LMessage);
    Assert.AreEqual(Integer(LOldFlats.Count), Integer(LNewFlats.Count), 'flats ' + LMessage);
    Assert.AreEqual(string.Join('|', FOldCalls.ToArray), string.Join('|', FNewCalls.ToArray), 'calls ' + LMessage);
    // the appended flat is there for the next searches
    if LNewFlats.Count > FLumps.Count then
      Fill(LNewFlats.ToArray, ASoftware);
  finally
    LOldFlats.Free;
    LNewFlats.Free;
  end;
end;

procedure TTestRendererFlatNameSearch.CompareStrangeCases(const ASoftware: Boolean);
const
  NAMES: array[0..5] of string = ('', 'floor4_8', 'FLOOR4_8', 'LONGERTHAN8', '-', 'F'#$0131);
  LUMPS: array[0..4] of Integer = (100, 101, 500, 900, 901);
var
  LName: string;
  LLump: Integer;
begin
  Fill([100, 101, 102, 101, 500], ASoftware);
  for LName in NAMES do
    for LLump in LUMPS do
      Compare(LName, LLump, ASoftware);
  // numbers remembered for the textures, that share the table
  Seed('FLOOR4_8', 500);
  Seed('LONGERTHAN8', -4);
  Seed('-', 2);
  for LName in NAMES do
    for LLump in LUMPS do
      Compare(LName, LLump, ASoftware);
  Fill([], ASoftware);
  Compare('FLOOR4_8', 100, ASoftware);
  Compare('FLOOR4_8', 100, ASoftware);
end;

procedure TTestRendererFlatNameSearch.DovrebbeCercareDallUltimoFlatERicordareIlNumero;
begin
  Assert.AreEqual(3, Find('NUKAGE', 101));
  Assert.AreEqual('I:NUKAGE|U:NUKAGE=3', string.Join('|', FNewCalls.ToArray));
end;

procedure TTestRendererFlatNameSearch.DovrebbePreferireIlNumeroRicordatoSeHaQuelLump;
begin
  Seed('NUKAGE', 1);
  FNewCalls.Clear;
  Assert.AreEqual(1, Find('NUKAGE', 101));
  // a number that is right is not written again
  Assert.AreEqual('I:NUKAGE', string.Join('|', FNewCalls.ToArray));
end;

procedure TTestRendererFlatNameSearch.DovrebbeIgnorareUnNumeroRicordatoCheNonValePiu;
begin
  Seed('NUKAGE', 2);
  Assert.AreEqual(3, Find('NUKAGE', 101));
  Seed('NUKAGE', 5);
  Assert.AreEqual(3, Find('NUKAGE', 101));
  Seed('NUKAGE', -1);
  Assert.AreEqual(3, Find('NUKAGE', 101));
end;

procedure TTestRendererFlatNameSearch.DovrebbeDareMenoUnoSenzaAggiornareLaTabellaSeIlLumpMancaTraIFlat;
begin
  Assert.AreEqual(-1, Find('OUTSIDE', 900));
  Assert.AreEqual('I:OUTSIDE', string.Join('|', FNewCalls.ToArray));
end;

procedure TTestRendererFlatNameSearch.DovrebbeFareComeIlVecchioCodiceNeiCasiStrani;
begin
  CompareStrangeCases(True);
  CompareStrangeCases(False);
end;

procedure TTestRendererFlatNameSearch.DovrebbeFareComeIlVecchioCodiceSuNomiELumpCasuali;
const
  LETTERS = 'AaBb-1 ';
var
  LRound: Integer;
  LIndex: Integer;
  LLumps: TArray<Integer>;
  LSoftware: Boolean;

  function RandomName: string;
  var
    LCharacter: Integer;
  begin
    Result := '';
    for LCharacter := 1 to Random(4) do
      Result := Result + LETTERS[1 + Random(Length(LETTERS))];
  end;

begin
  RandSeed := 266;
  for LRound := 1 to 100 do
  begin
    SetLength(LLumps, Random(30));
    for LIndex := 0 to High(LLumps) do
      LLumps[LIndex] := Random(20);
    LSoftware := Odd(LRound);
    Fill(LLumps, LSoftware);
    for LIndex := 1 to 40 do
    begin
      if Random(4) = 0 then
        Seed(OldStrUpper(RandomName), Random(40) - 5);
      Compare(RandomName, Random(30), LSoftware);
    end;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestRendererFlatNameSearch);

end.
