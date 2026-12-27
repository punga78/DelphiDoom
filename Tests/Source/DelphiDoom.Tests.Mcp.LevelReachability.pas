{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - dove arriva il giocatore (DUnitX)         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.LevelReachability;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.LevelCheck.Types,
  DelphiDoom.Mcp.LevelMap.Types,
  DelphiDoom.Mcp.GameProfile.Types;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpLevelReachability = class
  strict private
    class function Walk(const AMap: TMcpLevelMap; const AGame: string = ''): TMcpReachability; static;
    class function TwoRooms(const ASecond, ALines, AThings: string; const AGame: string = 'doom'): TMcpLevelMap; static;
  public
    [Test]
    procedure DovrebbeArrivareAllUscitaAttraversoLaPorta;
    [Test]
    procedure DovrebbeFermarsiDavantiAUnaPortaSenzaSpecial;
    [Test]
    procedure DovrebbeSalireUnGradinoDi24MaNonDi32;
    [Test]
    procedure DovrebbeNonPassareSottoUnSoffittoBasso;
    [Test]
    procedure DovrebbeNonPassareUnaLineaCheBlocca;
    [Test]
    procedure DovrebbeAprireLaPortaBluConLaChiave;
    [Test]
    procedure DovrebbeSegnalareLaPortaBluSenzaChiave;
    [Test]
    procedure DovrebbeSegnalareUnaChiaveIrraggiungibile;
    [Test]
    procedure DovrebbeUsareIlTeletrasportoDoom;
    [Test]
    procedure DovrebbeAprireUnAscensoreConIlSuoTag;
    [Test]
    procedure DovrebbeUsareIlTeletrasportoHexenVersoUnTid;
    [Test]
    procedure DovrebbeUsareLeChiaviDiHeretic;
    [Test]
    procedure DovrebbeNonCamminareSenzaPartenza;
  end;

implementation

uses
  DelphiDoom.Mcp.GameProfiles,
  DelphiDoom.Mcp.SectorLocator,
  DelphiDoom.Mcp.LevelReachability,
  DelphiDoom.Tests.Mcp.Levels;

const
  HEXEN_DEFAULTS = '"defaults":{"wall":"W","floorTexture":"F","ceilingTexture":"C"},';

{ TTestMcpLevelReachability }

class function TTestMcpLevelReachability.Walk(const AMap: TMcpLevelMap; const AGame: string): TMcpReachability;
var
  LLocator: TMcpSectorLocator;
  LWalk: TMcpLevelReachability;
  LProfile: TMcpGameProfile;
begin
  if AGame = '' then
    LProfile := TMcpGameProfiles.ForFormat(AMap.Format)
  else
    LProfile := TMcpGameProfiles.Find(AGame);
  LLocator := TMcpSectorLocator.Create(AMap);
  try
    LWalk := TMcpLevelReachability.Create(AMap, LProfile, LLocator);
    try
      Result := LWalk.Walk;
    finally
      LWalk.Free;
    end;
  finally
    LLocator.Free;
  end;
end;

class function TTestMcpLevelReachability.TwoRooms(const ASecond, ALines, AThings, AGame: string): TMcpLevelMap;
var
  LDefaults: string;
begin
  // la stanza A (0..256) con la partenza e la stanza B (256..512) con l'uscita sul muro est
  LDefaults := '';
  if AGame = 'hexen' then
    LDefaults := HEXEN_DEFAULTS
  else if AGame = 'heretic' then
    LDefaults := '"defaults":{"wall":"W","floorTexture":"F","ceilingTexture":"C"},';
  Result := TMcpTestLevels.Compile('{"game":"' + AGame + '",' + LDefaults + '"sectors":[' +
    '{"id":"A","points":[[0,0],[0,256],[256,256],[256,0]]},' +
    '{"id":"B","points":' + ASecond + '}],"lines":[' + ALines + '],' +
    '"things":[{"type":1,"x":64,"y":128}' + AThings + ']}');
end;

procedure TTestMcpLevelReachability.DovrebbeArrivareAllUscitaAttraversoLaPorta;
var
  LResult: TMcpReachability;
begin
  LResult := Walk(TMcpTestLevels.Compile(TEST_THREE_ROOMS));
  Assert.AreEqual(0, LResult.StartSector);
  Assert.AreEqual(3, LResult.ReachableCount);
  Assert.IsTrue(LResult.HasExit);
  Assert.IsTrue(LResult.ExitReachable);
end;

procedure TTestMcpLevelReachability.DovrebbeFermarsiDavantiAUnaPortaSenzaSpecial;
var
  LMap: TMcpLevelMap;
  LResult: TMcpReachability;
  LIndex: Integer;
begin
  LMap := TMcpTestLevels.Compile(TEST_THREE_ROOMS);
  for LIndex := 0 to High(LMap.Lines) do
    if LMap.Lines[LIndex].Special = 1 then
      LMap.Lines[LIndex].Special := 0;
  LResult := Walk(LMap);
  Assert.AreEqual(1, LResult.ReachableCount);
  Assert.IsFalse(LResult.ExitReachable);
end;

procedure TTestMcpLevelReachability.DovrebbeSalireUnGradinoDi24MaNonDi32;
begin
  Assert.AreEqual(2, Walk(TwoRooms('[[256,0],[256,256],[512,256],[512,0]],"floorHeight":24', '', '')).ReachableCount);
  Assert.AreEqual(1, Walk(TwoRooms('[[256,0],[256,256],[512,256],[512,0]],"floorHeight":32', '', '')).ReachableCount);
end;

procedure TTestMcpLevelReachability.DovrebbeNonPassareSottoUnSoffittoBasso;
begin
  Assert.AreEqual(1, Walk(TwoRooms('[[256,0],[256,256],[512,256],[512,0]],"ceilingHeight":48', '', '')).ReachableCount);
end;

procedure TTestMcpLevelReachability.DovrebbeNonPassareUnaLineaCheBlocca;
begin
  Assert.AreEqual(1, Walk(TwoRooms('[[256,0],[256,256],[512,256],[512,0]]',
    '{"from":[256,0],"to":[256,256],"flags":1}', '')).ReachableCount);
end;

procedure TTestMcpLevelReachability.DovrebbeAprireLaPortaBluConLaChiave;
var
  LResult: TMcpReachability;
begin
  // B e' una porta chiusa (soffitto a terra), DR blu 26 da A, con la chiave blu in A
  LResult := Walk(TwoRooms('[[256,96],[256,160],[272,160],[272,96]],"ceilingHeight":0',
    '{"from":[256,160],"to":[256,96],"special":26}', ',{"type":5,"x":128,"y":200}'));
  Assert.AreEqual(2, LResult.ReachableCount);
  Assert.AreEqual(0, Integer(Length(LResult.LockedLines)));
end;

procedure TTestMcpLevelReachability.DovrebbeSegnalareLaPortaBluSenzaChiave;
var
  LMap: TMcpLevelMap;
  LResult: TMcpReachability;
begin
  LMap := TwoRooms('[[256,96],[256,160],[272,160],[272,96]],"ceilingHeight":0',
    '{"from":[256,160],"to":[256,96],"special":26}', '');
  LResult := Walk(LMap);
  Assert.AreEqual(1, LResult.ReachableCount);
  Assert.AreEqual(1, Integer(Length(LResult.LockedLines)));
  Assert.AreEqual(TMcpTestLevels.FindLine(LMap, 256, 96, 256, 160), LResult.LockedLines[0]);
end;

procedure TTestMcpLevelReachability.DovrebbeSegnalareUnaChiaveIrraggiungibile;
var
  LResult: TMcpReachability;
begin
  // la chiave rossa sta in B, dietro un gradino di 64
  LResult := Walk(TwoRooms('[[256,0],[256,256],[512,256],[512,0]],"floorHeight":64', '',
    ',{"type":13,"x":400,"y":128}'));
  Assert.AreEqual(1, Integer(Length(LResult.UnreachableKeys)));
  Assert.AreEqual(1, LResult.UnreachableKeys[0]);
end;

procedure TTestMcpLevelReachability.DovrebbeUsareIlTeletrasportoDoom;
var
  LResult: TMcpReachability;
begin
  // B e' staccata da A; il teletrasporto WR 97 con tag 5 porta in B
  LResult := Walk(TwoRooms('[[400,0],[400,256],[656,256],[656,0]],"tag":5',
    '{"from":[0,0],"to":[0,256],"special":97,"tag":5}', ''));
  Assert.AreEqual(2, LResult.ReachableCount);
end;

procedure TTestMcpLevelReachability.DovrebbeAprireUnAscensoreConIlSuoTag;
var
  LMap: TMcpLevelMap;
begin
  // B e' alta 64: un interruttore 62 con tag 3 in A la fa scendere
  LMap := TwoRooms('[[256,0],[256,256],[512,256],[512,0]],"floorHeight":64,"ceilingHeight":192,"tag":3',
    '{"from":[0,0],"to":[0,256],"special":62,"tag":3}', '');
  Assert.AreEqual(2, Walk(LMap).ReachableCount);
end;

procedure TTestMcpLevelReachability.DovrebbeUsareIlTeletrasportoHexenVersoUnTid;
var
  LResult: TMcpReachability;
begin
  LResult := Walk(TwoRooms('[[400,0],[400,256],[656,256],[656,0]]',
    '{"from":[0,0],"to":[0,256],"special":70,"args":[7]}', ',{"type":14,"x":500,"y":128,"tid":7}', 'hexen'));
  Assert.AreEqual(2, LResult.ReachableCount);
end;

procedure TTestMcpLevelReachability.DovrebbeUsareLeChiaviDiHeretic;
var
  LMap: TMcpLevelMap;
begin
  // la porta verde 28 di Heretic con la chiave verde (73) in A; in Doom 73 non e' una chiave
  LMap := TwoRooms('[[256,96],[256,160],[272,160],[272,96]],"ceilingHeight":0',
    '{"from":[256,160],"to":[256,96],"special":28}', ',{"type":73,"x":128,"y":200}', 'heretic');
  Assert.AreEqual(2, Walk(LMap, 'heretic').ReachableCount);
  Assert.AreEqual(1, Walk(LMap, 'doom').ReachableCount);
end;

procedure TTestMcpLevelReachability.DovrebbeNonCamminareSenzaPartenza;
var
  LMap: TMcpLevelMap;
  LResult: TMcpReachability;
begin
  LMap := TMcpTestLevels.Compile(TEST_ROOM);
  LMap.Things := nil;
  LResult := Walk(LMap);
  Assert.AreEqual(MCP_MAP_NONE, LResult.StartSector);
  Assert.AreEqual(0, LResult.ReachableCount);
  Assert.IsTrue(LResult.HasExit);
end;

end.
