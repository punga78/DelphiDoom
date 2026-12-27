{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - argomenti del gioco di game_run (DUnitX)  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.GameRunArguments;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.GameRun.Types,
  DelphiDoom.Mcp.GameRunArguments;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpGameRunArguments = class
  strict private
    class function Settings: TMcpGameRunSettings; static;
    class function Joined(const AArguments: TArray<string>): string; static;
    class procedure AssertBadMap(const AMap: string); static;
  public
    [Test]
    procedure DovrebbeDareDueNumeriPerUnaMappaExMy;
    [Test]
    procedure DovrebbeDareUnNumeroPerUnaMappaMapxx;
    [Test]
    procedure DovrebbeRifiutareGliAltriNomi;
    [Test]
    procedure DovrebbeCostruireLaRigaDiPartenza;
    [Test]
    procedure DovrebbeAggiungereIPwadEDevparm;
    [Test]
    procedure DovrebbeRifiutareUnFotogrammaNonPrimaDellaFine;
  end;

implementation

{ TTestMcpGameRunArguments }

class function TTestMcpGameRunArguments.Settings: TMcpGameRunSettings;
begin
  Result := Default(TMcpGameRunSettings);
  Result.DataFolder := 'C:\lavoro\corsa\';
  Result.ConfigFile := 'C:\lavoro\corsa\run.ini';
  Result.Iwad := 'C:\iwad\FREEDOOM2.WAD';
  Result.Map := 'MAP01';
  Result.Skill := 3;
  Result.Seed := 7;
  Result.Tics := 300;
  Result.FrameTic := 200;
  Result.FrameFile := 'C:\lavoro\corsa\frame.bmp';
  Result.StateFile := 'C:\lavoro\corsa\state.txt';
end;

class function TTestMcpGameRunArguments.Joined(const AArguments: TArray<string>): string;
begin
  Result := string.Join(' ', AArguments);
end;

class procedure TTestMcpGameRunArguments.AssertBadMap(const AMap: string);
begin
  Assert.WillRaise(
    procedure
    begin
      TMcpGameRunArguments.WarpOf(AMap);
    end, EMcpToolException, AMap);
end;

procedure TTestMcpGameRunArguments.DovrebbeDareDueNumeriPerUnaMappaExMy;
begin
  Assert.AreEqual('2 9', Joined(TMcpGameRunArguments.WarpOf('e2m9')));
end;

procedure TTestMcpGameRunArguments.DovrebbeDareUnNumeroPerUnaMappaMapxx;
begin
  Assert.AreEqual('7', Joined(TMcpGameRunArguments.WarpOf('MAP07')));
  Assert.AreEqual('32', Joined(TMcpGameRunArguments.WarpOf('map32')));
end;

procedure TTestMcpGameRunArguments.DovrebbeRifiutareGliAltriNomi;
begin
  AssertBadMap('MAP00');
  AssertBadMap('E0M1');
  AssertBadMap('E1M10');
  AssertBadMap('MAP1');
  AssertBadMap('START');
  AssertBadMap('MAP01 -devparm');
end;

procedure TTestMcpGameRunArguments.DovrebbeCostruireLaRigaDiPartenza;
begin
  Assert.AreEqual('-nowindow -data C:\lavoro\corsa -config C:\lavoro\corsa\run.ini ' +
    '-iwad C:\iwad\FREEDOOM2.WAD -warp 1 -skill 3 -autodemo 7 300 -framedump 200 C:\lavoro\corsa\frame.bmp ' +
    '-statehash C:\lavoro\corsa\state.txt -dontsavedefaults', Joined(TMcpGameRunArguments.Build(Settings)));
end;

procedure TTestMcpGameRunArguments.DovrebbeAggiungereIPwadEDevparm;
var
  LSettings: TMcpGameRunSettings;
  LText: string;
begin
  LSettings := Settings;
  LSettings.Files := ['C:\lavoro\a.wad', 'C:\lavoro\b.wad'];
  LSettings.Map := 'E1M1';
  LSettings.DeveloperMode := True;
  LText := Joined(TMcpGameRunArguments.Build(LSettings));
  Assert.Contains(LText, '-file C:\lavoro\a.wad C:\lavoro\b.wad -warp 1 1 ');
  Assert.EndsWith(' -devparm', LText);
end;

procedure TTestMcpGameRunArguments.DovrebbeRifiutareUnFotogrammaNonPrimaDellaFine;
var
  LSettings: TMcpGameRunSettings;
begin
  LSettings := Settings;
  LSettings.FrameTic := 300;
  Assert.WillRaise(
    procedure
    begin
      TMcpGameRunArguments.Build(LSettings);
    end, EMcpToolException);
end;

end.
