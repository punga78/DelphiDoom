{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the persistent player info   }
{  between maps (TD3MapChange) with fakes of the game, of the commands and of  }
{  the loader                                                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MapChange;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Host.Session.Intf,
  DelphiDoom.D3Game.PersistentPlayerInfo.Intf, DelphiDoom.D3Game.MapChange;

type
  /// <summary>The game: the info of the player now and what it was given for the next spawn</summary>
  // stile-ok: S05 i finti stanno con la sola fixture che li usa
  TFakePersistentGame = class(TInterfacedObject, ID3PersistentPlayerInfo)
  strict private
    FCurrent: TIdDict;
    FGiven: TIdDict;
    FGets: Integer;
  public
    /// <summary>No info</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>What the player has now</summary>
    function GetPersistentPlayerInfo(const AClientNum: Integer): TIdDict;
    /// <summary>Keeps a copy</summary>
    procedure SetPersistentPlayerInfo(const AClientNum: Integer; const AInfo: TIdDict);
    /// <summary>What the player has now</summary>
    property Current: TIdDict read FCurrent;
    /// <summary>The last info set</summary>
    property Given: TIdDict read FGiven;
    /// <summary>The calls of GetPersistentPlayerInfo</summary>
    property Gets: Integer read FGets;
  end;

  /// <summary>The commands of the game: one text, given until it is changed</summary>
  // stile-ok: S05 i finti stanno con la sola fixture che li usa
  TFakeSessionCommands = class(TInterfacedObject, ID3SessionCommandSource)
  strict private
    FCommand: AnsiString;
  public
    /// <summary>The command set</summary>
    function GetSessionCommand: AnsiString;
    /// <summary>The command of the game</summary>
    property Command: AnsiString read FCommand write FCommand;
  end;

  /// <summary>The loader: the health the game had been given when each map was loaded</summary>
  // stile-ok: S05 i finti stanno con la sola fixture che li usa
  TFakeMapLoader = class(TInterfacedObject, ID3MapLoader)
  strict private
    FGame: TFakePersistentGame;
    FLog: string;
  public
    /// <summary>Reads the info given to that game</summary>
    constructor Create(const AGame: TFakePersistentGame);
    /// <summary>Writes the map and the health given</summary>
    procedure LoadMap(const AMapName: AnsiString);
    /// <summary>Writes the unload</summary>
    procedure UnloadMap;
    /// <summary>The loads and unloads</summary>
    property Log: string read FLog;
  end;

  [TestFixture]
  [Category('D3Game')]
  // stile-ok: S05 i finti stanno con la sola fixture che li usa
  TTestD3GameMapChange = class
  strict private
    FGame: TFakePersistentGame;
    FGameRef: ID3PersistentPlayerInfo;
    FCommands: TFakeSessionCommands;
    FCommandsRef: ID3SessionCommandSource;
    FLoader: TFakeMapLoader;
    FLoaderRef: ID3MapLoader;
    FChange: TD3MapChange;
    FChangeRef: ID3MapLoader;
    procedure Command(const AText: AnsiString);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnComandoMapDovrebbePortareLeInfoAllaMappaSuccessiva;
    [Test]
    procedure UnaMappaDallaConsoleDovrebbePartireSenzaInfo;
    [Test]
    procedure DopoUnCambioLaConsoleDovrebbeSvuotareLeInfo;
    [Test]
    procedure DevmapDovrebbeTenereLeInfoDellUltimoMap;
    /// <summary>
    ///   The restart (ReloadMap) gives the player what he brought into the map, not what he had when he died; a
    ///   console map after it starts with none
    /// </summary>
    [Test]
    procedure IlRiavvioDovrebbeRidareLeInfoConCuiLaMappaEraIniziata;
    [Test]
    procedure UnComandoMapSenzaNomeNonDovrebbeLeggereIlGiocatore;
    [Test]
    procedure AltriComandiNonDovrebberoLeggereIlGiocatore;
    [Test]
    procedure SenzaDipendenzeDovrebbeSollevareUnEccezione;
  end;

implementation

uses
  System.SysUtils;

{ TFakePersistentGame }

constructor TFakePersistentGame.Create;
begin
  inherited Create;
  FCurrent := TIdDict.Create;
  FGiven := TIdDict.Create;
end;

destructor TFakePersistentGame.Destroy;
begin
  FGiven.Free;
  FCurrent.Free;
  inherited Destroy;
end;

function TFakePersistentGame.GetPersistentPlayerInfo(const AClientNum: Integer): TIdDict;
begin
  Inc(FGets);
  Result := FCurrent;
end;

procedure TFakePersistentGame.SetPersistentPlayerInfo(const AClientNum: Integer; const AInfo: TIdDict);
begin
  FGiven.Assign(AInfo);
end;

{ TFakeSessionCommands }

function TFakeSessionCommands.GetSessionCommand: AnsiString;
begin
  Result := FCommand;
end;

{ TFakeMapLoader }

constructor TFakeMapLoader.Create(const AGame: TFakePersistentGame);
begin
  inherited Create;
  FGame := AGame;
end;

procedure TFakeMapLoader.LoadMap(const AMapName: AnsiString);
begin
  FLog := FLog + Format('load %s health %s;', [string(AMapName), string(FGame.Given.GetString('health', '-'))]);
end;

procedure TFakeMapLoader.UnloadMap;
begin
  FLog := FLog + 'unload;';
end;

{ TTestD3GameMapChange }

procedure TTestD3GameMapChange.Setup;
begin
  FGame := TFakePersistentGame.Create;
  FGameRef := FGame;
  FCommands := TFakeSessionCommands.Create;
  FCommandsRef := FCommands;
  FLoader := TFakeMapLoader.Create(FGame);
  FLoaderRef := FLoader;
  FChange := TD3MapChange.Create(FCommandsRef, FLoaderRef, FGameRef);
  FChangeRef := FChange;
end;

procedure TTestD3GameMapChange.TearDown;
begin
  FChangeRef := nil;
  FLoaderRef := nil;
  FCommandsRef := nil;
  FGameRef := nil;
end;

procedure TTestD3GameMapChange.Command(const AText: AnsiString);
begin
  // the session reads the command after the frame, then unloads and loads
  FCommands.Command := AText;
  FChange.GetSessionCommand;
  FCommands.Command := '';
end;

procedure TTestD3GameMapChange.UnComandoMapDovrebbePortareLeInfoAllaMappaSuccessiva;
begin
  FChange.LoadMap('maps/a');
  FGame.Current.SetInt('health', 42);
  Command('map game/b');
  // the player is read before the unload: what it has later does not count
  FGame.Current.SetInt('health', 1);
  FChange.UnloadMap;
  FChange.LoadMap('maps/game/b');
  Assert.AreEqual('load maps/a health -;unload;load maps/game/b health 42;', FLoader.Log);
  Assert.AreEqual(1, FGame.Gets);
end;

procedure TTestD3GameMapChange.UnaMappaDallaConsoleDovrebbePartireSenzaInfo;
begin
  FChange.LoadMap('maps/a');
  Assert.AreEqual(0, FGame.Given.GetNumKeyVals);
  Assert.AreEqual(0, FGame.Gets);
end;

procedure TTestD3GameMapChange.DopoUnCambioLaConsoleDovrebbeSvuotareLeInfo;
begin
  FGame.Current.SetInt('health', 42);
  Command('map game/b');
  FChange.LoadMap('maps/game/b');
  // StartNewGame from the console
  FChange.LoadMap('maps/game/c');
  Assert.AreEqual('load maps/game/b health 42;load maps/game/c health -;', FLoader.Log);
  Assert.AreEqual(0, FChange.Info.GetNumKeyVals);
end;

procedure TTestD3GameMapChange.DevmapDovrebbeTenereLeInfoDellUltimoMap;
begin
  FGame.Current.SetInt('health', 42);
  Command('map game/b');
  FChange.LoadMap('maps/game/b');
  FGame.Current.SetInt('health', 7);
  // devmap does not read the player: the info of the last map command goes on
  Command('devmap game/c');
  FChange.LoadMap('maps/game/c');
  Assert.AreEqual('load maps/game/b health 42;load maps/game/c health 42;', FLoader.Log);
  Assert.AreEqual(1, FGame.Gets);
end;

procedure TTestD3GameMapChange.IlRiavvioDovrebbeRidareLeInfoConCuiLaMappaEraIniziata;
begin
  FGame.Current.SetInt('health', 42);
  Command('map game/b');
  FChange.LoadMap('maps/game/b');
  // the player dies on game/b: died has no map and reads nothing
  FGame.Current.SetInt('health', 0);
  Command('died');
  FChange.ReloadMap('maps/game/b');
  // a console map clears the info again (StartNewGame)
  Command('');
  FChange.LoadMap('maps/game/c');
  Assert.AreEqual('load maps/game/b health 42;load maps/game/b health 42;load maps/game/c health -;', FLoader.Log);
  Assert.AreEqual(1, FGame.Gets);
end;

procedure TTestD3GameMapChange.UnComandoMapSenzaNomeNonDovrebbeLeggereIlGiocatore;
begin
  FGame.Current.SetInt('health', 42);
  Command('map');
  FChange.LoadMap('maps/a');
  Assert.AreEqual(0, FGame.Gets);
  Assert.AreEqual('load maps/a health -;', FLoader.Log);
end;

procedure TTestD3GameMapChange.AltriComandiNonDovrebberoLeggereIlGiocatore;
begin
  FGame.Current.SetInt('health', 42);
  Command('died');
  Command('disconnect');
  FChange.LoadMap('maps/a');
  Assert.AreEqual(0, FGame.Gets);
  Assert.AreEqual('load maps/a health -;', FLoader.Log);
end;

procedure TTestD3GameMapChange.SenzaDipendenzeDovrebbeSollevareUnEccezione;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3MapChange.Create(nil, FLoaderRef, FGameRef).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3MapChange.Create(FCommandsRef, nil, FGameRef).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3MapChange.Create(FCommandsRef, FLoaderRef, nil).Free;
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMapChange);

end.
