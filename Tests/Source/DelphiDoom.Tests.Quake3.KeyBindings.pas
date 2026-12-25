{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the keys bound to a command    }
{  (the expected texts are those of CL_KeyEvent and CL_AddKeyUpCommands)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.KeyBindings;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.GameHost.Types, DelphiDoom.Tests.Quake3.InputRig;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3KeyBindings = class
  strict private
    FRig: TQ3InputRig;
    procedure Key(AKind: TGameHostEventKind; AKey: Integer; AScanCode: Integer = 0);
    procedure Button(AKind: TGameHostEventKind; AButton: TGameHostMouseButton);
    procedure Wheel(ADelta: Integer);
    procedure Focus(AFocused: Boolean);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ITastiDaUnoANoveDovrebberoScegliereLArma;
    [Test]
    procedure LoZeroDovrebbeScegliereLaDecimaArma;
    [Test]
    procedure IlRilascioDiUnComandoSempliceNonDovrebbeFareNulla;
    [Test]
    procedure UnTastoSenzaBindNonDovrebbeFareNulla;
    [Test]
    procedure LaRotellaLontanoDalGiocatoreDovrebbeDareWeapprev;
    [Test]
    procedure LaRotellaVersoIlGiocatoreDovrebbeDareWeapnext;
    [Test]
    procedure OgniScattoDovrebbeEssereUnComando;
    [Test]
    procedure MenoDiUnoScattoNonDovrebbeFareNulla;
    [Test]
    procedure UnPulsanteDovrebbeAvereIlNumeroDelTastoEIlTempoZero;
    [Test]
    procedure LeRipetizioniDovrebberoRieseguireIlBind;
    [Test]
    procedure UnBindComposto_DovrebbeRipetereAlRilascioIComandiDopoIlPulsante;
    [Test]
    procedure UnBindCheNonComincaConPiuDovrebbeAndareInteroAllaPressione;
    [Test]
    procedure IPuntiEVirgolaInCodaNonDovrebberoDareComandiVuoti;
    [Test]
    procedure EscEIlTastoDellaConsoleNonDovrebberoEseguireIBind;
    [Test]
    procedure LaPerditaDelFuocoDovrebbeRilasciareITastiPremuti;
    [Test]
    procedure IPulsantiDelMouseDovrebberoEssereMouse1Mouse2Mouse3;
    [Test]
    procedure LaPunteggiaturaDovrebbeAndarePerScanCode;
    [Test]
    procedure UnBindSuUnaLetteraMaiuscolaNonDovrebbeScattare;
    [Test]
    procedure ITastiConNomeDovrebberoAvereINumeriDelGioco;
    [Test]
    procedure UnTastoSenzaTastoVirtualeDovrebbeTornareAlSuoNumero;
    [Test]
    procedure UnTastoDelJoystickDovrebbeEseguireIlSuoBind;
  end;

implementation

uses
  Winapi.Windows, DelphiDoom.Quake3.Input.KeyNumbers;

procedure TTestQ3KeyBindings.Setup;
begin
  FRig := TQ3InputRig.Create;
end;

procedure TTestQ3KeyBindings.TearDown;
begin
  FRig.Free;
end;

procedure TTestQ3KeyBindings.Key(AKind: TGameHostEventKind; AKey: Integer; AScanCode: Integer);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(AKind);
  LEvent.VirtualKey := AKey;
  LEvent.ScanCode := AScanCode;
  FRig.Post(LEvent);
end;

procedure TTestQ3KeyBindings.Button(AKind: TGameHostEventKind; AButton: TGameHostMouseButton);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(AKind);
  LEvent.Button := AButton;
  FRig.Post(LEvent);
end;

procedure TTestQ3KeyBindings.Wheel(ADelta: Integer);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(hekMouseWheel);
  LEvent.WheelDelta := ADelta;
  FRig.Post(LEvent);
end;

procedure TTestQ3KeyBindings.Focus(AFocused: Boolean);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(hekActive);
  LEvent.Focused := AFocused;
  FRig.Post(LEvent);
end;

procedure TTestQ3KeyBindings.ITastiDaUnoANoveDovrebberoScegliereLArma;
begin
  FRig.Startup;
  Key(hekKeyDown, Ord('1'));
  Key(hekKeyDown, Ord('9'));
  Assert.AreEqual('weapon 1'#10'weapon 9'#10, FRig.TakePending);
end;

procedure TTestQ3KeyBindings.LoZeroDovrebbeScegliereLaDecimaArma;
begin
  FRig.Startup;
  Key(hekKeyDown, Ord('0'));
  Assert.AreEqual('weapon 10'#10, FRig.TakePending);
end;

procedure TTestQ3KeyBindings.IlRilascioDiUnComandoSempliceNonDovrebbeFareNulla;
begin
  FRig.Command('bind 1 "weapon 1"');
  Key(hekKeyUp, Ord('1'));
  Assert.AreEqual('', FRig.TakePending);
end;

procedure TTestQ3KeyBindings.UnTastoSenzaBindNonDovrebbeFareNulla;
begin
  Key(hekKeyDown, Ord('W'));
  Key(hekKeyUp, Ord('W'));
  Assert.AreEqual('', FRig.TakePending);
end;

procedure TTestQ3KeyBindings.LaRotellaLontanoDalGiocatoreDovrebbeDareWeapprev;
begin
  FRig.Startup;
  Wheel(120);
  Assert.AreEqual('weapprev'#10, FRig.TakePending);
end;

procedure TTestQ3KeyBindings.LaRotellaVersoIlGiocatoreDovrebbeDareWeapnext;
begin
  FRig.Startup;
  Wheel(-120);
  Assert.AreEqual('weapnext'#10, FRig.TakePending);
end;

procedure TTestQ3KeyBindings.OgniScattoDovrebbeEssereUnComando;
begin
  FRig.Startup;
  Wheel(-240);
  Assert.AreEqual('weapnext'#10'weapnext'#10, FRig.TakePending);
end;

procedure TTestQ3KeyBindings.MenoDiUnoScattoNonDovrebbeFareNulla;
begin
  FRig.Startup;
  Wheel(119);
  Wheel(-119);
  Assert.AreEqual('', FRig.TakePending);
end;

procedure TTestQ3KeyBindings.UnPulsanteDovrebbeAvereIlNumeroDelTastoEIlTempoZero;
begin
  FRig.Command('bind w +forward');
  Key(hekKeyDown, Ord('W'));
  Key(hekKeyUp, Ord('W'));
  Assert.AreEqual('+forward 119 0'#10'-forward 119 0'#10, FRig.TakePending);
end;

procedure TTestQ3KeyBindings.LeRipetizioniDovrebberoRieseguireIlBind;
begin
  FRig.Command('bind w weapnext');
  Key(hekKeyDown, Ord('W'));
  Key(hekKeyDown, Ord('W'));
  Assert.AreEqual('weapnext'#10'weapnext'#10, FRig.TakePending);
end;

procedure TTestQ3KeyBindings.UnBindComposto_DovrebbeRipetereAlRilascioIComandiDopoIlPulsante;
begin
  FRig.Command('bind x "+attack; echo ciao"');
  Key(hekKeyDown, Ord('X'));
  Assert.AreEqual('+attack 120 0'#10'echo ciao'#10, FRig.TakePending);
  Key(hekKeyUp, Ord('X'));
  Assert.AreEqual('-attack 120 0'#10'echo ciao'#10, FRig.TakePending);
end;

procedure TTestQ3KeyBindings.UnBindCheNonComincaConPiuDovrebbeAndareInteroAllaPressione;
begin
  FRig.Command('bind x "weapon 1;+attack"');
  Key(hekKeyDown, Ord('X'));
  Assert.AreEqual('weapon 1;+attack'#10, FRig.TakePending);
  // the release takes the button down, not what stands before it
  Key(hekKeyUp, Ord('X'));
  Assert.AreEqual('-attack 120 0'#10, FRig.TakePending);
end;

procedure TTestQ3KeyBindings.IPuntiEVirgolaInCodaNonDovrebberoDareComandiVuoti;
begin
  FRig.Command('bind x "+attack;;"');
  Key(hekKeyDown, Ord('X'));
  Assert.AreEqual('+attack 120 0'#10, FRig.TakePending);
end;

procedure TTestQ3KeyBindings.EscEIlTastoDellaConsoleNonDovrebberoEseguireIBind;
begin
  FRig.Command('bind ESCAPE togglemenu');
  FRig.Command('bind ` toggleconsole');
  Key(hekKeyDown, VK_ESCAPE);
  Key(hekKeyUp, VK_ESCAPE);
  // the key below Esc, whatever its virtual key
  Key(hekKeyDown, VK_OEM_5, $29);
  Key(hekKeyUp, VK_OEM_5, $29);
  Assert.AreEqual('', FRig.TakePending);
end;

procedure TTestQ3KeyBindings.LaPerditaDelFuocoDovrebbeRilasciareITastiPremuti;
begin
  FRig.Command('bind w +forward');
  Key(hekKeyDown, Ord('W'));
  FRig.TakePending;
  Focus(False);
  Assert.AreEqual('-forward 119 0'#10, FRig.TakePending);
  // nothing is left to let go
  Focus(False);
  Assert.AreEqual('', FRig.TakePending);
end;

procedure TTestQ3KeyBindings.IPulsantiDelMouseDovrebberoEssereMouse1Mouse2Mouse3;
begin
  FRig.Command('bind MOUSE1 uno');
  FRig.Command('bind MOUSE2 due');
  FRig.Command('bind MOUSE3 tre');
  Button(hekMouseDown, hmbLeft);
  Button(hekMouseDown, hmbRight);
  Button(hekMouseDown, hmbMiddle);
  Assert.AreEqual('uno'#10'due'#10'tre'#10, FRig.TakePending);
end;

procedure TTestQ3KeyBindings.LaPunteggiaturaDovrebbeAndarePerScanCode;
begin
  FRig.Command('bind [ weapprev');
  // the key at the place of '[' of a US keyboard
  Key(hekKeyDown, VK_OEM_1, $1A);
  Assert.AreEqual('weapprev'#10, FRig.TakePending);
end;

procedure TTestQ3KeyBindings.UnBindSuUnaLetteraMaiuscolaNonDovrebbeScattare;
begin
  // "bind W" binds 87 and the key sends 119, as in the C
  FRig.Command('bind W weapnext');
  Key(hekKeyDown, Ord('W'));
  Assert.AreEqual('', FRig.TakePending);
end;

procedure TTestQ3KeyBindings.ITastiConNomeDovrebberoAvereINumeriDelGioco;
begin
  Assert.AreEqual(132, TQ3KeyNumbers.OfKey(VK_UP, 0));
  Assert.AreEqual(137, TQ3KeyNumbers.OfKey(VK_CONTROL, 0));
  Assert.AreEqual(141, TQ3KeyNumbers.OfKey(VK_NEXT, 0));
  Assert.AreEqual(145, TQ3KeyNumbers.OfKey(VK_F1, 0));
  Assert.AreEqual(156, TQ3KeyNumbers.OfKey(VK_F12, 0));
  Assert.AreEqual(97, TQ3KeyNumbers.OfKey(Ord('A'), 0));
  Assert.AreEqual(0, TQ3KeyNumbers.OfKey(VK_NUMPAD1, $4F));
end;

procedure TTestQ3KeyBindings.UnTastoSenzaTastoVirtualeDovrebbeTornareAlSuoNumero;
var
  LKey: Integer;
begin
  // the arrows of the joystick are those of the keyboard
  Assert.AreEqual(VK_LEFT, TQ3KeyNumbers.VirtualKeyOf(134));
  Assert.AreEqual(VK_UP, TQ3KeyNumbers.VirtualKeyOf(132));
  for LKey in [TQ3KeyNumbers.JOY1, 200, 216] do
  begin
    Assert.IsTrue(TQ3KeyNumbers.VirtualKeyOf(LKey) > 255);
    Assert.AreEqual(LKey, TQ3KeyNumbers.OfKey(TQ3KeyNumbers.VirtualKeyOf(LKey), 0));
  end;
  for LKey := 132 to 135 do
    Assert.AreEqual(LKey, TQ3KeyNumbers.OfKey(TQ3KeyNumbers.VirtualKeyOf(LKey), 0));
end;

procedure TTestQ3KeyBindings.UnTastoDelJoystickDovrebbeEseguireIlSuoBind;
begin
  FRig.Command('bind JOY1 +attack');
  FRig.Command('bind JOY16 weapnext');
  Key(hekKeyDown, TQ3KeyNumbers.VirtualKeyOf(TQ3KeyNumbers.JOY1));
  Key(hekKeyUp, TQ3KeyNumbers.VirtualKeyOf(TQ3KeyNumbers.JOY1));
  Key(hekKeyDown, TQ3KeyNumbers.VirtualKeyOf(200));
  Assert.AreEqual('+attack 185 0'#10'-attack 185 0'#10'weapnext'#10, FRig.TakePending);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3KeyBindings);

end.
