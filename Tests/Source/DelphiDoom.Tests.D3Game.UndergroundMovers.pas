{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the elevators and the        }
{  movers that hurt of mc_underground (the real data)                          }
{                                                                              }
{  The engine of Doom3 -headless on game/mc_underground, read only if the      }
{  data is there (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, the folder   }
{  that has base\pak000.pk4); the data are not in the repository.              }
{  mars_city1 has no elevator with an inner door and no func_mover with        }
{  "damage": mc_underground has one elevator with "innerdoor" and 24           }
{  func_mover with "damage".                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.UndergroundMovers;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameUndergroundMovers = class
  strict private
    class function Base: string; static;
  public
    /// <summary>
    ///   After the first think of the elevator the doors of its floors have its inner door as their companion and the
    ///   inner door has lost the sounds of its moves
    /// </summary>
    [Test]
    procedure LePorteDeiPianiDovrebberoAvereLaPortaInternaComeCompagna;
    /// <summary>A func_mover with "damage" hurts the player that blocks it (damage_moverCrush of the real defs)</summary>
    [Test]
    procedure IlMoverConDannoDovrebbeFerireIlGiocatoreCheLoBlocca;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.Scanner.IdDict, DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Door, DelphiDoom.D3Game.Mover, DelphiDoom.D3Game.Elevator, DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.Engine;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mc_underground';
  SInnerDoorKey = 'innerdoor';
  SFloorDoorPrefix = 'floorDoor_';
  START_FRAMES = 5;

type
  TEngineRun = reference to procedure(const AEngine: TD3Engine);

class function TTestD3GameUndergroundMovers.Base: string;
var
  LCurrent, LParent: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_DOOM3_BASE');
  if (Result <> '') and TFile.Exists(TPath.Combine(Result, SPak)) then
    Exit;
  Result := '';
  LCurrent := ExtractFilePath(ParamStr(0));
  while LCurrent <> '' do
  begin
    if TFile.Exists(TPath.Combine(LCurrent, 'Reference\_dati\doom3\' + SPak)) then
      Exit(TPath.Combine(LCurrent, 'Reference\_dati\doom3'));
    LParent := ExtractFileDir(ExcludeTrailingPathDelimiter(LCurrent));
    if (LParent = '') or (LParent = ExcludeTrailingPathDelimiter(LCurrent)) then
      Break;
    LCurrent := IncludeTrailingPathDelimiter(LParent);
  end;
end;

procedure RunOnMap(const ABase: string; const ARun: TEngineRun);
var
  LSave: string;
  LOutput: TStringBuilder;
  LEnvironment: TD3EngineEnvironment;
  LEngine: TD3Engine;
  LIndex: Integer;
begin
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255under' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(LSave);
  LOutput := TStringBuilder.Create;
  try
    LEnvironment := Default(TD3EngineEnvironment);
    LEnvironment.Clock := TManualClock.Create;
    LEnvironment.Disk := TGameDisk.Create;
    LEnvironment.DiskWriter := TGameDiskWriter.Create;
    LEnvironment.Output :=
      procedure(const AText: string)
      begin
        LOutput.Append(AText);
      end;
    LEnvironment.BasePath := ABase;
    LEnvironment.SavePath := LSave;
    LEngine := TD3Engine.Create(LEnvironment);
    try
      LEngine.Init(['+set', 'fs_basepath', AnsiString(ABase), '+set', 'fs_savepath', AnsiString(LSave), '+map', SMap]);
      for LIndex := 1 to START_FRAMES do
        LEngine.RunFrame;
      Assert.IsNotNull(LEngine.Game, LOutput.ToString);
      ARun(LEngine);
    finally
      LEngine.Free;
    end;
  finally
    LOutput.Free;
    TDirectory.Delete(LSave, True);
  end;
end;

procedure TTestD3GameUndergroundMovers.LePorteDeiPianiDovrebberoAvereLaPortaInternaComeCompagna;
var
  LBase: string;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  RunOnMap(LBase,
    procedure(const AEngine: TD3Engine)
    var
      LNumber, LKey, LElevators, LFloorDoors: Integer;
      LEntity: TD3Entity;
      LElevator: TD3Elevator;
      LInner, LFloorDoor: TD3Door;
      LKeyValue: TIdKeyValue;
    begin
      LElevators := 0;
      LFloorDoors := 0;
      for LNumber := 0 to D3_MAX_GENTITIES - 1 do
      begin
        LEntity := AEngine.Game.Game.GetEntityByNumber(LNumber);
        if not (LEntity is TD3Elevator) then
          Continue;
        LElevator := TD3Elevator(LEntity);
        LInner := LElevator.GetDoor(LElevator.SpawnArgs.GetString(SInnerDoorKey));
        if not Assigned(LInner) then
          Continue;
        Inc(LElevators);
        Assert.AreEqual('', string(LInner.SpawnArgs.GetString('snd_open', 'missing')), 'snd_open of the inner door');
        Assert.AreEqual('', string(LInner.SpawnArgs.GetString('snd_close', 'missing')), 'snd_close of the inner door');
        Assert.AreEqual('', string(LInner.SpawnArgs.GetString('snd_opened', 'missing')), 'snd_opened of the inner door');
        LKey := LElevator.SpawnArgs.MatchPrefix(SFloorDoorPrefix);
        while LKey >= 0 do
        begin
          if LElevator.SpawnArgs.TryGetKeyVal(LKey, LKeyValue) then
          begin
            LFloorDoor := LElevator.GetDoor(LKeyValue.Value);
            if Assigned(LFloorDoor) then
            begin
              Inc(LFloorDoors);
              Assert.AreSame(LInner, LFloorDoor.GetCompanion, string(LKeyValue.Value));
            end;
          end;
          LKey := LElevator.SpawnArgs.MatchPrefix(SFloorDoorPrefix, LKey);
        end;
      end;
      System.Writeln(Format('mc_underground: %d elevators with an inner door, %d doors of their floors with it as ' +
        'companion', [LElevators, LFloorDoors]));
      Assert.IsTrue(LElevators > 0, 'an elevator with an inner door');
      Assert.IsTrue(LFloorDoors > 0, 'doors of its floors');
    end);
end;

procedure TTestD3GameUndergroundMovers.IlMoverConDannoDovrebbeFerireIlGiocatoreCheLoBlocca;
var
  LBase: string;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  RunOnMap(LBase,
    procedure(const AEngine: TD3Engine)
    var
      LNumber, LDamaging, LBefore: Integer;
      LEntity, LPlayer: TD3Entity;
      LMover: TD3Mover;
      LArgs: TDoomScriptEventArgs;
    begin
      LPlayer := AEngine.Game.Game.GetLocalPlayer;
      Assert.IsNotNull(LPlayer, 'player');
      LDamaging := 0;
      LMover := nil;
      for LNumber := 0 to D3_MAX_GENTITIES - 1 do
      begin
        LEntity := AEngine.Game.Game.GetEntityByNumber(LNumber);
        if (LEntity is TD3Mover) and not (LEntity is TD3Elevator) and (TD3Mover(LEntity).CrushDamage > 0) then
        begin
          Inc(LDamaging);
          if not Assigned(LMover) then
            LMover := TD3Mover(LEntity);
        end;
      end;
      Assert.IsNotNull(LMover, 'a func_mover with damage');
      LBefore := LPlayer.Health;
      LArgs := Default(TDoomScriptEventArgs);
      LArgs[0] := TD3Entity.EntityArg(LPlayer);
      Assert.IsTrue(LMover.ProcessEvent(AEngine.Game.Game.GetEvents.PartBlocked, LArgs), '<partblocked>');
      System.Writeln(Format('mc_underground: %d movers with damage; %s (damage %.2f) blocked by the player: health ' +
        'from %d to %d', [LDamaging, string(LMover.GetName), LMover.CrushDamage, LBefore, LPlayer.Health],
        TFormatSettings.Invariant));
      Assert.IsTrue(LPlayer.Health < LBefore, 'the player is hurt');
    end);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameUndergroundMovers);

end.
