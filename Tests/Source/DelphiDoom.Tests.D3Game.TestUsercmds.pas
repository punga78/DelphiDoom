{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the moves and the yaw of the }
{  synthetic usercmd (TD3TestUsercmds)                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.TestUsercmds;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.TestUsercmds;

type
  /// <summary>The commands forward, right and yaw of TD3TestUsercmds (attack, impulse: TTestD3GameWeaponScript)</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameTestUsercmds = class
  strict private
    FUsercmds: TD3TestUsercmds;
    FUsercmdsRef: IInterface;
    function Execute(const AText: AnsiString): Boolean;
  public
    /// <summary>A usercmd with nothing pressed</summary>
    [Setup]
    procedure Setup;
    /// <summary>Releases the usercmd</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ForwardDovrebbeMettereIlPassoInOgniTic;
    [Test]
    procedure IPassiDovrebberoRestareNeiLimitiDiUnoShortInt;
    [Test]
    procedure YawDovrebbeEssereUnoShortConIlRiavvolgimento;
    [Test]
    procedure UnComandoSenzaNumeroDovrebbeEssereRifiutato;
  end;

implementation

uses
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.D3Host.Input.Types;

procedure TTestD3GameTestUsercmds.Setup;
begin
  FUsercmds := TD3TestUsercmds.Create;
  FUsercmdsRef := FUsercmds;
end;

procedure TTestD3GameTestUsercmds.TearDown;
begin
  FUsercmds := nil;
  FUsercmdsRef := nil;
end;

function TTestD3GameTestUsercmds.Execute(const AText: AnsiString): Boolean;
var
  LArgs: TIdCmdArgs;
begin
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString(AText, False);
    Result := FUsercmds.Execute(LArgs);
  finally
    LArgs.Free;
  end;
end;

procedure TTestD3GameTestUsercmds.ForwardDovrebbeMettereIlPassoInOgniTic;
var
  LCmd: TD3Usercmd;
begin
  Assert.IsTrue(Execute('testUsercmd forward 127'));
  Assert.IsTrue(Execute('testUsercmd right -64'));
  LCmd := FUsercmds.TicCmd(1);
  Assert.AreEqual(127, Integer(LCmd.ForwardMove));
  Assert.AreEqual(-64, Integer(LCmd.RightMove));
  Assert.AreEqual(127, Integer(FUsercmds.TicCmd(2).ForwardMove), 'every tic');
  // clear releases the buttons only
  Assert.IsTrue(Execute('testUsercmd clear'));
  Assert.AreEqual(127, Integer(FUsercmds.TicCmd(3).ForwardMove));
end;

procedure TTestD3GameTestUsercmds.IPassiDovrebberoRestareNeiLimitiDiUnoShortInt;
begin
  Execute('testUsercmd forward 500');
  Assert.AreEqual(127, Integer(FUsercmds.TicCmd(1).ForwardMove));
  Execute('testUsercmd forward -500');
  Assert.AreEqual(-127, Integer(FUsercmds.TicCmd(1).ForwardMove));
end;

procedure TTestD3GameTestUsercmds.YawDovrebbeEssereUnoShortConIlRiavvolgimento;
begin
  Execute('testUsercmd yaw 16384');
  Assert.AreEqual(16384, Integer(FUsercmds.TicCmd(1).Angles[1]));
  Assert.AreEqual(0, Integer(FUsercmds.TicCmd(1).Angles[0]), 'the pitch does not change');
  // 270 degrees: the short of ANGLE2SHORT wraps to -90
  Execute('testUsercmd yaw 49152');
  Assert.AreEqual(-16384, Integer(FUsercmds.TicCmd(1).Angles[1]));
end;

procedure TTestD3GameTestUsercmds.UnComandoSenzaNumeroDovrebbeEssereRifiutato;
begin
  Assert.IsFalse(Execute('testUsercmd forward fast'));
  Assert.IsFalse(Execute('testUsercmd yaw'));
  Assert.AreEqual(0, Integer(FUsercmds.TicCmd(1).ForwardMove));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameTestUsercmds);

end.
