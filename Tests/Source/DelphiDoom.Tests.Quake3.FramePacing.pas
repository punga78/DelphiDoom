{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the length of a frame          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.FramePacing;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3FramePacing = class
  public
    [Test]
    [TestCase('default', '85,11')]
    [TestCase('lento', '20,50')]
    [TestCase('nessun limite', '0,1')]
    [TestCase('oltre il millisecondo', '5000,1')]
    procedure IlClientDovrebbeSeguireComMaxFps(AMaxFps, AExpected: Integer);
    [Test]
    procedure IlServerDovrebbeSeguireSvFps;
    [Test]
    procedure IlTaglioDiUnClientDovrebbeDipendereDalServerDelProcesso;
  end;

implementation

uses
  DelphiDoom.Quake3.FramePacing;

procedure TTestQ3FramePacing.IlClientDovrebbeSeguireComMaxFps(AMaxFps, AExpected: Integer);
begin
  Assert.AreEqual<Integer>(AExpected, TQ3FramePacing.ClientMinMilliseconds(AMaxFps));
end;

procedure TTestQ3FramePacing.IlServerDovrebbeSeguireSvFps;
begin
  Assert.AreEqual<Integer>(50, TQ3FramePacing.ServerMinMilliseconds(20));
  Assert.AreEqual<Integer>(1000, TQ3FramePacing.ServerMinMilliseconds(0));
end;

procedure TTestQ3FramePacing.IlTaglioDiUnClientDovrebbeDipendereDalServerDelProcesso;
begin
  Assert.AreEqual<Integer>(200, TQ3FramePacing.ClientClampMilliseconds(True));
  Assert.AreEqual<Integer>(5000, TQ3FramePacing.ClientClampMilliseconds(False));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3FramePacing);

end.
