{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the renderer library - the search of a texture name    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Renderer.TextureNameSearch;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DUnitX.TestFramework,
  DelphiDoom.MathCore.Intf,
  DelphiDoom.MathCore.StringHashTable.Intf, DelphiDoom.Renderer.Types, DelphiDoom.Renderer.TextureNameSearch;

type
  [TestFixture]
  [Category('renderer')]
  TTestRendererTextureNameSearch = class(TObject)
  private
    /// <summary>Stands for texture_t: the name is the first field, something follows</summary>
    type
      TFakeTexture = packed record
        Name: array[0..7] of AnsiChar;
        Width: SmallInt;
      end;
  private
    FTextures: TArray<TFakeTexture>;
    FPointers: TArray<Pointer>;
    FOldTable: IStringHashTable;
    FNewTable: IStringHashTable;
    FOldCalls: TList<string>;
    FNewCalls: TList<string>;
    FOldEvents: TList<string>;
    FNewEvents: TList<string>;
    procedure Fill(const ANames: array of AnsiString);
    procedure Seed(const AName: string; const AIndex: Integer);
    function Find(const AName: string): TRendererTextureName;
    function OldSearch(const AName: string): Integer;
    function OldCheck(const AName: string): Integer;
    function OldSafe(const AName: string): Integer;
    function NewCheck(const AName: string): Integer;
    function NewSafe(const AName: string): Integer;
    procedure Compare(const AName: string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure DovrebbeTrovareIlNomeSenzaGuardareLeMaiuscoleDellaRichiesta;
    [Test]
    procedure DovrebbeConfrontareINomiSalvatiCosiComeSono;
    [Test]
    procedure DovrebbeSegnalareVuotoETrattinoSenzaChiedereAllaTabella;
    [Test]
    procedure DovrebbeSegnalareIlNomePiuLungoDiOttoCaratteri;
    [Test]
    procedure DovrebbePreferireIlNumeroRicordato;
    [Test]
    procedure DovrebbeFareComeIlVecchioCodiceNeiCasiStrani;
    [Test]
    procedure DovrebbeFareComeIlVecchioCodiceSuNomiCasuali;
  end;

implementation

const
  MISSING_TEXTURE = -77;
  SOldTooLong = 'stringtochar8(): length of %s is > 8';

type
  EOldError = class(Exception);

  TFakeHashTable = class(TInterfacedObject, IStringHashTable)
  strict private
    FIndexes: TDictionary<string, Integer>;
    FCalls: TList<string>;
  public
    constructor Create(const ACalls: TList<string>);
    destructor Destroy; override;
    function IndexOf(const AText: string): Integer;
    procedure Update(const AText: string; const AIndex: Integer);
  end;

// The old code of d_delphi.strupper and w_wad.stringtochar8, copied as it was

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

function OldStringToChar8(const AText: string): Int64;
var
  LIndex: Integer;
  LLength: Integer;
  LBytes: array[0..7] of AnsiChar absolute Result;
begin
  LLength := Length(AText);
  if LLength > 8 then
    raise EOldError.CreateFmt(SOldTooLong, [AText]);

  LIndex := 1;
  while LIndex <= LLength do
  begin
    LBytes[LIndex - 1] := AnsiChar(AText[LIndex]);
    Inc(LIndex);
  end;

  for LIndex := LLength to 7 do
    LBytes[LIndex] := #0;
end;

{ TFakeHashTable }

constructor TFakeHashTable.Create(const ACalls: TList<string>);
begin
  inherited Create;
  FCalls := ACalls;
  FIndexes := TDictionary<string, Integer>.Create;
end;

destructor TFakeHashTable.Destroy;
begin
  FIndexes.Free;
  inherited Destroy;
end;

function TFakeHashTable.IndexOf(const AText: string): Integer;
begin
  FCalls.Add('I:' + AText);
  if not FIndexes.TryGetValue(AText, Result) then
    Result := 0;
end;

procedure TFakeHashTable.Update(const AText: string; const AIndex: Integer);
begin
  FCalls.Add(Format('U:%s=%d', [AText, AIndex]));
  FIndexes.AddOrSetValue(AText, AIndex);
end;

{ TTestRendererTextureNameSearch }

procedure TTestRendererTextureNameSearch.Setup;
begin
  FOldCalls := TList<string>.Create;
  FNewCalls := TList<string>.Create;
  FOldEvents := TList<string>.Create;
  FNewEvents := TList<string>.Create;
  FOldTable := TFakeHashTable.Create(FOldCalls);
  FNewTable := TFakeHashTable.Create(FNewCalls);
  Fill(['STARTAN3', 'BIGDOOR1', 'SW1', 'SW1', 'lower', 'AB'#0'junk']);
end;

procedure TTestRendererTextureNameSearch.TearDown;
begin
  FOldTable := nil;
  FNewTable := nil;
  FOldCalls.Free;
  FNewCalls.Free;
  FOldEvents.Free;
  FNewEvents.Free;
end;

procedure TTestRendererTextureNameSearch.Fill(const ANames: array of AnsiString);
var
  LTexture: Integer;
  LIndex: Integer;
begin
  SetLength(FTextures, Length(ANames));
  SetLength(FPointers, Length(ANames));
  for LTexture := 0 to High(ANames) do
  begin
    FillChar(FTextures[LTexture], SizeOf(TFakeTexture), 0);
    for LIndex := 1 to Length(ANames[LTexture]) do
      FTextures[LTexture].Name[LIndex - 1] := ANames[LTexture][LIndex];
    FTextures[LTexture].Width := 64;
    FPointers[LTexture] := @FTextures[LTexture];
  end;
end;

procedure TTestRendererTextureNameSearch.Seed(const AName: string; const AIndex: Integer);
begin
  FOldTable.Update(AName, AIndex);
  FNewTable.Update(AName, AIndex);
end;

function TTestRendererTextureNameSearch.Find(const AName: string): TRendererTextureName;
begin
  Result := TRendererTextureNameSearch.Find(AName, PRendererTextureNameList(FPointers), Length(FPointers),
    FNewTable);
end;

// the loop of the old R_CheckTextureNumForName and R_SafeTextureNumForName
function TTestRendererTextureNameSearch.OldSearch(const AName: string): Integer;
var
  LIndex: Integer;
  LUpper: string;
  LCheck: Int64;
begin
  LUpper := OldStrUpper(AName);
  LCheck := OldStringToChar8(LUpper);
  Result := FOldTable.IndexOf(LUpper);
  if Result >= 0 then
    if Result < Length(FTextures) then
      if PInt64(@FTextures[Result].Name)^ = LCheck then
        Exit;

  for LIndex := 0 to High(FTextures) do
    if PInt64(@FTextures[LIndex].Name)^ = LCheck then
    begin
      Result := LIndex;
      FOldTable.Update(LUpper, Result);
      Exit;
    end;

  Result := -1;
end;

function TTestRendererTextureNameSearch.OldCheck(const AName: string): Integer;
begin
  if AName = '' then
    Exit(-1);
  if AName[1] = '-' then
    Exit(0);
  try
    Result := OldSearch(AName);
  except
    on E: EOldError do
    begin
      FOldEvents.Add(E.Message);
      Result := -2;
    end;
  end;
end;

function TTestRendererTextureNameSearch.OldSafe(const AName: string): Integer;
begin
  if AName = '' then
  begin
    FOldEvents.Add('null');
    Exit(MISSING_TEXTURE);
  end;
  if AName[1] = '-' then
    Exit(MISSING_TEXTURE);
  try
    Result := OldSearch(AName);
  except
    on E: EOldError do
    begin
      FOldEvents.Add(E.Message);
      Exit(-2);
    end;
  end;
  if Result < 0 then
  begin
    FOldEvents.Add('not found ' + AName);
    Result := MISSING_TEXTURE;
  end;
end;

// what R_CheckTextureNumForName does with the answer of the library; -2 stands for I_Error
function TTestRendererTextureNameSearch.NewCheck(const AName: string): Integer;
var
  LName: TRendererTextureName;
begin
  LName := Find(AName);
  case LName.Kind of
    tnkNoTexture:
      Result := 0;
    tnkTooLong:
      begin
        FNewEvents.Add(Format(SOldTooLong, [LName.Upper]));
        Result := -2;
      end;
  else
    Result := LName.Index;
  end;
end;

// what R_SafeTextureNumForName does with the answer of the library
function TTestRendererTextureNameSearch.NewSafe(const AName: string): Integer;
var
  LName: TRendererTextureName;
begin
  LName := Find(AName);
  case LName.Kind of
    tnkEmpty:
      begin
        FNewEvents.Add('null');
        Result := MISSING_TEXTURE;
      end;
    tnkNoTexture:
      Result := MISSING_TEXTURE;
    tnkTooLong:
      begin
        FNewEvents.Add(Format(SOldTooLong, [LName.Upper]));
        Result := -2;
      end;
    tnkFound:
      Result := LName.Index;
  else
    begin
      FNewEvents.Add('not found ' + AName);
      Result := MISSING_TEXTURE;
    end;
  end;
end;

procedure TTestRendererTextureNameSearch.Compare(const AName: string);
begin
  Assert.AreEqual(OldCheck(AName), NewCheck(AName), 'check "' + AName + '"');
  Assert.AreEqual(OldSafe(AName), NewSafe(AName), 'safe "' + AName + '"');
  Assert.AreEqual(string.Join('|', FOldCalls.ToArray), string.Join('|', FNewCalls.ToArray), 'calls "' + AName + '"');
  Assert.AreEqual(string.Join('|', FOldEvents.ToArray), string.Join('|', FNewEvents.ToArray),
    'events "' + AName + '"');
end;

procedure TTestRendererTextureNameSearch.DovrebbeTrovareIlNomeSenzaGuardareLeMaiuscoleDellaRichiesta;
var
  LName: TRendererTextureName;
begin
  LName := Find('bigDoor1');
  Assert.AreEqual(Ord(tnkFound), Ord(LName.Kind));
  Assert.AreEqual(1, LName.Index);
  Assert.AreEqual('BIGDOOR1', LName.Upper);
end;

procedure TTestRendererTextureNameSearch.DovrebbeConfrontareINomiSalvatiCosiComeSono;
begin
  // a stored name in lower case, or with bytes after its end, is never found
  Assert.AreEqual(Ord(tnkNotFound), Ord(Find('lower').Kind));
  Assert.AreEqual(Ord(tnkNotFound), Ord(Find('AB').Kind));
  Assert.AreEqual(-1, Find('AB').Index);
end;

procedure TTestRendererTextureNameSearch.DovrebbeSegnalareVuotoETrattinoSenzaChiedereAllaTabella;
begin
  Assert.AreEqual(Ord(tnkEmpty), Ord(Find('').Kind));
  Assert.AreEqual(Ord(tnkNoTexture), Ord(Find('-').Kind));
  Assert.AreEqual(Ord(tnkNoTexture), Ord(Find('-LONGERTHAN8').Kind));
  Assert.AreEqual(0, Integer(FNewCalls.Count));
end;

procedure TTestRendererTextureNameSearch.DovrebbeSegnalareIlNomePiuLungoDiOttoCaratteri;
var
  LName: TRendererTextureName;
begin
  LName := Find('startan3x');
  Assert.AreEqual(Ord(tnkTooLong), Ord(LName.Kind));
  Assert.AreEqual('STARTAN3X', LName.Upper);
  Assert.AreEqual(0, Integer(FNewCalls.Count));
end;

procedure TTestRendererTextureNameSearch.DovrebbePreferireIlNumeroRicordato;
begin
  Assert.AreEqual(2, Find('SW1').Index);
  Seed('SW1', 3);
  Assert.AreEqual(3, Find('SW1').Index);
end;

procedure TTestRendererTextureNameSearch.DovrebbeFareComeIlVecchioCodiceNeiCasiStrani;
const
  NAMES: array[0..15] of string = ('', '-', '-LONGERTHAN8', 'LONGERTHAN8', 'startan3', 'STARTAN3', 'sw1', 'lower',
    'LOWER', 'AB', 'MISSING', ' SW1', 'SW1 ', 'SW'#$0131, 'AB'#0'junk', #0);
var
  LName: string;
begin
  for LName in NAMES do
    Compare(LName);
  // a number remembered for another name, as the flats that share the table leave it
  Seed('STARTAN3', 1);
  Seed('BIGDOOR1', 500);
  Seed('SW1', -4);
  for LName in NAMES do
    Compare(LName);
  Compare('BIGDOOR1');
end;

procedure TTestRendererTextureNameSearch.DovrebbeFareComeIlVecchioCodiceSuNomiCasuali;
const
  LETTERS = 'AaBb-1 ';
var
  LRound: Integer;
  LIndex: Integer;
  LNames: TArray<AnsiString>;

  function RandomName(const AMaximum: Integer): string;
  var
    LCharacter: Integer;
  begin
    Result := '';
    for LCharacter := 1 to Random(AMaximum + 1) do
      Result := Result + LETTERS[1 + Random(Length(LETTERS))];
  end;

begin
  RandSeed := 266;
  for LRound := 1 to 100 do
  begin
    SetLength(LNames, Random(30));
    for LIndex := 0 to High(LNames) do
      LNames[LIndex] := AnsiString(RandomName(3));
    Fill(LNames);
    for LIndex := 1 to 40 do
    begin
      if Random(4) = 0 then
        Seed(OldStrUpper(RandomName(3)), Random(40) - 5);
      if Random(10) = 0 then
        Compare(RandomName(12))
      else
        Compare(RandomName(3));
    end;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestRendererTextureNameSearch);

end.
