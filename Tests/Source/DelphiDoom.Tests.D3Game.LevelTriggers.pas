{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the level triggers of the pla}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.LevelTriggers;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.LevelTriggers;

type
  /// <summary>The list of the level triggers; expected values read from Player.cpp</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameLevelTriggers = class
  strict private
    FTriggers: TD3LevelTriggers;
  public
    /// <summary>An empty list</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the list</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The last added first, without regard to case, folder and extension of the map</summary>
    [Test]
    procedure DovrebbeDareLeEntitaDellaMappaDallUltima;
    /// <summary>A name that misses adds nothing</summary>
    [Test]
    procedure NonDovrebbeAggiungereNomiVuoti;
    /// <summary>The keys of the persistent info and back</summary>
    [Test]
    procedure DovrebbePassareDaUnaMappaAllAltra;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Scanner.IdDict;

procedure TTestD3GameLevelTriggers.Setup;
begin
  FTriggers := TD3LevelTriggers.Create;
end;

procedure TTestD3GameLevelTriggers.TearDown;
begin
  FreeAndNil(FTriggers);
end;

procedure TTestD3GameLevelTriggers.DovrebbeDareLeEntitaDellaMappaDallUltima;
var
  LNames: TArray<AnsiString>;
begin
  FTriggers.Add('hell1', 'first');
  FTriggers.Add('comm1', 'other');
  FTriggers.Add('HELL1', 'last');
  LNames := FTriggers.TriggersOf('maps/game/hell1.map');
  Assert.AreEqual(2, Integer(Length(LNames)));
  Assert.AreEqual(AnsiString('last'), LNames[0]);
  Assert.AreEqual(AnsiString('first'), LNames[1]);
end;

procedure TTestD3GameLevelTriggers.NonDovrebbeAggiungereNomiVuoti;
begin
  FTriggers.Add('', 'first');
  FTriggers.Add('hell1', '');
  Assert.AreEqual(0, FTriggers.Count);
end;

procedure TTestD3GameLevelTriggers.DovrebbePassareDaUnaMappaAllAltra;
var
  LInfo: TIdDict;
  LOther: TD3LevelTriggers;
begin
  FTriggers.Add('hell1', 'relay');
  LInfo := TIdDict.Create;
  LOther := TD3LevelTriggers.Create;
  try
    FTriggers.GetPersistantData(LInfo);
    Assert.AreEqual(1, LInfo.GetInt('levelTriggers'));
    Assert.AreEqual(AnsiString('hell1'), LInfo.GetString('levelTrigger_Level_0'));
    Assert.AreEqual(AnsiString('relay'), LInfo.GetString('levelTrigger_Trigger_0'));
    LOther.Add('old', 'old');
    LOther.RestorePersistantData(LInfo);
    Assert.AreEqual(1, LOther.Count);
    Assert.AreEqual(AnsiString('relay'), LOther.TriggersOf('hell1')[0]);
  finally
    LOther.Free;
    LInfo.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameLevelTriggers);

end.
