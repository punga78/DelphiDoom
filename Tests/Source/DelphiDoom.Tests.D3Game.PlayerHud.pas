{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the hud of the player        }
{                                                                              }
{  TD3PlayerHud over fakes of the guis: the expected lines are read from the   }
{  hud part of game\Player.cpp (UpdateHudStats, UpdateHudAmmo, UpdateHudWeapon,}
{  DrawHUD, UpdateHud, AddPickupName, the events of Give, GiveObjective...).   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerHud;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.PlayerHud, DelphiDoom.D3Game.PlayerHud.Types,
  DelphiDoom.Tests.D3Game.FakeHudGuis;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerHud = class
  strict private
    FGuis: TD3FakeHudGuis;
    FGuisRef: IInterface;
    FCVars: TD3FakeHudCVars;
    FCVarsRef: IInterface;
    FArgs: TIdDict;
    FHud: TD3PlayerHud;
    procedure LoadHud;
    function Stats: TD3HudPlayerStats;
    function Weapon: TD3HudWeaponInfo;
    function Slots: TD3HudWeaponSlots;
    function View(const ACamera: Boolean): TD3HudView;
    function LinesFrom(const AStart: Integer): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure CostruttoreDovrebbeRifiutareGuisNil;
    [Test]
    procedure SenzaChiaveHudNonDovrebbeCercareLaGui;
    [Test]
    procedure LoadDovrebbeCercareEAttivareHudECursore;
    [Test]
    procedure UnaGuiCheNonSiLeggeDovrebbeLasciareIlGiocatoreSenzaHud;
    [Test]
    procedure UpdateHudStatsDovrebbeScrivereLoStatoNellOrdineDelCpp;
    [Test]
    procedure StaminaSpentaDovrebbeMostrareCento;
    /// <summary>The healthPulse of the health pool goes after updateArmorHealthAir and is reported once</summary>
    [Test]
    procedure UpdateHudStatsDovrebbeMandareIlBattitoDellaRiservaUnaVolta;
    [Test]
    procedure UnArmaSenzaCaricatoreDovrebbeMostrareTrattini;
    [Test]
    procedure MunizioniInfiniteDovrebberoSvuotareIlConto;
    [Test]
    procedure LArmaIdealeDovrebbeValereDue;
    [Test]
    procedure SottoUnaCameraNonDovrebbeDisegnare;
    [Test]
    procedure SenzaArmaOConGShowHudSpentoNonDovrebbeDisegnare;
    [Test]
    procedure DrawDovrebbeDisegnareHudECursore;
    [Test]
    procedure IPulsiDovrebberoPartireUnaVolta;
    [Test]
    procedure LaCodaDeiRaccoltiDovrebbeUscireTuttaInUnFotogramma;
    [Test]
    procedure LaCodaDovrebbeAspettareQuattrocentoMillisecondi;
    [Test]
    procedure AddPickupNameNonDovrebbeRipetereLUltimoNome;
    [Test]
    procedure UnaNuovaArmaEntroUnSecondoNonDovrebbeRipetereNewWeapon;
    [Test]
    procedure UnObiettivoDovrebbeMandareDueVolteLEvento;
    [Test]
    procedure LaPercentualeDeiColpiDovrebbeAvereUnaCifraDecimale;
    [Test]
    procedure SenzaLuogoDovrebbeMostrareIlTestoDelDizionario;
    [Test]
    procedure IlRaccoltoDiUnOggettoDovrebbeMandareInvPickup;
    [Test]
    procedure DopoIlRestoreDovrebbeRiprendereCodaTempiEPulsi;
    /// <summary>
    ///   ReadUserInterface( hud ): the states of the save replace the ones written by the spawn of the player spawned
    ///   again (the pistol stays the ideal weapon, the clips stay)
    /// </summary>
    [Test]
    procedure DopoIlRestoreDovrebbeRimettereGliStatiDelleArmi;
    /// <summary>A save with the weapon states is read by a hud without a gui, which keeps nothing</summary>
    [Test]
    procedure UnHudSenzaGuiDovrebbeLeggereGliStatiDelleArmiSalvati;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.D3Game.HudGuis.Intf, DelphiDoom.D3Game.HudCVars.Intf,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.Tests.D3Game.FakeSaveClasses;

const
  SHud = 'guis/hud.gui';
  SCursor = 'guis/cursor.gui';

procedure TTestD3GamePlayerHud.Setup;
begin
  FGuis := TD3FakeHudGuis.Create;
  FGuisRef := FGuis as ID3HudGuis;
  FCVars := TD3FakeHudCVars.Create;
  FCVarsRef := FCVars as ID3HudCVars;
  FArgs := TIdDict.Create;
  FArgs.SetValue('hud', SHud);
  FArgs.SetValue('cursor', SCursor);
  FArgs.SetValue('def_weapon0', 'weapon_fists');
  FArgs.SetValue('def_weapon1', 'weapon_pistol');
  FHud := TD3PlayerHud.Create(FGuis, FCVars);
end;

procedure TTestD3GamePlayerHud.TearDown;
begin
  FreeAndNil(FHud);
  FreeAndNil(FArgs);
  FCVarsRef := nil;
  FGuisRef := nil;
end;

procedure TTestD3GamePlayerHud.LoadHud;
begin
  FHud.Load(FArgs, 0);
  FGuis.Lines.Clear;
end;

function TTestD3GamePlayerHud.Stats: TD3HudPlayerStats;
begin
  // the fields not set here (the healthPulse of the health pool) are off
  Result := Default(TD3HudPlayerStats);
  Result.Health := 87;
  Result.Armor := 12;
  Result.HeartRate := 70;
  Result.Stamina := 12;
  Result.MaxStamina := 24;
end;

function TTestD3GamePlayerHud.Weapon: TD3HudWeaponInfo;
begin
  Result := Default(TD3HudWeaponInfo);
  Result.Present := True;
  Result.AmmoInClip := 9;
  Result.AmmoAvailable := 33;
  Result.ClipSize := 12;
  Result.LowAmmo := 4;
  Result.Ready := True;
  Result.Icon := 'guis/assets/hud/wpn_1';
  Result.ShowCrosshair := True;
end;

function TTestD3GamePlayerHud.Slots: TD3HudWeaponSlots;
begin
  Result.SpawnArgs := FArgs;
  // the fists, the pistol and a slot with no def
  Result.Weapons := 1 or 2 or 4;
  Result.IdealWeapon := 1;
end;

function TTestD3GamePlayerHud.View(const ACamera: Boolean): TD3HudView;
begin
  // every field: the result of a function is not cleared (Influence was garbage at 64 bit)
  Result := Default(TD3HudView);
  Result.Camera := ACamera;
  Result.Spectating := False;
end;

function TTestD3GamePlayerHud.LinesFrom(const AStart: Integer): string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := AStart to FGuis.Lines.Count - 1 do
    Result := Result + FGuis.Lines[LIndex] + '|';
end;

procedure TTestD3GamePlayerHud.CostruttoreDovrebbeRifiutareGuisNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3PlayerHud.Create(nil, nil).Free;
    end, EArgumentNilException);
