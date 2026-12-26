{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the focus of the player on   }
{  the guis of the entities (idPlayer::UpdateFocus, Weapon_GUI,                }
{  HandleSingleGuiCommand)                                                     }
{                                                                              }
{  The player of the rig looks along +x at a panel (a brush with a gui of the  }
{  fake gui manager); the trace of the render world is a fake that gives the   }
{  point set by the test. Expected values read from game\Player.cpp, no        }
{  oracle of the C++.                                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerGuiFocus;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Player, DelphiDoom.Tests.D3Game.FakeHudGuis,
  DelphiDoom.Tests.D3Game.SavePlayerRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerGuiFocus = class
  strict private
    FGuis: TD3FakeHudGuis;
    FGuisRef: IInterface;
    FTrace: IInterface;
    FRig: TD3SavePlayerRig;
    procedure CreateRig(const APanelKeys: AnsiString);
    function Player: TD3Player;
    function PanelGui: TD3FakeHudGui;
    procedure SetHit(const AHit: Boolean);
    procedure Frames(const ACount: Integer);
    function CountLines(const AText: string): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   The new focus: the inventory and the gui_parm keys in the state, the cursor in the corner and then at the
    ///   point looked at (in the 640 by 480 of the gui), the activation
    /// </summary>
    [Test]
    procedure LoSguardoSuUnaGuiInterattivaDovrebbeAttivarlaEMuovereIlCursore;
    /// <summary>The gui still looked at gets the cursor again, not the states nor the activation</summary>
    [Test]
    procedure UnaGuiGiaGuardataNonDovrebbeEssereRiattivata;
    /// <summary>The eye leaves the gui: the focus stays for FOCUS_GUI_TIME (500 ms), then it is deactivated</summary>
    [Test]
    procedure DopoMezzoSecondoSenzaColpirlaDovrebbeDisattivarla;
    /// <summary>A gui that is not interactive, a hidden entity, an item and a spectator have no focus</summary>
    [Test]
    procedure NonDovrebbeGuardareGuiNonInterattiveNascosteODegliOggetti;
    /// <summary>The commands of the activation go to idEntity::HandleGuiCommands with the entity of the gui</summary>
    [Test]
    procedure IComandiDellAttivazioneDovrebberoArrivareAllEntita;
    /// <summary>The click of Weapon_GUI: the first button to the gui, then addhealth of idPlayer</summary>
    [Test]
    procedure IlClicDovrebbeDareAddHealthDelGiocatore;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.Geometry.Vec3, DelphiDoom.D3Render.GuiTrace.Intf,
  DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.HudGui.Intf;

const
  // a room, the player at 100 0 20 looking along +x, the panel 70 units in front of it
  SRoom = 'Version 2'#10 +
    '{'#10 +
    '"classname" "worldspawn"'#10 +
    '{'#10 +
    'brushDef3'#10 +
    '{'#10 +
    '( 1 0 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( -1 0 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 1 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 -1 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 0 1 0 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 0 -1 -16 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '}'#10 +
    '}'#10 +
    '}'#10 +
    '{'#10'"classname" "info_player_start"'#10'"origin" "100 0 20"'#10'"angle" "0"'#10'}'#10;
  SScript = 'void main() { }'#10;
  SPanelGui = 'guis/panel.gui';
  // pt.x 0.5 and pt.y 0.25 of the fake trace: the cursor at 320 120
  HIT_X = 0.5;
  HIT_Y = 0.25;

type
  /// <summary>idRenderWorld::GuiTrace of the tests: the point set (a hit or a miss), the handles asked</summary>
  TFakeGuiTrace = class(TInterfacedObject, ID3RenderGuiTrace)
  public
    Point: TD3GuiPoint;
    Calls: Integer;
    function GuiTrace(const AEntityHandle: Integer; const AStart, AEnd: TGeoVec3): TD3GuiPoint;
  end;

  /// <summary>The health of the player set by the tests (ChangeHealth is protected)</summary>
  TPlayerHealth = class(TD3Player);

function TFakeGuiTrace.GuiTrace(const AEntityHandle: Integer; const AStart, AEnd: TGeoVec3): TD3GuiPoint;
begin
  Inc(Calls);
  Result := Point;
end;

function BoxBrush(const AHalf: Integer): AnsiString;

  function Side(const ANormal: AnsiString): AnsiString;
  begin
    Result := '( ' + ANormal + ' ' + AnsiString(IntToStr(-AHalf)) +
      ' ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10;
  end;

