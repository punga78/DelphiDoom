{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the scripted events of the Doom 3 headless program     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.ScriptedEvents;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Host.Types, DelphiDoom.Doom3.GuiWindowProbe.Intf, DelphiDoom.Doom3.ScriptedEvents.Types,
  DelphiDoom.Doom3.ScriptedEvents;

type
  /// <summary>The script of the gui events: reading, the frames, the clicks</summary>
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3ScriptedEvents = class
  strict private
    function NewEvents(const AText: string): TD3ScriptedEvents;
  public
    [Test]
    procedure DovrebbeLeggereTutteLeAzioni;
    [Test]
    [TestCase('SenzaFotogramma', 'press ESCAPE')]
    [TestCase('FotogrammaZero', '0 press ESCAPE')]
    [TestCase('TastoSconosciuto', '3 press NOKEY')]
    [TestCase('AzioneSconosciuta', '3 jump 1')]
    [TestCase('Vuota', '3 press A;;')]
    [TestCase('StatoDelTasto', '3 key A 2')]
    procedure DovrebbeRifiutareUnoScriptSbagliato(const AText: string);
    [Test]
    procedure DovrebbeDareGliEventiSoloDalLoroFotogramma;
    [Test]
    procedure DovrebbeTenereLOrdineDelloScriptNelloStessoFotogramma;
    [Test]
    procedure IlClicDovrebbePortareIlCursoreAlCentroDellaFinestra;
    [Test]
    procedure DovrebbeContareIClicSuFinestreCheNonCi;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Host.Input.Types;

type
  /// <summary>A gui with one window, "button", centered at 100, 50; the cursor at 10, 20</summary>
  TFakeWindowProbe = class(TInterfacedObject, ID3GuiWindowProbe)
  public
    procedure GetCursor(out AX, AY: Single);
    function TryWindowCenter(const AName: AnsiString; out AX, AY: Single): Boolean;
  end;


{ TFakeWindowProbe }

procedure TFakeWindowProbe.GetCursor(out AX, AY: Single);
begin
  AX := 10;
  AY := 20;
end;

function TFakeWindowProbe.TryWindowCenter(const AName: AnsiString; out AX, AY: Single): Boolean;
begin
  AX := 100;
  AY := 50;
  Result := AName = 'button';
end;

{ TTestDoom3ScriptedEvents }

function TTestDoom3ScriptedEvents.NewEvents(const AText: string): TD3ScriptedEvents;
var
  LEntries: TArray<TD3ScriptedEventEntry>;
  LError: string;
begin
  Assert.IsTrue(TD3ScriptedEvents.TryParse(AText, LEntries, LError), LError);
  Result := TD3ScriptedEvents.Create(LEntries);
end;

procedure TTestDoom3ScriptedEvents.DovrebbeLeggereTutteLeAzioni;
var
  LEntries: TArray<TD3ScriptedEventEntry>;
  LError: string;
begin
  Assert.IsTrue(TD3ScriptedEvents.TryParse('1 key ESCAPE 1; 2 press 13; 3 mouse -5 7; 4 char 65; 5 click NGBtn',
    LEntries, LError), LError);
  Assert.AreEqual(5, Integer(Length(LEntries)));
  Assert.AreEqual(K_ESCAPE, LEntries[0].Value);
  Assert.AreEqual(1, LEntries[0].Value2);
  Assert.AreEqual(13, LEntries[1].Value);
  Assert.AreEqual(-5, LEntries[2].Value);
  Assert.AreEqual(7, LEntries[2].Value2);
  Assert.AreEqual(65, LEntries[3].Value);
  Assert.AreEqual('NGBtn', string(LEntries[4].Window));
  Assert.AreEqual(5, LEntries[4].Frame);
end;

procedure TTestDoom3ScriptedEvents.DovrebbeRifiutareUnoScriptSbagliato(const AText: string);
var
  LEntries: TArray<TD3ScriptedEventEntry>;
  LError: string;
begin
  Assert.IsFalse(TD3ScriptedEvents.TryParse(AText, LEntries, LError));
  Assert.AreNotEqual('', LError);
end;

procedure TTestDoom3ScriptedEvents.DovrebbeDareGliEventiSoloDalLoroFotogramma;
var
  LEvents: TD3ScriptedEvents;
  LRef: IInterface;
  LEvent: TD3SysEvent;
begin
  LEvents := NewEvents('2 press ESCAPE');
  LRef := LEvents;
  LEvents.AdvanceFrame;
  Assert.AreEqual(SE_NONE, LEvents.GetEvent.EvType, 'frame 1');
  LEvents.AdvanceFrame;
  LEvent := LEvents.GetEvent;
  Assert.AreEqual(SE_KEY, LEvent.EvType);
  Assert.AreEqual(1, LEvent.EvValue2);
  LEvent := LEvents.GetEvent;
  Assert.AreEqual(0, LEvent.EvValue2, 'press: down then up');
  Assert.AreEqual(SE_NONE, LEvents.GetEvent.EvType);
  Assert.AreEqual(2, LEvents.Delivered);
end;

procedure TTestDoom3ScriptedEvents.DovrebbeTenereLOrdineDelloScriptNelloStessoFotogramma;
var
  LEvents: TD3ScriptedEvents;
  LRef: IInterface;
begin
  LEvents := NewEvents('3 char 66; 1 char 65; 3 char 67');
  LRef := LEvents;
  LEvents.AdvanceFrame;
  LEvents.AdvanceFrame;
  LEvents.AdvanceFrame;
  Assert.AreEqual(65, LEvents.GetEvent.EvValue);
  Assert.AreEqual(66, LEvents.GetEvent.EvValue);
  Assert.AreEqual(67, LEvents.GetEvent.EvValue);
end;

procedure TTestDoom3ScriptedEvents.IlClicDovrebbePortareIlCursoreAlCentroDellaFinestra;
var
  LEvents: TD3ScriptedEvents;
  LRef: IInterface;
  LEvent: TD3SysEvent;
begin
  LEvents := NewEvents('1 click button');
  LRef := LEvents;
  LEvents.AttachProbe(
    function: ID3GuiWindowProbe
    begin
      Result := TFakeWindowProbe.Create;
    end);
  LEvents.AdvanceFrame;
  LEvent := LEvents.GetEvent;
  Assert.AreEqual(SE_MOUSE, LEvent.EvType);
  Assert.AreEqual(90, LEvent.EvValue);
  Assert.AreEqual(30, LEvent.EvValue2);
  LEvent := LEvents.GetEvent;
  Assert.AreEqual(K_MOUSE1, LEvent.EvValue);
  Assert.AreEqual(1, LEvent.EvValue2);
  Assert.AreEqual(0, LEvents.GetEvent.EvValue2);
  Assert.AreEqual(0, Integer(Length(LEvents.MissedClicks)));
end;

procedure TTestDoom3ScriptedEvents.DovrebbeContareIClicSuFinestreCheNonCi;
var
  LEvents: TD3ScriptedEvents;
  LRef: IInterface;
begin
  LEvents := NewEvents('1 click nothing; 1 click button');
  LRef := LEvents;
  LEvents.AdvanceFrame;
  Assert.AreEqual(SE_NONE, LEvents.GetEvent.EvType, 'without a gui no click is made');
  Assert.AreEqual(2, Integer(Length(LEvents.MissedClicks)));
  Assert.AreEqual('nothing', string(LEvents.MissedClicks[0]));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3ScriptedEvents);

end.
