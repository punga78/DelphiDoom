{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the redirection of the    }
{  console (the sizes and the flushes are compared with the C in AdminParity)  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.PrintRedirect;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Q3Host.PrintRedirect.Intf;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3PrintRedirect = class
  strict private
    FRedirect: IQ3PrintRedirect;
    FFlushed: string;
    procedure Start(ACapacity: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaRedirezioneIlTestoNonDovrebbeEssereTrattenuto;
    [Test]
    procedure UnTestoPiuLungoDelBufferDovrebbeEssereTagliato;
    [Test]
    procedure QuelloCheStampaLoScaricoDovrebbeAndareAllaConsole;
    [Test]
    procedure SenzaScaricoNonDovrebbePartire;
  end;

implementation

uses
  DelphiDoom.Q3Host.PrintRedirect;

procedure TTestQ3PrintRedirect.Setup;
begin
  FRedirect := TQ3PrintRedirect.Create;
  FFlushed := '';
end;

procedure TTestQ3PrintRedirect.TearDown;
begin
  FRedirect := nil;
end;

procedure TTestQ3PrintRedirect.Start(ACapacity: Integer);
begin
  FRedirect.Start(ACapacity,
    procedure(AText: AnsiString)
    begin
      FFlushed := FFlushed + '[' + string(AText) + ']';
    end);
end;

procedure TTestQ3PrintRedirect.SenzaRedirezioneIlTestoNonDovrebbeEssereTrattenuto;
begin
  FRedirect.Stop;
  Assert.IsFalse(FRedirect.Capture('a'));
  Start(8);
  Assert.IsTrue(FRedirect.Capture('a'));
  FRedirect.Stop;
  Assert.AreEqual('[a]', FFlushed);
  Assert.IsFalse(FRedirect.Capture('b'));
end;

procedure TTestQ3PrintRedirect.UnTestoPiuLungoDelBufferDovrebbeEssereTagliato;
begin
  Start(8);
  Assert.IsTrue(FRedirect.Capture('0123456789'));
  FRedirect.Stop;
  // the empty buffer is flushed first, as in the C
  Assert.AreEqual('[][0123456]', FFlushed);
end;

procedure TTestQ3PrintRedirect.QuelloCheStampaLoScaricoDovrebbeAndareAllaConsole;
var
  LCaptured: Boolean;
begin
  LCaptured := True;
  FRedirect.Start(8,
    procedure(AText: AnsiString)
    begin
      LCaptured := FRedirect.Capture('x');
    end);
  FRedirect.Stop;
  Assert.IsFalse(LCaptured);
end;

procedure TTestQ3PrintRedirect.SenzaScaricoNonDovrebbePartire;
begin
  Assert.WillRaise(
    procedure
    begin
      FRedirect.Start(8, nil);
    end, EArgumentNilException);
end;

end.
