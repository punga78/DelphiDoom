{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the pins of the server on }
{  the table of the IPv6 peers                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.PeerPins;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Net.Q3.Types, DelphiDoom.Q3Host.PacketChannel.Intf,
  DelphiDoom.Q3Host.PeerAddressTable, DelphiDoom.Q3Host.PeerPins;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3PeerTablePins = class
  strict private
    FTable: TQ3PeerAddressTable;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaTabellaDovrebbeDareEccezione;
    [Test]
    procedure PinERilascioDovrebberoArrivareAllaTabella;
  end;

implementation

uses
  DelphiDoom.Net.Q3.AddressEx.Types, DelphiDoom.Q3Host.NetAddressEx;

procedure TTestQ3PeerTablePins.Setup;
begin
  FTable := TQ3PeerAddressTable.Create;
end;

procedure TTestQ3PeerTablePins.TearDown;
begin
  FTable.Free;
end;

procedure TTestQ3PeerTablePins.SenzaTabellaDovrebbeDareEccezione;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3PeerTablePins.Create(nil).Free;
    end, EArgumentNilException);
end;

procedure TTestQ3PeerTablePins.PinERilascioDovrebberoArrivareAllaTabella;
var
  LPins: IQ3PeerPins;
  LAddress: TQ3NetAddressEx;
  LLegacy: TQ3NetAddress;
begin
  LAddress := TQ3NetAddressesEx.OfType(naxIp6);
  LAddress.Ip6[0] := $FE;
  LAddress.Ip6[15] := 2;
  Assert.IsTrue(FTable.Map(LAddress, LLegacy));
  LPins := TQ3PeerTablePins.Create(FTable);
  LPins.Pin(LLegacy);
  Assert.AreEqual(1, FTable.PinnedCount);
  LPins.Release(LLegacy);
  Assert.AreEqual(0, FTable.PinnedCount);
end;

end.
