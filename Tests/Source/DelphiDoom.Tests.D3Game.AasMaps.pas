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
  DUnitX.TestFramework, DelphiDoom.Scanner.IdDict, DelphiDoom.Geometry.Bounds, DelphiDoom.Aas.D3.Intf,
  DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Aas.Intf, DelphiDoom.Tests.D3Game.FakeNavigator;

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

  /// <summary>A navigator of a map that counts the calls of SetAreaState and keeps the last one</summary>
  // stile-ok: S05 il finto della sola fixture
  TFakeAreaStateNavigator = class(TD3FakeNavigator, IAasMapNavigator)
  strict private
    FCalls: Integer;
    FBounds: TGeoBounds;
    FContents: Integer;
    FDisabled: Boolean;
  public
    /// <summary>Always true</summary>
    function Init(const AMapName: AnsiString; const AMapFileCrc: Cardinal): Boolean;
    /// <summary>Nothing</summary>
    procedure Shutdown;
    /// <summary>Counts the call and keeps its arguments</summary>
    function SetAreaState(const ABounds: TGeoBounds; const AAreaContents: Integer; const ADisabled: Boolean): Boolean;
    /// <summary>The calls of SetAreaState</summary>
    property Calls: Integer read FCalls;
    /// <summary>The bounds of the last call</summary>
    property Bounds: TGeoBounds read FBounds;
    /// <summary>The contents of the last call</summary>
    property Contents: Integer read FContents;
    /// <summary>The state of the last call</summary>
    property Disabled: Boolean read FDisabled;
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
    /// <summary>idGameLocal::SetAASAreaState: every type gets the same bounds, contents and state</summary>
    [Test]
    procedure DovrebbePassareLoStatoDelleAreeAOgniTipo;
  end;

implementation

uses
  DelphiDoom.Aas.D3.Factory, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.AasMaps;

function TFakeAreaStateNavigator.Init(const AMapName: AnsiString; const AMapFileCrc: Cardinal): Boolean;
begin
  Result := True;
end;

procedure TFakeAreaStateNavigator.Shutdown;
begin
end;

function TFakeAreaStateNavigator.SetAreaState(const ABounds: TGeoBounds; const AAreaContents: Integer;
  const ADisabled: Boolean): Boolean;
begin
  Inc(FCalls);
  FBounds := ABounds;
  FContents := AAreaContents;
  FDisabled := ADisabled;
  Result := True;
end;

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

procedure TTestD3GameAasMaps.DovrebbePassareLoStatoDelleAreeAOgniTipo;
var
  LNavigators: TArray<TFakeAreaStateNavigator>;
  LNavigator: TFakeAreaStateNavigator;
  LMaps: ID3AasMaps;
begin
  LNavigators := nil;
  LMaps := TD3AasMaps.Create(TFakeAasTypes.Create,
    function: IAasMapNavigator
    var
      LMade: TFakeAreaStateNavigator;
    begin
      LMade := TFakeAreaStateNavigator.Create;
      LNavigators := LNavigators + [LMade];
      Result := LMade;
    end);
  LMaps.Load('maps/one', 1);
  LMaps.SetAreaState(TGeoBounds.Make(TIdVec3.Create(1, 2, 3), TIdVec3.Create(4, 5, 6)), 12, True);
  Assert.AreEqual(2, Integer(Length(LNavigators)));
  for LNavigator in LNavigators do
  begin
    Assert.AreEqual(1, LNavigator.Calls);
    Assert.AreEqual(12, LNavigator.Contents);
    Assert.IsTrue(LNavigator.Disabled);
    Assert.AreEqual(Double(2), Double(LNavigator.Bounds.Mins.Y), 0);
    Assert.AreEqual(Double(6), Double(LNavigator.Bounds.Maxs.Z), 0);
  end;
  LMaps.SetAreaState(TGeoBounds.Make(TIdVec3.Create(1, 2, 3), TIdVec3.Create(4, 5, 6)), 12, False);
  Assert.IsFalse(LNavigators[1].Disabled);
end;

end.
