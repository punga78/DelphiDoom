{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - renderEntity.gui of an       }
{  entity (TD3EntityGuiSet) on the fake guis of the hud                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.EntityGuiSet;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.EntityGuiSet,
  DelphiDoom.Tests.D3Game.FakeHudGuis;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameEntityGuiSet = class
  strict private
    FGuis: TD3FakeHudGuis;
    FGuisRef: IInterface;
    FArgs: TIdDict;
    function CountLines(const AText: string): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>An entity with no key gui, gui2 or gui3 has no set</summary>
    [Test]
    procedure DovrebbeDareNilSenzaChiaviGui;
    /// <summary>
    ///   AddRenderGui: a gui for each key (gui and gui3 here, not gui2), unique with a key gui_parm, with the
    ///   gui_parm keys and noninteractive in the state, updated twice (ParseSpawnArgsToRenderEntity and Spawn)
    /// </summary>
    [Test]
    procedure DovrebbeCaricareLeGuiDelleChiaviConIParametri;
    /// <summary>Without gui_parm keys the gui is shared (FindGui with needUnique false)</summary>
    [Test]
    procedure SenzaParametriLaGuiNonDovrebbeEssereUnica;
    /// <summary>
    ///   Event_SetGuiParm: the state of every gui, a key gui_* in the spawn args too, a key of another prefix not
    ///   in the spawn args
    /// </summary>
    [Test]
    procedure SetGuiParmDovrebbeScrivereNelleGuiENelleChiaviGui;
    /// <summary>Event_SetGuiFloat: the value written as %f (six decimals), the spawn args untouched</summary>
    [Test]
    procedure SetGuiFloatDovrebbeScrivereSeiDecimali;
    /// <summary>A gui that cannot be read leaves its slot empty: no gui, setGuiParm does nothing</summary>
    [Test]
    procedure SenzaGuiSetGuiParmNonDovrebbeFareNulla;
    /// <summary>
    ///   The save holds the states written by the scripts; the restore writes them into the guis of the set made
    ///   by the spawn, and a restore with no set reads the save all the same
    /// </summary>
    [Test]
    procedure DopoIlRestoreDovrebbeRimettereGliStatiScritti;
    /// <summary>idEntity::TriggerGuis: Trigger of every gui of the set at the time given, the empty slots skipped</summary>
    [Test]
    procedure TriggerDovrebbeChiamareOgniGui;
    /// <summary>
    ///   The gui loop of UpdateChangeableSpawnArgs: the gui_parm keys and noninteractive of the arguments given in
    ///   every gui, StateChanged, nothing kept as written by the scripts
    /// </summary>
    [Test]
    procedure UpdateFromArgsDovrebbeRiscrivereIParametriDelleGui;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.D3Game.HudGui.Intf, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.Tests.D3Game.FakeSaveClasses;

procedure TTestD3GameEntityGuiSet.Setup;
begin
  FGuis := TD3FakeHudGuis.Create;
  FGuisRef := FGuis;
  FArgs := TIdDict.Create;
end;

procedure TTestD3GameEntityGuiSet.TearDown;
begin
  FArgs.Free;
  FGuis := nil;
  FGuisRef := nil;
end;

function TTestD3GameEntityGuiSet.CountLines(const AText: string): Integer;
var
  LLine: string;
begin
  Result := 0;
  for LLine in FGuis.Lines do
    if LLine = AText then
      Inc(Result);
end;

procedure TTestD3GameEntityGuiSet.DovrebbeDareNilSenzaChiaviGui;
var
  LSet: TD3EntityGuiSet;
begin
  FArgs.SetValue('gui_parm1', 'x');
  LSet := TD3EntityGuiSet.CreateFromSpawnArgs(FGuis, FArgs, 0);
  Assert.IsNull(LSet);
  Assert.AreEqual(0, FGuis.Lines.Count);
end;

procedure TTestD3GameEntityGuiSet.DovrebbeCaricareLeGuiDelleChiaviConIParametri;
var
  LSet: TD3EntityGuiSet;
begin
  FArgs.SetValue('gui', 'guis/a.gui');
  FArgs.SetValue('gui3', 'guis/c.gui');
  FArgs.SetValue('gui_parm1', 'one');
  FArgs.SetValue('gui_noninteractive', '1');
  LSet := TD3EntityGuiSet.CreateFromSpawnArgs(FGuis, FArgs, 160);
  try
    Assert.IsNotNull(LSet);
    Assert.IsTrue(LSet.HasGui);
    Assert.IsNotNull(LSet.Guis[0]);
    Assert.IsNull(LSet.Guis[1]);
    Assert.IsNotNull(LSet.Guis[2]);
    Assert.AreEqual('one', string(LSet.Guis[0].GetStateString('gui_parm1')));
    Assert.AreEqual('1', string(LSet.Guis[2].GetStateString('noninteractive')));
    Assert.AreEqual(1, CountLines('FIND guis/a.gui 1 0'), 'unique: the entity has a gui_parm');
    // once by AddRenderGui, once by the loop of idEntity::Spawn
    Assert.AreEqual(2, CountLines('guis/a.gui STATECHANGED 160'));
    Assert.AreEqual(2, CountLines('guis/c.gui STATECHANGED 160'));
  finally
    LSet.Free;
  end;
end;

procedure TTestD3GameEntityGuiSet.TriggerDovrebbeChiamareOgniGui;
var
  LSet: TD3EntityGuiSet;
begin
  FArgs.SetValue('gui', 'guis/a.gui');
  FArgs.SetValue('gui3', 'guis/c.gui');
  LSet := TD3EntityGuiSet.CreateFromSpawnArgs(FGuis, FArgs, 0);
  try
    LSet.Trigger(640);
    Assert.AreEqual(1, CountLines('guis/a.gui TRIGGER 640'));
    Assert.AreEqual(1, CountLines('guis/c.gui TRIGGER 640'));
    Assert.AreEqual(0, LSet.Written.GetNumKeyVals, 'no state written');
  finally
    LSet.Free;
  end;
end;

procedure TTestD3GameEntityGuiSet.UpdateFromArgsDovrebbeRiscrivereIParametriDelleGui;
var
  LSet: TD3EntityGuiSet;
  LSource: TIdDict;
begin
  FArgs.SetValue('gui', 'guis/a.gui');
  FArgs.SetValue('gui_parm1', 'one');
  LSet := TD3EntityGuiSet.CreateFromSpawnArgs(FGuis, FArgs, 0);
  LSource := TIdDict.Create;
  try
    LSource.SetValue('gui_parm1', 'two');
    LSource.SetValue('gui_noninteractive', '1');
    LSource.SetValue('other', 'x');
    LSet.UpdateFromArgs(LSource, 320);
    Assert.AreEqual('two', string(LSet.Guis[0].GetStateString('gui_parm1')));
    Assert.AreEqual('1', string(LSet.Guis[0].GetStateString('noninteractive')));
    Assert.AreEqual('', string(LSet.Guis[0].GetStateString('other')), 'only the gui_parm keys');
    Assert.AreEqual(1, CountLines('guis/a.gui STATECHANGED 320'));
    Assert.AreEqual(0, LSet.Written.GetNumKeyVals, 'not a state written by the scripts');
    Assert.WillRaise(
      procedure
      begin
        LSet.UpdateFromArgs(nil, 0);
      end, EArgumentNilException);
  finally
    LSource.Free;
    LSet.Free;
  end;
end;

procedure TTestD3GameEntityGuiSet.SenzaParametriLaGuiNonDovrebbeEssereUnica;
var
  LSet: TD3EntityGuiSet;
begin
  FArgs.SetValue('gui2', 'guis/b.gui');
  LSet := TD3EntityGuiSet.CreateFromSpawnArgs(FGuis, FArgs, 0);
  try
    Assert.IsNotNull(LSet.Guis[1]);
    Assert.AreEqual(1, CountLines('FIND guis/b.gui 0 0'));
  finally
    LSet.Free;
  end;
end;

procedure TTestD3GameEntityGuiSet.SetGuiParmDovrebbeScrivereNelleGuiENelleChiaviGui;
var
  LSet: TD3EntityGuiSet;
begin
  FArgs.SetValue('gui', 'guis/a.gui');
  FArgs.SetValue('gui2', 'guis/b.gui');
  LSet := TD3EntityGuiSet.CreateFromSpawnArgs(FGuis, FArgs, 0);
  try
    LSet.SetGuiParm('gui_parm2', '3', FArgs, 480);
    LSet.SetGuiParm('score', '7', FArgs, 480);
    Assert.AreEqual('3', string(LSet.Guis[0].GetStateString('gui_parm2')));
    Assert.AreEqual('3', string(LSet.Guis[1].GetStateString('gui_parm2')));
    Assert.AreEqual('7', string(LSet.Guis[1].GetStateString('score')));
    Assert.AreEqual('3', string(FArgs.GetString('gui_parm2')), 'a key gui_* goes to the spawn args');
    Assert.AreEqual(-1, FArgs.FindKeyIndex('score'), 'another key does not');
    Assert.AreEqual(2, CountLines('guis/a.gui STATECHANGED 480'));
    Assert.AreEqual(2, LSet.Written.GetNumKeyVals);
  finally
    LSet.Free;
  end;
end;

procedure TTestD3GameEntityGuiSet.SetGuiFloatDovrebbeScrivereSeiDecimali;
var
  LSet: TD3EntityGuiSet;
begin
  FArgs.SetValue('gui', 'guis/a.gui');
  LSet := TD3EntityGuiSet.CreateFromSpawnArgs(FGuis, FArgs, 0);
  try
    LSet.SetGuiFloat('gui_parm4', 1.5, 16);
    Assert.AreEqual('1.500000', string(LSet.Guis[0].GetStateString('gui_parm4')));
    Assert.AreEqual(-1, FArgs.FindKeyIndex('gui_parm4'), 'setGuiFloat does not touch the spawn args');
  finally
    LSet.Free;
  end;
end;

procedure TTestD3GameEntityGuiSet.SenzaGuiSetGuiParmNonDovrebbeFareNulla;
var
  LSet: TD3EntityGuiSet;
begin
  FGuis.Missing.Add('guis/missing.gui');
  FArgs.SetValue('gui', 'guis/missing.gui');
  LSet := TD3EntityGuiSet.CreateFromSpawnArgs(FGuis, FArgs, 0);
  try
    Assert.IsNotNull(LSet, 'the key is there');
    Assert.IsFalse(LSet.HasGui);
    LSet.SetGuiParm('gui_parm1', '1', FArgs, 0);
    Assert.AreEqual(-1, FArgs.FindKeyIndex('gui_parm1'));
    Assert.AreEqual(0, LSet.Written.GetNumKeyVals);
  finally
    LSet.Free;
  end;
end;

procedure TTestD3GameEntityGuiSet.DopoIlRestoreDovrebbeRimettereGliStatiScritti;
var
  LSet, LRestored: TD3EntityGuiSet;
  LStream: TMemoryStream;
  LRestore: ID3RestoreGame;
begin
  FArgs.SetValue('gui', 'guis/a.gui');
  LStream := TMemoryStream.Create;
  LRestored := nil;
  try
    LSet := TD3EntityGuiSet.CreateFromSpawnArgs(FGuis, FArgs, 0);
    try
      LSet.SetGuiParm('gui_parm1', '1', FArgs, 32);
      LSet.SetGuiParm('gui_parm1', '2', FArgs, 48);
      LSet.SetGuiFloat('level', 0.25, 48);
      // two copies: the second one is read by a restore with no set
      LSet.SaveTo(TD3FakeSaveClasses.CreateSave(LStream));
      LSet.SaveTo(TD3FakeSaveClasses.CreateSave(LStream));
    finally
      LSet.Free;
    end;
    // the entity spawned again on the map: its gui has only the keys of the spawn
    FArgs.Delete('gui_parm1');
    LRestored := TD3EntityGuiSet.CreateFromSpawnArgs(FGuis, FArgs, 0);
    Assert.AreEqual('', string(LRestored.Guis[0].GetStateString('gui_parm1')));
    LStream.Position := 0;
    LRestore := TD3FakeSaveClasses.CreateRestore(LStream);
    TD3EntityGuiSet.RestoreFrom(LRestored, LRestore, 64);
    Assert.AreEqual('2', string(LRestored.Guis[0].GetStateString('gui_parm1')));
    Assert.AreEqual('0.250000', string(LRestored.Guis[0].GetStateString('level')));
    Assert.AreEqual(2, LRestored.Written.GetNumKeyVals);
    // ReadUserInterface: the whole gui, then one StateChanged at the time of the game
    Assert.AreEqual(1, CountLines('guis/a.gui STATECHANGED 64'), 'the StateChanged of ReadUserInterface');
    TD3EntityGuiSet.RestoreFrom(nil, LRestore, 64);
    Assert.AreEqual(LStream.Size, LStream.Position, 'both copies read');
  finally
    LRestored.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameEntityGuiSet);

end.
