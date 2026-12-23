{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the enemy lists of the       }
{  actors                                                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.EnemyLists;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.EnemyList.Intf;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameEnemyLists = class
  strict private
    FLists: ID3EnemyLists;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareUnaListaVuotaSenzaNemici;
    [Test]
    procedure DovrebbeTenereLOrdineDiAggiunta;
    [Test]
    procedure AggiungereDiNuovoDovrebbePortareInFondo;
    [Test]
    procedure UnNemicoDovrebbeStareInUnaListaSola;
    [Test]
    procedure RimuovereDovrebbeTogliereLaTestaEIlNodo;
    [Test]
    procedure RimuovereUnoFuoriListaNonDovrebbeFareNulla;
    [Test]
    procedure IlRiferimentoZeroNonDovrebbeEntrare;
    [Test]
    procedure ClearDovrebbeSvuotareTutto;
  end;

implementation

uses
  DelphiDoom.D3Game.EnemyLists;

const
  TARGET_A = 101;
  TARGET_B = 102;
  ENEMY_1 = 201;
  ENEMY_2 = 202;
  ENEMY_3 = 203;

procedure TTestD3GameEnemyLists.Setup;
begin
  FLists := TD3EnemyLists.Create;
end;

procedure TTestD3GameEnemyLists.TearDown;
begin
  FLists := nil;
end;

procedure TTestD3GameEnemyLists.DovrebbeDareUnaListaVuotaSenzaNemici;
begin
  Assert.AreEqual<Integer>(0, Length(FLists.GetEnemies(TARGET_A)));
  Assert.AreEqual(0, FLists.ListHead(ENEMY_1));
end;

procedure TTestD3GameEnemyLists.DovrebbeTenereLOrdineDiAggiunta;
var
  LEnemies: TArray<Integer>;
begin
  FLists.AddToEnd(ENEMY_2, TARGET_A);
  FLists.AddToEnd(ENEMY_1, TARGET_A);
  FLists.AddToEnd(ENEMY_3, TARGET_A);
  LEnemies := FLists.GetEnemies(TARGET_A);
  Assert.AreEqual<Integer>(3, Length(LEnemies));
  Assert.AreEqual(ENEMY_2, LEnemies[0]);
  Assert.AreEqual(ENEMY_1, LEnemies[1]);
  Assert.AreEqual(ENEMY_3, LEnemies[2]);
  Assert.AreEqual(TARGET_A, FLists.ListHead(ENEMY_1));
end;

procedure TTestD3GameEnemyLists.AggiungereDiNuovoDovrebbePortareInFondo;
var
  LEnemies: TArray<Integer>;
begin
  FLists.AddToEnd(ENEMY_1, TARGET_A);
  FLists.AddToEnd(ENEMY_2, TARGET_A);
  FLists.AddToEnd(ENEMY_1, TARGET_A);
  LEnemies := FLists.GetEnemies(TARGET_A);
  Assert.AreEqual<Integer>(2, Length(LEnemies));
  Assert.AreEqual(ENEMY_2, LEnemies[0]);
  Assert.AreEqual(ENEMY_1, LEnemies[1]);
end;

procedure TTestD3GameEnemyLists.UnNemicoDovrebbeStareInUnaListaSola;
begin
  FLists.AddToEnd(ENEMY_1, TARGET_A);
  FLists.AddToEnd(ENEMY_1, TARGET_B);
  Assert.AreEqual<Integer>(0, Length(FLists.GetEnemies(TARGET_A)));
  Assert.AreEqual<Integer>(1, Length(FLists.GetEnemies(TARGET_B)));
  Assert.AreEqual(TARGET_B, FLists.ListHead(ENEMY_1));
end;

procedure TTestD3GameEnemyLists.RimuovereDovrebbeTogliereLaTestaEIlNodo;
begin
  FLists.AddToEnd(ENEMY_1, TARGET_A);
  FLists.AddToEnd(ENEMY_2, TARGET_A);
  FLists.Remove(ENEMY_1);
  Assert.AreEqual(0, FLists.ListHead(ENEMY_1));
  Assert.AreEqual<Integer>(1, Length(FLists.GetEnemies(TARGET_A)));
  Assert.AreEqual(ENEMY_2, FLists.GetEnemies(TARGET_A)[0]);
end;

procedure TTestD3GameEnemyLists.RimuovereUnoFuoriListaNonDovrebbeFareNulla;
begin
  FLists.AddToEnd(ENEMY_1, TARGET_A);
  FLists.Remove(ENEMY_2);
  Assert.AreEqual<Integer>(1, Length(FLists.GetEnemies(TARGET_A)));
end;

procedure TTestD3GameEnemyLists.IlRiferimentoZeroNonDovrebbeEntrare;
begin
  FLists.AddToEnd(0, TARGET_A);
  FLists.AddToEnd(ENEMY_1, 0);
  Assert.AreEqual<Integer>(0, Length(FLists.GetEnemies(TARGET_A)));
  Assert.AreEqual(0, FLists.ListHead(ENEMY_1));
end;

procedure TTestD3GameEnemyLists.ClearDovrebbeSvuotareTutto;
begin
  FLists.AddToEnd(ENEMY_1, TARGET_A);
  FLists.AddToEnd(ENEMY_2, TARGET_B);
  FLists.Clear;
  Assert.AreEqual<Integer>(0, Length(FLists.GetEnemies(TARGET_A)));
  Assert.AreEqual<Integer>(0, Length(FLists.GetEnemies(TARGET_B)));
  Assert.AreEqual(0, FLists.ListHead(ENEMY_2));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameEnemyLists);

end.
