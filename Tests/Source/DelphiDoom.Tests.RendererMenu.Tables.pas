{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TEngineRendererMenuTables                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.RendererMenu.Tables;

{$I Doom32.inc}

interface

uses
  System.Classes,
  DUnitX.TestFramework,
  DelphiDoom.Engine.Renderer.MenuPages.Types,
  DelphiDoom.Engine.Renderer.MenuTables.Intf,
  DelphiDoom.Engine.Renderer.MenuTables.Types,
  DelphiDoom.Tests.RendererMenu.FakeMenu,
  DelphiDoom.Tests.RendererMenu.FakePages;

type
  /// <summary>What the golden test does not see: drawing, changes, items by address</summary>
  [TestFixture]
  [Category('renderermenu')]
  TTestRendererMenuTables = class(TObject)
  strict private
    FMenu: TFakeDisplayMenu;
    FTables: IEngineRendererMenuTables;
    class var
      FLog: TStringList;
    class procedure DrawTitle; static;
    class procedure DrawPatch(const AX, AY: Integer; const AName: string); static;
    class procedure DrawValue(const AX, AY: Integer; const AName, AValue: string); static;
    class procedure DrawSlider(AX, AY, AWidth, APosition: Integer; ACount: Integer); static;
    class function Paint: TRendererMenuPaint; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareUnaDescrizioneNil;
    [Test]
    procedure DovrebbeDisegnareTitoloValoriECursoriAlleRigheGiuste;
    [Test]
    procedure DovrebbeDisegnareSoloIlTitoloDiUnMenuNonSuo;
    [Test]
    procedure DovrebbeCambiareIlValoreDellaVoceIndicata;
    [Test]
    procedure DovrebbeIgnorareICambiDelleVociSenzaValore;
    [Test]
    procedure DovrebbeAprireSoloLePagineDelleVociDiPagina;
    [Test]
    procedure DovrebbeRestareSulDettaglioSenzaPaginaPrincipale;
    [Test]
    procedure DovrebbeLasciareLUltimaVoceSeIlGruppoEVuoto;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Engine.Menu.Types,
  DelphiDoom.Engine.Renderer.MenuTables;

{ TTestRendererMenuTables }

class procedure TTestRendererMenuTables.DrawTitle;
begin
  FLog.Add('title');
end;

class procedure TTestRendererMenuTables.DrawPatch(const AX, AY: Integer; const AName: string);
begin
  FLog.Add(Format('patch %d %d %s', [AX, AY, AName]));
end;

class procedure TTestRendererMenuTables.DrawValue(const AX, AY: Integer; const AName, AValue: string);
begin
  FLog.Add(Format('value %d %d "%s" "%s"', [AX, AY, AName, AValue]));
end;

class procedure TTestRendererMenuTables.DrawSlider(AX, AY, AWidth, APosition: Integer; ACount: Integer);
begin
  FLog.Add(Format('slider %d %d %d %d %d', [AX, AY, AWidth, APosition, ACount]));
end;

class function TTestRendererMenuTables.Paint: TRendererMenuPaint;
begin
  Result.Title := DrawTitle;
  Result.Patch := DrawPatch;
  Result.Value := DrawValue;
  Result.Slider := DrawSlider;
end;

procedure TTestRendererMenuTables.Setup;
begin
  FLog := TStringList.Create;
  FMenu := TFakeDisplayMenu.Create;
  FTables := TEngineRendererMenuTables.Create(TFakeRendererPages.Create(FLog));
  FTables.Build(TFakeDisplayMenu.Routines(8));
  FTables.Link(FMenu.Links);
end;

procedure TTestRendererMenuTables.TearDown;
begin
  FTables := nil;
  FMenu.Free;
  FreeAndNil(FLog);
end;

procedure TTestRendererMenuTables.DovrebbeRifiutareUnaDescrizioneNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TEngineRendererMenuTables.Create(nil).Free;
    end, EArgumentNilException);