begin
  Result := '{'#10'brushDef3'#10'{'#10 + Side('1 0 0') + Side('-1 0 0') + Side('0 1 0') + Side('0 -1 0') +
    Side('0 0 1') + Side('0 0 -1') + '}'#10'}'#10;
end;

{ TTestD3GamePlayerGuiFocus }

procedure TTestD3GamePlayerGuiFocus.Setup;
begin
  FGuis := TD3FakeHudGuis.Create;
  FGuisRef := FGuis;
  FTrace := TFakeGuiTrace.Create;
end;

procedure TTestD3GamePlayerGuiFocus.TearDown;
begin
  FreeAndNil(FRig);
  FTrace := nil;
  FGuisRef := nil;
  FGuis := nil;
end;

procedure TTestD3GamePlayerGuiFocus.CreateRig(const APanelKeys: AnsiString);
begin
  FRig := TD3SavePlayerRig.Create(SRoom + '{'#10'"classname" "func_static"'#10'"name" "panel"'#10 +
    '"model" "panel"'#10'"origin" "170 0 48"'#10'"solid" "1"'#10'"gui" "' + SPanelGui + '"'#10 +
    '"gui_parm1" "25"'#10 + APanelKeys + BoxBrush(48) + '}'#10, SScript, nil, nil, FGuis);
  FRig.Rig.Game.RenderGuiTrace := FTrace as ID3RenderGuiTrace;
  SetHit(True);
  if Assigned(FRig.Rig.Game.FindEntity('panel')) then
    PanelGui.Interactive := True;
  FGuis.Lines.Clear;
end;

function TTestD3GamePlayerGuiFocus.Player: TD3Player;
begin
  Result := FRig.Rig.Game.GetLocalPlayer as TD3Player;
end;

function TTestD3GamePlayerGuiFocus.PanelGui: TD3FakeHudGui;
var
  LPanel: TD3Entity;
begin
  LPanel := FRig.Rig.Game.FindEntity('panel');
  Assert.IsNotNull(LPanel, 'the panel');
  Assert.IsNotNull(LPanel.Guis, 'the guis of the panel');
  Result := LPanel.Guis.Guis[0] as TObject as TD3FakeHudGui;
end;

procedure TTestD3GamePlayerGuiFocus.SetHit(const AHit: Boolean);
var
  LTrace: TFakeGuiTrace;
begin
  LTrace := FTrace as TObject as TFakeGuiTrace;
  if AHit then
  begin
    LTrace.Point.X := HIT_X;
    LTrace.Point.Y := HIT_Y;
    LTrace.Point.GuiId := 1;
  end
  else
    LTrace.Point := TD3GuiPoint.Miss;
end;

procedure TTestD3GamePlayerGuiFocus.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  // the player stands still and presses nothing
  for LIndex := 1 to ACount do
  begin
    Player.SetUsercmd(Default(TD3Usercmd));
    FRig.Rig.Frames(1);
  end;
end;

function TTestD3GamePlayerGuiFocus.CountLines(const AText: string): Integer;
var
  LLine: string;
begin
  Result := 0;
  for LLine in FGuis.Lines do
    if Pos(AText, LLine) > 0 then
      Inc(Result);
end;

procedure TTestD3GamePlayerGuiFocus.LoSguardoSuUnaGuiInterattivaDovrebbeAttivarlaEMuovereIlCursore;
var
  LLines: string;
begin
  CreateRig('');
  Frames(1);
  Assert.IsTrue(Player.Focus.GuiActive, 'the panel is the focus');
  Assert.AreSame(FRig.Rig.Game.FindEntity('panel'), Player.Focus.GuiEntity);
  Assert.IsTrue(Player.ActiveGui = PanelGui as ID3HudGui, 'focusUI is gui of the panel');
  LLines := FGuis.Lines.Text;
  Assert.Contains(LLines, SPanelGui + ' INT inv_count 0');
  Assert.Contains(LLines, SPanelGui + ' STR player_health "100"');
  Assert.Contains(LLines, SPanelGui + Format(' STR player_armor "%d%%"', [Player.Armor]));
  Assert.Contains(LLines, SPanelGui + ' STR gui_parm1 "25"');
  Assert.AreEqual(1, CountLines(' HANDLE 3 -2000 -2000 '));
  Assert.AreEqual(1, CountLines(' HANDLE 3 320 120 '));
  Assert.AreEqual(1, CountLines(' ACTIVATE 1 '));
  // the states go before the cursor, the cursor before the activation
  Assert.IsTrue(Pos('gui_parm1', LLines) < Pos('HANDLE 3 -2000', LLines));
  Assert.IsTrue(Pos('HANDLE 3 320 120', LLines) < Pos('ACTIVATE 1', LLines));
end;

procedure TTestD3GamePlayerGuiFocus.UnaGuiGiaGuardataNonDovrebbeEssereRiattivata;
begin
  CreateRig('');
  Frames(3);
  Assert.AreEqual(3, CountLines(' HANDLE 3 320 120 '));
  Assert.AreEqual(1, CountLines(' ACTIVATE 1 '));
  Assert.AreEqual(1, CountLines(' INT inv_count '));
  Assert.AreEqual(0, CountLines(' ACTIVATE 0 '));
end;

procedure TTestD3GamePlayerGuiFocus.DopoMezzoSecondoSenzaColpirlaDovrebbeDisattivarla;
var
  LFocusTime, LFrames: Integer;
begin
  CreateRig('');
  Frames(1);
  LFocusTime := Player.Focus.FocusTime;
  Assert.AreEqual(FRig.Rig.Game.GetTime + 500, LFocusTime, 'FOCUS_GUI_TIME');
  SetHit(False);
  LFrames := 0;
  while FRig.Rig.Game.GetTime < LFocusTime - 16 do
  begin
    Frames(1);
    Inc(LFrames);
    Assert.IsTrue(LFrames < 100, 'the time goes on');
  end;
  Assert.IsTrue(Player.Focus.GuiActive, 'the focus stays until focusTime');
  Assert.AreEqual(0, CountLines(' ACTIVATE 0 '));
  Frames(2);
  Assert.IsFalse(Player.Focus.GuiActive, 'the focus is cleared');
  Assert.IsNull(Player.ActiveGui, 'no focusUI');
  Assert.AreEqual(1, CountLines(' ACTIVATE 0 '));
end;

procedure TTestD3GamePlayerGuiFocus.NonDovrebbeGuardareGuiNonInterattiveNascosteODegliOggetti;
begin
  CreateRig('');
  PanelGui.Interactive := False;
  Frames(2);
  Assert.IsFalse(Player.Focus.GuiActive, 'not interactive');
  FreeAndNil(FRig);

  CreateRig('"hide" "1"'#10);
  Frames(2);
  Assert.IsFalse(Player.Focus.GuiActive, 'hidden');
  FreeAndNil(FRig);

  CreateRig('"inv_item" "1"'#10);
  Frames(2);
  Assert.IsFalse(Player.Focus.GuiActive, 'an item');
  FreeAndNil(FRig);

  CreateRig('');
  Player.Spectating := True;
  Frames(2);
  Assert.IsFalse(Player.Focus.GuiActive, 'a spectator');
  Assert.AreEqual(0, CountLines(' HANDLE '));
end;

procedure TTestD3GamePlayerGuiFocus.IComandiDellAttivazioneDovrebberoArrivareAllEntita;
begin
  CreateRig('');
  PanelGui.ActivateCommands := 'setkeyval panel mykey myvalue';
  Frames(1);
  Assert.AreEqual('myvalue', string(FRig.Rig.Game.FindEntity('panel').SpawnArgs.GetString('mykey')));
end;

procedure TTestD3GamePlayerGuiFocus.IlClicDovrebbeDareAddHealthDelGiocatore;
var
  LPanel: TD3Entity;
begin
  CreateRig('');
  LPanel := FRig.Rig.Game.FindEntity('panel');
  PanelGui.ClickCommands := 'addhealth';
  Frames(1);
  TPlayerHealth(Player).ChangeHealth(60);
  Player.ClickActiveGui(True);
  Assert.AreEqual(1, CountLines(' HANDLE 1 187 1 '));
  Assert.AreEqual(70, Player.Health, 'a dose of 10');
  Assert.AreEqual(15, LPanel.SpawnArgs.GetInt('gui_parm1'));
  Assert.AreEqual(1, CountLines(' INT gui_parm1 15'));
  Player.ClickActiveGui(False);
  Assert.AreEqual(1, CountLines(' HANDLE 1 187 0 '));
  Assert.AreEqual(80, Player.Health);
  // the last dose is 5, then nothing is left; a full player takes nothing
  Player.ClickActiveGui(True);
  Assert.AreEqual(85, Player.Health);
  Assert.AreEqual(0, LPanel.SpawnArgs.GetInt('gui_parm1'));
  TPlayerHealth(Player).ChangeHealth(100);
  LPanel.SpawnArgs.SetInt('gui_parm1', 25);
  Player.ClickActiveGui(True);
  Assert.AreEqual(100, Player.Health);
  Assert.AreEqual(25, LPanel.SpawnArgs.GetInt('gui_parm1'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerGuiFocus);

end.
