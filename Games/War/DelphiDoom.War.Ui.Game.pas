{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the interface and the scenes, assembled           }
{                                                                              }
{  Port of war1 (acoto87/war1), what war_game.c (wg_initGame) puts together    }
{  for the scenes, (c) 2019 Alejandro Coto Gutierrez, zlib License (see        }
{  Games\War\LICENSE-war1.txt). This is an altered version, not the original.  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Ui.Game;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Ui.Intf, DelphiDoom.War.Ui.Input, DelphiDoom.War.Ui.Canvas, DelphiDoom.War.Ui.Imui,
  DelphiDoom.War.Ui.SceneManager, DelphiDoom.War.Ui.SceneFactory;

type
  /// <summary>
  ///   The pieces of the game of the scenes, made by TWarUiFactory and freed together: input, canvas, immediate
  ///   interface, the settings, the manager of the scenes and the maker of the scenes
  /// </summary>
  TWarUiGame = class
  strict private
    FInput: TWarUiInput;
    FInputRef: IWarUiInput;
    FCanvas: TWarUiCanvas;
    FImui: TWarImui;
    FSettings: IWarGameSettings;
    FManager: TWarSceneManager;
    FScenes: TWarSceneFactory;
  public
    /// <summary>Creates the UI game over the input, the canvas and the immediate mode UI.</summary>
    constructor Create(const AInput: TWarUiInput; const ACanvas: TWarUiCanvas; const AImui: TWarImui;
      const ASettings: IWarGameSettings; const AManager: TWarSceneManager; const AScenes: TWarSceneFactory);
    destructor Destroy; override;
    /// <summary>Input of the UI.</summary>
    property Input: TWarUiInput read FInput;
    /// <summary>Canvas of the UI.</summary>
    property Canvas: TWarUiCanvas read FCanvas;
    /// <summary>Immediate mode UI.</summary>
    property Imui: TWarImui read FImui;
    /// <summary>Game settings.</summary>
    property Settings: IWarGameSettings read FSettings;
    /// <summary>Scene manager.</summary>
    property Manager: TWarSceneManager read FManager;
    /// <summary>Scene factory.</summary>
    property Scenes: TWarSceneFactory read FScenes;
  end;

implementation

{ TWarUiGame }

constructor TWarUiGame.Create(const AInput: TWarUiInput; const ACanvas: TWarUiCanvas; const AImui: TWarImui;
  const ASettings: IWarGameSettings; const AManager: TWarSceneManager; const AScenes: TWarSceneFactory);
begin
  inherited Create;
  FInput := AInput;
  // the input is counted by reference (the interface the imui and the scenes read): this keeps it alive
  FInputRef := AInput;
  FCanvas := ACanvas;
  FImui := AImui;
  FSettings := ASettings;
  FManager := AManager;
  FScenes := AScenes;
end;

destructor TWarUiGame.Destroy;
begin
  // the factory lets go of the manager (its host, not counted), then the manager releases the scene that runs: that one
  // holds the manager and the factory
  FScenes.Detach;
  FManager.Free;
  FScenes.Free;
  FImui.Free;
  FCanvas.Free;
  FInputRef := nil;
  inherited Destroy;
end;

end.