end;

procedure TTestD3GamePlayerHud.SenzaChiaveHudNonDovrebbeCercareLaGui;
begin
  FArgs.Delete('hud');
  FArgs.Delete('cursor');
  FHud.Load(FArgs, 0);
  Assert.IsNull(FHud.Hud);
  Assert.AreEqual(0, FGuis.Lines.Count, 'FindGui is never called');
  Assert.IsFalse(FHud.Draw(View(False), Stats, Weapon, Slots, 16), 'nothing to draw');
  FHud.UpdateHud(16, 0, 0);
  FHud.GiveObjective;
  Assert.AreEqual(0, FGuis.Lines.Count, 'no gui, no call');
end;

procedure TTestD3GamePlayerHud.LoadDovrebbeCercareEAttivareHudECursore;
begin
  FHud.Load(FArgs, 48);
  Assert.AreEqual('FIND guis/hud.gui 0 1|guis/hud.gui ACTIVATE 1 48|FIND guis/cursor.gui 0 0|' +
    'guis/cursor.gui ACTIVATE 1 48|', LinesFrom(0));
  Assert.AreEqual(SHud, string(FHud.HudName));
end;

procedure TTestD3GamePlayerHud.UnaGuiCheNonSiLeggeDovrebbeLasciareIlGiocatoreSenzaHud;
begin
  FGuis.Missing.Add(SHud);
  FHud.Load(FArgs, 0);
  Assert.IsNull(FHud.Hud);
  Assert.IsNotNull(FHud.Cursor, 'the cursor is another gui');
  Assert.AreEqual('', string(FHud.HudName));
