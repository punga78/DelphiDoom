{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - TD3ViewKeyMap                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.View.KeyMap;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Doom3.View.Types, DelphiDoom.Doom3.View.KeyMap,
  DelphiDoom.Tests.Doom3.View.FakeKeys;

type
  /// <summary>The keys of the viewer</summary>
  [TestFixture]
  [Category('Doom3View')]
  TTestD3ViewKeyMap = class
  strict private
    function Read(const AKeys: array of Byte): TD3ViewInput;
  public
    [Test]
    procedure DovrebbeLeggereIlMovimentoEMaiusc;
    [Test]
    procedure DovrebbeAnnullareITastiOpposti;
    [Test]
    procedure DovrebbeChiedereDiUscireConEsc;
  end;

implementation

function TTestD3ViewKeyMap.Read(const AKeys: array of Byte): TD3ViewInput;
var
  LKeys: TD3ViewFakeKeys;
  LMap: TD3ViewKeyMap;
  LKey: Byte;
begin
  LKeys := TD3ViewFakeKeys.Create;
  LMap := TD3ViewKeyMap.Create(LKeys);
  try
    for LKey in AKeys do
      LKeys.Press(LKey);
    Result := LMap.Read;
  finally
    LMap.Free;
  end;
end;

procedure TTestD3ViewKeyMap.DovrebbeLeggereIlMovimentoEMaiusc;
var
  LInput: TD3ViewInput;
begin
  LInput := Read([Ord('W'), Ord('A'), Ord('C'), $10]);
  Assert.AreEqual(1, LInput.Forward);
  Assert.AreEqual(-1, LInput.Right);
  Assert.AreEqual(-1, LInput.Up);
  Assert.IsTrue(LInput.Fast);
  Assert.IsFalse(LInput.Quit);
end;

procedure TTestD3ViewKeyMap.DovrebbeAnnullareITastiOpposti;
var
  LInput: TD3ViewInput;
begin
  LInput := Read([Ord('W'), Ord('S'), Ord('D'), $20]);
  Assert.AreEqual(0, LInput.Forward);
  Assert.AreEqual(1, LInput.Right);
  Assert.AreEqual(1, LInput.Up);
end;

procedure TTestD3ViewKeyMap.DovrebbeChiedereDiUscireConEsc;
begin
  Assert.IsTrue(Read([$1B]).Quit);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3ViewKeyMap);

end.
