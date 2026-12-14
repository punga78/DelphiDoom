{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the navigation files of the Doom 3 game library   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AasMaps;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Aas.Intf;

type
  /// <summary>The declaration <c>aas_types</c> and nothing else</summary>
  // stile-ok: S05 il finto delle dichiarazioni della sola fixture
  TFakeAasTypes = class(TInterfacedObject, ID3EntityDefs, ID3EntityDef)
  strict private
    FDict: TIdDict;
  public
    /// <summary>Two types, aas48 and aas96</summary>
    constructor Create;
    /// <summary>Frees the dictionary</summary>
    destructor Destroy; override;
    /// <summary>The declaration for <c>aas_types</c>, nil else</summary>
    function FindEntityDef(const AName: AnsiString): ID3EntityDef;
    /// <summary>nil</summary>
    function FindEntityDefByIndex(const AIndex: Integer): ID3EntityDef;
    /// <summary><c>aas_types</c></summary>
    function GetName: AnsiString;
    /// <summary>0</summary>
    function GetIndex: Integer;
    /// <summary>The types</summary>
    function GetDict: TIdDict;
  end;

  [TestFixture]
  [Category('D3Game')]
  // stile-ok: S05 il finto sta con la sola fixture che lo usa
  TTestD3GameAasMaps = class
  strict private
    FMaps: ID3AasMaps;
    FCreated: Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCreareUnNavigatorePerTipoAllaPrimaMappaSoltanto;
    [Test]
    procedure NonDovrebbeDareUnNavigatoreSenzaIlSuoFile;
  end;

implementation

uses
  DelphiDoom.Aas.D3.Intf, DelphiDoom.Aas.D3.Factory, DelphiDoom.D3Game.AasMaps;

constructor TFakeAasTypes.Create;
begin
  inherited Create;
  FDict := TIdDict.Create;
  FDict.SetValue('type1', 'aas48');
  FDict.SetValue('type2', 'aas96');
end;

destructor TFakeAasTypes.Destroy;
begin
  FDict.Free;
  inherited Destroy;
end;

function TFakeAasTypes.FindEntityDef(const AName: AnsiString): ID3EntityDef;
begin
  if AName = 'aas_types' then
    Result := Self
  else
    Result := nil;
end;

function TFakeAasTypes.FindEntityDefByIndex(const AIndex: Integer): ID3EntityDef;
begin
  Result := nil;
end;

function TFakeAasTypes.GetName: AnsiString;
begin
  Result := 'aas_types';
end;

function TFakeAasTypes.GetIndex: Integer;
begin
  Result := 0;
end;

function TFakeAasTypes.GetDict: TIdDict;
begin
  Result := FDict;
end;

procedure TTestD3GameAasMaps.Setup;
begin
  FCreated := 0;
  // a navigator with no reader finds no file
  FMaps := TD3AasMaps.Create(TFakeAasTypes.Create,
    function: IAasMapNavigator
    begin
      Inc(FCreated);
      Result := TAasNavigationFactory.CreateNavigator(nil);
    end);
end;

procedure TTestD3GameAasMaps.TearDown;
begin
  FMaps := nil;
end;

procedure TTestD3GameAasMaps.DovrebbeCreareUnNavigatorePerTipoAllaPrimaMappaSoltanto;
begin
  Assert.AreEqual(0, FCreated);
  FMaps.Load('maps/one', 1);
  FMaps.Unload;
  FMaps.Load('maps/two', 2);
  Assert.AreEqual(2, FCreated);
end;

procedure TTestD3GameAasMaps.NonDovrebbeDareUnNavigatoreSenzaIlSuoFile;
begin
  FMaps.Load('maps/one', 1);
  Assert.IsNull(FMaps.Find('aas48'));
  Assert.IsNull(FMaps.Find('aas_unknown'));
end;

end.
