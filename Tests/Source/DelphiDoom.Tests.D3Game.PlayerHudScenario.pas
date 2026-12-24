{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the scenarios of the hud     }
{                                                                              }
{  The commands of Tools\Verifica\255\harness_hud.cpp run on TD3PlayerHud with }
{  the fakes of the guis: the same lines as the driver of the C++ harness.     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerHudScenario;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.PlayerHud, DelphiDoom.D3Game.PlayerHud.Types,
  DelphiDoom.Tests.D3Game.FakeHudGuis;

type
  /// <summary>Runs a scenario of the hud (see harness_hud.cpp) and writes the lines of the guis</summary>
  TD3PlayerHudScenarioRunner = class
  strict private
    FGuis: TD3FakeHudGuis;
    FGuisRef: IInterface;
    FCVars: TD3FakeHudCVars;
    FCVarsRef: IInterface;
    FArgs: TIdDict;
    FHud: TD3PlayerHud;
    FTime: Integer;
    FStats: TD3HudPlayerStats;
    FWeapon: TD3HudWeaponInfo;
    FSlots: TD3HudWeaponSlots;
    FView: TD3HudView;
    FFired: Integer;
    FHits: Integer;
    procedure Execute(const AWords: TArray<string>);
  public
    /// <summary>A hud with guis/hud.gui and guis/cursor.gui loaded, the defaults of the driver of the harness</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>The lines of the scenario of that file</summary>
    procedure Run(const AFileName: string; const ALines: TStrings);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.HudGuis.Intf, DelphiDoom.D3Game.HudCVars.Intf;

function Word(const AWords: TArray<string>; const AIndex: Integer): string;
begin
  if AIndex < Length(AWords) then
    Result := AWords[AIndex]
  else
    Result := '';
end;

function Number(const AText: string): Integer;
begin
  Result := StrToIntDef(AText, 0);
end;

function Real(const AText: string): Single;
begin
  Result := StrToFloat(AText, TFormatSettings.Invariant);
end;

constructor TD3PlayerHudScenarioRunner.Create;
begin
  inherited Create;
  FGuis := TD3FakeHudGuis.Create;
  FGuisRef := FGuis as ID3HudGuis;
  FCVars := TD3FakeHudCVars.Create;
  FCVarsRef := FCVars as ID3HudCVars;
  FArgs := TIdDict.Create;
  FArgs.SetValue('hud', 'guis/hud.gui');
  FArgs.SetValue('cursor', 'guis/cursor.gui');
  FHud := TD3PlayerHud.Create(FGuis, FCVars);
  FHud.Load(FArgs, 0);
  // the defaults of the driver
  FStats := Default(TD3HudPlayerStats);
  FStats.Health := 100;
  FStats.HeartRate := 70;
  FStats.MaxStamina := 24;
  FWeapon := Default(TD3HudWeaponInfo);
  FWeapon.Present := True;
  FWeapon.AmmoAvailable := -1;
  FWeapon.Ready := True;
  FWeapon.ShowCrosshair := True;
  FSlots.SpawnArgs := FArgs;
  FSlots.Weapons := 0;
  FSlots.IdealWeapon := 0;
  FView := Default(TD3HudView);
end;

destructor TD3PlayerHudScenarioRunner.Destroy;
begin
  FHud.Free;
  FArgs.Free;
  FCVarsRef := nil;
  FGuisRef := nil;
  inherited Destroy;
end;

procedure TD3PlayerHudScenarioRunner.Execute(const AWords: TArray<string>);
var
  LCommand: string;
  LItem: TIdDict;
begin
  LCommand := AWords[0];
  if LCommand = 'time' then
    FTime := Number(AWords[1])
  else if LCommand = 'stats' then
  begin
    FStats.Health := Number(AWords[1]);
    FStats.Armor := Number(AWords[2]);
    FStats.HeartRate := Number(AWords[3]);
    FStats.Stamina := Real(AWords[4]);
    FStats.MaxStamina := Real(AWords[5]);
  end
  else if LCommand = 'weapon' then
  begin
    FWeapon.Present := Number(AWords[1]) <> 0;
    FWeapon.AmmoInClip := Number(AWords[2]);
    FWeapon.AmmoAvailable := Number(AWords[3]);
    FWeapon.ClipSize := Number(AWords[4]);
    FWeapon.LowAmmo := Number(AWords[5]);
    FWeapon.Ready := Number(AWords[6]) <> 0;
    FWeapon.ShowCrosshair := Number(AWords[7]) <> 0;
    FWeapon.Icon := AnsiString(Word(AWords, 8));
  end
  else if LCommand = 'slots' then
  begin
    FSlots.Weapons := Number(AWords[1]);
    FSlots.IdealWeapon := Number(AWords[2]);
  end
  else if LCommand = 'def' then
    FArgs.SetValue(AnsiString('def_weapon' + AWords[1]), AnsiString(Word(AWords, 2)))
  else if LCommand = 'lang' then
    FGuis.AddString(AnsiString(AWords[1]), AnsiString(Word(AWords, 2)))
  else if LCommand = 'camera' then
    FView.Camera := Number(AWords[1]) <> 0
  else if LCommand = 'spectating' then
    FView.Spectating := Number(AWords[1]) <> 0
  else if LCommand = 'showhud' then
    FCVars.ShowHud := Number(AWords[1]) <> 0
  else if LCommand = 'showpct' then
    FCVars.ShowProjectilePct := Number(AWords[1])
  else if LCommand = 'levelmeter' then
    FCVars.ShowLevelMeter := Number(AWords[1])
  else if LCommand = 'projectiles' then
  begin
    FFired := Number(AWords[1]);
    FHits := Number(AWords[2]);
  end
  else if LCommand = 'draw' then
    FHud.Draw(FView, FStats, FWeapon, FSlots, FTime)
  else if LCommand = 'updatehud' then
    FHud.UpdateHud(FTime, FFired, FHits)
  else if LCommand = 'stats_hud' then
    FHud.UpdateHudStats(FStats, FWeapon, FSlots)
  else if LCommand = 'ammo_hud' then
    FHud.UpdateHudAmmo(FWeapon)
  else if LCommand = 'weapon_hud' then
    FHud.UpdateHudWeapon(FSlots, Number(AWords[1]) <> 0)
  else if LCommand = 'pulse' then
  begin
    if AWords[1] = 'ammo' then
      FHud.AmmoPulse
    else if AWords[1] = 'armor' then
      FHud.ArmorPulse
    else
      FHud.WeaponPulse;
  end
  else if LCommand = 'pickup' then
    FHud.AddPickupName(AnsiString(AWords[1]), AnsiString(Word(AWords, 2)))
  else if LCommand = 'invitem' then
    FHud.GiveInventoryItem(AnsiString(AWords[1]), AnsiString(Word(AWords, 2)))
  else if LCommand = 'video' then
  begin
    if Length(AWords) > 2 then
    begin
      LItem := TIdDict.Create;
      try
        LItem.SetValue('inv_name', AnsiString(AWords[2]));
        LItem.SetValue('inv_icon', AnsiString(Word(AWords, 3)));
        FHud.GiveVideo(LItem);
      finally
        LItem.Free;
      end;
    end
    else
      FHud.GiveVideo(nil);
  end
  else if LCommand = 'tip' then
    FHud.ShowTip(AnsiString(AWords[1]), AnsiString(Word(AWords, 2)))
  else if LCommand = 'hidetip' then
    FHud.HideTip
  else if LCommand = 'objective' then
    FHud.GiveObjective
  else if LCommand = 'complete' then
    FHud.CompleteObjective
  else if LCommand = 'hideobjective' then
    FHud.HideObjective
  else
    FGuis.Lines.Add('ERROR unknown command ' + LCommand);
end;

procedure TD3PlayerHudScenarioRunner.Run(const AFileName: string; const ALines: TStrings);
var
  LSource: TStringList;
  LLine: string;
  LWords: TArray<string>;
begin
  LSource := TStringList.Create;
  try
    LSource.LoadFromFile(AFileName);
    FGuis.Lines.Clear;
    for LLine in LSource do
    begin
      LWords := LLine.Trim.Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
      if (Length(LWords) = 0) or LWords[0].StartsWith('#') then
        Continue;
      FGuis.Lines.Add('CMD ' + LLine.TrimRight);
      Execute(LWords);
      FGuis.Lines.Add(Format('STATE pickups %d', [FHud.PickupCount]));
    end;
    ALines.Assign(FGuis.Lines);
  finally
    LSource.Free;
  end;
end;

end.