end;

procedure TTestD3GamePlayerHud.UpdateHudStatsDovrebbeScrivereLoStatoNellOrdineDelCpp;
begin
  LoadHud;
  FHud.UpdateHudStats(Stats, Weapon, Slots);
  Assert.AreEqual(
    'guis/hud.gui INT player_health 87|guis/hud.gui INT player_stamina 50|guis/hud.gui INT player_armor 12|' +
    'guis/hud.gui INT player_hr 70|guis/hud.gui INT player_nostamina 0|guis/hud.gui EVENT updateArmorHealthAir|' +
    'guis/hud.gui STR player_totalammo "24"|guis/hud.gui STR player_ammo "9"|guis/hud.gui STR player_clips "2"|' +
    'guis/hud.gui STR player_allammo "9/24"|guis/hud.gui BOOL player_ammo_empty 0|' +
    'guis/hud.gui BOOL player_clip_empty 0|guis/hud.gui BOOL player_clip_low 0|guis/hud.gui EVENT updateAmmo|',
    LinesFrom(0));
end;

procedure TTestD3GamePlayerHud.UpdateHudStatsDovrebbeMandareIlBattitoDellaRiservaUnaVolta;
var
  LStats: TD3HudPlayerStats;
begin
  LoadHud;
  LStats := Stats;
  LStats.HealthPulse := True;
  Assert.IsFalse(FHud.TakeHealthPulseShown, 'nothing before');
  FHud.UpdateHudStats(LStats, Weapon, Slots);
  Assert.AreEqual('guis/hud.gui EVENT updateArmorHealthAir', FGuis.Lines[5]);
  Assert.AreEqual('guis/hud.gui EVENT healthPulse', FGuis.Lines[6]);
  Assert.IsTrue(FHud.TakeHealthPulseShown, 'shown');
  Assert.IsFalse(FHud.TakeHealthPulseShown, 'once');
end;

procedure TTestD3GamePlayerHud.StaminaSpentaDovrebbeMostrareCento;
var
  LStats: TD3HudPlayerStats;
begin
  LoadHud;
  LStats := Stats;
  LStats.MaxStamina := 0;
  FHud.UpdateHudStats(LStats, Weapon, Slots);
  Assert.AreEqual('guis/hud.gui INT player_stamina 100', FGuis.Lines[1]);
  Assert.AreEqual('guis/hud.gui INT player_nostamina 1', FGuis.Lines[4]);
end;

procedure TTestD3GamePlayerHud.UnArmaSenzaCaricatoreDovrebbeMostrareTrattini;
var
  LWeapon: TD3HudWeaponInfo;
begin
  LoadHud;
  LWeapon := Weapon;
  LWeapon.ClipSize := 0;
  LWeapon.AmmoInClip := 0;
  FHud.UpdateHudAmmo(LWeapon);
  Assert.AreEqual('guis/hud.gui STR player_totalammo "33"|guis/hud.gui STR player_ammo "--"|' +
    'guis/hud.gui STR player_clips "--"|guis/hud.gui STR player_allammo "0/33"|' +
    'guis/hud.gui BOOL player_ammo_empty 0|guis/hud.gui BOOL player_clip_empty 0|' +
    'guis/hud.gui BOOL player_clip_low 0|guis/hud.gui EVENT updateAmmo|', LinesFrom(0));
end;

procedure TTestD3GamePlayerHud.MunizioniInfiniteDovrebberoSvuotareIlConto;
var
  LWeapon: TD3HudWeaponInfo;
begin
  LoadHud;
  // the fists: no ammo (-1); a weapon that is not ready shows the same
  LWeapon := Weapon;
  LWeapon.AmmoAvailable := -1;
  LWeapon.AmmoInClip := 0;
  FHud.UpdateHudAmmo(LWeapon);
  Assert.AreEqual('guis/hud.gui STR player_ammo ""|guis/hud.gui STR player_totalammo ""|' +
    'guis/hud.gui BOOL player_ammo_empty 0|guis/hud.gui BOOL player_clip_empty 1|' +
    'guis/hud.gui BOOL player_clip_low 1|guis/hud.gui EVENT updateAmmo|', LinesFrom(0));
