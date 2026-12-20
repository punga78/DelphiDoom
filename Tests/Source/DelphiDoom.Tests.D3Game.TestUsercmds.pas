{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the moves of the synthetic   }
{  usercmd                                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.TestUsercmds;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.D3Game.TestUsercmds;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameTestUsercmds = class
  strict private
    FUsercmds: TD3TestUsercmds;
    FUsercmdsReference: IInterface;
    FArgs: TIdCmdArgs;
    function Execute(const ACommand: string): Boolean;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure AvantiDestraESuDovrebberoRestareNelComando;
    [Test]
    procedure UnaMossaOltreIlLimiteDovrebbeEssereTagliataA127;
    [Test]
    procedure RunDovrebbeTenerePremutoIlTastoDellaCorsa;
    [Test]
    procedure ClearDovrebbeRilasciareAncheLeMosse;
    [Test]
    procedure UnaMossaSenzaNumeroDovrebbeEssereRifiutata;
  end;

implementation

uses
  DelphiDoom.D3Host.Input.Types;

procedure TTestD3GameTestUsercmds.Setup;
begin
  FUsercmds := TD3TestUsercmds.Create;
  FUsercmdsReference := FUsercmds;
  FArgs := TIdCmdArgs.Create;
end;

procedure TTestD3GameTestUsercmds.TearDown;
begin
  FArgs.Free;
  FUsercmdsReference := nil;
end;

function TTestD3GameTestUsercmds.Execute(const ACommand: string): Boolean;
begin
  FArgs.TokenizeString(AnsiString(ACommand), False);
  Result := FUsercmds.Execute(FArgs);
end;

procedure TTestD3GameTestUsercmds.AvantiDestraESuDovrebberoRestareNelComando;
var
  LCmd: TD3Usercmd;
begin
  Assert.IsTrue(Execute('testUsercmd forward 127'));
  Assert.IsTrue(Execute('testUsercmd right -64'));
  Assert.IsTrue(Execute('testUsercmd up 127'));
  LCmd := FUsercmds.TicCmd(7);
  Assert.AreEqual(127, Integer(LCmd.ForwardMove));
  Assert.AreEqual(-64, Integer(LCmd.RightMove));
  Assert.AreEqual(127, Integer(LCmd.UpMove));
  Assert.AreEqual(7, LCmd.GameFrame);
  // a second tic holds the same moves
  Assert.AreEqual(127, Integer(FUsercmds.TicCmd(8).ForwardMove));
end;

procedure TTestD3GameTestUsercmds.UnaMossaOltreIlLimiteDovrebbeEssereTagliataA127;
begin
  Assert.IsTrue(Execute('testUsercmd forward 300'));
  Assert.IsTrue(Execute('testUsercmd up -200'));
  Assert.AreEqual(127, Integer(FUsercmds.TicCmd(0).ForwardMove));
  Assert.AreEqual(-127, Integer(FUsercmds.TicCmd(0).UpMove));
end;

procedure TTestD3GameTestUsercmds.RunDovrebbeTenerePremutoIlTastoDellaCorsa;
begin
  Assert.IsTrue(Execute('testUsercmd run 1'));
  Assert.AreEqual(Integer(BUTTON_RUN), Integer(FUsercmds.TicCmd(0).Buttons));
  Assert.IsTrue(Execute('testUsercmd run 0'));
  Assert.AreEqual(0, Integer(FUsercmds.TicCmd(0).Buttons));
end;

procedure TTestD3GameTestUsercmds.ClearDovrebbeRilasciareAncheLeMosse;
var
  LCmd: TD3Usercmd;
begin
  Execute('testUsercmd forward 127');
  Execute('testUsercmd up -127');
  Execute('testUsercmd attack 1');
  Assert.IsTrue(Execute('testUsercmd clear'));
  LCmd := FUsercmds.TicCmd(0);
  Assert.AreEqual(0, Integer(LCmd.ForwardMove));
  Assert.AreEqual(0, Integer(LCmd.UpMove));
  Assert.AreEqual(0, Integer(LCmd.Buttons));
end;

procedure TTestD3GameTestUsercmds.UnaMossaSenzaNumeroDovrebbeEssereRifiutata;
begin
  Assert.IsFalse(Execute('testUsercmd forward'));
  Assert.IsFalse(Execute('testUsercmd forward avanti'));
  Assert.AreEqual(0, Integer(FUsercmds.TicCmd(0).ForwardMove));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameTestUsercmds);

end.
