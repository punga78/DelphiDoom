{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the maker of the maps of the game                 }
{                                                                              }
{  Port of war1 (acoto87/war1), wmap_createMap, (c) 2019 Alejandro Coto         }
{  Gutierrez, zlib License (see Games\War\LICENSE-war1.txt). This is an altered }
{  version, not the original.                                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.MapUi.Launcher;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Types, DelphiDoom.War.Level.Types, DelphiDoom.War.Level.Intf,
  DelphiDoom.War.LevelLoader.Intf,
  DelphiDoom.War.Graphics.Intf, DelphiDoom.War.Campaign.Intf, DelphiDoom.War.Objectives.Intf,
  DelphiDoom.War.Map.Intf, DelphiDoom.War.Sound.Intf,
  DelphiDoom.War.Ui.Intf, DelphiDoom.War.Ui.SceneBase, DelphiDoom.War.MapUi.Intf,
  DelphiDoom.War.MapServicesTarget.Intf, DelphiDoom.War.Model.Rescue.Intf;

type
  /// <summary>
  ///   IWarMapLauncher of the game of the scenes: wmap_createMap, that is, the scene of the map of a level of the archive.
  ///   The map is made when the scene is entered (wmap_enterMap), not before. The game gives it the services it needs
  ///   (AttachServices) once they exist. The generator of random numbers is one for the whole game, the interface and the
  ///   model draw from it in the order of the original
  /// </summary>
  TWarMapLauncher = class(TInterfacedObject, IWarMapLauncher, IWarMapServicesTarget)
  strict private
    FLevels: IWarLevelLoader;
    FGraphics: IWarGraphics;
    FUnits: IWarUnitCatalog;
    FObjectives: IWarObjectives;
    FRandom: IWarRandom;
    FUnsignedDirections: Boolean;
    FServices: TWarSceneServices;
    FHasServices: Boolean;
    FPortMissions: IWarPortMissions;
  public
    /// <summary>The services of the game that do not change from a map to the next</summary>
    constructor Create(const ALevels: IWarLevelLoader; const AGraphics: IWarGraphics; const AUnits: IWarUnitCatalog;
      const AObjectives: IWarObjectives; const ARandom: IWarRandom; AUnsignedDirections: Boolean);
    /// <summary>IWarMapServicesTarget: the services of the game of the scenes</summary>
    procedure AttachServices(const AServices: TWarSceneServices);
    /// <summary>The rules of missions that the port adds to the table of the C; nil (the default) gives none</summary>
    property PortMissions: IWarPortMissions read FPortMissions write FPortMissions;
    /// <summary>The scene of a level of the campaign</summary>
    function CreateCampaignMap(AMapType: Integer): IWarScene;
    /// <summary>The scene of a custom game</summary>
    function CreateCustomMap(AMapIndex, APlayerRace, AEnemyRace: Integer): IWarScene;
  end;

implementation

uses
  DelphiDoom.War.Map.CustomGame.Types, DelphiDoom.War.Map.CustomGame, DelphiDoom.War.Level.CustomLevel, DelphiDoom.War.MapUi.SceneSetup,
  DelphiDoom.War.MapUi.Scene;

resourcestring
  SWarLauncherNoServices = 'The maker of the maps has not been given the services of the game';

{ TWarMapLauncher }

constructor TWarMapLauncher.Create(const ALevels: IWarLevelLoader; const AGraphics: IWarGraphics;
  const AUnits: IWarUnitCatalog; const AObjectives: IWarObjectives; const ARandom: IWarRandom;
  AUnsignedDirections: Boolean);
begin
  inherited Create;
  FLevels := ALevels;
  FGraphics := AGraphics;
  FUnits := AUnits;
  FObjectives := AObjectives;
  FRandom := ARandom;
  FUnsignedDirections := AUnsignedDirections;
end;

procedure TWarMapLauncher.AttachServices(const AServices: TWarSceneServices);
begin
  FServices := AServices;
  FHasServices := True;
end;

function TWarMapLauncher.CreateCampaignMap(AMapType: Integer): IWarScene;
var
  LSetup: TWarMapSceneSetup;
  LLevel: IWarLevel;
begin
  if not FHasServices then
    raise EWarException.Create(SWarLauncherNoServices);
  LLevel := FLevels.Load(AMapType);
  LSetup.Services := FServices;
  LSetup.Level := LLevel;
  LSetup.TilesetPixels := FGraphics.GetTileset(LLevel.Info.TilesetIndex).Pixels;
  LSetup.Units := FUnits;
  LSetup.Objectives := FObjectives;
  LSetup.PortMissions := FPortMissions;
  LSetup.Random := FRandom;
  LSetup.MapType := AMapType;
  LSetup.UnsignedDirections := FUnsignedDirections;
  LSetup.HasCameraStart := False;
  LSetup.CameraCenterX := 0;
  LSetup.CameraCenterY := 0;
  Result := TWarMapScene.Create(LSetup);
end;

function TWarMapLauncher.CreateCustomMap(AMapIndex, APlayerRace, AEnemyRace: Integer): IWarScene;
var
  LSetup: TWarMapSceneSetup;
  LLevel: IWarLevel;
  LOptions: TWarCustomGameOptions;
  LGame: TWarCustomGame;
begin
  if not FHasServices then
    raise EWarException.Create(SWarLauncherNoServices);
  // wmap_createCustomMap: the draws of the game happen here, when the map is asked for (not when it is entered)
  LLevel := FLevels.Load(AMapIndex);
  LOptions := Default(TWarCustomGameOptions);
  LOptions.Enabled := True;
  LOptions.PlayerRace := TWarRace(APlayerRace);
  LOptions.EnemyRace := TWarRace(AEnemyRace);
  LOptions.StartConfigurationIndex := -1;
  // the units of the player are a correction of the port: without its rules the game is the one of the golden frames
  LOptions.ZeroPlayerUnitsAsInC := not Assigned(FPortMissions);
  LGame := TWarCustomGameMaker.Make(LLevel, LOptions, FUnits, FRandom);
  LSetup.Services := FServices;
  LSetup.Level := TWarCustomLevel.Create(LLevel, LGame.Info);
  LSetup.TilesetPixels := FGraphics.GetTileset(LLevel.Info.TilesetIndex).Pixels;
  LSetup.Units := FUnits;
  LSetup.Objectives := FObjectives;
  LSetup.Random := FRandom;
  LSetup.MapType := AMapIndex;
  LSetup.UnsignedDirections := FUnsignedDirections;
  LSetup.HasCameraStart := LGame.HasCameraStart;
  LSetup.CameraCenterX := LGame.CameraCenterX;
  LSetup.CameraCenterY := LGame.CameraCenterY;
  Result := TWarMapScene.Create(LSetup);
end;

end.
