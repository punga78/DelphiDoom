{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the keys bound to a command    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.KeyBindings;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Console.Q3.Factory, DelphiDoom.GameHost.Types,
  DelphiDoom.GameHost.Events.Intf;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3KeyBindings = class
  strict private
    FConsole: TQ3Console;
    FSink: IGameHostEventSink;
    procedure Key(AKind: TGameHostEventKind; AKey: Integer);
    procedure Wheel(ADelta: Integer);
    function Pending: string;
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
    procedure IlRilascioEGliAltriTastiNonDovrebberoFareNulla;
    [Test]
    procedure LaRotellaLontanoDalGiocatoreDovrebbeDareWeapprev;
    [Test]
    procedure LaRotellaVersoIlGiocatoreDovrebbeDareWeapnext;
    [Test]
    procedure OgniScattoDovrebbeEssereUnComando;
    [Test]
    procedure MenoDiUnoScattoNonDovrebbeFareNulla;
  end;

implementation

uses
  DelphiDoom.Net.Q3.ConsoleInfoWriter, DelphiDoom.Quake3.Input.KeyBindings;

procedure TTestQ3KeyBindings.Setup;
begin
  FConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FConsole.Init;
  FSink := TQ3KeyBindings.Create(FConsole.Buffer);
end;

procedure TTestQ3KeyBindings.TearDown;
begin
  FSink := nil;
  FConsole.Free;
end;

procedure TTestQ3KeyBindings.Key(AKind: TGameHostEventKind; AKey: Integer);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(AKind);
  LEvent.VirtualKey := AKey;
  FSink.Post(LEvent);
end;

procedure TTestQ3KeyBindings.Wheel(ADelta: Integer);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(hekMouseWheel);
  LEvent.WheelDelta := ADelta;
  FSink.Post(LEvent);
end;

function TTestQ3KeyBindings.Pending: string;
begin
  Result := string(FConsole.Buffer.Pending);
end;

procedure TTestQ3KeyBindings.ITastiDaUnoANoveDovrebberoScegliereLArma;
begin
  Key(hekKeyDown, Ord('1'));
  Key(hekKeyDown, Ord('9'));
  Assert.AreEqual('weapon 1'#10'weapon 9'#10, Pending);
end;

procedure TTestQ3KeyBindings.LoZeroDovrebbeScegliereLaDecimaArma;
begin
  Key(hekKeyDown, Ord('0'));
  Assert.AreEqual('weapon 10'#10, Pending);
end;

procedure TTestQ3KeyBindings.IlRilascioEGliAltriTastiNonDovrebberoFareNulla;
begin
  Key(hekKeyUp, Ord('1'));
  Key(hekKeyDown, Ord('W'));
  Assert.AreEqual('', Pending);
end;

procedure TTestQ3KeyBindings.LaRotellaLontanoDalGiocatoreDovrebbeDareWeapprev;
begin
  Wheel(120);
  Assert.AreEqual('weapprev'#10, Pending);
end;

procedure TTestQ3KeyBindings.LaRotellaVersoIlGiocatoreDovrebbeDareWeapnext;
begin
  Wheel(-120);
  Assert.AreEqual('weapnext'#10, Pending);
end;

procedure TTestQ3KeyBindings.OgniScattoDovrebbeEssereUnComando;
begin
  Wheel(-240);
  Assert.AreEqual('weapnext'#10'weapnext'#10, Pending);
end;

procedure TTestQ3KeyBindings.MenoDiUnoScattoNonDovrebbeFareNulla;
begin
  Wheel(119);
  Wheel(-119);
  Assert.AreEqual('', Pending);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3KeyBindings);

end.
