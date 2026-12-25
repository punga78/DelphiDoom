{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - setGuiParm and setGuiFloat   }
{  from the script of a synthetic map, and the guis of the entities in the     }
{  save                                                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.EntityGuiEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.FakeHudGuis;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameEntityGuiEvents = class
  strict private
    function CreateRig(const AGuis: TD3FakeHudGuis): TD3MapRig;
  public
    /// <summary>
    ///   The script writes into the gui of the panel (a key gui_* goes to its spawn args too, setGuiFloat with six
    ///   decimals); the entity with no gui ignores setGuiParm; no warning of an event not supported
    /// </summary>
    [Test]
    procedure IlCopioneDovrebbeScrivereNellaGuiDelPannello;
    /// <summary>A game with no guis of the entities: no gui, setGuiParm changes nothing</summary>
    [Test]
    procedure SenzaGuiDelleEntitaSetGuiParmNonDovrebbeFareNulla;
    /// <summary>
    ///   idEntity::Save with the guis: the states written by the script come back into the gui of the panel of the
    ///   map populated again
    /// </summary>
    [Test]
    procedure GliStatiDellaGuiDovrebberoPassareDalSalvataggio;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.D3Game.Entity, DelphiDoom.Tests.D3Game.FakeSaveClasses;

const
  SMapName = 'guis';
  SEntities = '{'#10'"classname" "func_static"'#10'"name" "panel"'#10'"origin" "0 64 16"'#10 +
    '"gui" "guis/panel.gui"'#10'"gui_parm1" "0"'#10'}'#10 +
    '{'#10'"classname" "func_static"'#10'"name" "plain"'#10'"origin" "0 -64 16"'#10'}'#10;
  SEventDeclarations = 'scriptEvent void setGuiParm( string key, string value );'#10 +
    'scriptEvent void setGuiFloat( string key, float f );'#10;
  SScript = SEventDeclarations + 'void main() {'#10 +
    '  $panel.setGuiParm( "gui_parm1", "5" );'#10 +
    '  $panel.setGuiParm( "other", "x" );'#10 +
    '  $panel.setGuiFloat( "gui_parm2", 2 );'#10 +
    '  $plain.setGuiParm( "gui_parm1", "5" );'#10 +
    '}'#10;

function TTestD3GameEntityGuiEvents.CreateRig(const AGuis: TD3FakeHudGuis): TD3MapRig;
begin
  Result := TD3MapRig.Create;
  Result.Game.EntityGuis := AGuis;
  Result.AddMap(SMapName, SScript);
  Result.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + SEntities);
  Result.Runner.LoadMap('maps/' + SMapName);
  Result.Frames(2);
end;

procedure TTestD3GameEntityGuiEvents.IlCopioneDovrebbeScrivereNellaGuiDelPannello;
var
  LGuis: TD3FakeHudGuis;
  LGuisRef: IInterface;
  LRig: TD3MapRig;
  LPanel, LPlain: TD3Entity;
begin
  LGuis := TD3FakeHudGuis.Create;
  LGuisRef := LGuis;
  LRig := CreateRig(LGuis);
  try
    LPanel := LRig.Game.FindEntity('panel');
    LPlain := LRig.Game.FindEntity('plain');
    Assert.IsNotNull(LPanel.Guis, 'the panel has a gui');
    Assert.AreEqual('5', string(LPanel.Guis.Guis[0].GetStateString('gui_parm1')));
    Assert.AreEqual('x', string(LPanel.Guis.Guis[0].GetStateString('other')));
    Assert.AreEqual('2.000000', string(LPanel.Guis.Guis[0].GetStateString('gui_parm2')));
    Assert.AreEqual('5', string(LPanel.SpawnArgs.GetString('gui_parm1')));
    Assert.AreEqual(-1, LPanel.SpawnArgs.FindKeyIndex('other'));
    Assert.IsNull(LPlain.Guis);
    Assert.AreEqual(-1, LPlain.SpawnArgs.FindKeyIndex('gui_parm1'), 'no gui: nothing');
    Assert.IsFalse(Pos('setGuiParm', string(LRig.Scripts.Warnings)) > 0, string(LRig.Scripts.Warnings));
  finally
    LRig.Free;
  end;
end;

procedure TTestD3GameEntityGuiEvents.SenzaGuiDelleEntitaSetGuiParmNonDovrebbeFareNulla;
var
  LRig: TD3MapRig;
  LPanel: TD3Entity;
begin
  LRig := CreateRig(nil);
  try
    LPanel := LRig.Game.FindEntity('panel');
    Assert.IsNull(LPanel.Guis);
    Assert.AreEqual('0', string(LPanel.SpawnArgs.GetString('gui_parm1')));
  finally
    LRig.Free;
  end;
end;

procedure TTestD3GameEntityGuiEvents.GliStatiDellaGuiDovrebberoPassareDalSalvataggio;
var
  LGuis: TD3FakeHudGuis;
  LGuisRef: IInterface;
  LRig, LRestored: TD3MapRig;
  LStream: TMemoryStream;
  LPanel: TD3Entity;
begin
  LGuis := TD3FakeHudGuis.Create;
  LGuisRef := LGuis;
  LStream := TMemoryStream.Create;
  LRestored := nil;
  LRig := CreateRig(LGuis);
  try
    TD3Entity.SaveClass(LRig.Game.FindEntity('panel'), TD3FakeSaveClasses.CreateSave(LStream));
    // the map populated again, with a script that writes nothing
    LRestored := TD3MapRig.Create;
    LRestored.Game.EntityGuis := LGuis;
    LRestored.AddMap(SMapName, SEventDeclarations + 'void main() { }'#10);
    LRestored.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + SEntities);
    LRestored.Runner.LoadMap('maps/' + SMapName);
    LPanel := LRestored.Game.FindEntity('panel');
    Assert.AreEqual('0', string(LPanel.Guis.Guis[0].GetStateString('gui_parm1')), 'the spawn');
    LStream.Position := 0;
    TD3Entity.RestoreClass(LPanel, TD3FakeSaveClasses.CreateRestore(LStream));
    Assert.AreEqual('5', string(LPanel.Guis.Guis[0].GetStateString('gui_parm1')));
    Assert.AreEqual('x', string(LPanel.Guis.Guis[0].GetStateString('other')), 'not a key of the spawn args');
    Assert.AreEqual('2.000000', string(LPanel.Guis.Guis[0].GetStateString('gui_parm2')));
    Assert.AreEqual(LStream.Size, LStream.Position, 'all the save read');
  finally
    LRestored.Free;
    LRig.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameEntityGuiEvents);

end.
