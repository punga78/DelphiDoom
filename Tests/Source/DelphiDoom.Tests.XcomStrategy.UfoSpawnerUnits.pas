{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom strategy library - the UFO spawner on a  }
{  ruleset made here (arguments and regions)                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)              }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomStrategy.UfoSpawnerUnits;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomMod.Ruleset, DelphiDoom.XcomStrategy.UfoSpawner;

type
  [TestFixture]
  [Category('xcom-strategy')]
  TTestXcomUfoSpawnerUnits = class(TObject)
  strict private
    FRuleset: TXcomRuleset;
    FSpawner: TXcomUfoSpawner;
  public
    /// <summary>A ruleset with one region and a spawner without land map and random source</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the spawner and the ruleset</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>A spawner needs the ruleset</summary>
    [Test]
    procedure DovrebbeSollevareEccezioneSeIlRulesetENil;
    /// <summary>A region of the ruleset is found by name</summary>
    [Test]
    procedure DovrebbeTrovareLaRegionePerNome;
    /// <summary>A region that the ruleset does not have is an error</summary>
    [Test]
    procedure DovrebbeSollevareEccezioneSeLaRegioneNonEsiste;
  end;

implementation

uses
  System.Types, DelphiDoom.Yaml.Factory, DelphiDoom.XcomMod.Types, DelphiDoom.XcomMod.ModOffsets,
  DelphiDoom.XcomStrategy.Types;

type
  /// <summary>The sizes of the shared sets that a ruleset asks for (none of the rules of the test uses them)</summary>
  TSpawnerShared = class(TInterfacedObject, IXcomSharedResources)
  public
    function MaxSharedSounds(const ASet: string): Integer;
    function MaxSharedFrames(const ASet: string): Integer;
  end;

{ TSpawnerShared }

function TSpawnerShared.MaxSharedSounds(const ASet: string): Integer;
begin
  Result := 20;
end;

function TSpawnerShared.MaxSharedFrames(const ASet: string): Integer;
begin
  Result := 100;
end;

{ TTestXcomUfoSpawnerUnits }

procedure TTestXcomUfoSpawnerUnits.Setup;
begin
  FRuleset := TXcomRuleset.Create(TSpawnerShared.Create);
  FRuleset.SetMods(TArray<TXcomModData>.Create(TXcomModData.Make('master', 0, 1000)), 0);
  FRuleset.LoadFile(TYamlFactory.CreateParser.Load(TEncoding.UTF8.GetBytes('{regions: [{type: STR_NORTH}]}')));
  FSpawner := TXcomUfoSpawner.Create(FRuleset, nil, nil);
end;

procedure TTestXcomUfoSpawnerUnits.TearDown;
begin
  FSpawner.Free;
  FRuleset.Free;
end;

procedure TTestXcomUfoSpawnerUnits.DovrebbeSollevareEccezioneSeIlRulesetENil;
begin
  Assert.WillRaise(
    procedure
    begin
      TXcomUfoSpawner.Create(nil, nil, nil);
    end, EArgumentNilException);
end;

procedure TTestXcomUfoSpawnerUnits.DovrebbeTrovareLaRegionePerNome;
begin
  Assert.AreEqual('STR_NORTH', FSpawner.Region('STR_NORTH').RegionType);
end;

procedure TTestXcomUfoSpawnerUnits.DovrebbeSollevareEccezioneSeLaRegioneNonEsiste;
begin
  Assert.WillRaise(
    procedure
    begin
      FSpawner.Region('STR_SOUTH');
    end, EXcomStrategyException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomUfoSpawnerUnits);

end.