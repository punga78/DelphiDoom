{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the cvars of the game        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.CVars;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.CVars, DelphiDoom.D3Game.Intf;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameCVars = class
  strict private
    FConsole: TIdTech4Console;
    FCVars: TD3GameCVars;
    FSettings: ID3GameSettings;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IPredefinitiDovrebberoEssereQuelliDelGioco;
    [Test]
    procedure UnValoreCambiatoNellaConsoleDovrebbeEssereLetto;
    [Test]
    procedure UnaVariabileGiaPresenteDovrebbeTenereIlSuoValore;
    [Test]
    procedure GravitaEStaminaDovrebberoFinireNelleVariabili;
    [Test]
    procedure LaDifficoltaDovrebbeEssereLimitataTraZeroETre;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.MapSteps.Skill;

type
  /// <summary>Map steps that do nothing</summary>
  TD3FakeMapSteps = class(TInterfacedObject, ID3MapSteps)
  public
    procedure SetSkill(const ASkill: Integer);
    procedure CacheDictionaryMedia(const ADict: TIdDict);
    procedure SpreadLocations;
    procedure RandomizeInitialSpawns;
    procedure SetSkipSpecular(const AValue: Boolean);
    procedure ServiceEvents;
  end;

{ TD3FakeMapSteps }

procedure TD3FakeMapSteps.SetSkill(const ASkill: Integer);
begin
end;

procedure TD3FakeMapSteps.CacheDictionaryMedia(const ADict: TIdDict);
begin
end;

procedure TD3FakeMapSteps.SpreadLocations;
begin
end;

procedure TD3FakeMapSteps.RandomizeInitialSpawns;
begin
end;

procedure TD3FakeMapSteps.SetSkipSpecular(const AValue: Boolean);
begin
end;

procedure TD3FakeMapSteps.ServiceEvents;
begin
end;

{ TTestD3GameCVars }

procedure TTestD3GameCVars.Setup;
begin
  FConsole := TIdTech4Console.Create;
  FConsole.Init;
  FCVars := TD3GameCVars.Create(FConsole.CVars);
  FSettings := FCVars;
end;

procedure TTestD3GameCVars.TearDown;
begin
  FSettings := nil;
  FCVars := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
end;

procedure TTestD3GameCVars.IPredefinitiDovrebberoEssereQuelliDelGioco;
begin
  Assert.AreEqual(1, FSettings.GetSkill);
  Assert.IsTrue(FSettings.GetCinematicEnabled);
  Assert.IsFalse(FSettings.GetIsMultiplayer);
  Assert.IsFalse(FCVars.GetDeveloper);
  Assert.IsFalse(FCVars.GetDebugScript);
  Assert.IsFalse(FCVars.GetDisassemble);
  Assert.IsTrue(Round(FConsole.CVars.Find('g_gravity').GetFloat) = 1066);
end;

procedure TTestD3GameCVars.UnValoreCambiatoNellaConsoleDovrebbeEssereLetto;
begin
  FConsole.CVars.SetCVarString('g_skill', '3');
  FConsole.CVars.SetCVarString('developer', '1');
  Assert.AreEqual(3, FSettings.GetSkill);
  Assert.IsTrue(FCVars.GetDeveloper);
end;

procedure TTestD3GameCVars.UnaVariabileGiaPresenteDovrebbeTenereIlSuoValore;
var
  LOther: ID3GameSettings;
begin
  FConsole.CVars.SetCVarString('g_cinematic', '0');
  LOther := TD3GameCVars.Create(FConsole.CVars, True);
  Assert.IsFalse(LOther.GetCinematicEnabled);
  Assert.IsTrue(LOther.GetIsMultiplayer);
end;

procedure TTestD3GameCVars.GravitaEStaminaDovrebberoFinireNelleVariabili;
begin
  FCVars.SetGravity(800);
  FCVars.SetStamina(12);
  Assert.IsTrue(Round(FConsole.CVars.Find('g_gravity').GetFloat) = 800);
  Assert.IsTrue(Round(FConsole.CVars.Find('pm_stamina').GetFloat) = 12);
end;

procedure TTestD3GameCVars.LaDifficoltaDovrebbeEssereLimitataTraZeroETre;
var
  LSteps: ID3MapSteps;
begin
  LSteps := TD3SkillMapSteps.Create(TD3FakeMapSteps.Create, FCVars);
  LSteps.SetSkill(7);
  Assert.AreEqual(3, FSettings.GetSkill);
  LSteps.SetSkill(-2);
  Assert.AreEqual(0, FSettings.GetSkill);
end;

end.