end;

procedure TTestD3GamePlayerHud.LArmaIdealeDovrebbeValereDue;
begin
  LoadHud;
  FHud.UpdateHudWeapon(Slots);
  Assert.AreEqual(17, FGuis.Lines.Count, '16 slots and the event');
  Assert.AreEqual('guis/hud.gui INT weapon0 1', FGuis.Lines[0]);
  Assert.AreEqual('guis/hud.gui INT weapon1 2', FGuis.Lines[1]);
  // carried, but no def_weapon2: only the ideal weapon would count
  Assert.AreEqual('guis/hud.gui INT weapon2 0', FGuis.Lines[2]);
  Assert.AreEqual('guis/hud.gui INT weapon15 0', FGuis.Lines[15]);
  Assert.AreEqual('guis/hud.gui EVENT weaponChange', FGuis.Lines[16]);
  FGuis.Lines.Clear;
  FHud.UpdateHudWeapon(Slots, False);
  Assert.AreEqual(16, FGuis.Lines.Count, 'no weaponChange');
end;

procedure TTestD3GamePlayerHud.SottoUnaCameraNonDovrebbeDisegnare;
begin
  LoadHud;
  Assert.IsFalse(FHud.Draw(View(True), Stats, Weapon, Slots, 16));
  Assert.AreEqual(0, FGuis.Lines.Count, 'DrawHUD returns before UpdateHudStats');
  Assert.AreEqual(1, FHud.Counts.Skipped[hsCamera]);
  Assert.AreEqual(0, FHud.Counts.Drawn);
end;

procedure TTestD3GamePlayerHud.SenzaArmaOConGShowHudSpentoNonDovrebbeDisegnare;
var
  LWeapon: TD3HudWeaponInfo;
  LView: TD3HudView;
begin
  LoadHud;
  LWeapon := Weapon;
  LWeapon.Present := False;
  Assert.IsFalse(FHud.Draw(View(False), Stats, LWeapon, Slots, 16));
  FCVars.ShowHud := False;
  Assert.IsFalse(FHud.Draw(View(False), Stats, Weapon, Slots, 32));
  LView := View(False);
  LView.Spectating := True;
  FCVars.ShowHud := True;
  Assert.IsFalse(FHud.Draw(LView, Stats, Weapon, Slots, 48));
  Assert.AreEqual(1, FHud.Counts.Skipped[hsNoWeapon]);
  Assert.AreEqual(1, FHud.Counts.Skipped[hsHidden]);
  Assert.AreEqual(1, FHud.Counts.Skipped[hsSpectating]);
  Assert.AreEqual(0, FGuis.Lines.Count);
end;

procedure TTestD3GamePlayerHud.DrawDovrebbeDisegnareHudECursore;
var
  LWeapon: TD3HudWeaponInfo;
begin
  LoadHud;
  FCVars.ShowLevelMeter := 2;
  Assert.IsTrue(FHud.Draw(View(False), Stats, Weapon, Slots, 160));
  // the stats (14 lines), then the icon, s_debug, the hud and the cursor
  Assert.AreEqual(18, FGuis.Lines.Count, LinesFrom(0));
  Assert.AreEqual('guis/hud.gui STR weapicon "guis/assets/hud/wpn_1"', FGuis.Lines[14]);
  Assert.AreEqual('guis/hud.gui INT s_debug 2', FGuis.Lines[15]);
  Assert.AreEqual('guis/hud.gui REDRAW 160', FGuis.Lines[16]);
  Assert.AreEqual('guis/cursor.gui REDRAW 160', FGuis.Lines[17]);
  LWeapon := Weapon;
  LWeapon.ShowCrosshair := False;
  FGuis.Lines.Clear;
  FHud.Draw(View(False), Stats, LWeapon, Slots, 176);
  Assert.AreEqual('guis/hud.gui REDRAW 176', FGuis.Lines[FGuis.Lines.Count - 1], 'no crosshair');
  Assert.AreEqual(2, FHud.Counts.Drawn);
  Assert.AreEqual(1, FHud.Counts.CursorDrawn);
