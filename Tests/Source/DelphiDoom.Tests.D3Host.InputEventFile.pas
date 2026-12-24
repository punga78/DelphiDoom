{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 host library - the file of recorded input   }
{  events                                                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Host.InputEventFile;

{$I DelphiDoom.D3Host.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Host')]
  TTestD3HostInputEventFile = class
  public
    [Test]
    procedure DovrebbeLeggereOgniTipoDiEvento;
    [Test]
    procedure DovrebbeSaltareRigheVuoteECommenti;
    [Test]
    [TestCase('TastoSconosciuto', '1 key nokey down')]
    [TestCase('StatoSbagliato', '1 key w pressed')]
    [TestCase('PulsanteFuoriIntervallo', '1 button 9 down')]
    [TestCase('NumeroMancante', '1 mouse 3')]
    [TestCase('EventoSconosciuto', '1 jump 1')]
    [TestCase('FotogrammaNonNumero', 'x key w down')]
    [TestCase('FotogrammaZero', '0 key w down')]
    [TestCase('SoloIlFotogramma', '3')]
    procedure DovrebbeRifiutareUnaRigaSbagliata(const ALine: string);
    [Test]
    procedure DovrebbeRifiutareIFotogrammiCheTornanoIndietro;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Host.Types, DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Host.InputFeed.Types,
  DelphiDoom.D3Host.InputEventFile;

procedure TTestD3HostInputEventFile.DovrebbeLeggereOgniTipoDiEvento;
var
  LEvents: TArray<TD3InputEvent>;
begin
  LEvents := TD3InputEventFile.Parse('1 key w down'#10'2 key SHIFT up'#10'2 char 97'#10'3 mouse -4 7'#10 +
    '4 button 2 down'#10'5 wheel -3'#10);
  Assert.AreEqual(6, Integer(Length(LEvents)));
  Assert.AreEqual(1, LEvents[0].Frame);
  Assert.IsTrue(LEvents[0].Kind = iekKey);
  Assert.AreEqual(Integer(Ord('w')), LEvents[0].Value);
  Assert.AreEqual(1, LEvents[0].Value2);
  Assert.AreEqual(K_SHIFT, LEvents[1].Value);
  Assert.AreEqual(0, LEvents[1].Value2);
  Assert.IsTrue(LEvents[2].Kind = iekChar);
  Assert.AreEqual(97, LEvents[2].Value);
  Assert.IsTrue(LEvents[3].Kind = iekMouseMove);
  Assert.AreEqual(-4, LEvents[3].Value);
  Assert.AreEqual(7, LEvents[3].Value2);
  Assert.IsTrue(LEvents[4].Kind = iekMouseButton);
  Assert.AreEqual(2, LEvents[4].Value);
  Assert.AreEqual(1, LEvents[4].Value2);
  Assert.IsTrue(LEvents[5].Kind = iekWheel);
  Assert.AreEqual(-3, LEvents[5].Value);
  Assert.AreEqual(5, LEvents[5].Frame);
end;

procedure TTestD3HostInputEventFile.DovrebbeSaltareRigheVuoteECommenti;
var
  LEvents: TArray<TD3InputEvent>;
begin
  LEvents := TD3InputEventFile.Parse('# a recording'#13#10#13#10'  7'#9'key'#9'a down   # the left'#13#10'   '#13#10);
  Assert.AreEqual(1, Integer(Length(LEvents)));
  Assert.AreEqual(7, LEvents[0].Frame);
  Assert.AreEqual(Integer(Ord('a')), LEvents[0].Value);
end;

procedure TTestD3HostInputEventFile.DovrebbeRifiutareUnaRigaSbagliata(const ALine: string);
var
  LMessage: string;
begin
  LMessage := '';
  try
    TD3InputEventFile.Parse('1 key w down'#10 + AnsiString(ALine) + #10);
  except
    on E: ED3HostException do
      LMessage := E.Message;
  end;
  // the number of the line comes first
  Assert.IsTrue(LMessage.StartsWith('input events, line 2: '), LMessage);
end;

procedure TTestD3HostInputEventFile.DovrebbeRifiutareIFotogrammiCheTornanoIndietro;
var
  LRaised: Boolean;
begin
  LRaised := False;
  try
    TD3InputEventFile.Parse('5 key w down'#10'4 key w up'#10);
  except
    on ED3HostException do
      LRaised := True;
  end;
  Assert.IsTrue(LRaised);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3HostInputEventFile);

end.
