{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the skill step of the map    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SkillMapSteps;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, System.Classes, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.SkillCVar.Intf, DelphiDoom.D3Game.MapSteps.Skill;

type
  // stile-ok: S05 i due finti sono scritti per questa sola fixture
  /// <summary>Map steps that write each call down</summary>
  TD3RecordingMapSteps = class(TInterfacedObject, ID3MapSteps)
  public
    Calls: TStringList;
    /// <summary>An empty list of calls</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Writes the call down</summary>
    procedure SetSkill(const ASkill: Integer);
    /// <summary>Writes the call down</summary>
    procedure CacheDictionaryMedia(const ADict: TIdDict);
    /// <summary>Writes the call down</summary>
    procedure SpreadLocations;
    /// <summary>Writes the call down</summary>
    procedure RandomizeInitialSpawns;
    /// <summary>Writes the call down</summary>
    procedure SetSkipSpecular(const AValue: Boolean);
    /// <summary>Writes the call down</summary>
    procedure ServiceEvents;
  end;

  /// <summary>The skill cvar that remembers what it was given</summary>
  // stile-ok: S05 finto scritto per questa sola fixture
  TD3FakeSkillCVar = class(TInterfacedObject, ID3SkillCVar)
  public
    Value: Integer;
    /// <summary>Nothing given yet (-1)</summary>
    constructor Create;
    /// <summary>Remembers the value</summary>
    procedure SetSkillValue(const ASkill: Integer);
  end;

  [TestFixture]
  [Category('D3Game')]
  TTestD3SkillMapSteps = class
  strict private
    FInner: TD3RecordingMapSteps;
    FInnerIntf: ID3MapSteps;
    FSkill: TD3FakeSkillCVar;
    FSkillIntf: ID3SkillCVar;
    FSteps: ID3MapSteps;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LaDifficoltaDovrebbeScrivereIlValoreDato;
    [TestCase('Sotto zero', '-5,0')]
    [TestCase('Zero', '0,0')]
    [TestCase('Tre', '3,3')]
    [TestCase('Sopra tre', '9,3')]
    procedure LaDifficoltaDovrebbeRestareTraZeroETre(const AGiven, AExpected: Integer);
    [Test]
    procedure LaDifficoltaNonDovrebbeToccareIPassiInterni;
    [Test]
    procedure IPassiDiversiDovrebberoPassareAiPassiInterni;
  end;

implementation

{ TD3RecordingMapSteps }

constructor TD3RecordingMapSteps.Create;
begin
  inherited Create;
  Calls := TStringList.Create;
end;

destructor TD3RecordingMapSteps.Destroy;
begin
  Calls.Free;
  inherited Destroy;
end;

procedure TD3RecordingMapSteps.SetSkill(const ASkill: Integer);
begin
  Calls.Add('SetSkill');
end;

procedure TD3RecordingMapSteps.CacheDictionaryMedia(const ADict: TIdDict);
begin
  Calls.Add('CacheDictionaryMedia');
end;

procedure TD3RecordingMapSteps.SpreadLocations;
begin
  Calls.Add('SpreadLocations');
end;

procedure TD3RecordingMapSteps.RandomizeInitialSpawns;
begin
  Calls.Add('RandomizeInitialSpawns');
end;

procedure TD3RecordingMapSteps.SetSkipSpecular(const AValue: Boolean);
begin
  Calls.Add('SetSkipSpecular');
end;

procedure TD3RecordingMapSteps.ServiceEvents;
begin
  Calls.Add('ServiceEvents');
end;

{ TD3FakeSkillCVar }

constructor TD3FakeSkillCVar.Create;
begin
  inherited Create;
  Value := -1;
end;

procedure TD3FakeSkillCVar.SetSkillValue(const ASkill: Integer);
begin
  Value := ASkill;
end;

{ TTestD3SkillMapSteps }

procedure TTestD3SkillMapSteps.Setup;
begin
  FInner := TD3RecordingMapSteps.Create;
  FInnerIntf := FInner;
  FSkill := TD3FakeSkillCVar.Create;
  FSkillIntf := FSkill;
  FSteps := TD3SkillMapSteps.Create(FInnerIntf, FSkillIntf);
end;

procedure TTestD3SkillMapSteps.TearDown;
begin
  FSteps := nil;
  FSkillIntf := nil;
  FInnerIntf := nil;
end;

procedure TTestD3SkillMapSteps.LaDifficoltaDovrebbeScrivereIlValoreDato;
begin
  FSteps.SetSkill(2);
  Assert.AreEqual(2, FSkill.Value);
end;

procedure TTestD3SkillMapSteps.LaDifficoltaDovrebbeRestareTraZeroETre(const AGiven, AExpected: Integer);
begin
  FSteps.SetSkill(AGiven);
  Assert.AreEqual(AExpected, FSkill.Value);
end;

procedure TTestD3SkillMapSteps.LaDifficoltaNonDovrebbeToccareIPassiInterni;
begin
  FSteps.SetSkill(1);
  Assert.AreEqual(0, FInner.Calls.Count);
end;

procedure TTestD3SkillMapSteps.IPassiDiversiDovrebberoPassareAiPassiInterni;
var
  LDict: TIdDict;
begin
  LDict := TIdDict.Create;
  try
    FSteps.CacheDictionaryMedia(LDict);
  finally
    LDict.Free;
  end;
  FSteps.SpreadLocations;
  FSteps.RandomizeInitialSpawns;
  FSteps.SetSkipSpecular(True);
  FSteps.ServiceEvents;
  Assert.AreEqual('CacheDictionaryMedia,SpreadLocations,RandomizeInitialSpawns,SetSkipSpecular,ServiceEvents',
    FInner.Calls.CommaText);
end;

end.