end;

procedure TTestRendererMenuTables.DovrebbeDisegnareTitoloValoriECursoriAlleRigheGiuste;
var
  LItems: array[0..2] of TEngineMenuItem;
begin
  FTables.AddAdvancedItems(@LItems[0], rmgAfterCamera);
  FTables.Draw(FTables.TargetOf(@LItems[1]), Paint);
  Assert.AreEqual('title,"patch 20 48 PATCH","value 5 100 ""Mode: "" ""value7""",' +
    '"value 5 108 ""Power: "" ""value8""","slider 5 116 21 8 30","slider 5 132 21 9 30"',
    StringReplace(FLog.CommaText, '\"', '""', [rfReplaceAll]));
end;

procedure TTestRendererMenuTables.DovrebbeDisegnareSoloIlTitoloDiUnMenuNonSuo;
begin
  FTables.Draw(@FMenu.Detail, Paint);
  Assert.AreEqual('title', FLog.CommaText);
end;

procedure TTestRendererMenuTables.DovrebbeCambiareIlValoreDellaVoceIndicata;
var
  LItems: array[0..2] of TEngineMenuItem;
  LPage: PEngineMenu;
begin
  FTables.AddAdvancedItems(@LItems[0], rmgAfterCamera);
  LPage := FTables.TargetOf(@LItems[1]);
  FTables.Change(@LPage.menuitems[3], 1);
  FTables.Change(@LPage.menuitems[1], 0);
  FTables.Change(@LPage.menuitems[5], 5);
  Assert.AreEqual('"change 9 1","change 8 0","change 10 5"', FLog.CommaText);
end;

procedure TTestRendererMenuTables.DovrebbeIgnorareICambiDelleVociSenzaValore;
var
  LItems: array[0..2] of TEngineMenuItem;
begin
  FTables.AddAdvancedItems(@LItems[0], rmgAfterCamera);
  // a page, a switch, an item that is not of the renderer
  FTables.Change(@LItems[1], 1);
  FTables.Change(@LItems[2], 1);
  FTables.Change(@LItems[0], 1);
  Assert.AreEqual(0, FLog.Count);
end;

procedure TTestRendererMenuTables.DovrebbeAprireSoloLePagineDelleVociDiPagina;
var
  LItems: array[0..2] of TEngineMenuItem;
  LPage: PEngineMenu;
begin
  Assert.IsTrue(@LItems[2] = FTables.AddAdvancedItems(@LItems[0], rmgAfterCamera));
  LPage := FTables.TargetOf(@LItems[1]);
  Assert.IsTrue(Assigned(LPage));
  Assert.IsTrue(LPage.prevMenu = @FMenu.Advanced);
  Assert.IsNull(LPage.leftMenu);
  Assert.IsNull(LPage.rightMenu);
  Assert.IsNull(FTables.TargetOf(@LItems[2]));
  Assert.IsNull(FTables.TargetOf(@LItems[0]));
end;

procedure TTestRendererMenuTables.DovrebbeRestareSulDettaglioSenzaPaginaPrincipale;
begin
  Assert.IsTrue(FTables.MainMenu = @FMenu.Detail);
  Assert.IsTrue(FMenu.VideoMode.prevMenu = @FMenu.Detail);
  Assert.IsTrue(FMenu.VideoMode.leftMenu = @FMenu.Detail);
  Assert.IsTrue(FMenu.Automap.leftMenu = @FMenu.Detail);
  Assert.IsTrue(FMenu.TrueColor.rightMenu = @FMenu.Detail);
end;

procedure TTestRendererMenuTables.DovrebbeLasciareLUltimaVoceSeIlGruppoEVuoto;
var
  LItem: TEngineMenuItem;
begin
  LItem.name := 'last';
  Assert.IsTrue(@LItem = FTables.AddAdvancedItems(@LItem, rmgLast));
  Assert.AreEqual('last', LItem.name);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestRendererMenuTables);

end.
