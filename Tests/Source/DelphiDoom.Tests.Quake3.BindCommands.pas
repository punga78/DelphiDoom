{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - bind, unbind, unbindall,       }
{  bindlist (the expected lines are those of cl_keys.c)                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.BindCommands;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Tests.Quake3.InputRig;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3BindCommands = class
  strict private
    FRig: TQ3InputRig;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure BindSenzaArgomentiDovrebbeDareLUso;
    [Test]
    procedure UnTastoCheNonEsisteDovrebbeEssereDetto;
    [Test]
    procedure GliArgomentiDovrebberoEssereUnitiConUnoSpazio;
    [Test]
    procedure BindDiUnTastoDovrebbeDireIlSuoComando;
    [Test]
    procedure UnbindDovrebbeSvuotareEChiedereUnSoloTasto;
    [Test]
    procedure BindlistDovrebbeElencarePerNumeroDelTasto;
    [Test]
    procedure UnbindallDovrebbeSvuotareTutto;
  end;

implementation

procedure TTestQ3BindCommands.Setup;
begin
  FRig := TQ3InputRig.Create;
end;

procedure TTestQ3BindCommands.TearDown;
begin
  FRig.Free;
end;

procedure TTestQ3BindCommands.BindSenzaArgomentiDovrebbeDareLUso;
begin
  FRig.Command('bind');
  Assert.AreEqual('bind <key> [command] : attach a command to a key'#10, FRig.Host.Output);
end;

procedure TTestQ3BindCommands.UnTastoCheNonEsisteDovrebbeEssereDetto;
begin
  FRig.Command('bind zz weapnext');
  Assert.AreEqual('"zz" isn''t a valid key'#10, FRig.Host.Output);
end;

procedure TTestQ3BindCommands.GliArgomentiDovrebberoEssereUnitiConUnoSpazio;
begin
  FRig.Command('bind a echo  uno    due');
  Assert.AreEqual('echo uno due', FRig.Binding(Ord('a')));
  FRig.Command('bind SPACE "vote yes"');
  Assert.AreEqual('vote yes', FRig.Binding(32));
end;

procedure TTestQ3BindCommands.BindDiUnTastoDovrebbeDireIlSuoComando;
begin
  FRig.Command('bind a +moveleft');
  FRig.Command('bind a');
  FRig.Command('bind F1');
  Assert.AreEqual('"a" = "+moveleft"'#10'"F1" is not bound'#10, FRig.Host.Output);
end;

procedure TTestQ3BindCommands.UnbindDovrebbeSvuotareEChiedereUnSoloTasto;
begin
  FRig.Command('bind a +moveleft');
  FRig.Command('unbind a b');
  Assert.AreEqual('unbind <key> : remove commands from a key'#10, FRig.Host.Output);
  Assert.AreEqual('+moveleft', FRig.Binding(Ord('a')));
  FRig.Command('unbind a');
  Assert.AreEqual('', FRig.Binding(Ord('a')));
end;

procedure TTestQ3BindCommands.BindlistDovrebbeElencarePerNumeroDelTasto;
begin
  FRig.Command('bind F1 "vote yes"');
  FRig.Command('bind a +moveleft');
  FRig.Command('bind SPACE +moveup');
  FRig.Command('bind b ""');
  FRig.Command('bindlist');
  Assert.AreEqual('SPACE "+moveup"'#10'a "+moveleft"'#10'F1 "vote yes"'#10, FRig.Host.Output);
end;

procedure TTestQ3BindCommands.UnbindallDovrebbeSvuotareTutto;
begin
  FRig.Command('bind a +moveleft');
  FRig.Command('bind F1 "vote yes"');
  FRig.Command('unbindall');
  FRig.Command('bindlist');
  Assert.AreEqual('', FRig.Host.Output);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3BindCommands);

end.
