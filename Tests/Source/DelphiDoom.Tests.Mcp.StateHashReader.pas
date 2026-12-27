{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - ultimo tic di -statehash (DUnitX)         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.StateHashReader;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.GameRun.Types,
  DelphiDoom.Mcp.StateHashReader;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpStateHashReader = class
  public
    [Test]
    procedure DovrebbeLeggereLUltimaRigaDiUnaCorsaVera;
    [Test]
    procedure DovrebbeNonTrovareNullaSenzaRigheDiTic;
    [Test]
    procedure DovrebbeSaltareLeRigheDiDettaglio;
  end;

implementation

const
  // two lines written by Doom32 -statehash (FREEDOOM2.WAD, MAP01, -autodemo 7 100)
  REAL_STATE = '# paritystate v1'#10 +
    'T 98 59060c1fa3c5da61 mobj=5579de38 sector=62232db2 side=da0a1c9f line=9c0e9a8f player=eeba19cc ' +
    'px=-223 py=-16 hp=100 lt=99 th=139 mo=122 rnd=107 prnd=8'#10 +
    'T 99 3bd5ed65ad5a7e33 mobj=9f9724ac sector=19463818 side=8d6c08e0 line=9c0e9a8f player=eeba19cc ' +
    'px=-223 py=-16 hp=100 lt=100 th=139 mo=122 rnd=108 prnd=10'#10;

{ TTestMcpStateHashReader }

procedure TTestMcpStateHashReader.DovrebbeLeggereLUltimaRigaDiUnaCorsaVera;
var
  LState: TMcpGameState;
begin
  LState := TMcpStateHashReader.LastState(REAL_STATE);
  Assert.IsTrue(LState.Found);
  Assert.AreEqual(2, LState.TicCount);
  Assert.AreEqual(99, LState.Tic);
  Assert.AreEqual(-223, LState.X);
  Assert.AreEqual(-16, LState.Y);
  Assert.AreEqual(100, LState.Health);
  Assert.AreEqual(100, LState.LevelTime);
end;

procedure TTestMcpStateHashReader.DovrebbeNonTrovareNullaSenzaRigheDiTic;
begin
  Assert.IsFalse(TMcpStateHashReader.LastState('').Found);
  Assert.IsFalse(TMcpStateHashReader.LastState('# paritystate v1'#10).Found);
end;

procedure TTestMcpStateHashReader.DovrebbeSaltareLeRigheDiDettaglio;
var
  LState: TMcpGameState;
begin
  LState := TMcpStateHashReader.LastState('T 5 0 px=1 py=2 hp=50 lt=6'#13#10'D 5 mobj 0 x 65536'#13#10 +
    'Tx 9 nonsense'#13#10);
  Assert.AreEqual(1, LState.TicCount);
  Assert.AreEqual(5, LState.Tic);
  Assert.AreEqual(50, LState.Health);
end;

end.