end;

procedure TTestD3GamePlayerHud.IPulsiDovrebberoPartireUnaVolta;
begin
  LoadHud;
  FHud.AmmoPulse;
  FHud.ArmorPulse;
  FHud.WeaponTaken(1, 5000);
  FGuis.Lines.Clear;
  FHud.UpdateHudStats(Stats, Weapon, Slots);
  // updateArmorHealthAir, ammoPulse, the 16 weapons and weaponChange of UpdateHudWeapon, weaponPulse, armorPulse
  Assert.AreEqual('guis/hud.gui EVENT ammoPulse', FGuis.Lines[6]);
  Assert.AreEqual('guis/hud.gui INT weapon0 1', FGuis.Lines[7]);
  Assert.AreEqual('guis/hud.gui EVENT weaponChange', FGuis.Lines[23]);
  Assert.AreEqual('guis/hud.gui EVENT weaponPulse', FGuis.Lines[24]);
  Assert.AreEqual('guis/hud.gui EVENT armorPulse', FGuis.Lines[25]);
  FGuis.Lines.Clear;
  FHud.UpdateHudStats(Stats, Weapon, Slots);
  Assert.AreEqual(14, FGuis.Lines.Count, 'the pulses were cleared');
end;

procedure TTestD3GamePlayerHud.LaCodaDeiRaccoltiDovrebbeUscireTuttaInUnFotogramma;
var
  LIndex: Integer;
  LEvents: string;
begin
  LoadHud;
  for LIndex := 1 to 7 do
    FHud.AddPickupName(AnsiString('item' + IntToStr(LIndex)), AnsiString('icon' + IntToStr(LIndex)));
  FHud.UpdateHud(1000, 0, 0);
  LEvents := '';
  for LIndex := 0 to FGuis.Lines.Count - 1 do
    if Pos('EVENT', FGuis.Lines[LIndex]) > 0 then
      LEvents := LEvents + Copy(FGuis.Lines[LIndex], Length('guis/hud.gui EVENT ') + 1, MaxInt) + ' ';
  // "i < 5, i < c": all seven in one frame, the slots wrap after the fifth
  Assert.AreEqual('itemPickup1 itemPickup2 itemPickup3 itemPickup4 itemPickup5 itemPickup1 itemPickup2 ', LEvents);
  Assert.AreEqual('guis/hud.gui STR itemtext1 "item6"', FGuis.Lines[15]);
  Assert.AreEqual(0, FHud.PickupCount);
  Assert.AreEqual(7, FHud.ShownPickups);
end;

procedure TTestD3GamePlayerHud.LaCodaDovrebbeAspettareQuattrocentoMillisecondi;
begin
  LoadHud;
  FHud.AddPickupName('a', '');
  FHud.UpdateHud(1000, 0, 0);
  FHud.AddPickupName('b', '');
  FHud.UpdateHud(1400, 0, 0);
  Assert.AreEqual(1, FHud.PickupCount, 'nextItemPickup is 1400: not yet');
  FHud.UpdateHud(1416, 0, 0);
  Assert.AreEqual(0, FHud.PickupCount);
  Assert.AreEqual(1, FHud.EventCount('itemPickup2'), 'the second slot');
  // more than two seconds after nextItemPickup: back to the first slot
  FHud.AddPickupName('c', '');
  FHud.UpdateHud(5000, 0, 0);
  Assert.AreEqual(2, FHud.EventCount('itemPickup1'));
end;

procedure TTestD3GamePlayerHud.AddPickupNameNonDovrebbeRipetereLUltimoNome;
begin
  FGuis.AddString('#str_00100', 'Bullets');
  LoadHud;
  FHud.AddPickupName('#str_00100', '');
  // compared with the translated name: a second #str_00100 is queued again
  FHud.AddPickupName('#str_00100', '');
  FHud.AddPickupName('bullets', '');
  FHud.AddPickupName('Shells', 'icon');
  FHud.AddPickupName('SHELLS', 'icon');
  Assert.AreEqual(3, FHud.PickupCount);
  FHud.UpdateHud(100, 0, 0);
  Assert.AreEqual('guis/hud.gui STR itemtext1 "Bullets"', FGuis.Lines[0]);
  Assert.AreEqual('guis/hud.gui STR itemtext3 "Shells"', FGuis.Lines[6]);
