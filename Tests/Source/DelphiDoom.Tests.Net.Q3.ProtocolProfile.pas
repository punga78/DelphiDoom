{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the protocol profile of Quake III (com_protocol)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Net.Q3.ProtocolProfile;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>
  ///   <c>TQ3ProtocolProfile</c>: the protocols a program speaks (68, 70, 71), the demos it plays (66, 67, 68, 70,
  ///   71), the order of CL_WalkDemoExt (of 1.32 for 68, com_protocol first for 70 and 71) and the ".dm_NN" of
  ///   CL_PlayDemo_f
  /// </summary>
  [TestFixture]
  [Category('net')]
  TTestQ3ProtocolProfile = class
  public
    [Test]
    procedure IlProfiloPredefinitoDovrebbeEssereIl68;
    [TestCase('Quake III 1.32', '68,True')]
    [TestCase('OpenArena 0.8.0', '70,True')]
    [TestCase('OpenArena 0.8.8', '71,True')]
    [TestCase('OpenArena 0.7.7', '69,False')]
    [TestCase('Quake III 1.30', '66,False')]
    [TestCase('zero', '0,False')]
    procedure DovrebbeAccettareSoloIProtocolliNoti(AVersion: Integer; AExpected: Boolean);
    [TestCase('Quake III 1.32', '68,master.quake3arena.com')]
    [TestCase('OpenArena 0.8.0', '70,dpmaster.deathmask.net')]
    [TestCase('OpenArena 0.8.8', '71,dpmaster.deathmask.net')]
    procedure IlMasterDovrebbeSeguireIlProtocollo(AVersion: Integer; const AMaster: string);
    [Test]
    procedure UnProtocolloSconosciutoDovrebbeDareIlProfiloPredefinito;
    [TestCase('66', '66,True')]
    [TestCase('67', '67,True')]
    [TestCase('68', '68,True')]
    [TestCase('69', '69,False')]
    [TestCase('70', '70,True')]
    [TestCase('71', '71,True')]
    [TestCase('72', '72,False')]
    procedure DovrebbeRiprodurreLeDemoDeiProtocolliNoti(AProtocol: Integer; AExpected: Boolean);
    [TestCase('68', '68,66 67 68 70 71')]
    [TestCase('70', '70,70 66 67 68 71')]
    [TestCase('71', '71,71 66 67 68 70')]
    procedure IlGiroDelleEstensioniDovrebbeSeguireIlProfilo(AVersion: Integer;
      const AExpected: string);
    [TestCase('minuscolo', 'flyby.dm_70,True,70')]
    [TestCase('maiuscolo', 'FLYBY.DM_71,True,71')]
    [TestCase('senza estensione', 'flyby,False,0')]
    [TestCase('solo estensione', '.dm_68,False,0')]
    [TestCase('non numerica', 'a.dm_xx,True,0')]
    [TestCase('altra estensione', 'a.pk3_71,False,0')]
    procedure DovrebbeLeggereIlProtocolloDallEstensione(const AName: string; AExpected: Boolean;
      AProtocol: Integer);
    [Test]
    procedure UnaDemoNuovaDovrebbeAvereIlProtocolloDelProfilo;
    [TestCase('OpenArena 71', '71,0,True,71,0')]
    [TestCase('ioquake3', '71,68,True,71,68')]
    [TestCase('ioquake3 a 68', '68,68,True,68,0')]
    [TestCase('legacy sconosciuto', '71,67,False,68,0')]
    [TestCase('70 con legacy', '70,68,False,68,0')]
    [TestCase('sconosciuto', '69,0,False,68,0')]
    procedure DovrebbeScegliereIlProfiloDaiDueProtocolli(AVersion, ALegacy: Integer; AExpected: Boolean;
      AProfileVersion, AProfileLegacy: Integer);
    [TestCase('ioquake3 71', '1,71,True,False')]
    [TestCase('ioquake3 legacy', '1,68,True,True')]
    [TestCase('ioquake3 70', '1,70,False,True')]
    [TestCase('ioquake3 zero', '1,0,False,True')]
    [TestCase('OpenArena 71', '0,71,True,True')]
    [TestCase('OpenArena 68', '0,68,False,True')]
    procedure IlConnectDovrebbeScegliereIlCanale(AIoquake3, AVersion: Integer; AExpected, ACompat: Boolean);
    [Test]
    procedure IlGiroDiIoquake3DovrebbeProvarePrimaIlLegacy;
    [Test]
    procedure UnaDemoDiIoquake3InCompatDovrebbeAvereIl68;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Net.Q3.ProtocolProfile;

{ TTestQ3ProtocolProfile }

procedure TTestQ3ProtocolProfile.IlProfiloPredefinitoDovrebbeEssereIl68;
begin
  Assert.AreEqual(68, TQ3ProtocolProfile.Default.Version);
end;

procedure TTestQ3ProtocolProfile.DovrebbeAccettareSoloIProtocolliNoti(AVersion: Integer; AExpected: Boolean);
var
  LProfile: TQ3ProtocolProfile;
begin
  Assert.AreEqual(AExpected, TQ3ProtocolProfile.IsSupported(AVersion));
  Assert.AreEqual(AExpected, TQ3ProtocolProfile.TryForVersion(AVersion, LProfile));
  if AExpected then
    Assert.AreEqual(AVersion, LProfile.Version);
end;

procedure TTestQ3ProtocolProfile.UnProtocolloSconosciutoDovrebbeDareIlProfiloPredefinito;
var
  LProfile: TQ3ProtocolProfile;
begin
  Assert.IsFalse(TQ3ProtocolProfile.TryForVersion(69, LProfile));
  Assert.AreEqual(68, LProfile.Version);
end;

procedure TTestQ3ProtocolProfile.DovrebbeRiprodurreLeDemoDeiProtocolliNoti(AProtocol: Integer; AExpected: Boolean);
begin
  Assert.AreEqual(AExpected, TQ3ProtocolProfile.CanPlayDemo(AProtocol));
end;

procedure TTestQ3ProtocolProfile.IlGiroDelleEstensioniDovrebbeSeguireIlProfilo(AVersion: Integer;
  const AExpected: string);
var
  LProfile: TQ3ProtocolProfile;
  LText: string;
  LProtocol: Integer;
begin
  Assert.IsTrue(TQ3ProtocolProfile.TryForVersion(AVersion, LProfile));
  LText := '';
  for LProtocol in LProfile.DemoWalkOrder do
    LText := LText + ' ' + IntToStr(LProtocol);
  Assert.AreEqual(AExpected, Trim(LText));
end;

procedure TTestQ3ProtocolProfile.DovrebbeLeggereIlProtocolloDallEstensione(const AName: string; AExpected: Boolean;
  AProtocol: Integer);
var
  LProtocol: Integer;
begin
  Assert.AreEqual(AExpected, TQ3ProtocolProfile.TryDemoExtension(AName, LProtocol));
  Assert.AreEqual(AProtocol, LProtocol);
end;

procedure TTestQ3ProtocolProfile.UnaDemoNuovaDovrebbeAvereIlProtocolloDelProfilo;
var
  LProfile: TQ3ProtocolProfile;
begin
  Assert.AreEqual('demos/demo0000.dm_68', TQ3ProtocolProfile.Default.RecordFileName('demo0000'));
  Assert.IsTrue(TQ3ProtocolProfile.TryForVersion(71, LProfile));
  Assert.AreEqual('demos/prova.dm_71', LProfile.RecordFileName('prova'));
  Assert.AreEqual('demos/prova.dm_70', TQ3ProtocolProfile.DemoFileName('prova', 70));
end;

procedure TTestQ3ProtocolProfile.IlMasterDovrebbeSeguireIlProtocollo(AVersion: Integer; const AMaster: string);
var
  LProfile: TQ3ProtocolProfile;
begin
  Assert.IsTrue(TQ3ProtocolProfile.TryForVersion(AVersion, LProfile));
  Assert.AreEqual(AMaster, LProfile.MasterServer);
end;

procedure TTestQ3ProtocolProfile.DovrebbeScegliereIlProfiloDaiDueProtocolli(AVersion, ALegacy: Integer;
  AExpected: Boolean; AProfileVersion, AProfileLegacy: Integer);
var
  LProfile: TQ3ProtocolProfile;
begin
  Assert.AreEqual(AExpected, TQ3ProtocolProfile.TryForVersions(AVersion, ALegacy, LProfile));
  Assert.AreEqual(AProfileVersion, LProfile.Version);
  Assert.AreEqual(AProfileLegacy, LProfile.LegacyVersion);
  Assert.AreEqual(AProfileLegacy > 0, LProfile.IsIoquake3);
end;

procedure TTestQ3ProtocolProfile.IlConnectDovrebbeScegliereIlCanale(AIoquake3, AVersion: Integer;
  AExpected, ACompat: Boolean);
var
  LProfile: TQ3ProtocolProfile;
  LCompat: Boolean;
begin
  if AIoquake3 = 1 then
    LProfile := TQ3ProtocolProfile.Ioquake3
  else
    Assert.IsTrue(TQ3ProtocolProfile.TryForVersion(71, LProfile));
  Assert.AreEqual(AExpected, LProfile.AcceptsConnect(AVersion, LCompat));
  Assert.AreEqual(ACompat, LCompat);
end;

procedure TTestQ3ProtocolProfile.IlGiroDiIoquake3DovrebbeProvarePrimaIlLegacy;
var
  LText: string;
  LProtocol: Integer;
begin
  LText := '';
  for LProtocol in TQ3ProtocolProfile.Ioquake3.DemoWalkOrder do
    LText := LText + ' ' + IntToStr(LProtocol);
  // CL_WalkDemoExt: com_legacyprotocol, com_protocol, demo_protocols (67, 66); 70 of OpenArena last
  Assert.AreEqual('68 71 67 66 70', Trim(LText));
  Assert.AreEqual('master.quake3arena.com', TQ3ProtocolProfile.Ioquake3.MasterServer);
end;

procedure TTestQ3ProtocolProfile.UnaDemoDiIoquake3InCompatDovrebbeAvereIl68;
var
  LProfile: TQ3ProtocolProfile;
begin
  LProfile := TQ3ProtocolProfile.Ioquake3;
  Assert.AreEqual('demos/a.dm_68', LProfile.RecordFileName('a', True));
  Assert.AreEqual('demos/a.dm_71', LProfile.RecordFileName('a', False));
  // a profile without legacy names its demos with com_protocol whatever the channel
  Assert.AreEqual('demos/a.dm_68', TQ3ProtocolProfile.Default.RecordFileName('a', True));
end;

end.
