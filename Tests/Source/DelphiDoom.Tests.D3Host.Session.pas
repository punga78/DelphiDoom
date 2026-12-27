{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 session - died, the restart and the         }
{  autosave of the start of a map                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Host.Session;

{$I DelphiDoom.D3Host.inc}

interface

uses
  System.Classes, System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.D3Host.Types,
  DelphiDoom.D3Host.Session.Intf,
  DelphiDoom.D3Host.SessionMenu.Intf, DelphiDoom.D3Host.SessionMenu, DelphiDoom.D3Host.Session,
  DelphiDoom.Tests.D3Host.SessionGuiFake, DelphiDoom.Tests.D3Host.SessionWorld;

type
  /// <summary>The saves of the session: every call written in the log of the world, the answers set by the test</summary>
  // stile-ok: S05 i finti stanno con la sola fixture che li usa
  TFakeSessionSaves = class(TInterfacedObject, ID3SessionSaves)
  strict private
    FLog: TStringList;
    FCanSave: Boolean;
    FHasSave: Boolean;
    FCanRestore: Boolean;
    FMaps: TDictionary<AnsiString, AnsiString>;
  public
    /// <summary>Writes in that log (not owned); saves and has no save</summary>
    constructor Create(const ALog: TStringList);
    /// <summary>Frees the maps of the saves</summary>
    destructor Destroy; override;
    /// <summary>The fake <c>GetAutoSaveName</c>: <c>auto</c> and the map</summary>
    function GetAutoSaveName(const AMapName: AnsiString): AnsiString;
    /// <summary>The fake <c>SaveGame</c>: recorded, the map kept for the name, <c>CanSave</c></summary>
    function SaveGame(const ASaveName, AMapName: AnsiString; const AAutosave: Boolean): Boolean;
    /// <summary>The fake <c>OpenSaveGame</c>: recorded, <c>HasSave</c>, the map kept for the name</summary>
    function OpenSaveGame(const ASaveName: AnsiString; out AMapName: AnsiString; out ACanRestore: Boolean): Boolean;
    /// <summary>The fake <c>RestoreGame</c>: recorded</summary>
    procedure RestoreGame(const ASaveName: AnsiString);
    /// <summary>A save of that name on that map</summary>
    procedure AddSave(const ASaveName, AMapName: AnsiString);
    /// <summary>What SaveGame answers</summary>
    property CanSave: Boolean read FCanSave write FCanSave;
    /// <summary>What OpenSaveGame answers</summary>
    property HasSave: Boolean read FHasSave write FHasSave;
    /// <summary>The version of the save can be restored (true)</summary>
    property CanRestore: Boolean read FCanRestore write FCanRestore;
  end;

  /// <summary>
  ///   TD3Session with the menus and the saves on fakes: died opens the restart menu, the restart loads the autosave
  ///   or the map again for the same player, the start of a map that is not a devmap is saved
  /// </summary>
  [TestFixture]
  [Category('D3Host')]
  // stile-ok: S05 il finto dei salvataggi sopra serve solo a questa fixture
  TTestD3HostSession = class
  strict private
    FState: TD3CommonState;
    FWorld: TFakeSessionWorld;
    FWorldRef: IInterface;
    FRestartMenu: TFakeSessionGui;
    FMenu: TD3SessionMenu;
    FMenuRef: ID3SessionMenu;
    FSaves: TFakeSessionSaves;
    FSavesRef: ID3SessionSaves;
    FSession: TD3Session;
    FSessionRef: IInterface;
    procedure Die;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Died of the game: the map is unloaded and the restart menu is the active gui; no game frame runs</summary>
    [Test]
    procedure DiedDovrebbeScaricareLaMappaEAprireIlMenuDiRiavvio;
    /// <summary>Without the menus died stops the session, as before</summary>
    [Test]
    procedure DiedSenzaMenuDovrebbeFermareLaSessione;
    /// <summary>A map of the console or of the game is saved at its start; a devmap is not</summary>
    [Test]
    procedure UnaMappaDovrebbeSalvareAllInizioMaNonUnDevmap;
    /// <summary>The restart with the autosave: the map loaded again for the same player, the save restored, no autosave</summary>
    [Test]
    procedure IlRiavvioDovrebbeCaricareLAutosaveSenzaSalvareDiNuovo;
    /// <summary>The restart without an autosave: the map again for the same player (MoveToNewMap), saved again</summary>
    [Test]
    procedure IlRiavvioSenzaAutosaveDovrebbeRicaricareLaMappaPerLoStessoGiocatore;
    /// <summary>A restart before any map does nothing</summary>
    [Test]
    procedure IlRiavvioSenzaMappaNonDovrebbeFareNulla;
    /// <summary>Every map loaded counts, the next level and the restart of the same map too; died does not</summary>
    [Test]
    procedure DovrebbeContareOgniMappaCaricataAncheIlRiavvio;
    /// <summary>LoadGame of the menus: the map of the save, not the last map of the session, and the restore</summary>
    [Test]
    procedure IlCaricamentoDovrebbeUsareLaMappaDelSalvataggio;
    /// <summary>A save of another version: the map for the player of the header, no restore</summary>
    [Test]
    procedure UnaVersioneDiversaDovrebbeCaricareSoloLaMappa;
    /// <summary>A save that cannot be opened changes nothing</summary>
    [Test]
    procedure UnSalvataggioCheNonSiApreNonDovrebbeCambiareNulla;
    /// <summary>SaveGame of the menus: only in game, not an autosave, on the map of the session</summary>
    [Test]
    procedure IlSalvataggioDelMenuDovrebbeEssereSoloInPartita;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Host.SessionMenu.Types;

{ TFakeSessionSaves }

constructor TFakeSessionSaves.Create(const ALog: TStringList);
begin
  inherited Create;
  FLog := ALog;
  FCanSave := True;
  FCanRestore := True;
  FMaps := TDictionary<AnsiString, AnsiString>.Create;
end;

destructor TFakeSessionSaves.Destroy;
begin
  FMaps.Free;
  inherited Destroy;
end;

function TFakeSessionSaves.GetAutoSaveName(const AMapName: AnsiString): AnsiString;
begin
  Result := 'auto ' + AMapName;
end;

function TFakeSessionSaves.SaveGame(const ASaveName, AMapName: AnsiString; const AAutosave: Boolean): Boolean;
begin
  FLog.Add(Format('save %s %s', [string(ASaveName), BoolToStr(AAutosave, True)]));
  Result := FCanSave;
  if Result then
    FMaps.AddOrSetValue(ASaveName, AMapName);
end;

function TFakeSessionSaves.OpenSaveGame(const ASaveName: AnsiString; out AMapName: AnsiString;
  out ACanRestore: Boolean): Boolean;
begin
  FLog.Add('can load ' + string(ASaveName));
  Result := FHasSave and FMaps.TryGetValue(ASaveName, AMapName);
  ACanRestore := FCanRestore;
end;

procedure TFakeSessionSaves.AddSave(const ASaveName, AMapName: AnsiString);
begin
  FMaps.AddOrSetValue(ASaveName, AMapName);
end;

procedure TFakeSessionSaves.RestoreGame(const ASaveName: AnsiString);
begin
  FLog.Add('restore ' + string(ASaveName));
end;

{ TTestD3HostSession }

procedure TTestD3HostSession.Setup;
var
  LServices: TD3SessionMenuServices;
begin
  FState := TD3CommonState.Create;
  FState.FrameTime := 160;
  FWorld := TFakeSessionWorld.Create;
  FWorldRef := FWorld as IInterface;
  FWorld.AddGui('guis/mainmenu.gui');
  FRestartMenu := FWorld.AddGui('guis/restart.gui');
  LServices := Default(TD3SessionMenuServices);
  LServices.Guis := FWorld;
  LServices.Screen := FWorld;
  LServices.Host := FWorld;
  LServices.Sounds := FWorld;
  LServices.CVars := FWorld;
  LServices.Values := FWorld;
  LServices.Buffer := FWorld;
  FMenu := TD3SessionMenu.Create(FState, LServices);
  FMenuRef := FMenu;
  FSaves := TFakeSessionSaves.Create(FWorld.Log);
  FSavesRef := FSaves;
  FSession := TD3Session.Create(FState, FWorld, FWorld, FWorld);
  FSessionRef := FSession as IInterface;
  FSession.AttachMenu(FMenuRef);
  FSession.AttachSaves(FSavesRef);
end;

procedure TTestD3HostSession.TearDown;
begin
  FSessionRef := nil;
  FSavesRef := nil;
  FMenuRef := nil;
  FWorldRef := nil;
  FreeAndNil(FState);
end;

procedure TTestD3HostSession.Die;
begin
  FWorld.SessionCommand := 'died';
  FSession.Frame;
end;

procedure TTestD3HostSession.DiedDovrebbeScaricareLaMappaEAprireIlMenuDiRiavvio;
begin
  FSession.Map('maps/game/test1');
  FWorld.Log.Clear;
  Die;
  Assert.AreEqual(TD3SessionState.ssIdle, FSession.Status);
  Assert.AreEqual('', string(FSession.MapName), 'no map runs');
  Assert.AreEqual('maps/game/test1', string(FSession.ServerMap), 'si_map stays');
  Assert.AreEqual('guis/restart.gui', string(FMenu.ActiveGuiName));
  Assert.AreEqual('game frame'#13#10'unload'#13#10, FWorld.Log.Text);
  // SetGUI of the restart menu: the variables of the saves, an empty event, Activate
  Assert.AreEqual('-1', string(FRestartMenu.GetStateString('loadgame_sel_0')));
  Assert.AreEqual('activate True', FRestartMenu.Calls[FRestartMenu.Calls.Count - 1]);
  FSession.Frame;
  Assert.AreEqual(2, FWorld.Log.Count, 'no game frame with the menu up');
end;

procedure TTestD3HostSession.DiedSenzaMenuDovrebbeFermareLaSessione;
begin
  FSession.AttachMenu(nil);
  FSession.Map('maps/game/test1');
  Die;
  Assert.AreEqual(TD3SessionState.ssIdle, FSession.Status);
  Assert.AreEqual('died', string(FSession.GameCommand));
  Assert.AreEqual('unload', FWorld.Log[FWorld.Log.Count - 1]);
end;

procedure TTestD3HostSession.UnaMappaDovrebbeSalvareAllInizioMaNonUnDevmap;
begin
  FSession.Map('maps/game/test1');
  Assert.AreEqual('load maps/game/test1'#13#10'save auto maps/game/test1 True'#13#10, FWorld.Log.Text);
  Assert.AreEqual(1, FSession.Autosaves);
  FWorld.Log.Clear;
  FWorld.SessionCommand := 'map game/test2';
  FSession.Frame;
  Assert.AreEqual('save auto maps/game/test2 True', FWorld.Log[FWorld.Log.Count - 1], 'the map of the game');
  FWorld.Log.Clear;
  FWorld.SessionCommand := 'devmap game/test3';
  FSession.Frame;
  Assert.AreEqual('load maps/game/test3', FWorld.Log[FWorld.Log.Count - 1], 'no autosave of a devmap');
  FSaves.CanSave := False;
  FSession.Map('maps/game/test4');
  Assert.AreEqual(2, FSession.Autosaves, 'a refused save is not counted');
  Assert.AreEqual(TD3SessionState.ssInGame, FSession.Status, 'the map runs without its autosave');
end;

procedure TTestD3HostSession.IlRiavvioDovrebbeCaricareLAutosaveSenzaSalvareDiNuovo;
begin
  FSession.Map('maps/game/test1');
  Die;
  FWorld.Log.Clear;
  FSaves.HasSave := True;
  FSession.RestartMap;
  Assert.AreEqual('can load auto maps/game/test1'#13#10'reload maps/game/test1'#13#10 +
    'restore auto maps/game/test1'#13#10, FWorld.Log.Text);
  Assert.AreEqual(TD3SessionState.ssInGame, FSession.Status);
  Assert.AreEqual('maps/game/test1', string(FSession.MapName));
  Assert.AreEqual('', string(FMenu.ActiveGuiName), 'the restart menu is put away');
  Assert.AreEqual(1, FSession.Restarts);
  Assert.AreEqual(1, FSession.Autosaves, 'LoadGame does not save');
end;

procedure TTestD3HostSession.IlRiavvioSenzaAutosaveDovrebbeRicaricareLaMappaPerLoStessoGiocatore;
begin
  FSession.Map('maps/game/test1');
  Die;
  FWorld.Log.Clear;
  FSession.RestartMap;
  Assert.AreEqual('can load auto maps/game/test1'#13#10'reload maps/game/test1'#13#10 +
    'save auto maps/game/test1 True'#13#10, FWorld.Log.Text);
  Assert.AreEqual(TD3SessionState.ssInGame, FSession.Status);
  Assert.AreEqual('', string(FMenu.ActiveGuiName));
end;

procedure TTestD3HostSession.IlRiavvioSenzaMappaNonDovrebbeFareNulla;
begin
  FSession.RestartMap;
  Assert.AreEqual(0, FWorld.Log.Count);
  Assert.AreEqual(0, FSession.Restarts);
  Assert.AreEqual(TD3SessionState.ssIdle, FSession.Status);
end;

procedure TTestD3HostSession.DovrebbeContareOgniMappaCaricataAncheIlRiavvio;
begin
  Assert.AreEqual(0, FSession.MapLoads);
  FSession.Map('maps/game/test1');
  Assert.AreEqual(1, FSession.MapLoads);
  FWorld.SessionCommand := 'map game/test2';
  FSession.Frame;
  Assert.AreEqual(2, FSession.MapLoads, 'the next level');
  Die;
  Assert.AreEqual(2, FSession.MapLoads, 'died unloads, it loads nothing');
  FSaves.HasSave := True;
  FSession.RestartMap;
  Assert.AreEqual(3, FSession.MapLoads, 'the same map loaded again');
  Assert.AreEqual('maps/game/test2', string(FSession.MapName));
end;

procedure TTestD3HostSession.IlCaricamentoDovrebbeUsareLaMappaDelSalvataggio;
begin
  FSession.StartMenu(False);
  FWorld.Log.Clear;
  FSaves.HasSave := True;
  FSaves.AddSave('slot', 'maps/game/other');
  Assert.IsTrue(FSession.LoadGame('slot'));
  Assert.AreEqual('can load slot'#13#10'reload maps/game/other'#13#10'restore slot'#13#10, FWorld.Log.Text);
  Assert.AreEqual(TD3SessionState.ssInGame, FSession.Status);
  Assert.AreEqual('maps/game/other', string(FSession.ServerMap));
  Assert.AreEqual('', string(FMenu.ActiveGuiName), 'the main menu is put away');
  Assert.AreEqual(1, FSession.GameLoads);
  Assert.AreEqual(0, FSession.Autosaves, 'LoadGame does not save');
end;

procedure TTestD3HostSession.UnaVersioneDiversaDovrebbeCaricareSoloLaMappa;
begin
  FSaves.HasSave := True;
  FSaves.CanRestore := False;
  FSaves.AddSave('old', 'maps/game/test1');
  Assert.IsTrue(FSession.LoadGame('old'));
  Assert.AreEqual('can load old'#13#10'reload maps/game/test1'#13#10, FWorld.Log.Text);
  Assert.AreEqual(TD3SessionState.ssInGame, FSession.Status);
  Assert.AreEqual(0, FSession.GameLoads);
end;

procedure TTestD3HostSession.UnSalvataggioCheNonSiApreNonDovrebbeCambiareNulla;
begin
  FSession.Map('maps/game/test1');
  FWorld.Log.Clear;
  Assert.IsFalse(FSession.LoadGame('missing'));
  Assert.AreEqual('can load missing'#13#10, FWorld.Log.Text);
  Assert.AreEqual(TD3SessionState.ssInGame, FSession.Status, 'the map still runs');
end;

procedure TTestD3HostSession.IlSalvataggioDelMenuDovrebbeEssereSoloInPartita;
var
  LMap: AnsiString;
  LCanRestore: Boolean;
begin
  Assert.IsFalse(FSession.SaveGame('slot'), 'no map');
  Assert.AreEqual(0, FWorld.Log.Count);
  FSession.Map('maps/game/test1');
  FWorld.Log.Clear;
  Assert.IsTrue(FSession.SaveGame('slot'));
  Assert.AreEqual('save slot False'#13#10, FWorld.Log.Text);
  Assert.AreEqual(1, FSession.GameSaves);
  FSaves.HasSave := True;
  Assert.IsTrue(FSaves.OpenSaveGame('slot', LMap, LCanRestore));
  Assert.AreEqual('maps/game/test1', string(LMap), 'the map of the session goes in the header');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3HostSession);

end.