end;

procedure TTestD3GamePlayerHud.UnaNuovaArmaEntroUnSecondoNonDovrebbeRipetereNewWeapon;
begin
  LoadHud;
  // lastGiveTime starts at 0: a weapon taken at the time 1000 is not newer than one second
  FHud.WeaponTaken(2, 1000);
  Assert.AreEqual(0, FHud.EventCount('newWeapon'));
  FHud.WeaponTaken(2, 1001);
  FHud.WeaponTaken(3, 1500);
  Assert.AreEqual(1, FHud.EventCount('newWeapon'));
  Assert.AreEqual('2', string(FHud.Hud.GetStateString('newWeapon')));
  FHud.WeaponTaken(3, 2002);
  Assert.AreEqual(2, FHud.EventCount('newWeapon'));
end;

procedure TTestD3GamePlayerHud.UnObiettivoDovrebbeMandareDueVolteLEvento;
begin
  LoadHud;
  FHud.GiveObjective;
  FHud.CompleteObjective;
  FHud.HideObjective;
  Assert.AreEqual(2, FHud.EventCount('newObjective'), 'ShowObjective and then the event again');
  Assert.AreEqual(2, FHud.EventCount('newObjectiveComplete'));
  Assert.AreEqual(1, FHud.EventCount('closeObjective'));
end;

procedure TTestD3GamePlayerHud.LaPercentualeDeiColpiDovrebbeAvereUnaCifraDecimale;
begin
  LoadHud;
  FCVars.ShowProjectilePct := 1;
  FHud.UpdateHud(16, 3, 1);
  Assert.AreEqual('guis/hud.gui INT g_showProjectilePct 1|guis/hud.gui STR projectilepct "Hit % 33.3"|' +
    'guis/hud.gui STR hudLag "0"|', LinesFrom(0));
  FGuis.Lines.Clear;
  FHud.UpdateHud(32, 0, 0);
  Assert.AreEqual('guis/hud.gui STR projectilepct "Hit % 0.0"', FGuis.Lines[1]);
end;

procedure TTestD3GamePlayerHud.SenzaLuogoDovrebbeMostrareIlTestoDelDizionario;
begin
  FGuis.AddString('#str_02911', 'Unknown');
  LoadHud;
  FHud.UpdateLocation(False, '');
  FHud.UpdateLocation(True, '#str_04710');
  Assert.AreEqual('guis/hud.gui STR location "Unknown"|guis/hud.gui STR location "#str_04710"|', LinesFrom(0));
end;

procedure TTestD3GamePlayerHud.IlRaccoltoDiUnOggettoDovrebbeMandareInvPickup;
var
  LItem: TIdDict;
begin
  LoadHud;
  FHud.GiveInventoryItem('Key', 'guis/assets/key');
  FHud.GiveInventoryItem('Key', 'guis/assets/key');
  Assert.AreEqual(2, FHud.PickupCount, 'GiveInventoryItem does not check the last name');
  Assert.AreEqual(2, FHud.EventCount('invPickup'));
  Assert.AreEqual('guis/assets/key', string(FHud.Hud.GetStateString('itemicon')));
  LItem := TIdDict.Create;
  try
    LItem.SetValue('inv_name', 'Video');
    FHud.GiveVideo(LItem);
  finally
    LItem.Free;
  end;
  FHud.GiveVideo(nil);
  Assert.AreEqual(3, FHud.PickupCount);
  Assert.AreEqual(2, FHud.EventCount('videoPickup'));
end;

procedure TTestD3GamePlayerHud.DopoIlRestoreDovrebbeRiprendereCodaTempiEPulsi;
var
  LFirst: TMemoryStream;
  LSecond: TMemoryStream;
  LRestored: TD3PlayerHud;
