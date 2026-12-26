{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 headless program - the guis of the entities }
{  in a save game, with the guis of the engine                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.GuiSave;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.Classes, DUnitX.TestFramework, DelphiDoom.D3Game.HudGuis.Intf, DelphiDoom.Doom3.HudGuis,
  DelphiDoom.Doom3.HudGuiAdapter, DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>
  ///   WriteUserInterface and ReadUserInterface of the gui of an entity with the guis of the engine (TD3HudGuis on
  ///   files in memory): what the scripts of the gui changed, in its state and in its windows, comes back after the
  ///   restore (before only the states of setGuiParm were saved)
  /// </summary>
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3GuiSave = class
  strict private
    type
      /// <summary>A map rig with the guis of the engine for its entities and the panel loaded</summary>
      TPanelGame = class
      strict private
        FRig: TD3MapRig;
        FGuis: ID3HudGuis;
      public
        constructor Create;
        destructor Destroy; override;
        procedure SaveTo(const AStream: TStream);
        procedure RestoreFrom(const AStream: TStream);
        function Panel: TD3HudGuiAdapter;
        property Rig: TD3MapRig read FRig;
      end;
  public
    /// <summary>
    ///   The named event of the gui writes a state (<c>gui::done</c>) and the text of a window: a save after it and a
    ///   restore on the map populated again give both back; the gui then has the time of the game
    /// </summary>
    [Test]
    procedure DovrebbeRimettereLoStatoELeFinestreScrittiDaiCopioniDellaGui;
    /// <summary>
    ///   RestoreState answers false for a block of a gui of another file or one cut short (ReadUserInterface then
    ///   raises the error of the restore)
    /// </summary>
    [Test]
    procedure UnBloccoDiUnAltraGuiNonDovrebbeEssereLetto;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Collision.Types, DelphiDoom.Collision.Intf, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.D3Game.SaveClassTable, DelphiDoom.D3Game.WorldSaveClasses,
  DelphiDoom.D3Game.GameSaveGame;

const
  SMapName = 'panels';
  SPanelGui = 'windowDef Desktop {'#10'  rect 0, 0, 640, 480'#10 +
    '  onNamedEvent go { set "gui::done" "yes" ; }'#10 +
    '  windowDef box {'#10'    rect 10, 10, 100, 50'#10'    text "before"'#10 +
    '    onNamedEvent go { set "text" "after" ; }'#10'  }'#10'}'#10;
  SOtherGui = 'windowDef Desktop {'#10'  rect 0, 0, 640, 480'#10'}'#10;
  SEntities = '{'#10'"classname" "func_static"'#10'"name" "panel"'#10'"origin" "0 64 16"'#10 +
    '"gui" "guis/panel.gui"'#10'}'#10;
  SScript = 'void main() { }'#10;

{ TTestDoom3GuiSave.TPanelGame }

constructor TTestDoom3GuiSave.TPanelGame.Create;
begin
  inherited Create;
  FRig := TD3MapRig.Create;
  FRig.Scripts.Files.SetFile('guis/panel.gui', SPanelGui);
  FRig.Scripts.Files.SetFile('guis/other.gui', SOtherGui);
  FGuis := TD3HudGuis.Create(FRig.Scripts.Files, FRig.Declarations);
  FRig.Game.EntityGuis := FGuis;
  FRig.AddMap(SMapName, SScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + SEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
end;

destructor TTestDoom3GuiSave.TPanelGame.Destroy;
begin
  FreeAndNil(FRig);
  FGuis := nil;
  inherited Destroy;
end;

procedure TTestDoom3GuiSave.TPanelGame.SaveTo(const AStream: TStream);
var
  LTable: TD3SaveClassTable;
  LClasses: ID3SaveClasses;
  LSaver: TD3GameSaveGame;
begin
  LTable := TD3SaveClassTable.Create(FRig.Classes);
  LClasses := LTable;
  TD3WorldSaveClasses.RegisterClasses(LTable);
  LTable.RegisterClass('idPlainStart', nil, nil);
  LSaver := TD3GameSaveGame.Create(FRig.Game, LClasses, FRig.Scripts.Machine);
  try
    LSaver.Save(AStream);
  finally
    LSaver.Free;
  end;
end;

procedure TTestDoom3GuiSave.TPanelGame.RestoreFrom(const AStream: TStream);
var
  LTable: TD3SaveClassTable;
  LClasses: ID3SaveClasses;
  LSaver: TD3GameSaveGame;
  LCatalog: ICollisionMaterialCatalog;
begin
  LTable := TD3SaveClassTable.Create(FRig.Classes);
  LClasses := LTable;
  TD3WorldSaveClasses.RegisterClasses(LTable);
  LTable.RegisterClass('idPlainStart', nil, nil);
  LCatalog := FRig.Catalog;
  LSaver := TD3GameSaveGame.Create(FRig.Game, LClasses, FRig.Scripts.Machine,
    function(const AName: AnsiString): TCollisionMaterial
    begin
      Result := LCatalog.FindMaterial(string(AName));
    end);
  try
    AStream.Position := 0;
    LSaver.Restore(AStream);
  finally
    LSaver.Free;
  end;
end;

function TTestDoom3GuiSave.TPanelGame.Panel: TD3HudGuiAdapter;
begin
  Result := TD3HudGuiAdapter(FRig.Game.FindEntity('panel').Guis.Guis[0] as TObject);
end;

{ TTestDoom3GuiSave }

procedure TTestDoom3GuiSave.DovrebbeRimettereLoStatoELeFinestreScrittiDaiCopioniDellaGui;
var
  LSaved, LRestored: TPanelGame;
  LFirst, LSecond: TMemoryStream;
begin
  LFirst := TMemoryStream.Create;
  LSecond := TMemoryStream.Create;
  LRestored := nil;
  LSaved := TPanelGame.Create;
  try
    LSaved.Rig.Frames(2);
    LSaved.Panel.HandleNamedEvent('go');
    Assert.AreEqual('yes', string(LSaved.Panel.GetStateString('done')), 'the state written by the gui');
    Assert.AreEqual('after', string(LSaved.Panel.WindowText('box')), 'the text written by the gui');
    LSaved.SaveTo(LFirst);
    LRestored := TPanelGame.Create;
    Assert.AreEqual('before', string(LRestored.Panel.WindowText('box')), 'the gui of the map populated again');
    LRestored.RestoreFrom(LFirst);
    Assert.AreEqual('yes', string(LRestored.Panel.GetStateString('done')));
    Assert.AreEqual('after', string(LRestored.Panel.WindowText('box')));
    // not the same bytes: ReadUserInterface ends with StateChanged( gameLocal.time ), which gives the gui the time of
    // the game (here 32 ms) where the save had the time of its last StateChanged (the spawn, 0), as in the original
    LRestored.SaveTo(LSecond);
    Assert.AreEqual<Int64>(LFirst.Size, LSecond.Size, 'the size of a second save');
    Assert.AreEqual(LRestored.Rig.Game.Time, LRestored.Panel.Gui.Time, 'the time of the gui after the restore');
  finally
    LRestored.Free;
    LSaved.Free;
    LSecond.Free;
    LFirst.Free;
  end;
end;

procedure TTestDoom3GuiSave.UnBloccoDiUnAltraGuiNonDovrebbeEssereLetto;
var
  LGuis: ID3HudGuis;
  LRig: TD3MapRig;
begin
  LRig := TD3MapRig.Create;
  try
    LRig.Scripts.Files.SetFile('guis/panel.gui', SPanelGui);
    LRig.Scripts.Files.SetFile('guis/other.gui', SOtherGui);
    LGuis := TD3HudGuis.Create(LRig.Scripts.Files, LRig.Declarations);
    // the windows of the panel are not those of the other gui: the block does not fit
    Assert.IsFalse(LGuis.FindGui('guis/other.gui', True, False).RestoreState(
      LGuis.FindGui('guis/panel.gui', True, False).SaveState), 'another file');
    Assert.IsFalse(LGuis.FindGui('guis/panel.gui', True, False).RestoreState([1, 2, 3]), 'a block cut short');
  finally
    LGuis := nil;
    LRig.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3GuiSave);

end.
