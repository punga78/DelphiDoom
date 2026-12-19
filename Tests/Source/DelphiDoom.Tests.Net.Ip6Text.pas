{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the net library - the text of IPv6 addresses           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Net.Ip6Text;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Ip6.Text;

type
  [TestFixture]
  [Category('net')]
  TTestNetIp6Text = class
  strict private
    function Parse(const AText: string): string;
  public
    [Test]
    procedure LaFormaCompressaDovrebbeUsareIlPrimoBloccoPiuLungoDiZeri;
    [Test]
    procedure UnSoloGruppoDiZeriNonDovrebbeEssereCompresso;
    [Test]
    procedure TuttiZeriEILoopbackDovrebberoEssereCompressi;
    [Test]
    procedure LeCifreEsadecimaliDovrebberoEssereMinuscoleSenzaZeriInTesta;
    [Test]
    procedure IlTestoDovrebbeTornareAgliStessiByte;
    [Test]
    procedure UnaCodaIpv4PuntataDovrebbeDareDueGruppi;
    [Test]
    procedure IlTestoMalformatoNonDovrebbeEssereLetto;
    [Test]
    procedure UnIndirizzoConPortaTraParentesiDovrebbeDareLaPorta;
    [Test]
    procedure UnIndirizzoSenzaParentesiNonDovrebbeAvereLaPorta;
    [Test]
    procedure LoScopeNumericoDovrebbeEssereLetto;
    [Test]
    procedure UnaPortaOUnoScopeSbagliatiNonDovrebberoEssereLetti;
    [Test]
    procedure LaFormaConParentesiDovrebbeMostrareScopeEPorta;
  end;

implementation

function TTestNetIp6Text.Parse(const AText: string): string;
var
  LIp: TNetIp6Bytes;
begin
  if TNetIp6Text.TryParse(AText, LIp) then
    Result := TNetIp6Text.Format(LIp)
  else
    Result := '#';
end;

procedure TTestNetIp6Text.LaFormaCompressaDovrebbeUsareIlPrimoBloccoPiuLungoDiZeri;
begin
  Assert.AreEqual('2001:db8::1', Parse('2001:0db8:0000:0000:0000:0000:0000:0001'));
  Assert.AreEqual('1:0:0:2::3', Parse('1:0:0:2:0:0:0:3'));
  Assert.AreEqual('1::2:0:0:3', Parse('1:0:0:0:2:0:0:3'));
  Assert.AreEqual('fe80::', Parse('fe80:0:0:0:0:0:0:0'));
  Assert.AreEqual('::1:2', Parse('0:0:0:0:0:0:1:2'));
end;

procedure TTestNetIp6Text.UnSoloGruppoDiZeriNonDovrebbeEssereCompresso;
begin
  Assert.AreEqual('1:0:2:3:4:5:6:7', Parse('1:0:2:3:4:5:6:7'));
end;

procedure TTestNetIp6Text.TuttiZeriEILoopbackDovrebberoEssereCompressi;
begin
  Assert.AreEqual('::', Parse('::'));
  Assert.AreEqual('::1', Parse('::1'));
  Assert.AreEqual('::1', Parse('0:0:0:0:0:0:0:1'));
end;

procedure TTestNetIp6Text.LeCifreEsadecimaliDovrebberoEssereMinuscoleSenzaZeriInTesta;
begin
  Assert.AreEqual('abcd:ef:1:2:3:4:5:6', Parse('ABCD:00EF:0001:2:3:4:5:6'));
end;

procedure TTestNetIp6Text.IlTestoDovrebbeTornareAgliStessiByte;
var
  LIp: TNetIp6Bytes;
begin
  Assert.IsTrue(TNetIp6Text.TryParse('2001:db8:85a3::8a2e:370:7334', LIp));
  Assert.AreEqual<Integer>($20, LIp[0]);
  Assert.AreEqual<Integer>($01, LIp[1]);
  Assert.AreEqual<Integer>($0D, LIp[2]);
  Assert.AreEqual<Integer>($B8, LIp[3]);
  Assert.AreEqual<Integer>($85, LIp[4]);
  Assert.AreEqual<Integer>($A3, LIp[5]);
  Assert.AreEqual<Integer>(0, LIp[6]);
  Assert.AreEqual<Integer>(0, LIp[7]);
  Assert.AreEqual<Integer>(0, LIp[8]);
  Assert.AreEqual<Integer>($8A, LIp[10]);
  Assert.AreEqual<Integer>($34, LIp[15]);
  Assert.AreEqual('2001:db8:85a3::8a2e:370:7334', TNetIp6Text.Format(LIp));
end;

procedure TTestNetIp6Text.UnaCodaIpv4PuntataDovrebbeDareDueGruppi;
var
  LIp: TNetIp6Bytes;
begin
  Assert.IsTrue(TNetIp6Text.TryParse('::ffff:192.168.1.2', LIp));
  Assert.AreEqual<Integer>($FF, LIp[10]);
  Assert.AreEqual<Integer>($FF, LIp[11]);
  Assert.AreEqual<Integer>(192, LIp[12]);
  Assert.AreEqual<Integer>(168, LIp[13]);
  Assert.AreEqual<Integer>(1, LIp[14]);
  Assert.AreEqual<Integer>(2, LIp[15]);
  Assert.AreEqual('#', Parse('::1.2.3.256'), 'quarto numero fuori misura');
  Assert.AreEqual('#', Parse('1.2.3.4::'), 'la coda puntata sta in fondo');
end;

procedure TTestNetIp6Text.IlTestoMalformatoNonDovrebbeEssereLetto;
begin
  Assert.AreEqual('#', Parse(''));
  Assert.AreEqual('#', Parse(':'));
  Assert.AreEqual('#', Parse(':::'));
  Assert.AreEqual('#', Parse('1::2::3'));
  Assert.AreEqual('#', Parse('1:2:3:4:5:6:7'), 'sette gruppi senza ::');
  Assert.AreEqual('#', Parse('1:2:3:4:5:6:7:8:9'));
  Assert.AreEqual('#', Parse('1:2:3:4:5:6:7::8'), ':: al posto di zero gruppi');
  Assert.AreEqual('#', Parse('12345::1'), 'cinque cifre');
  Assert.AreEqual('#', Parse('g::1'));
  Assert.AreEqual('#', Parse('1:2:3:4:5:6:7:'), 'due punti finali');
  Assert.AreEqual('#', Parse(':1:2:3:4:5:6:7'), 'due punti iniziali');
  Assert.AreEqual('#', Parse('[::1]'), 'le parentesi non sono dell''indirizzo');
  Assert.AreEqual('#', Parse('::1%3'), 'lo scope non e'' dell''indirizzo');
end;

procedure TTestNetIp6Text.UnIndirizzoConPortaTraParentesiDovrebbeDareLaPorta;
var
  LAddress: TNetDatagramAddress6;
  LHasPort: Boolean;
begin
  Assert.IsTrue(TNetIp6Text.TryParseEndpoint('[2001:db8::1]:27960', LAddress, LHasPort));
  Assert.IsTrue(LHasPort);
  Assert.AreEqual<Integer>(27960, LAddress.Port);
  Assert.AreEqual<Integer>(1, LAddress.Ip[15]);
  Assert.IsTrue(TNetIp6Text.TryParseEndpoint('[::1]', LAddress, LHasPort));
  Assert.IsFalse(LHasPort);
  Assert.AreEqual<Integer>(0, LAddress.Port);
end;

procedure TTestNetIp6Text.UnIndirizzoSenzaParentesiNonDovrebbeAvereLaPorta;
var
  LAddress: TNetDatagramAddress6;
  LHasPort: Boolean;
begin
  Assert.IsTrue(TNetIp6Text.TryParseEndpoint('fe80::1', LAddress, LHasPort));
  Assert.IsFalse(LHasPort);
  // without brackets the last number is a group of the address, not a port
  Assert.IsTrue(TNetIp6Text.TryParseEndpoint('::1:2796', LAddress, LHasPort));
  Assert.IsFalse(LHasPort);
  Assert.AreEqual<Integer>($27, LAddress.Ip[14]);
  Assert.AreEqual<Integer>($96, LAddress.Ip[15]);
end;

procedure TTestNetIp6Text.LoScopeNumericoDovrebbeEssereLetto;
var
  LAddress: TNetDatagramAddress6;
  LHasPort: Boolean;
begin
  Assert.IsTrue(TNetIp6Text.TryParseEndpoint('[fe80::1%12]:100', LAddress, LHasPort));
  Assert.AreEqual<Cardinal>(12, LAddress.ScopeId);
  Assert.AreEqual<Integer>(100, LAddress.Port);
  Assert.IsTrue(TNetIp6Text.TryParseEndpoint('fe80::1%7', LAddress, LHasPort));
  Assert.AreEqual<Cardinal>(7, LAddress.ScopeId);
end;

procedure TTestNetIp6Text.UnaPortaOUnoScopeSbagliatiNonDovrebberoEssereLetti;
var
  LAddress: TNetDatagramAddress6;
  LHasPort: Boolean;
begin
  Assert.IsFalse(TNetIp6Text.TryParseEndpoint('[::1]:65536', LAddress, LHasPort));
  Assert.IsFalse(TNetIp6Text.TryParseEndpoint('[::1]:', LAddress, LHasPort));
  Assert.IsFalse(TNetIp6Text.TryParseEndpoint('[::1]:abc', LAddress, LHasPort));
  Assert.IsFalse(TNetIp6Text.TryParseEndpoint('[::1]x', LAddress, LHasPort));
  Assert.IsFalse(TNetIp6Text.TryParseEndpoint('[::1', LAddress, LHasPort));
  Assert.IsFalse(TNetIp6Text.TryParseEndpoint('fe80::1%eth0', LAddress, LHasPort), 'nome d''interfaccia');
  Assert.IsFalse(TNetIp6Text.TryParseEndpoint('fe80::1%', LAddress, LHasPort));
  Assert.IsFalse(LHasPort);
  Assert.IsTrue(LAddress.Same(Default(TNetDatagramAddress6)), 'dopo un errore l''indirizzo e'' vuoto');
end;

procedure TTestNetIp6Text.LaFormaConParentesiDovrebbeMostrareScopeEPorta;
var
  LAddress: TNetDatagramAddress6;
begin
  Assert.AreEqual('[::1]:27960', TNetIp6Text.FormatEndpoint(TNetDatagramAddress6.Loopback(27960)));
  LAddress := TNetDatagramAddress6.AllNodes(5, 4000);
  Assert.AreEqual('[ff02::1%5]:4000', TNetIp6Text.FormatEndpoint(LAddress));
end;

end.
