{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the console command that takes a slot number           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Console.SlotCommand;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Console.Intf, DelphiDoom.Console.SlotCommand,
  DelphiDoom.Console.Factory, DelphiDoom.Tests.Console.Fakes;

type
  [TestFixture]
  [Category('console')]
  TTestConsoleSlotCommand = class(TObject)
  private
    FOutput: TFakeOutput;
    FOutputIntf: IConsoleOutput;
    FRegistry: ICommandRegistry;
    FInterpreter: IConsoleInterpreter;
    FSlot: Integer;
    FCalls: Integer;
    procedure RegisterLoadGame;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure DovrebbeDareLoSlotComeNumeroNonComeIlPuntatoreDellaStringa;
    [Test]
    procedure DovrebbeAccettareGliAliasDelComando;
    [Test]
    procedure DovrebbeIgnorareGliSpaziAttornoAlNumero;
    [Test]
    procedure DovrebbeAccettareIlPrimoElUltimoSlot;
    [Test]
    procedure DovrebbeDireCheLoSlotNonEUnNumero;
    [Test]
    procedure DovrebbeDireCheLoSlotEFuoriDalleCapienze;
    [Test]
    procedure DovrebbeDireCheLoSlotManca;
    [Test]
    procedure DovrebbeRifiutareUnNumeroNegativoOConSegno;
  end;

implementation

const
  SLOT_COUNT = 9;

procedure TTestConsoleSlotCommand.Setup;
begin
  FOutput := TFakeOutput.Create;
  FOutputIntf := FOutput;
  FRegistry := TConsoleFactory.CreateRegistry;
  FInterpreter := TConsoleFactory.CreateInterpreter(FRegistry);
  FSlot := -1;
  FCalls := 0;
  RegisterLoadGame;
end;

procedure TTestConsoleSlotCommand.TearDown;
begin
  FInterpreter := nil;
  FRegistry := nil;
  FOutputIntf := nil;
end;

procedure TTestConsoleSlotCommand.RegisterLoadGame;
begin
  // the registration of the engine: a command with two string parameters that gives a slot
  FRegistry.Add('load, loadgame',
    procedure(const AParam1, AParam2: string)
    begin
      TConsoleSlotCommand.Run(AParam1, SLOT_COUNT, FOutputIntf,
        procedure(ASlot: Integer)
        begin
          FSlot := ASlot;
          Inc(FCalls);
        end);
    end);
end;

procedure TTestConsoleSlotCommand.DovrebbeDareLoSlotComeNumeroNonComeIlPuntatoreDellaStringa;
begin
  Assert.IsTrue(FInterpreter.Execute('loadgame 1'));
  Assert.AreEqual(1, FCalls);
  Assert.AreEqual(1, FSlot);
  Assert.AreEqual('', FOutput.Text);
end;

procedure TTestConsoleSlotCommand.DovrebbeAccettareGliAliasDelComando;
begin
  Assert.IsTrue(FInterpreter.Execute('load 3'));
  Assert.AreEqual(3, FSlot);
end;

procedure TTestConsoleSlotCommand.DovrebbeIgnorareGliSpaziAttornoAlNumero;
begin
  Assert.IsTrue(FInterpreter.Execute('loadgame', '  4 ', ''));
  Assert.AreEqual(4, FSlot);
end;

procedure TTestConsoleSlotCommand.DovrebbeAccettareIlPrimoElUltimoSlot;
begin
  FInterpreter.Execute('loadgame 0');
  Assert.AreEqual(0, FSlot);
  FInterpreter.Execute('loadgame ' + IntToStr(SLOT_COUNT - 1));
  Assert.AreEqual(SLOT_COUNT - 1, FSlot);
  Assert.AreEqual(2, FCalls);
end;

procedure TTestConsoleSlotCommand.DovrebbeDireCheLoSlotNonEUnNumero;
begin
  FInterpreter.Execute('loadgame abc');
  Assert.AreEqual(0, FCalls);
  Assert.AreEqual('Invalid savegame slot (abc)'#13#10, FOutput.Text);
end;

procedure TTestConsoleSlotCommand.DovrebbeDireCheLoSlotEFuoriDalleCapienze;
begin
  FInterpreter.Execute('loadgame ' + IntToStr(SLOT_COUNT));
  Assert.AreEqual(0, FCalls);
  Assert.AreEqual('Invalid savegame slot (' + IntToStr(SLOT_COUNT) + ')'#13#10, FOutput.Text);
end;

procedure TTestConsoleSlotCommand.DovrebbeDireCheLoSlotManca;
begin
  FInterpreter.Execute('loadgame');
  Assert.AreEqual(0, FCalls);
  Assert.AreEqual('Invalid savegame slot ()'#13#10, FOutput.Text);
end;

procedure TTestConsoleSlotCommand.DovrebbeRifiutareUnNumeroNegativoOConSegno;
begin
  FInterpreter.Execute('loadgame -1');
  FInterpreter.Execute('loadgame +1');
  Assert.AreEqual(0, FCalls);
end;

end.
