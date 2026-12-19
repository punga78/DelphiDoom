{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the script states of         }
{  idWeapon (SetState, UpdateScript, ConstructScriptObject, Event_WeaponState) }
{  and the synthetic usercmd, with a fake script machine                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.WeaponScript;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, DUnitX.TestFramework, DelphiDoom.D3Game.ActorScripts.Intf, DelphiDoom.D3Game.Weapon.Script,
  DelphiDoom.Tests.D3Game.WorldRig, DelphiDoom.Tests.D3Game.FakeWeaponScripts;

type
  /// <summary>TD3WeaponScript and TD3TestUsercmds; the expected values are read from Weapon.cpp</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameWeaponScript = class
  strict private
    FRig: TD3WorldRig;
    FLog: TStringList;
    FScripts: TD3FakeWeaponScripts;
    FScriptsRef: ID3ActorScripts;
    FScript: TD3WeaponScript;
    function Count(const AText: string): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlCostruttoreDovrebbeGirareSubito;
    [Test]
    procedure SenzaInitDovrebbeDareErrore;
    [Test]
    procedure NienteCollegatoNonDovrebbeFareNulla;
    [Test]
    procedure WeaponStateDovrebbeEntrareAlProssimoGiro;
    [Test]
    procedure UnoStatoMancanteDovrebbeDareErrore;
    [Test]
    procedure UnThreadFinitoDovrebbeGirareUndiciVolte;
    [Test]
    procedure WeaponReloadDovrebbeTornareFalsoDopoLAggiornamento;
    [Test]
    procedure LoStatoFireDovrebbeSegnareIlFuoco;
    [Test]
    procedure LUsercmdDiProvaDovrebbeTenereIPulsantiEMandareGliImpulsi;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.TestUsercmds;

{ TTestD3GameWeaponScript }

procedure TTestD3GameWeaponScript.Setup;
begin
  FRig := TD3WorldRig.Create;
  FLog := TStringList.Create;
  FScripts := TD3FakeWeaponScripts.Create(FLog, ['init', 'Raise', 'Idle', 'Fire']);
  FScriptsRef := FScripts;
  FScript := TD3WeaponScript.Create(FScriptsRef, FRig.Game, 5);
end;

procedure TTestD3GameWeaponScript.TearDown;
begin
  FScript.Free;
  FScriptsRef := nil;
  FLog.Free;
  FRig.Free;
end;

function TTestD3GameWeaponScript.Count(const AText: string): Integer;
var
  LLine: string;
begin
  Result := 0;
  for LLine in FLog do
    if LLine = AText then
      Inc(Result);
end;

procedure TTestD3GameWeaponScript.IlCostruttoreDovrebbeGirareSubito;
begin
  FScript.Link;
  FScript.Construct;
  Assert.AreEqual('END,CLEAR,CALL init,EXECUTE', string.Join(',', FLog.ToStringArray));
end;

procedure TTestD3GameWeaponScript.SenzaInitDovrebbeDareErrore;
var
  LScripts: ID3ActorScripts;
  LScript: TD3WeaponScript;
begin
  LScripts := TD3FakeWeaponScripts.Create(FLog, ['Idle']);
  LScript := TD3WeaponScript.Create(LScripts, FRig.Game, 5);
  try
    Assert.WillRaise(
      procedure
      begin
        LScript.Construct;
      end, ED3GameException);
    Assert.IsTrue(Pos('Missing constructor on', FRig.World.Trace.Text) > 0, FRig.World.Trace.Text);
  finally
    LScript.Free;
  end;
end;

procedure TTestD3GameWeaponScript.NienteCollegatoNonDovrebbeFareNulla;
begin
  FScript.SetState('Idle', 0);
  FScript.Update;
  FScript.SetBoolean(D3_WEAPON_ATTACK, True);
  Assert.AreEqual(0, FLog.Count);
  Assert.IsFalse(FScript.GetBoolean(D3_WEAPON_ATTACK));
end;

procedure TTestD3GameWeaponScript.WeaponStateDovrebbeEntrareAlProssimoGiro;
begin
  FScript.Link;
  FScript.RequestState('Raise', 3);
  Assert.AreEqual('DONE', string.Join(',', FLog.ToStringArray));
  Assert.AreEqual('Raise', string(FScript.IdealState));
  Assert.AreEqual('', string(FScript.State));
  FLog.Clear;
  FScript.Update;
  // the state is entered, then the thread is not done: one round only
  Assert.AreEqual('CALL Raise,EXECUTE', string.Join(',', FLog.ToStringArray));
  Assert.AreEqual('Raise', string(FScript.State));
  Assert.AreEqual('', string(FScript.IdealState));
  Assert.AreEqual(3, FScript.BlendFrames);
end;

procedure TTestD3GameWeaponScript.UnoStatoMancanteDovrebbeDareErrore;
begin
  FScript.Link;
  Assert.WillRaise(
    procedure
    begin
      FScript.RequestState('Reload', 0);
    end, ED3GameException);
  Assert.IsTrue(Pos('Can''t find function', FRig.World.Trace.Text) > 0, FRig.World.Trace.Text);
end;

procedure TTestD3GameWeaponScript.UnThreadFinitoDovrebbeGirareUndiciVolte;
begin
  FScript.Link;
  FScripts.Thread.Done := True;
  FScript.Update;
  // while ( ( thread->Execute() || idealState.Length() ) && count-- ): count is 10
  Assert.AreEqual(11, Count('EXECUTE'));
end;

procedure TTestD3GameWeaponScript.WeaponReloadDovrebbeTornareFalsoDopoLAggiornamento;
begin
  FScript.Link;
  FScript.SetBoolean(D3_WEAPON_RELOAD, True);
  Assert.IsTrue(FScript.GetBoolean(D3_WEAPON_RELOAD));
  FScript.Update;
  Assert.IsFalse(FScript.GetBoolean(D3_WEAPON_RELOAD));
end;

procedure TTestD3GameWeaponScript.LoStatoFireDovrebbeSegnareIlFuoco;
begin
  FScript.Link;
  FScript.RequestState('Fire', 1);
  Assert.IsTrue(FScript.Firing);
  FScript.RequestState('Idle', 1);
  Assert.IsFalse(FScript.Firing);
end;

procedure TTestD3GameWeaponScript.LUsercmdDiProvaDovrebbeTenereIPulsantiEMandareGliImpulsi;
var
  LUsercmds: TD3TestUsercmds;
  LRef: IInterface;
  LArgs: TIdCmdArgs;
  LCmd: TD3Usercmd;
begin
  LUsercmds := TD3TestUsercmds.Create;
  LRef := LUsercmds;
  LArgs := TIdCmdArgs.Create;
  try
    Assert.AreEqual(0, Integer(LUsercmds.TicCmd(1).Buttons), 'empty by default');
    LArgs.TokenizeString('testUsercmd attack 1', False);
    Assert.IsTrue(LUsercmds.Execute(LArgs));
    LCmd := LUsercmds.TicCmd(7);
    Assert.AreEqual(BUTTON_ATTACK, Integer(LCmd.Buttons));
    Assert.AreEqual(7, LCmd.GameFrame);
    LArgs.TokenizeString('testUsercmd impulse 14', False);
    Assert.IsTrue(LUsercmds.Execute(LArgs));
    LCmd := LUsercmds.TicCmd(8);
    Assert.AreEqual(14, Integer(LCmd.Impulse));
    Assert.AreEqual(UCF_IMPULSE_SEQUENCE, Integer(LCmd.Flags));
    LArgs.TokenizeString('testUsercmd attack 0', False);
    Assert.IsTrue(LUsercmds.Execute(LArgs));
    Assert.AreEqual(0, Integer(LUsercmds.TicCmd(9).Buttons));
    LArgs.TokenizeString('testUsercmd shoot', False);
    Assert.IsFalse(LUsercmds.Execute(LArgs));
  finally
    LArgs.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameWeaponScript);

end.
