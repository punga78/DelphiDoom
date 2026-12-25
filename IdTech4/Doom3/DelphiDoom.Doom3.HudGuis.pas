{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the guis of the hud of the player     }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.HudGuis;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf, DelphiDoom.Gui.Manager,
  DelphiDoom.D3Render.GuiModel, DelphiDoom.D3Render.GuiModelDeviceContext, DelphiDoom.D3Game.HudGui.Intf,
  DelphiDoom.D3Game.HudGuis.Intf, DelphiDoom.Doom3.GuiLog, DelphiDoom.Doom3.GuiMaterials,
  DelphiDoom.Doom3.GuiLanguage;

type
  /// <summary>
  ///   uiManager for the hud and the cursor of the player (ID3HudGuis): a manager of the guis on the file system of the
  ///   game, with the cvars at their defaults, the tables of the declarations and the dictionary of
  ///   strings/english.lang, drawing into a gui model of its own (tr.guiModel, default material _default) through the
  ///   device context of the renderer, with no window and no GL. It lives from the load of the game to its unload
  ///   (the guis keep their state from a map to the next one, as with FindGui( ..., forceNOTUnique )). The program
  ///   makes one for the hud and one for the guis of the entities, which the drawing of the summary (TD3GuiSystem)
  ///   uses. Free it after the game
  /// </summary>
  TD3HudGuis = class(TInterfacedObject, ID3HudGuis)
  strict private
    FLog: TD3GuiLog;
    FLogRef: IInterface;
    FMaterials: TD3GuiMaterials;
    FMaterialsRef: IInterface;
    FLanguage: TD3GuiLanguage;
    FLanguageRef: IInterface;
    FModel: TD3GuiModel;
    FDevice: TD3GuiModelDeviceContext;
    FDeviceRef: IInterface;
    FManager: TGuiUserInterfaceManager;
  public
    /// <summary>EArgumentNilException when the file system or the declarations are nil</summary>
    constructor Create(const AFiles: IIdLibFileSystem; const ADeclarations: IDeclFinder);
    destructor Destroy; override;
    /// <inheritdoc/>
    function FindGui(const AName: AnsiString; const ANeedUnique, AForceNotUnique: Boolean): ID3HudGui;
    /// <inheritdoc/>
    function GetLanguageString(const AText: AnsiString): AnsiString;
    /// <summary>What the guis of the hud printed</summary>
    property Log: TD3GuiLog read FLog;
    /// <summary>The guis in the manager</summary>
    property Manager: TGuiUserInterfaceManager read FManager;
    /// <summary>The distinct materials the guis asked</summary>
    property Materials: TD3GuiMaterials read FMaterials;
    /// <summary>The gui model the device context of the guis draws into</summary>
    property Model: TD3GuiModel read FModel;
    /// <summary>The device context of the guis</summary>
    property Device: TD3GuiModelDeviceContext read FDevice;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Gui.UserInterface, DelphiDoom.Gui.DeviceContext.Intf, DelphiDoom.Gui.Cvars.Intf,
  DelphiDoom.Gui.Cvars, DelphiDoom.Doom3.GuiTables, DelphiDoom.Doom3.HudGuiAdapter;

const
  // tr.defaultMaterial
  DEFAULT_MATERIAL = '_default';

{ TD3HudGuis }

constructor TD3HudGuis.Create(const AFiles: IIdLibFileSystem; const ADeclarations: IDeclFinder);
var
  LCvars: IGuiCvars;
  LSurface: IGuiDeviceContext;
begin
  inherited Create;
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create('AFiles');
  if not Assigned(ADeclarations) then
    raise EArgumentNilException.Create('ADeclarations');
  FLog := TD3GuiLog.Create;
  FLogRef := FLog;
  FMaterials := TD3GuiMaterials.Create;
  FMaterialsRef := FMaterials;
  FLanguage := TD3GuiLanguage.Create(AFiles, FLog);
  FLanguageRef := FLanguage;
  FModel := TD3GuiModel.Create(FMaterials.FindMaterial(DEFAULT_MATERIAL));
  FDevice := TD3GuiModelDeviceContext.Create(FModel);
  FDeviceRef := FDevice;
  LSurface := FDevice;
  LCvars := TGuiCvarSet.Create;
  FManager := TGuiUserInterfaceManager.Create(AFiles, FLog, LSurface, FMaterials, LCvars, nil, nil, FLanguage,
    TD3GuiTables.Create(ADeclarations));
  FManager.Init;
end;

destructor TD3HudGuis.Destroy;
begin
  // the manager frees the guis and their device context, which holds the surface over the model
  FManager.Free;
  FDeviceRef := nil;
  FModel.Free;
  FLanguageRef := nil;
  inherited Destroy;
end;

function TD3HudGuis.FindGui(const AName: AnsiString; const ANeedUnique, AForceNotUnique: Boolean): ID3HudGui;
var
  LGui: TGuiUserInterface;
begin
  LGui := FManager.FindGui(AName, True, ANeedUnique, AForceNotUnique);
  if Assigned(LGui) then
    Result := TD3HudGuiAdapter.Create(LGui, FModel, FDevice)
  else
    Result := nil;
end;

function TD3HudGuis.GetLanguageString(const AText: AnsiString): AnsiString;
begin
  Result := FLanguage.GetString(AText);
end;

end.
