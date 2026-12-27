{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 headless program - the commands saveGame    }
{  and loadGame                                                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.SaveGameCommands;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.Classes, DUnitX.TestFramework, DelphiDoom.D3Host.Intf, DelphiDoom.D3Host.Session.Intf,
  DelphiDoom.Doom3.SaveGameCommands;

type
  /// <summary>TD3SaveGameCommands: SaveGame_f and LoadGame_f over a fake session and a fake printer</summary>
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3SaveGameCommands = class
  strict private
    type
      /// <summary>The saves and loads asked, and whether they succeed</summary>
      TFakeGames = class(TInterfacedObject, ID3SessionGames)
      strict private
        FCalls: TStringList;
        FSucceed: Boolean;
      public
        constructor Create;
        destructor Destroy; override;
        function SaveGame(const ASaveName: AnsiString): Boolean;
        function LoadGame(const ASaveName: AnsiString): Boolean;
        property Calls: TStringList read FCalls;
        property Succeed: Boolean read FSucceed write FSucceed;
      end;
      /// <summary>The lines printed</summary>
      TFakePrinter = class(TInterfacedObject, ID3Printer)
      strict private
        FText: string;
      public
        procedure Printf(const AText: AnsiString);
        procedure DPrintf(const AText: AnsiString);
        property Text: string read FText;
      end;
  strict private
    FGames: TFakeGames;
    FGamesRef: ID3SessionGames;
    FPrinter: TFakePrinter;
    FPrinterRef: ID3Printer;
    FCommands: TD3SaveGameCommands;
    procedure Run(const AText: AnsiString; const ALoad: Boolean);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>A name: the save of that name, "Saved name" when it was written</summary>
    [Test]
    procedure ConUnNomeDovrebbeSalvareEScrivereSaved;
    /// <summary>No argument, or quick in any case: the quick save of the language, its bare name printed</summary>
    [Test]
    [TestCase('SenzaArgomento', 'saveGame')]
    [TestCase('Quick', 'saveGame quick')]
    [TestCase('QuickMaiuscolo', 'saveGame QUICK')]
    procedure SenzaNomeOQuickDovrebbeUsareIlSalvataggioRapido(const AText: string);
    /// <summary>A save that is not written prints nothing</summary>
    [Test]
    procedure UnSalvataggioRifiutatoNonDovrebbeScrivereNulla;
    /// <summary>loadGame with a name, with quick and without an argument; nothing printed</summary>
    [Test]
    procedure IlCaricamentoDovrebbeChiedereIlNomeOIlSalvataggioRapido;
    /// <summary>The two commands are registered as the original names them, and found in any case</summary>
    [Test]
    procedure INomiDovrebberoEssereQuelliDellOriginale;
    /// <summary>A nil session or language is an EArgumentNilException</summary>
    [Test]
    procedure SenzaSessioneOLinguaDovrebbeEssereUnErrore;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.Console.CmdSystem.Types,
  DelphiDoom.Console.IdTech4.Factory;

const
  SQuickSave = 'QuickSave';

{ TTestDoom3SaveGameCommands.TFakeGames }

constructor TTestDoom3SaveGameCommands.TFakeGames.Create;
begin
  inherited Create;
  FCalls := TStringList.Create;
  FSucceed := True;
end;

destructor TTestDoom3SaveGameCommands.TFakeGames.Destroy;
begin
  FCalls.Free;
  inherited Destroy;
end;

function TTestDoom3SaveGameCommands.TFakeGames.SaveGame(const ASaveName: AnsiString): Boolean;
begin
  FCalls.Add('save ' + string(ASaveName));
  Result := FSucceed;
end;

function TTestDoom3SaveGameCommands.TFakeGames.LoadGame(const ASaveName: AnsiString): Boolean;
begin
  FCalls.Add('load ' + string(ASaveName));
  Result := FSucceed;
end;

{ TTestDoom3SaveGameCommands.TFakePrinter }

procedure TTestDoom3SaveGameCommands.TFakePrinter.Printf(const AText: AnsiString);
begin
  FText := FText + string(AText);
end;

procedure TTestDoom3SaveGameCommands.TFakePrinter.DPrintf(const AText: AnsiString);
begin
  FText := FText + 'D:' + string(AText);
end;

{ TTestDoom3SaveGameCommands }

procedure TTestDoom3SaveGameCommands.Setup;
begin
  FGames := TFakeGames.Create;
  FGamesRef := FGames;
  FPrinter := TFakePrinter.Create;
  FPrinterRef := FPrinter;
  FCommands := TD3SaveGameCommands.Create(FGamesRef,
    function(const AId: AnsiString): AnsiString
    begin
      if AId = TD3SaveGameCommands.QUICK_SAVE_STRING then
        Result := SQuickSave
      else
        Result := AId;
    end, FPrinterRef);
end;

procedure TTestDoom3SaveGameCommands.TearDown;
begin
  FreeAndNil(FCommands);
  FPrinterRef := nil;
  FGamesRef := nil;
end;

procedure TTestDoom3SaveGameCommands.Run(const AText: AnsiString; const ALoad: Boolean);
var
  LArgs: TIdCmdArgs;
begin
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString(AText, False);
    if ALoad then
      FCommands.LoadGame(LArgs)
    else
      FCommands.SaveGame(LArgs);
  finally
    LArgs.Free;
  end;
end;

procedure TTestDoom3SaveGameCommands.ConUnNomeDovrebbeSalvareEScrivereSaved;
begin
  Run('saveGame slot1', False);
  Assert.AreEqual('save slot1', FGames.Calls.Text.Trim);
  Assert.AreEqual('Saved slot1'#10, FPrinter.Text);
end;

procedure TTestDoom3SaveGameCommands.SenzaNomeOQuickDovrebbeUsareIlSalvataggioRapido(const AText: string);
begin
  Run(AnsiString(AText), False);
  Assert.AreEqual('save ' + SQuickSave, FGames.Calls.Text.Trim);
  Assert.AreEqual(SQuickSave + #10, FPrinter.Text);
end;

procedure TTestDoom3SaveGameCommands.UnSalvataggioRifiutatoNonDovrebbeScrivereNulla;
begin
  FGames.Succeed := False;
  Run('saveGame slot1', False);
  Run('saveGame', False);
  Assert.AreEqual(2, FGames.Calls.Count);
  Assert.AreEqual('', FPrinter.Text);
end;

procedure TTestDoom3SaveGameCommands.IlCaricamentoDovrebbeChiedereIlNomeOIlSalvataggioRapido;
begin
  Run('loadGame slot1', True);
  Run('loadGame Quick', True);
  Run('loadGame', True);
  Assert.AreEqual('load slot1|load ' + SQuickSave + '|load ' + SQuickSave,
    FGames.Calls.Text.Trim.Replace(sLineBreak, '|'));
  Assert.AreEqual('', FPrinter.Text);
end;

procedure TTestDoom3SaveGameCommands.INomiDovrebberoEssereQuelliDellOriginale;
var
  LConsole: TIdTech4Console;
begin
  Assert.AreEqual('saveGame', string(TD3SaveGameCommands.SAVE_COMMAND));
  Assert.AreEqual('loadGame', string(TD3SaveGameCommands.LOAD_COMMAND));
  LConsole := TIdTech4Console.Create;
  try
    LConsole.Init;
    FCommands.Register(LConsole.Commands);
    LConsole.Buffer.BufferCommandText(ceNow, 'SAVEGAME slot2');
    LConsole.Buffer.BufferCommandText(ceNow, 'loadgame slot2');
    LConsole.Shutdown;
  finally
    LConsole.Free;
  end;
  Assert.AreEqual('save slot2|load slot2', FGames.Calls.Text.Trim.Replace(sLineBreak, '|'));
end;

procedure TTestDoom3SaveGameCommands.SenzaSessioneOLinguaDovrebbeEssereUnErrore;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3SaveGameCommands.Create(nil,
        function(const AId: AnsiString): AnsiString
        begin
          Result := AId;
        end, nil).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3SaveGameCommands.Create(FGamesRef, nil, nil).Free;
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3SaveGameCommands);

end.
