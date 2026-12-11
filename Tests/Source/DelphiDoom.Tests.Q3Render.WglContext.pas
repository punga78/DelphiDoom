{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer - the context of a window, on a }
{  fake system (no window and no OpenGL)                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.WglContext;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Q3Render.Context.Platform.Intf, DelphiDoom.Tests.Q3Render.WglPlatformFake;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3WglContext = class
  strict private
    FPlatform: TQ3FakeWglPlatform;
    FKeeper: IQ3WglPlatform;
    function Calls: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LApertaDovrebbeSeguireIPassiEDareLoStatoPredefinito;
    [Test]
    procedure IlRilascioDovrebbeAndareInOrdineInverso;
    [TestCase('libreria', 'load,load')]
    [TestCase('contestoDiDisegno', 'dc,load|dc 5')]
    [TestCase('nessunFormato', 'choose,load|dc 5|choose|release 7')]
    [TestCase('formatoRifiutato', 'set,load|dc 5|choose|set|release 7')]
    [TestCase('contestoNonCreato', 'create,load|dc 5|choose|set|create|release 7')]
    [TestCase('contestoNonCorrente', 'current,load|dc 5|choose|set|create|current|delete 9|release 7')]
    [TestCase('senzaMultitexture', 'api,load|dc 5|choose|set|create|current|api|current none|delete 9|release 7')]
    procedure UnPassoFallitoDovrebbeSollevareERilasciareSoloQuantoEStatoFatto(const AStep: string;
      const ACalls: string);
    [Test]
    procedure SenzaFinestraNonDovrebbeToccareIlSistema;
    [Test]
    procedure PresentDovrebbeScambiareIBufferDelSuoContestoDiDisegno;
    [Test]
    procedure UnoScambioFallitoDovrebbeSollevare;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Q3Render.Types, DelphiDoom.Q3Render.Context.Intf, DelphiDoom.Q3Render.Context.Wgl;

procedure TTestQ3WglContext.Setup;
begin
  FPlatform := TQ3FakeWglPlatform.Create;
  FKeeper := FPlatform;
end;

procedure TTestQ3WglContext.TearDown;
begin
  FKeeper := nil;
  FPlatform := nil;
end;

function TTestQ3WglContext.Calls: string;
begin
  Result := string.Join('|', FPlatform.Lines.ToStringArray);
end;

procedure TTestQ3WglContext.LApertaDovrebbeSeguireIPassiEDareLoStatoPredefinito;
var
  LContext: IQ3GlContext;
begin
  LContext := TQ3WglContext.Create(FKeeper, 5);
  Assert.AreEqual('load|dc 5|choose|set|create|current|api', Calls);
  Assert.AreEqual('fake OpenGL', LContext.Describe);
  Assert.IsTrue(Assigned(LContext.GetApi));
  // GL_SetDefaultState has exactly one vertex array to switch on
  Assert.AreEqual<Integer>(1, FPlatform.Api.Count('EnableClientState'));
end;

procedure TTestQ3WglContext.IlRilascioDovrebbeAndareInOrdineInverso;
var
  LContext: IQ3GlContext;
begin
  LContext := TQ3WglContext.Create(FKeeper, 5);
  FPlatform.Lines.Clear;
  LContext := nil;
  Assert.AreEqual('current none|delete 9|release 7', Calls);
end;

procedure TTestQ3WglContext.UnPassoFallitoDovrebbeSollevareERilasciareSoloQuantoEStatoFatto(const AStep: string;
  const ACalls: string);
begin
  FPlatform.FailAt := AStep;
  Assert.WillRaise(
    procedure
    var
      LContext: IQ3GlContext;
    begin
      LContext := TQ3WglContext.Create(FKeeper, 5);
    end, EQ3RenderException);
  Assert.AreEqual(ACalls, Calls);
end;

procedure TTestQ3WglContext.SenzaFinestraNonDovrebbeToccareIlSistema;
begin
  Assert.WillRaise(
    procedure
    var
      LContext: IQ3GlContext;
    begin
      LContext := TQ3WglContext.Create(FKeeper, 0);
    end, EQ3RenderException);
  Assert.AreEqual('', Calls);
end;

procedure TTestQ3WglContext.PresentDovrebbeScambiareIBufferDelSuoContestoDiDisegno;
var
  LContext: IQ3GlContext;
begin
  LContext := TQ3WglContext.Create(FKeeper, 5);
  FPlatform.Lines.Clear;
  LContext.Present;
  Assert.AreEqual('swap 7', Calls);
end;

procedure TTestQ3WglContext.UnoScambioFallitoDovrebbeSollevare;
var
  LContext: IQ3GlContext;
begin
  LContext := TQ3WglContext.Create(FKeeper, 5);
  FPlatform.FailAt := 'swap';
  Assert.WillRaise(
    procedure
    begin
      LContext.Present;
    end, EQ3RenderException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3WglContext);

end.
