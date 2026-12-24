{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 headless program - the links with no game
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.EngineLinks;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Doom3.EngineLinks;

type
  /// <summary>What the links do before a game, a session and a life cycle exist</summary>
  [TestFixture]
  [Category('Doom3')]
  TTestD3EngineLinks = class
  strict private
    FLinks: TD3EngineLinks;
    FReference: IInterface;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeSollevareEccezioneSeSiCaricaUnaMappaSenzaGioco;
    [Test]
    procedure DovrebbeSollevareEccezioneSeSiEsegueUnFotogrammaSenzaGioco;
    [Test]
    procedure DovrebbeDareUnComandoDiSessioneVuotoSenzaGioco;
    [Test]
    procedure DovrebbeIgnorareLeChiamateSenzaDestinatari;
  end;

implementation

uses
  DelphiDoom.D3Host.Types;

procedure TTestD3EngineLinks.Setup;
begin
  FLinks := TD3EngineLinks.Create;
  FReference := FLinks as IInterface;
end;

procedure TTestD3EngineLinks.TearDown;
begin
  FReference := nil;
end;

procedure TTestD3EngineLinks.DovrebbeSollevareEccezioneSeSiCaricaUnaMappaSenzaGioco;
begin
  Assert.WillRaise(
    procedure
    begin
      FLinks.LoadMap('maps/a');
    end, ED3HostException);
end;

procedure TTestD3EngineLinks.DovrebbeSollevareEccezioneSeSiEsegueUnFotogrammaSenzaGioco;
begin
  Assert.WillRaise(
    procedure
    begin
      FLinks.RunFrame(1);
    end, ED3HostException);
end;

procedure TTestD3EngineLinks.DovrebbeDareUnComandoDiSessioneVuotoSenzaGioco;
begin
  Assert.AreEqual('', string(FLinks.GetSessionCommand));
end;

procedure TTestD3EngineLinks.DovrebbeIgnorareLeChiamateSenzaDestinatari;
begin
  Assert.WillNotRaise(
    procedure
    begin
      FLinks.Attach(nil, nil, nil);
      FLinks.SetGame(nil);
      FLinks.Shutdown;
      FLinks.PreliminaryKeyEvent(1, True);
      FLinks.Stop;
      FLinks.UpdateScreen;
      FLinks.PacifierUpdate;
      FLinks.ProcessEvent(TD3SysEvent.Make(SE_NONE, 0, 0));
      FLinks.UnloadMap;
    end);
end;

end.
