{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of TGameHostWinKeyboard                              }
{  No key is pressed: the test writes the keyboard state of its own thread     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.GameHost.Keyboard;
{$I DelphiDoom.Tests.inc}

interface

uses
  Winapi.Windows, DUnitX.TestFramework, DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf,
  DelphiDoom.GameHost.Win.Keyboard;

type
  [TestFixture]
  [Category('GameHost')]
  TTestGameHostWinKeyboard = class
  strict private
    FSaved: TKeyboardState;
    FKeyboard: IGameHostKeyboard;
    procedure Hold(const AVirtualKeys: array of Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure NonDovrebbeDareModificatoriSeNessunTastoEPremuto;
    [Test]
    procedure DovrebbeDareIlModificatoreTenutoPremuto;
    [Test]
    procedure DovrebbeDareTuttiIModificatoriInsieme;
    [Test]
    procedure DovrebbeDareIlCarattereDelloSpazio;
    [Test]
    procedure NonDovrebbeDareCarattereAiTastiDiControllo;
    [Test]
    procedure NonDovrebbeDareCarattereAiTastiFunzione;
  end;

implementation

procedure TTestGameHostWinKeyboard.Setup;
begin
  GetKeyboardState(FSaved);
  Hold([]);
  FKeyboard := TGameHostWinKeyboard.Create;
end;

procedure TTestGameHostWinKeyboard.TearDown;
begin
  FKeyboard := nil;
  SetKeyboardState(FSaved);
end;

procedure TTestGameHostWinKeyboard.Hold(const AVirtualKeys: array of Integer);
var
  LState: TKeyboardState;
  LKey: Integer;
begin
  FillChar(LState, SizeOf(LState), 0);
  for LKey in AVirtualKeys do
    LState[LKey] := $80;
  SetKeyboardState(LState);
end;

procedure TTestGameHostWinKeyboard.NonDovrebbeDareModificatoriSeNessunTastoEPremuto;
begin
  Assert.IsTrue(FKeyboard.Modifiers = []);
end;

procedure TTestGameHostWinKeyboard.DovrebbeDareIlModificatoreTenutoPremuto;
begin
  Hold([VK_SHIFT]);
  Assert.IsTrue(FKeyboard.Modifiers = [hmShift]);
  Hold([VK_CONTROL]);
  Assert.IsTrue(FKeyboard.Modifiers = [hmControl]);
  Hold([VK_MENU]);
  Assert.IsTrue(FKeyboard.Modifiers = [hmAlt]);
end;

procedure TTestGameHostWinKeyboard.DovrebbeDareTuttiIModificatoriInsieme;
begin
  Hold([VK_SHIFT, VK_CONTROL, VK_MENU]);
  Assert.IsTrue(FKeyboard.Modifiers = [hmShift, hmControl, hmAlt]);
end;

procedure TTestGameHostWinKeyboard.DovrebbeDareIlCarattereDelloSpazio;
begin
  // lo spazio e' uguale in ogni disposizione di tastiera
  Assert.AreEqual(Cardinal(32), FKeyboard.CharacterOf(VK_SPACE, MapVirtualKey(VK_SPACE, 0)));
end;

procedure TTestGameHostWinKeyboard.NonDovrebbeDareCarattereAiTastiDiControllo;
begin
  Assert.AreEqual(Cardinal(0), FKeyboard.CharacterOf(VK_RETURN, MapVirtualKey(VK_RETURN, 0)));
  Assert.AreEqual(Cardinal(0), FKeyboard.CharacterOf(VK_ESCAPE, MapVirtualKey(VK_ESCAPE, 0)));
end;

procedure TTestGameHostWinKeyboard.NonDovrebbeDareCarattereAiTastiFunzione;
begin
  Assert.AreEqual(Cardinal(0), FKeyboard.CharacterOf(VK_F1, MapVirtualKey(VK_F1, 0)));
end;

end.
