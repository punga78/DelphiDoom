{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the platform library - the text of a clipboard block  }
{  (the clipboard of the machine is never opened)                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Platform.WindowsClipboard;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Platform')]
  TTestWindowsClipboardText = class
  public
    [Test]
    procedure DovrebbeFermarsiAlPrimoNul;
    [Test]
    procedure SenzaNulDovrebbeLasciareLUltimoByte;
    [Test]
    procedure UnBloccoVuotoDovrebbeDareUnTestoVuoto;
  end;

implementation

uses
  DelphiDoom.Platform.WindowsClipboard;

{ TTestWindowsClipboardText }

procedure TTestWindowsClipboardText.DovrebbeFermarsiAlPrimoNul;
const
  BLOCK: AnsiString = 'uno'#0'due';
begin
  Assert.AreEqual('uno', string(TWindowsClipboardText.TextOf(PAnsiChar(BLOCK), Length(BLOCK))));
end;

procedure TTestWindowsClipboardText.SenzaNulDovrebbeLasciareLUltimoByte;
const
  BLOCK: AnsiString = 'abcd';
begin
  // Q_strncpyz(data, cliptext, GlobalSize): al piu' GlobalSize - 1 caratteri
  Assert.AreEqual('abc', string(TWindowsClipboardText.TextOf(PAnsiChar(BLOCK), Length(BLOCK))));
end;

procedure TTestWindowsClipboardText.UnBloccoVuotoDovrebbeDareUnTestoVuoto;
begin
  Assert.AreEqual('', string(TWindowsClipboardText.TextOf(nil, 0)));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestWindowsClipboardText);

end.