begin
  LFirst := TMemoryStream.Create;
  LSecond := TMemoryStream.Create;
  LRestored := TD3PlayerHud.Create(FGuis, FCVars);
  try
    LoadHud;
    FHud.AddPickupName('a', 'icon_a');
    FHud.UpdateHud(1000, 0, 0);
    FHud.AddPickupName('b', 'icon_b');
    FHud.AmmoPulse;
    FHud.SaveTo(TD3FakeSaveClasses.CreateSave(LFirst));
    LRestored.Load(FArgs, 0);
    LRestored.RestoreFrom(TD3FakeSaveClasses.CreateRestore(LFirst), 0);
    LRestored.SaveTo(TD3FakeSaveClasses.CreateSave(LSecond));
    Assert.AreEqual<Int64>(LFirst.Size, LSecond.Size, 'size');
    Assert.IsTrue(CompareMem(LFirst.Memory, LSecond.Memory, LFirst.Size), 'the bytes of the two saves');
    // nextItemPickup (1400) and nextItemNum (the second slot) of the save
    Assert.AreEqual(1, LRestored.PickupCount);
    LRestored.UpdateHud(1400, 0, 0);
    Assert.AreEqual(1, LRestored.PickupCount, 'not before 1400');
    LRestored.UpdateHud(1416, 0, 0);
    Assert.AreEqual(0, LRestored.PickupCount);
    Assert.AreEqual(1, LRestored.EventCount('itemPickup2'), 'the second slot');
    // the pulse of the save goes once
    LRestored.UpdateHudStats(Stats, Weapon, Slots);
    LRestored.UpdateHudStats(Stats, Weapon, Slots);
    Assert.AreEqual(1, LRestored.EventCount('ammoPulse'));
  finally
    LRestored.Free;
    LSecond.Free;
    LFirst.Free;
  end;
end;

procedure TTestD3GamePlayerHud.DopoIlRestoreDovrebbeRimettereGliStatiDelleArmi;
var
  LStream: TMemoryStream;
  LRestored: TD3PlayerHud;
  LSpawnSlots: TD3HudWeaponSlots;
begin
  LStream := TMemoryStream.Create;
  LRestored := TD3PlayerHud.Create(FGuis, FCVars);
  try
    LoadHud;
    // fists and pistol, the pistol ideal: 1 2; 33 bullets for a clip of 12: two clips
    FHud.UpdateHudWeapon(Slots);
    FHud.UpdateHudAmmo(Weapon);
    FHud.SaveTo(TD3FakeSaveClasses.CreateSave(LStream));
    // the player spawned again on a map with no_Weapons: only the fists, ideal
    LRestored.Load(FArgs, 0);
    LSpawnSlots := Slots;
    LSpawnSlots.Weapons := 1;
    LSpawnSlots.IdealWeapon := 0;
    LRestored.SpawnWeapons(LSpawnSlots, 0);
    Assert.AreEqual('2', string(LRestored.Hud.GetStateString('weapon0')), 'the states of the spawn');
    LRestored.RestoreFrom(TD3FakeSaveClasses.CreateRestore(LStream), 0);
    Assert.AreEqual('1', string(LRestored.Hud.GetStateString('weapon0')));
    Assert.AreEqual('2', string(LRestored.Hud.GetStateString('weapon1')));
    Assert.AreEqual('0', string(LRestored.Hud.GetStateString('weapon2')));
    Assert.AreEqual('0', string(LRestored.Hud.GetStateString('weapon15')));
    // the infinite ammo of the fists does not write player_clips again
    Assert.AreEqual('2', string(LRestored.Hud.GetStateString('player_clips')));
  finally
    LRestored.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GamePlayerHud.UnHudSenzaGuiDovrebbeLeggereGliStatiDelleArmiSalvati;
var
  LStream: TMemoryStream;
  LRestored: TD3PlayerHud;
  LRestore: ID3RestoreGame;
begin
  LStream := TMemoryStream.Create;
  LRestored := TD3PlayerHud.Create(FGuis, FCVars);
  try
    LoadHud;
    FHud.UpdateHudWeapon(Slots);
    FHud.SaveTo(TD3FakeSaveClasses.CreateSave(LStream));
    // no key hud: no gui
    LRestore := TD3FakeSaveClasses.CreateRestore(LStream);
    LRestored.RestoreFrom(LRestore, 0);
    Assert.IsNull(LRestored.Hud);
    Assert.WillRaise(
      procedure
      begin
        LRestore.ReadInt;
      end, ED3GameException, 'every state was read');
  finally
    LRestored.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerHud);

end.
