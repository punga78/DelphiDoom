{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - composition root of the interface and the scenes  }
{                                                                              }
{  Port of war1 (acoto87/war1), war_imui.c, war_scenes.c, war_game.c,          }
{  (c) 2019 Alejandro Coto Gutierrez, zlib License (see                        }
{  Games\War\LICENSE-war1.txt). This is an altered version, not the original.  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Ui.Factory;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Intf, DelphiDoom.War.Archive.Intf, DelphiDoom.War.Graphics.Intf,
  DelphiDoom.War.Graphics.Types,
  DelphiDoom.War.Font.Intf, DelphiDoom.War.Campaign.Intf, DelphiDoom.War.Cinematic.Intf, DelphiDoom.War.Ui.Intf,
  DelphiDoom.War.Ui.Game;

type
  /// <summary>The only place that knows the concrete classes of the interface and the scenes</summary>
  TWarUiFactory = class
  public
    /// <summary>
    ///   The game of the scenes on a canvas of AWidth x AHeight pixels (320 x 200). The two images are the fonts. The
    ///   audio and the map launcher may be nil. The archive says whether the game is the demo
    /// </summary>
    class function CreateGame(const AArchive: IWarArchive; const ACatalog: IWarCatalog;
      const AGraphics: IWarGraphics; const AMetrics: IWarFontMetrics; const AFontImages: TArray<TWarImage>;
      const ACampaigns: IWarCampaigns; const AAudio: IWarSceneAudio; const AMapLauncher: IWarMapLauncher;
      AWidth, AHeight: Integer; const ASessions: IWarSessionRequests = nil;
      const ACinematics: IWarCinematicDirector = nil; AIntroductionAfterLogo: Boolean = False;
      AEndingsAfterCampaign: Boolean = False): TWarUiGame; static;
    /// <summary>The same on sprites that a fake gives (no archive)</summary>
    class function CreateGameOnSprites(const ASprites: IWarUiSprites; const AMetrics: IWarFontMetrics;
      const AFontImages: TArray<TWarImage>; const ACampaigns: IWarCampaigns; const AAudio: IWarSceneAudio;
      const AMapLauncher: IWarMapLauncher; AIsDemo: Boolean; AWidth, AHeight: Integer;
      const ASessions: IWarSessionRequests = nil; const ACinematics: IWarCinematicDirector = nil;
      AIntroductionAfterLogo: Boolean = False; AEndingsAfterCampaign: Boolean = False): TWarUiGame; static;
  end;

implementation

uses
  DelphiDoom.War.Types, DelphiDoom.War.Ui.Input, DelphiDoom.War.Ui.Canvas, DelphiDoom.War.Ui.Imui,
  DelphiDoom.War.Ui.SpriteLoader, DelphiDoom.War.Ui.GameSettings, DelphiDoom.War.Ui.SettingsCheatEffects,
  DelphiDoom.War.Ui.DebugRender, DelphiDoom.War.Text.Intf,
  DelphiDoom.War.Ui.SceneBase, DelphiDoom.War.Ui.SceneManager, DelphiDoom.War.Ui.SceneFactory,
  DelphiDoom.War.MapUi.Intf,
  DelphiDoom.War.MapServicesTarget.Intf;

{ TWarUiFactory }

class function TWarUiFactory.CreateGame(const AArchive: IWarArchive; const ACatalog: IWarCatalog;
  const AGraphics: IWarGraphics; const AMetrics: IWarFontMetrics; const AFontImages: TArray<TWarImage>;
  const ACampaigns: IWarCampaigns; const AAudio: IWarSceneAudio; const AMapLauncher: IWarMapLauncher;
  AWidth, AHeight: Integer; const ASessions: IWarSessionRequests; const ACinematics: IWarCinematicDirector;
  AIntroductionAfterLogo, AEndingsAfterCampaign: Boolean): TWarUiGame;
begin
  Result := CreateGameOnSprites(TWarUiSpriteLoader.Create(AGraphics, ACatalog), AMetrics, AFontImages, ACampaigns,
    AAudio, AMapLauncher, AArchive.FileType = wftDemo, AWidth, AHeight, ASessions, ACinematics, AIntroductionAfterLogo,
    AEndingsAfterCampaign);
end;

class function TWarUiFactory.CreateGameOnSprites(const ASprites: IWarUiSprites; const AMetrics: IWarFontMetrics;
  const AFontImages: TArray<TWarImage>; const ACampaigns: IWarCampaigns; const AAudio: IWarSceneAudio;
  const AMapLauncher: IWarMapLauncher; AIsDemo: Boolean; AWidth, AHeight: Integer;
  const ASessions: IWarSessionRequests; const ACinematics: IWarCinematicDirector;
  AIntroductionAfterLogo, AEndingsAfterCampaign: Boolean): TWarUiGame;
var
  LInput: TWarUiInput;
  LInputRef: IWarUiInput;
  LSettings: IWarGameSettings;
  LCanvas: TWarUiCanvas;
  LImui: TWarImui;
  LManager: TWarSceneManager;
  LScenes: TWarSceneFactory;
  LServices: TWarSceneServices;
  LTarget: IWarMapServicesTarget;
begin
  LInput := TWarUiInput.Create;
  // the first reference counts: without it the object would be freed when a temporary reference goes
  LInputRef := LInput;
  LSettings := TWarGameSettings.Create;
  LCanvas := TWarUiCanvas.Create(AWidth, AHeight, AMetrics, AFontImages);
  LImui := TWarImui.Create(LCanvas, LInputRef, ASprites, AAudio);
  LManager := TWarSceneManager.Create(LSettings, LInput, LCanvas, LImui, AMapLauncher, AIsDemo, AWidth, AHeight);
  LServices.Host := LManager;
  LServices.Input := LInputRef;
  LServices.Imui := LImui;
  LServices.Canvas := LCanvas;
  LServices.Audio := AAudio;
  LServices.Sprites := ASprites;
  LServices.Campaigns := ACampaigns;
  LServices.Effects := TWarSettingsCheatEffects.Create(LSettings, AAudio, AIsDemo);
  LServices.Scenes := nil;
  LServices.Settings := LSettings;
  LServices.DebugRender := TWarDebugRender.Create;
  // the flag "font" is read by the text of every scene: the same object, through the small interface of the text renderer
  LCanvas.SetTextDebug(LServices.DebugRender as IWarTextDebug);
  LServices.Sessions := ASessions;
  LServices.Cinematics := ACinematics;
  LServices.IntroductionAfterLogo := AIntroductionAfterLogo;
  LServices.EndingsAfterCampaign := AEndingsAfterCampaign;
  LScenes := TWarSceneFactory.Create(LServices);
  // a maker of maps that draws with this interface needs the services too (the map is made after them)
  LServices.Scenes := LScenes;
  if Supports(AMapLauncher, IWarMapServicesTarget, LTarget) then
    LTarget.AttachServices(LServices);
  // from here the game owns them all
  Result := TWarUiGame.Create(LInput, LCanvas, LImui, LSettings, LManager, LScenes);
end;

end.
