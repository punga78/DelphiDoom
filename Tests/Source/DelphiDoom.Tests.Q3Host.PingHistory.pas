{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the ping of a client      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.PingHistory;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3PingHistory = class
  public
    [Test]
    procedure SenzaRisposteDovrebbeValere999;
    [Test]
    procedure DovrebbeDareLaMediaDeiMessaggiConfermati;
    [Test]
    procedure UnaSecondaConfermaDovrebbeRiscrivereIlTempo;
    [Test]
    procedure UnMessaggioNuovoNelloStessoPostoDovrebbeAzzerareLaConferma;
    [Test]
    procedure IlPingDovrebbeFermarsiA999;
  end;

implementation

uses
  DelphiDoom.Q3Host.PingHistory;

procedure TTestQ3PingHistory.SenzaRisposteDovrebbeValere999;
var
  LHistory: TQ3PingHistory;
begin
  LHistory := Default(TQ3PingHistory);
  Assert.AreEqual<Integer>(999, LHistory.Average);
  LHistory.MessageSent(1, 100);
  Assert.AreEqual<Integer>(999, LHistory.Average);
end;

procedure TTestQ3PingHistory.DovrebbeDareLaMediaDeiMessaggiConfermati;
var
  LHistory: TQ3PingHistory;
begin
  LHistory := Default(TQ3PingHistory);
  LHistory.MessageSent(1, 100);
  LHistory.MessageSent(2, 150);
  LHistory.MessageSent(3, 200);
  LHistory.MessageAcknowledged(1, 150);
  LHistory.MessageAcknowledged(2, 250);
  // (50 + 100) / 2
  Assert.AreEqual<Integer>(75, LHistory.Average);
end;

procedure TTestQ3PingHistory.UnaSecondaConfermaDovrebbeRiscrivereIlTempo;
var
  LHistory: TQ3PingHistory;
begin
  LHistory := Default(TQ3PingHistory);
  LHistory.MessageSent(1, 100);
  LHistory.MessageAcknowledged(1, 100);
  LHistory.MessageAcknowledged(1, 150);
  Assert.AreEqual<Integer>(50, LHistory.Average);
end;

procedure TTestQ3PingHistory.UnMessaggioNuovoNelloStessoPostoDovrebbeAzzerareLaConferma;
var
  LHistory: TQ3PingHistory;
begin
  LHistory := Default(TQ3PingHistory);
  LHistory.MessageSent(1, 100);
  LHistory.MessageAcknowledged(1, 150);
  // PACKET_BACKUP messages later
  LHistory.MessageSent(33, 2000);
  Assert.AreEqual<Integer>(999, LHistory.Average);
end;

procedure TTestQ3PingHistory.IlPingDovrebbeFermarsiA999;
var
  LHistory: TQ3PingHistory;
begin
  LHistory := Default(TQ3PingHistory);
  LHistory.MessageSent(1, 100);
  LHistory.MessageAcknowledged(1, 5000);
  Assert.AreEqual<Integer>(999, LHistory.Average);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3PingHistory);

end.
