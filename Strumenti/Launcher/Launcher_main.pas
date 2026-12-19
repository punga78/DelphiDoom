{******************************************************************************}
{                                                                              }
{  DelphiDoom: Launcher_main                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit Launcher_main;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ComCtrls, CheckLst, ExtCtrls, Launcher_defs, Menus,
  XPMan, ImgList, DelphiDoom.Launcher.Engines;

type
  resolution_t = record
    width, height: integer;
  end;
  Presolution_t = ^resolution_t;
  resolution_tArray = array[0..$FFF] of resolution_t;
  Presolution_tArray = ^resolution_tArray;

type
  TForm1 = class(TForm)
    Panel1: TPanel;
    Image1: TImage;
    Bevel1: TBevel;
    Panel2: TPanel;
    RunDelphiDoomButton: TButton;
    Button2: TButton;
    Image2: TImage;
    HomePageButton: TButton;
    Panel3: TPanel;
    Panel4: TPanel;
    PageControl1: TPageControl;
    TabSheet4: TTabSheet;
    Label4: TLabel;
    Label5: TLabel;
    Label8: TLabel;
    PWAdsCheckListBox: TCheckListBox;
    PaksCheckListBox: TCheckListBox;
    MapsComboBox: TComboBox;
    TabSheet1: TTabSheet;
    Label1: TLabel;
    Label2: TLabel;
    ScreenResolutionComboBox: TComboBox;
    DetailLevelComboBox: TComboBox;
    FullScreenCheckBox: TCheckBox;
    InterpolationCheckBox: TCheckBox;
    ZAxisShiftCheckBox: TCheckBox;
    Emulate3dCheckBox: TCheckBox;
    AutodetectDetailButton: TButton;
    TabSheet2: TTabSheet;
    NoSoundCheckBox: TCheckBox;
    NoMusicCheckBox: TCheckBox;
    TabSheet3: TTabSheet;
    UseMouseCheckBox: TCheckBox;
    UseJoystickCheckBox: TCheckBox;
    TabSheet5: TTabSheet;
    Label6: TLabel;
    Label7: TLabel;
    PlayerNumLabel: TLabel;
    NETComputersCheckListBox: TCheckListBox;
    GameModeComboBox: TComboBox;
    PlayerNumRadioGroup: TRadioGroup;
    TabSheet6: TTabSheet;
    DevelopmentModeCheckBox: TCheckBox;
    NoMonstersCheckBox: TCheckBox;
    RespawnCheckBox: TCheckBox;
    RandomMonstersCheckBox: TCheckBox;
    FastCheckBox: TCheckBox;
    UseMMXCheckBox: TCheckBox;
    SkillComboBox: TComboBox;
    Label9: TLabel;
    NetUnavailvableLabel: TLabel;
    TabSheet7: TTabSheet;
    PlayDemoCheckBox: TCheckBox;
    PlayDemoComboBox: TComboBox;
    LoadDemoButton: TButton;
    OpenDialog1: TOpenDialog;
    SaveDialog1: TSaveDialog;
    RecordDemoEdit: TEdit;
    RecordDemoCheckBox: TCheckBox;
    SaveDemoButton: TButton;
    SpecifyZoneSizeCheckBox: TCheckBox;
    ZoneSizeTrackBar: TTrackBar;
    ZoneSizeLabel: TLabel;
    UseTransparentSpritesCheckBox: TCheckBox;
    UseLightBoostCheckBox: TCheckBox;
    SpecifyLightBoostCheckBox: TCheckBox;
    LightBoostTrackBar: TTrackBar;
    Label10: TLabel;
    AdditionalParametersEdit: TEdit;
    MainMenu1: TMainMenu;
    File1: TMenuItem;
    RunDelphiDoom1: TMenuItem;
    N1: TMenuItem;
    Exit1: TMenuItem;
    Options1: TMenuItem;
    N2: TMenuItem;
    Help1: TMenuItem;
    About1: TMenuItem;
    Contactme1: TMenuItem;
    XPManifest1: TXPManifest;
    ChaseCameraCheckBox: TCheckBox;
    OpenPWADSButton: TButton;
    OpenWADDialog: TOpenDialog;
    OpenPAKDialog: TOpenDialog;
    OpenPK3Button: TButton;
    TabSheet8: TTabSheet;
    IconsImageList: TImageList;
    PageControl2: TPageControl;
    TabSheet9: TTabSheet;
    TabSheet10: TTabSheet;
    ListView1: TListView;
    SelectGameComboBox: TComboBox;
    Label11: TLabel;
    Label3: TLabel;
    IWADsComboBox: TComboBox;
    EngineRadioGroup: TRadioGroup;
    RetrieveNetworkComputersButton: TButton;
    NoSingleDemoCheckBox: TCheckBox;
    OpenGLCheckBox: TCheckBox;
    PopupMenu1: TPopupMenu;
    ItemProperties1: TMenuItem;
    KeyboardModeRadioGroup: TRadioGroup;
    MidiRadioGroup: TRadioGroup;
    /// <summary>Closes the window</summary>
    procedure Button2Click(Sender: TObject);
    /// <summary>Prepares the window: the data folder, the games, the lists of files and the saved settings</summary>
    procedure FormCreate(Sender: TObject);
    /// <summary>Runs the game of the current page</summary>
    procedure RunDelphiDoomClick(Sender: TObject);
    /// <summary>Opens the home page of the project</summary>
    procedure HomePageButtonClick(Sender: TObject);
    /// <summary>Chooses the detail settings that suit the speed of the computer</summary>
    procedure AutodetectDetailButtonClick(Sender: TObject);
    /// <summary>Updates the network controls after the game mode changed</summary>
    procedure GameModeComboBoxChange(Sender: TObject);
    /// <summary>Updates the lists of WAD files after the IWAD changed</summary>
    procedure IWADsComboBoxChange(Sender: TObject);
    /// <summary>Updates the network controls after a computer was checked or unchecked</summary>
    procedure NETComputersCheckListBoxClickCheck(Sender: TObject);
    /// <summary>Asks for a demo file and adds it to the demos that can be played</summary>
    procedure LoadDemoButtonClick(Sender: TObject);
    /// <summary>Enables the demo controls for playing and turns off recording</summary>
    procedure PlayDemoCheckBoxClick(Sender: TObject);
    /// <summary>Enables the demo controls for recording and turns off playing</summary>
    procedure RecordDemoCheckBoxClick(Sender: TObject);
    /// <summary>Asks for the file name of the demo to record</summary>
    procedure SaveDemoButtonClick(Sender: TObject);
    /// <summary>Saves the settings and frees the lists</summary>
    procedure FormDestroy(Sender: TObject);
    /// <summary>Shows the files of the game that was chosen</summary>
    procedure EngineRadioGroupClick(Sender: TObject);
    /// <summary>Updates the controls of the zone size</summary>
    procedure SpecifyZoneSizeCheckBoxClick(Sender: TObject);
    /// <summary>Updates the controls of the zone size</summary>
    procedure ZoneSizeTrackBarChange(Sender: TObject);
    /// <summary>Updates the controls of the light boost</summary>
    procedure SpecifyLightBoostCheckBoxClick(Sender: TObject);
    /// <summary>Opens the mail of the author</summary>
    procedure Contactme1Click(Sender: TObject);
    /// <summary>Shows the about box</summary>
    procedure About1Click(Sender: TObject);
    /// <summary>Shows the options and updates the games if they were accepted</summary>
    procedure Options1Click(Sender: TObject);
    /// <summary>Sets the caption of the run command after the game engine</summary>
    procedure File1Click(Sender: TObject);
    /// <summary>Updates the lists of files after the game was chosen</summary>
    procedure SelectGameComboBoxClick(Sender: TObject);
    /// <summary>Selects the first game after the IWAD was chosen</summary>
    procedure IWADsComboBoxClick(Sender: TObject);
    /// <summary>Asks for the PWAD files and adds them to the list</summary>
    procedure OpenPWADSButtonClick(Sender: TObject);
    /// <summary>Asks for the PAK files and adds them to the list</summary>
    procedure OpenPK3ButtonClick(Sender: TObject);
    /// <summary>Closes the window</summary>
    procedure Exit1Click(Sender: TObject);
    /// <summary>Builds the command line of the selected game and runs it</summary>
    procedure ListView1DblClick(Sender: TObject);
    /// <summary>Updates the files after the selected game changed</summary>
    procedure ListView1Change(Sender: TObject; AItem: TListItem;
      AChange: TItemChange);
    /// <summary>Reads the list of computers of the network</summary>
    procedure RetrieveNetworkComputersButtonClick(Sender: TObject);
    /// <summary>Shows the properties of the selected game</summary>
    procedure ItemProperties1Click(Sender: TObject);
    /// <summary>Enables the commands of the popup menu when a game is selected</summary>
    procedure PopupMenu1Popup(Sender: TObject);
  private
    FPrivateDemos: TStringList;
    FBaseDir: string;
    FGameEngine: gameengine_t;
    FClosing: boolean;
    FResolutions: Presolution_tArray;
    FNumResolutions: integer;
    class var FDefaultsFile: string;
    { Private declarations }
    procedure Controls_To_Ini;
    procedure Ini_To_Controls;
    function GetExecutableName: string;
    procedure CheckGameEngine;
    procedure UpdateNetwork;
    procedure UpdateWads;
    procedure UpdateZoneParams;
    procedure UpdateLightBoostParams;
    procedure UpdateCurDir;
    procedure UpdateFromListView;
    procedure UpdateFiles;
    procedure UpdateGames;
    procedure InitGames;
    function GetCurrentCmd: string;
    function GetCurrentOptionsCmd: string;
    procedure PopulateIWADS;
    procedure PopulatePWADS;
    procedure PopulatePaks;
    procedure UpdateEasyStart;
    procedure QuickConfigureEasyStart(AIdx: integer);
    procedure RunCmd(const ACmd: string);
    function EngineExecutable(const AEngine: gameengine_t): string;
    function EngineImageIndex(const AEngine: gameengine_t): integer;
    function FileThere: TLauncherFileExists;
    class procedure SelectFromListBox(const ALb: TCheckListBox; const ASl: TStrings); static;
  public
    { Public declarations }
    class var
      /// <summary>The main window, created by the program</summary>
      Instance: TForm1;
  end;

implementation

{$R *.dfm}

uses
  WinSock, Launcher_utils, Launcher_wads, Launcher_about, Launcher_options,
  Launcher_gameproperties, DelphiDoom.Platform.DataFolder.Factory;

const
  // the picture of an engine in IconsImageList is its number; the sixth and last picture is the
  // unknown engine. Radix has no picture of its own: its number gives the fifth of the list,
  // a question mark as the sixth
  UNKNOWNENGINEIMAGE = 5;

procedure TForm1.Button2Click(Sender: TObject);
begin
  Close;
end;

//==============================================================================
//
// TForm1.EngineExecutable
// The program of an engine, with its folder when it is found: the games are
// built beside the Launcher (bin\<Platform>\<Configuration>\<Game>), not in the
// folder of their data. An engine without an OpenGL program gives its software
// one. '' for no engine
//
//==============================================================================
function TForm1.EngineExecutable(const AEngine: gameengine_t): string;
var
  LDatafolder: string;
begin
  if AEngine < NUMGAMEENGINES then
    LDatafolder := FBaseDir + TLauncherDefaultsRoutines.gamepaths[Ord(AEngine)]
  else
    LDatafolder := '';
  result := TLauncherEngines.Quoted(
    TLauncherEngines.ExecutablePath(Ord(AEngine), OpenGLCheckBox.Checked, ExtractFilePath(ParamStr(0)), LDatafolder,
      FileThere()));
end;

function TForm1.FileThere: TLauncherFileExists;
begin
  result :=
    function(const AFileName: string): Boolean
    begin
      Result := FileExists(AFileName);
    end;
end;

function TForm1.EngineImageIndex(const AEngine: gameengine_t): integer;
begin
  if AEngine < NUMGAMEENGINES then
    result := Ord(AEngine)
  else
    result := UNKNOWNENGINEIMAGE;
end;

procedure TForm1.PopulateIWADS;
var
  LSr: TSearchRec;
begin
  IWADsComboBox.Items.Clear;
  IWADsComboBox.Items.Add('(default)');
  if not TLauncherEngines.MainDataIsWad(Ord(FGameEngine)) then
  begin
    // RADIX.DAT is not a WAD: the main data files of the engine, by name
    if FindFirst(TLauncherEngines.MainDataMask(Ord(FGameEngine)), faAnyFile, LSr) = 0 then
    begin
      repeat
        if TLauncherEngines.EngineOfDataFile(LSr.Name) = Ord(FGameEngine) then
          IWADsComboBox.Items.Add(LSr.Name);
      until FindNext(LSr) <> 0;
      FindClose(LSr);
    end;
  end
  else
  if FindFirst('*.wad', faAnyFile, LSr) = 0 then
  begin
    repeat
      if TLauncherWadRoutines.IsIWAD(LSr.Name) then
        if (FGameEngine = ge_strife) and (UpperCase(LSr.Name) = 'VOICES.WAD') then
        else
          IWADsComboBox.Items.Add(LSr.Name);
    until FindNext(LSr) <> 0;
  end;
  IWADsComboBox.ItemIndex := 0;
end;

procedure TForm1.PopulatePWADS;
var
  LSr: TSearchRec;
  LI: integer;
begin
  PWAdsCheckListBox.Items.Clear;
  if FindFirst('*.wad', faAnyFile, LSr) = 0 then
  begin
    repeat
      if TLauncherWadRoutines.IsPWAD(LSr.Name) then
        PWAdsCheckListBox.Items.Add(LSr.Name);
    until FindNext(LSr) <> 0;
  end;
  for LI := 0 to PWAdsCheckListBox.Items.Count - 1 do
    PWAdsCheckListBox.Checked[LI] := false;
end;

procedure TForm1.PopulatePaks;
var
  LSr: TSearchRec;
  LI: integer;

  procedure AddPak(const AMask: string);
  begin
    if FindFirst(AMask, faAnyFile, LSr) = 0 then
    begin
      repeat
        if TLauncherWadRoutines.IsPak(LSr.Name) then
          PaksCheckListBox.Items.Add(LSr.Name);
      until FindNext(LSr) <> 0;
    end;
  end;

begin
  TForm1.Instance.PaksCheckListBox.Items.Clear;
  AddPak('*.pak');
  AddPak('*.pk3');
  AddPak('*.pk4');
  AddPak('*.zip');
  AddPak('*.wad');
  for LI := 0 to PaksCheckListBox.Items.Count - 1 do
    PaksCheckListBox.Checked[LI] := false;
end;

procedure TForm1.UpdateCurDir;
var
  LDir: string;
begin
  CheckGameEngine;
  if FGameEngine < NUMGAMEENGINES then
  begin
    LDir := TLauncherDefaultsRoutines.gamepaths[Ord(FGameEngine)];
    {$I-}
    ChDir(FBaseDir);
    ChDir(LDir);
    {$I+}
  end;
end;

procedure TForm1.UpdateFiles;
begin
  UpdateCurDir;
  PopulateIWADs;
  PopulatePWADS;
  PopulatePaks;
end;

procedure TForm1.UpdateGames;
var
  LIdx: integer;
begin
  LIdx := SelectGameComboBox.ItemIndex - 1;
  if LIdx >= 0 then
  begin
    EngineRadioGroup.ItemIndex := Ord(TLauncherDefaultsRoutines.gameinfo[LIdx].gameengine);
    IWADsComboBox.ItemIndex := 0;
  end;
end;

procedure TForm1.InitGames;
var
  LI: integer;
begin
  SelectGameComboBox.Items.Clear;
  SelectGameComboBox.Items.Add('(select main wad below)');
  for LI := 0 to Ord(gt_strifeteaser) do
    SelectGameComboBox.Items.Add(TLauncherDefaultsRoutines.gameinfo[LI].description);
  SelectGameComboBox.ItemIndex := 0;
end;

procedure TForm1.FormCreate(Sender: TObject);
var
  LDm: TDevMode;
  LI: integer;
  LS: string;
begin
  scaled := false;
  FClosing := false;
  FPrivateDemos := TStringList.Create;
  FResolutions := nil;
  FNumResolutions := 0;

  // the Launcher is built in bin\Platform\Configuration; its ini file and the games' data stay in bin
  FBaseDir := TDataFolderFactory.CreateLocator.Locate(ExtractFilePath(ParamStr(0)), '');
  if FBaseDir = '' then
    FBaseDir := '.\'
  else if FBaseDir[length(FBaseDir)] <> '\' then
    FBaseDir := FBaseDir + '\';

  FDefaultsFile := FBaseDir + 'Launcher.ini';
  TLauncherDefaultsRoutines.M_LoadDefaults(FDefaultsFile);
  UpdateEasyStart;

  ScreenResolutionCombobox.Items.Clear;
  LI := 0;
  while EnumDisplaySettings(nil, LI, LDm) do
  begin
    if {(dm.dmPelsWidth >= 640) and }(LDm.dmBitsPerPel = 32) then
    begin
      LS := Format('%dx%d', [LDm.dmPelsWidth, LDm.dmPelsHeight]);
      if ScreenResolutionCombobox.Items.IndexOf(LS) = -1 then
      begin
        ScreenResolutionCombobox.Items.Add(LS);
        inc(FNumResolutions);
        ReallocMem(FResolutions, FNumResolutions * SizeOf(resolution_t));
        FResolutions[FNumResolutions - 1].width := LDm.dmPelsWidth;
        FResolutions[FNumResolutions - 1].height := LDm.dmPelsHeight;
      end;
    end;
    Inc(LI);
  end;
  if ScreenResolutionCombobox.Items.Count = 0 then // JVAL -> uneeded :)
    ScreenResolutionCombobox.Items.Add('640x480');
  if FNumResolutions = 0 then
  begin
    FNumResolutions := 1;
    ReallocMem(FResolutions, FNumResolutions * SizeOf(resolution_t));
    FResolutions[FNumResolutions - 1].width := 640;
    FResolutions[FNumResolutions - 1].height := 480;
  end;
  ScreenResolutionCombobox.ItemIndex := ScreenResolutionCombobox.Items.Count - 1;

  Ini_To_Controls;

  GameModeComboBox.ItemIndex := 0;
  PageControl2.ActivepageIndex := 0;
  PageControl1.ActivepageIndex := 0;
  UpdateFiles;
  UpdateNetwork;
  UpdateWads;
  InitGames;
  UpdateZoneParams;
  UpdateLightBoostParams;
  PlayDemoComboBox.Enabled := false;
  RecordDemoEdit.Enabled := false;
  LoadDemoButton.Enabled := false;
  SaveDemoButton.Enabled := false;
end;

procedure TForm1.Controls_To_Ini;
begin
  TLauncherDefaultsRoutines.opt_ScreenResolution := ScreenResolutionComboBox.Text;
  TLauncherDefaultsRoutines.opt_DetailLevel := DetailLevelComboBox.ItemIndex;
  TLauncherDefaultsRoutines.opt_Skill := SkillComboBox.ItemIndex;
  TLauncherDefaultsRoutines.opt_DevelopmentMode := Ord(DevelopmentModeCheckBox.State);
  TLauncherDefaultsRoutines.opt_NoMonsters := Ord(NoMonstersCheckBox.State);
  TLauncherDefaultsRoutines.opt_Respawn := Ord(RespawnCheckBox.State);
  TLauncherDefaultsRoutines.opt_UseMMX := Ord(UseMMXCheckBox.State);
  TLauncherDefaultsRoutines.opt_RandomMonsters := Ord(RandomMonstersCheckBox.State);
  TLauncherDefaultsRoutines.opt_Fast := Ord(FastCheckBox.State);
  TLauncherDefaultsRoutines.opt_SpecifyZoneSize := SpecifyZoneSizeCheckBox.Checked;
  TLauncherDefaultsRoutines.opt_ZoneSize := ZoneSizeTrackBar.Position;
  TLauncherDefaultsRoutines.opt_FullScreen := Ord(FullScreenCheckBox.State);
  TLauncherDefaultsRoutines.opt_Interpolation := Ord(InterpolationCheckBox.State);
  TLauncherDefaultsRoutines.opt_ZAxisShift := Ord(ZAxisShiftCheckBox.State);
  TLauncherDefaultsRoutines.opt_Emulate3d := Ord(Emulate3dCheckBox.State);
  TLauncherDefaultsRoutines.opt_UseTransparentSprites := Ord(UseTransparentSpritesCheckBox.State);
  TLauncherDefaultsRoutines.opt_ChaseCamera := Ord(ChaseCameraCheckBox.State);
  TLauncherDefaultsRoutines.opt_UseLightBoost := Ord(UseLightBoostCheckBox.State);
  TLauncherDefaultsRoutines.opt_SpecifyLightBoost := SpecifyLightBoostCheckBox.Checked;
  TLauncherDefaultsRoutines.opt_LightBoost := LightBoostTrackBar.Position;
  TLauncherDefaultsRoutines.opt_NoSound := Ord(NoSoundCheckBox.State);
  TLauncherDefaultsRoutines.opt_NoMusic := Ord(NoMusicCheckBox.State);
  TLauncherDefaultsRoutines.opt_UseMouse := Ord(UseMouseCheckBox.State);
  TLauncherDefaultsRoutines.opt_UseJoystick := Ord(UseJoystickCheckBox.State);
end;

procedure TForm1.Ini_To_Controls;
begin
  ScreenResolutionComboBox.Text := TLauncherDefaultsRoutines.opt_ScreenResolution;
  DetailLevelComboBox.ItemIndex := TLauncherDefaultsRoutines.opt_DetailLevel;
  SkillComboBox.ItemIndex := TLauncherDefaultsRoutines.opt_Skill;
  DevelopmentModeCheckBox.State := TCheckBoxState(TLauncherDefaultsRoutines.opt_DevelopmentMode);
  NoMonstersCheckBox.State := TCheckBoxState(TLauncherDefaultsRoutines.opt_NoMonsters);
  RespawnCheckBox.State := TCheckBoxState(TLauncherDefaultsRoutines.opt_Respawn);
  UseMMXCheckBox.State := TCheckBoxState(TLauncherDefaultsRoutines.opt_UseMMX);
  RandomMonstersCheckBox.State := TCheckBoxState(TLauncherDefaultsRoutines.opt_RandomMonsters);
  FastCheckBox.State := TCheckBoxState(TLauncherDefaultsRoutines.opt_Fast);
  SpecifyZoneSizeCheckBox.Checked := TLauncherDefaultsRoutines.opt_SpecifyZoneSize;
  ZoneSizeTrackBar.Position := TLauncherDefaultsRoutines.opt_ZoneSize;
  FullScreenCheckBox.State := TCheckBoxState(TLauncherDefaultsRoutines.opt_FullScreen);
  InterpolationCheckBox.State := TCheckBoxState(TLauncherDefaultsRoutines.opt_Interpolation);
  ZAxisShiftCheckBox.State := TCheckBoxState(TLauncherDefaultsRoutines.opt_ZAxisShift);
  Emulate3dCheckBox.State := TCheckBoxState(TLauncherDefaultsRoutines.opt_Emulate3d);
  UseTransparentSpritesCheckBox.State := TCheckBoxState(TLauncherDefaultsRoutines.opt_UseTransparentSprites);
  ChaseCameraCheckBox.State := TCheckBoxState(TLauncherDefaultsRoutines.opt_ChaseCamera);
  UseLightBoostCheckBox.State := TCheckBoxState(TLauncherDefaultsRoutines.opt_UseLightBoost);
  SpecifyLightBoostCheckBox.Checked := TLauncherDefaultsRoutines.opt_SpecifyLightBoost;
  LightBoostTrackBar.Position := TLauncherDefaultsRoutines.opt_LightBoost;
  NoSoundCheckBox.State := TCheckBoxState(TLauncherDefaultsRoutines.opt_NoSound);
  NoMusicCheckBox.State := TCheckBoxState(TLauncherDefaultsRoutines.opt_NoMusic);
  UseMouseCheckBox.State := TCheckBoxState(TLauncherDefaultsRoutines.opt_UseMouse);
  UseJoystickCheckBox.State := TCheckBoxState(TLauncherDefaultsRoutines.opt_UseJoystick);
end;

function TForm1.GetExecutableName: string;
var
  LMainwad: string;
begin
  if EngineRadioGroup.ItemIndex >= 0 then
  begin
    result := LowerCase(EngineRadioGroup.Items[EngineRadioGroup.ItemIndex]);
    exit;
  end;

  if IWADsComboBox.ItemIndex > 0 then
  begin
    LMainwad := UpperCase(Trim(IWADsComboBox.Items[IWADsComboBox.ItemIndex]));
    if TLauncherEngines.EngineOfDataFile(LMainwad) = TLauncherEngines.RADIX then
    begin
      result := 'radix';
      exit;
    end
    else if (Pos('HERETIC.WAD', LMainwad) > 0) or
       (Pos('HERETIC1.WAD', LMainwad) > 0) then
    begin
      result := 'heretic';
      exit;
    end
    else if (Pos('HEXEN.WAD', LMainwad) > 0) or
            (Pos('HEXEN1.WAD', LMainwad) > 0) then
    begin
      result := 'hexen';
      exit;
    end
    else if (Pos('STRIFE0.WAD', LMainwad) > 0) or
            (Pos('STRIFE1.WAD', LMainwad) > 0) then
    begin
      result := 'strife';
      exit;
    end;
  end;
  // the first engine, in their order, that has one of its main data files here; Doom when none has
  result := LowerCase(TLauncherEngines.Name(TLauncherEngines.DefaultEngine(FileThere())));
end;

procedure TForm1.CheckGameEngine;
var
  LEngine: integer;
begin
  // the names of the radio group are the ones of TLauncherEngines, in the order of gameengine_t
  LEngine := TLauncherEngines.IndexOfName(GetExecutableName);
  if LEngine = TLauncherEngines.NONE then
    FGameEngine := ge_unknown
  else
    FGameEngine := gameengine_t(LEngine);
end;

function TForm1.GetCurrentCmd: string;
var
  LCmd: string;
  LExecutable: string;

  procedure AddCmd(const AText: string);
  begin
    if Pos(' ', AText) = 0 then
      LCmd := LCmd + ' ' + AText
    else
      LCmd := LCmd + ' "' + AText + '"';
  end;

begin
  CheckGameEngine;
  LExecutable := EngineExecutable(FGameEngine);
  LCmd := LExecutable;

  if SelectGameComboBox.ItemIndex > 0 then
  begin
    if TLauncherDefaultsRoutines.gameinfo[SelectGameComboBox.ItemIndex - 1].mainwad <> '' then
    begin
      AddCmd('-mainwad');
      AddCmd(TLauncherDefaultsRoutines.gameinfo[SelectGameComboBox.ItemIndex - 1].mainwad);
    end;
    if TLauncherDefaultsRoutines.gameinfo[SelectGameComboBox.ItemIndex - 1].pwad <> '' then
    begin
      AddCmd('-file1');
      AddCmd(TLauncherDefaultsRoutines.gameinfo[SelectGameComboBox.ItemIndex - 1].pwad);
    end;
    if TLauncherDefaultsRoutines.gameinfo[SelectGameComboBox.ItemIndex - 1].extracmdline <> '' then
      LCmd := LCmd + ' ' + TLauncherDefaultsRoutines.gameinfo[SelectGameComboBox.ItemIndex - 1].extracmdline;
  end
  else
  begin
  // Game
    if IWADsComboBox.ItemIndex > 0 then
    begin
      AddCmd('-mainwad');
      AddCmd(IWADsComboBox.Items[IWADsComboBox.ItemIndex]);
    end;

  end;

  result := LCmd + ' ' + GetCurrentOptionsCmd;
end;

function TForm1.GetCurrentOptionsCmd: string;
var
  LCmd: string;
  LCheck: boolean;
  LI: integer;
  LSwidth, LSheight: integer;
  LEp, LMap: integer;

  procedure AddCmd(const AText: string);
  begin
    if Pos(' ', AText) = 0 then
      LCmd := LCmd + ' ' + AText
    else
      LCmd := LCmd + ' "' + AText + '"';
  end;

begin
  LCheck := false;
  for LI := 0 to PWAdsCheckListBox.Count - 1 do
    if PWAdsCheckListBox.Checked[LI] then
    begin
      LCheck := true;
      break;
    end;

  LCmd := '';
  if LCheck then
  begin
    AddCmd('-lfile');
    for LI := 0 to PWAdsCheckListBox.Count - 1 do
      if PWAdsCheckListBox.Checked[LI] then
        AddCmd(PWAdsCheckListBox.Items.Strings[LI]);
  end;

  LCheck := false;
  for LI := 0 to PaksCheckListBox.Count - 1 do
    if PaksCheckListBox.Checked[LI] then
    begin
      LCheck := true;
      break;
    end;

  if LCheck then
  begin
    AddCmd('-lpakfile');
    for LI := 0 to PaksCheckListBox.Count - 1 do
      if PaksCheckListBox.Checked[LI] then
        AddCmd(PaksCheckListBox.Items.Strings[LI]);
  end;

  if MapsComboBox.ItemIndex >= 0 then
    if TLauncherWadRoutines.GetMapNameInfo(MapsComboBox.Items[MapsComboBox.ItemIndex], LEp, LMap) then
    begin
      AddCmd('-warp');
      if LEp <> 0 then
        AddCmd(IntToStr(LEp));
      AddCmd(IntToStr(LMap));
    end;

// Display
  if TLauncherSystemRoutines.Get2Ints(ScreenResolutionComboBox.Text, LSwidth, LSheight) then
  begin
    AddCmd('-screenwidth');
    AddCmd(IntToStr(LSwidth));
    AddCmd('-screenheight');
    AddCmd(IntToStr(LSheight));
  end;

  if DetailLevelComboBox.ItemIndex > 0 then
  begin
    if DetailLevelComboBox.ItemIndex = 1 then
      AddCmd('-lowestres')
    else if DetailLevelComboBox.ItemIndex = 2 then
      AddCmd('-lowres')
    else if DetailLevelComboBox.ItemIndex = 3 then
      AddCmd('-mediumres')
    else if DetailLevelComboBox.ItemIndex = 4 then
      AddCmd('-normalres')
    else if DetailLevelComboBox.ItemIndex = 5 then
      AddCmd('-hires')
    else if DetailLevelComboBox.ItemIndex = 6 then
      AddCmd('-ultrares')
  end;

  if SkillComboBox.ItemIndex > 0 then
  begin
    AddCmd('-skill');
    AddCmd(IntToStr(SkillComboBox.ItemIndex));
  end;

  if DevelopmentModeCheckBox.State = cbChecked then
    AddCmd('-devparm');

  if NoMonstersCheckBox.State = cbChecked then
    AddCmd('-nomonsters');

  if RespawnCheckBox.State = cbChecked then
    AddCmd('-respawn');

  if UseMMXCheckBox.State = cbChecked then
    AddCmd('-mmx')
  else if UseMMXCheckBox.State = cbUnChecked then
    AddCmd('-nommx');

  if RandomMonstersCheckBox.State = cbChecked then
    AddCmd('-spawnrandommonsters')
  else if RandomMonstersCheckBox.State = cbUnChecked then
    AddCmd('-nospawnrandommonsters');

  if FastCheckBox.State = cbChecked then
    AddCmd('-fast');

  if SpecifyZoneSizeCheckBox.Checked then
  begin
    AddCmd('-zone');
    AddCmd(IntToStr(ZoneSizeTrackBar.Position));
  end;

  if FullScreenCheckBox.State = cbChecked then
    AddCmd('-fullscreen')
  else if FullScreenCheckBox.State = cbUnchecked then
    AddCmd('-nofullscreen');

  if InterpolationCheckBox.State = cbChecked then
    AddCmd('-interpolate')
  else if InterpolationCheckBox.State = cbUnchecked then
    AddCmd('-nointerpolate');

  if ZAxisShiftCheckBox.State = cbChecked then
    AddCmd('-zaxisshift')
  else if ZAxisShiftCheckBox.State = cbUnchecked then
    AddCmd('-nozaxisshift');

  if Emulate3dCheckBox.State = cbChecked then
    AddCmd('-fake3d')
  else if Emulate3dCheckBox.State = cbUnchecked then
    AddCmd('-nofake3d');

  if UseTransparentSpritesCheckBox.State = cbChecked then
    AddCmd('-usetransparentsprites')
  else if UseTransparentSpritesCheckBox.State = cbUnchecked then
    AddCmd('-dontusetransparentsprites');

  if ChaseCameraCheckBox.State = cbChecked then
    AddCmd('-chasecamera')
  else if ChaseCameraCheckBox.State = cbUnchecked then
    AddCmd('-nochasecamera');

  if UseLightBoostCheckBox.State = cbChecked then
    AddCmd('-uselightboost')
  else if UseLightBoostCheckBox.State = cbUnchecked then
    AddCmd('-dontuselightboost');

  if SpecifyLightBoostCheckBox.Checked then
  begin
    AddCmd('-lightboostfactor');
    AddCmd(IntToStr(LightBoostTrackBar.Position));
  end;

// Sound
  if MidiRadioGroup.ItemIndex = 1 then
    AddCmd('-uselegacymidiplayer')
  else if MidiRadioGroup.ItemIndex = 2 then
    AddCmd('-nouselegacymidiplayer')
  else if MidiRadioGroup.ItemIndex = 3 then
    AddCmd('-internalmidiplayer');

  if NoSoundCheckBox.State = cbChecked then
    AddCmd('-nosound');

  if NoMusicCheckBox.State = cbChecked then
    AddCmd('-nomusic');

// Controls
  if UseMouseCheckBox.State = cbChecked then
    AddCmd('-mouse')
  else if UseMouseCheckBox.State = cbUnchecked then
    AddCmd('-nomouse');

  if UseJoystickCheckBox.State = cbChecked then
    AddCmd('-joystick')
  else if UseJoystickCheckBox.State = cbUnchecked then
    AddCmd('-nojoystick');

  if GameModeComboBox.ItemIndex > 0 then
  begin
    if GameModeComboBox.ItemIndex = 1 then
      AddCmd('-deathmatch');
    AddCmd('-net');
    AddCmd(IntToStr(PlayerNumRadioGroup.ItemIndex + 1));
    for LI := 0 to NETComputersCheckListBox.Items.Count - 1 do
      if NETComputersCheckListBox.Selected[LI] then
        AddCmd(TLauncherSystemRoutines.I_GetComputerName(NETComputersCheckListBox.Items.Strings[LI]));
  end;

  if PlayDemoCheckBox.Checked then
  begin
    if PlayDemoComboBox.Text <> '' then
    begin
      AddCmd('-playdemo');
      AddCmd(PlayDemoComboBox.Text);
    end;
  end
  else if RecordDemoCheckBox.Checked then
  begin
    if RecordDemoEdit.Text <> '' then
    begin
      AddCmd('-record');
      AddCmd(RecordDemoEdit.Text);
    end;
  end;

  if NoSingleDemoCheckBox.Checked then
    AddCmd('-nosingledemo');

  if KeyboardModeRadioGroup.ItemIndex > 0 then
  begin
    AddCmd('-keyboardmode');
    AddCmd(IntToStr(KeyboardModeRadioGroup.ItemIndex - 1));
  end;

  result := LCmd;
  if Trim(AdditionalParametersEdit.Text) <> '' then
    result := result + ' ' + Trim(AdditionalParametersEdit.Text);
end;

procedure TForm1.RunDelphiDoomClick(Sender: TObject);
var
  LCmd: string;
begin
  if PageControl2.ActivePageIndex = 0 then
  begin
    ListView1DblClick(Sender);
  end
  else
  begin
    LCmd := GetCurrentCmd;
    RunCmd(LCmd);
  end;
end;

procedure TForm1.RunCmd(const ACmd: string);
var
  LT: TextFile;
  LWeret: integer;
  LErrmsg: string;
begin
  if not TLauncherSystemRoutines.I_IsCDROMDrive then
  begin
  {$I-}
    AssignFile(LT, 'Launcher.last.cmd');
    rewrite(LT);
    writeln(LT, ACmd);
    CloseFile(LT);
  {$I+}
  end;

  LWeret := WinExec(PAnsiChar(AnsiString(ACmd)), SW_SHOWNORMAL);
  if LWeret > 31 then
//    Close
  else
  begin
    if LWeret = 0 then
      LErrmsg := 'The system is out of memory or resources.'
    else if LWeret = ERROR_BAD_FORMAT then
      LErrmsg := 'The ' + TLauncherSystemRoutines.firstword(ACmd) + ' file is invalid (non-Win32 .EXE or error in .EXE image).'
    else if LWeret = ERROR_FILE_NOT_FOUND then
      LErrmsg := 'The ' + TLauncherSystemRoutines.firstword(ACmd) + ' file was not found.'
    else if LWeret = ERROR_PATH_NOT_FOUND then
      LErrmsg := 'Path not found.'
    else
      LErrmsg := 'Can not run ' + TLauncherSystemRoutines.firstword(ACmd) + '.';

    ShowMessage(LErrmsg);
  end;
end;

procedure TForm1.HomePageButtonClick(Sender: TObject);
begin
  TLauncherSystemRoutines.I_GoToWebPage('http://sourceforge.net/projects/delphidoom/');
end;

procedure TForm1.AutodetectDetailButtonClick(Sender: TObject);
var
  LCpuspeed: double;
  LCpusfactor: double;
  LW, LH: integer;
  LMindiff, LDiff: integer;
  LBest: integer;
  LI: integer;
begin
  Screen.Cursor := crHourglass;
  try
    TLauncherSystemRoutines.GetCPUSpeed(100);
    LCpuspeed := TLauncherSystemRoutines.GetCPUSpeed(500);
  finally
    Screen.Cursor := crDefault;
  end;

  LCpusfactor := sqrt(TLauncherSystemRoutines.I_GetNumCPUs);
  if LCpusfactor > 8.0 then
    LCpusfactor := 8.0;

  LCpuspeed := LCpuspeed * LCpusfactor;

  if LCpuspeed < 81 then
  begin
    LW := 320;
    LH := 200;
    DetailLevelComboBox.ItemIndex := 3;
  end
  else if LCpuspeed < 201 then
  begin
    LW := 400;
    LH := 300;
    DetailLevelComboBox.ItemIndex := 3;
  end
  else if LCpuspeed < 601 then
  begin
    LW := 640;
    LH := 400;
    DetailLevelComboBox.ItemIndex := 3;
  end
  else if LCpuspeed < 801 then
  begin
    LW := 640;
    LH := 480;
    DetailLevelComboBox.ItemIndex := 3;
  end
  else if LCpuspeed < 1001 then
  begin
    LW := 640;
    LH := 480;
    DetailLevelComboBox.ItemIndex := 4;
  end
  else if LCpuspeed < 1501 then
  begin
    LW := 800;
    LH := 600;
    DetailLevelComboBox.ItemIndex := 4;
  end
  else if LCpuspeed < 2200 then
  begin
    LW := 1280;
    LH := 800;
    DetailLevelComboBox.ItemIndex := 4;
  end
  else if LCpuspeed < 3000 then
  begin
    LW := 1366;
    LH := 768;
    DetailLevelComboBox.ItemIndex := 4;
  end
  else if LCpuspeed < 4000 then
  begin
    LW := 1600;
    LH := 900;
    DetailLevelComboBox.ItemIndex := 4;
  end
  else if LCpuspeed < 5000 then
  begin
    LW := 1920;
    LH := 1080;
    DetailLevelComboBox.ItemIndex := 4;
  end
  else if LCpuspeed < 6000 then
  begin
    LW := 2560;
    LH := 1080;
    DetailLevelComboBox.ItemIndex := 4;
  end
  else if LCpuspeed < 8000 then
  begin
    LW := 2560;
    LH := 1440;
    DetailLevelComboBox.ItemIndex := 4;
  end
  else
  begin
    LW := 3840;
    LH := 2160;
    DetailLevelComboBox.ItemIndex := 4;
  end;

{  if w > I_ScreenWidth then
    w := TLauncherSystemRoutines.I_ScreenWidth;
  if h > TLauncherSystemRoutines.I_ScreenHeight then
    h := TLauncherSystemRoutines.I_ScreenHeight;}

  LBest := -1;
  LMindiff := MAXINT;

  for LI := 0 to FNumResolutions - 1 do
  begin
    LDiff := abs(FResolutions[LI].width * FResolutions[LI].height - LW * LH);
    if LDiff < LMindiff then
    begin
      LBest := LI;
      LMindiff := LDiff;
      if LW = FResolutions[LI].width then
        if LH = FResolutions[LI].height then
          break;
    end;
  end;

  if LBest >= 0 then
    ScreenResolutionComboBox.Text := IntToStr(FResolutions[LBest].width) + 'x' + IntToStr(FResolutions[LBest].height)
  else
    ScreenResolutionComboBox.Text := IntToStr(LW) + 'x' + IntToStr(LH);

end;

procedure TForm1.UpdateNetwork;
var
  LI: integer;
  LPl: integer;
  LMaxpl: integer;
  LOldidx: integer;
begin
  if not TLauncherSystemRoutines.I_WinsockEnabled then
  begin
    GameModeComboBox.Enabled := false;
    NETComputersCheckListBox.Enabled := false;
    PlayerNumLabel.Caption := '(Number of players: 1)';
    PlayerNumRadioGroup.Items.Clear;
    PlayerNumRadioGroup.Items.Add('Player Number 1');
    PlayerNumRadioGroup.ItemIndex := 0;
    PlayerNumRadioGroup.Enabled := false;
    NetUnavailvableLabel.Caption := '(Network Unavailable)';
  end
  else
  begin
    NetUnavailvableLabel.Caption := '';

    if GameModeComboBox.ItemIndex = 0 then
    begin
      NETComputersCheckListBox.Enabled := false;
      PlayerNumLabel.Caption := '(Number of players: 1)';
      PlayerNumRadioGroup.Items.Clear;
      PlayerNumRadioGroup.Items.Add('Player Number 1');
      PlayerNumRadioGroup.ItemIndex := 0;
    end
    else
    begin
      CheckGameEngine;
      LMaxpl := TLauncherEngines.MaxPlayers(Ord(FGameEngine));
      NETComputersCheckListBox.Enabled := true;
      LPl := 1;
      for LI := 0 to NETComputersCheckListBox.Count - 1 do
        if NETComputersCheckListBox.Checked[LI] then
        begin
          if LPl < LMaxpl then
            inc(LPl)
          else
            NETComputersCheckListBox.Checked[LI] := false;
        end;
      PlayerNumLabel.Caption := '(Number of players: ' + IntToStr(LPl) + ')';

      LOldidx := PlayerNumRadioGroup.ItemIndex;
      PlayerNumRadioGroup.Items.Clear;
      for LI := 1 to LPl do
        PlayerNumRadioGroup.Items.Add('Player Number ' + IntToStr(LI));
      if LOldidx < PlayerNumRadioGroup.Items.Count then
        PlayerNumRadioGroup.ItemIndex := LOldidx
      else
        PlayerNumRadioGroup.ItemIndex := 0;
    end;
  end;

  PlayerNumRadioGroup.Height := PlayerNumRadioGroup.Items.Count * 21 + 20;
end;

procedure TForm1.UpdateWads;
var
  LWadname: string;
  LMapname: string;
  LS: TStringList;
  LDem: string;
  LIdx: integer;
begin
  if FClosing then
    exit;
  LIdx := -1;
  if PageControl2.ActivePageIndex = 0 then
    if Assigned(ListView1.Selected) then
      LIdx := ListView1.Selected.Index;

  if LIdx <> -1 then
  begin
    LWadname := TLauncherDefaultsRoutines.gameinfo[LIdx].mainwad;
  end
  else
  if SelectGameComboBox.ItemIndex <> 0 then
  begin
    LWadname := TLauncherDefaultsRoutines.gameinfo[SelectGameComboBox.ItemIndex - 1].mainwad;
  end
  else if IWADsComboBox.ItemIndex = 0 then
  begin
    CheckGameEngine;
    // the main data file of the engine; for Doom (and for no engine) the one of the first engine that has any
    if (FGameEngine = ge_doom) or (FGameEngine >= NUMGAMEENGINES) then
      LWadname := TLauncherEngines.DefaultDataFile(TLauncherEngines.DefaultEngine(FileThere()), FileThere())
    else
      LWadname := TLauncherEngines.DefaultDataFile(Ord(FGameEngine), FileThere());
    if LWadname = '' then
      exit; // NO WADS found
  end
  else
    LWadname := IWADsComboBox.Items[IWADsComboBox.itemindex];

  if TLauncherEngines.EngineOfDataFile(LWadname) = TLauncherEngines.RADIX then
  begin
    // RADIX.DAT is not a WAD: the names of its maps are known and it has no demos
    MapsComboBox.Items.Clear;
    MapsComboBox.Items.Add('(default)');
    for LMapname in TLauncherEngines.BuiltInMapNames(TLauncherEngines.RADIX) do
      MapsComboBox.Items.Add(LMapname);
    MapsComboBox.ItemIndex := 0;
    PlayDemoComboBox.Items.Clear;
    PlayDemoComboBox.Items.AddStrings(FPrivateDemos);
    exit;
  end;

  Screen.Cursor := crHourglass;

  LS := TStringList.Create;
  try
    TLauncherWadRoutines.GetWadMapNames(LWadname, LS);
    MapsComboBox.Items.Clear;
    MapsComboBox.Items.Add('(default)');
    MapsComboBox.Items.AddStrings(LS);
    MapsComboBox.ItemIndex := 0;

    LS.Clear;
    if PlayDemoComboBox.ItemIndex > -1 then
      LDem := PlayDemoComboBox.Items.Strings[PlayDemoComboBox.ItemIndex]
    else
      LDem := '';
    TLauncherWadRoutines.GetWadDemoNames(LWadname, LS);
    PlayDemoComboBox.Items.Clear;
    PlayDemoComboBox.Items.AddStrings(LS);
    PlayDemoComboBox.Items.AddStrings(FPrivateDemos);
    PlayDemoComboBox.ItemIndex := 0;
    if LDem <> '' then
    begin
      LIdx := PlayDemoComboBox.Items.IndexOf(LDem);
      if LIdx > -1 then
        PlayDemoComboBox.ItemIndex := LIdx;
    end;
  finally
    LS.Free;
  end;

  Screen.Cursor := crDefault;

end;

procedure TForm1.GameModeComboBoxChange(Sender: TObject);
begin
  UpdateNetwork;
end;

procedure TForm1.IWADsComboBoxChange(Sender: TObject);
begin
  UpdateWads;
end;

procedure TForm1.NETComputersCheckListBoxClickCheck(Sender: TObject);
begin
  UpdateNetwork;
end;

procedure TForm1.LoadDemoButtonClick(Sender: TObject);
var
  LDem: string;
  LIdx: integer;
begin
  if OpenDialog1.Execute then
  begin
    LDem := OpenDialog1.FileName;
    if PlayDemoComboBox.Items.IndexOf(LDem) = -1 then
    begin
      PlayDemoComboBox.Items.Add(LDem);
      FPrivateDemos.Add(LDem);
    end;
    LIdx := PlayDemoComboBox.Items.IndexOf(LDem);
    if LIdx > -1 then
      PlayDemoComboBox.ItemIndex := LIdx;
  end;
end;

procedure TForm1.PlayDemoCheckBoxClick(Sender: TObject);
begin
  PlayDemoComboBox.Enabled := PlayDemoCheckBox.Checked;
  LoadDemoButton.Enabled := PlayDemoCheckBox.Checked;
  if PlayDemoCheckBox.Checked then
  begin
    RecordDemoCheckBox.Checked := false;
    RecordDemoEdit.Enabled := false;
    SaveDemoButton.Enabled := false;
  end;
end;

procedure TForm1.RecordDemoCheckBoxClick(Sender: TObject);
begin
  RecordDemoEdit.Enabled := RecordDemoCheckBox.Checked;
  SaveDemoButton.Enabled := RecordDemoCheckBox.Checked;
  if RecordDemoCheckBox.Checked then
  begin
    PlayDemoCheckBox.Checked := false;
    PlayDemoComboBox.Enabled := false;
    LoadDemoButton.Enabled := false;
  end;
end;

procedure TForm1.SaveDemoButtonClick(Sender: TObject);
begin
  if SaveDialog1.Execute then
    RecordDemoEdit.Text := SaveDialog1.FileName;
end;

procedure TForm1.FormDestroy(Sender: TObject);
begin
  FClosing := true;
  FPrivateDemos.Free;
  Controls_To_Ini;
  TLauncherDefaultsRoutines.M_SaveDefaults(FDefaultsFile);
  ReallocMem(FResolutions, 0);
  FNumResolutions := 0;
end;

procedure TForm1.EngineRadioGroupClick(Sender: TObject);
begin
  SelectGameComboBox.ItemIndex := 0;
  UpdateFiles;
  UpdateWads;
end;

procedure TForm1.UpdateZoneParams;
begin
  CheckGameEngine;
  if ZoneSizeTrackBar.Position < TLauncherEngines.MinZoneSize(Ord(FGameEngine)) then
    ZoneSizeTrackBar.Position := TLauncherEngines.MinZoneSize(Ord(FGameEngine));
  ZoneSizeTrackBar.Min := TLauncherEngines.MinZoneSize(Ord(FGameEngine));
  ZoneSizeTrackBar.Enabled := SpecifyZoneSizeCheckBox.Checked;
  ZoneSizeTrackBar.Visible := SpecifyZoneSizeCheckBox.Checked;
  ZoneSizeLabel.Caption := Format('%d MB', [ZoneSizeTrackBar.Position]);
end;

procedure TForm1.SpecifyZoneSizeCheckBoxClick(Sender: TObject);
begin
  UpdateZoneParams;
end;

procedure TForm1.ZoneSizeTrackBarChange(Sender: TObject);
begin
  UpdateZoneParams;
end;

procedure TForm1.UpdateLightBoostParams;
begin
  LightBoostTrackBar.Enabled := SpecifyLightBoostCheckBox.Checked;
end;

procedure TForm1.SpecifyLightBoostCheckBoxClick(Sender: TObject);
begin
  UpdateLightBoostParams;
end;

procedure TForm1.Contactme1Click(Sender: TObject);
begin
  TLauncherSystemRoutines.I_SendMail;
end;

procedure TForm1.About1Click(Sender: TObject);
var
  LFrm: TForm;
begin
  LFrm := TAboutForm.Create(self);
  try
    LFrm.ShowModal;
  finally
    LFrm.Free;
  end;
end;

procedure TForm1.Options1Click(Sender: TObject);
begin
  if TOptionsForm.OptionsFormDlg then
  begin
    UpdateFiles;
    UpdateEasyStart;
  end;
end;

procedure TForm1.File1Click(Sender: TObject);
begin
  CheckGameEngine;
  if FGameEngine = ge_doom then
    RunDelphiDoom1.Caption := '&Run DelphiDoom'
  else if FGameEngine = ge_heretic then
    RunDelphiDoom1.Caption := '&Run DelphiHeretic'
  else if FGameEngine = ge_hexen then
    RunDelphiDoom1.Caption := '&Run DelphiHexen'
  else if FGameEngine = ge_strife then
    RunDelphiDoom1.Caption := '&Run DelphiStrife'
  else if FGameEngine < NUMGAMEENGINES then
    RunDelphiDoom1.Caption := TLauncherEngines.RunCaption(Ord(FGameEngine));
end;

procedure TForm1.SelectGameComboBoxClick(Sender: TObject);
var
  LIdx: integer;
begin
  LIdx := SelectGameComboBox.ItemIndex;
  UpdateWads;
  UpdateGames;
  SelectGameComboBox.ItemIndex := LIdx;
end;

procedure TForm1.IWADsComboBoxClick(Sender: TObject);
begin
  SelectGameComboBox.ItemIndex := 0;
end;

class procedure TForm1.SelectFromListBox(const ALb: TCheckListBox; const ASl: TStrings);
var
  LI, LJ: Integer;
begin
  for LI := 0 to ASl.Count - 1 do
  begin
    LJ := ALb.Items.Count - 1;
    while LJ >= 0 do
    begin
      if ASl.Strings[LI] = ALb.Items.Strings[LJ] then
      begin
        ALb.Checked[LJ] := True;
        LJ := 0;
      end;
      dec(LJ);
    end;
  end;
end;

procedure TForm1.OpenPWADSButtonClick(Sender: TObject);
begin
  if OpenWADDialog.Execute then
  begin
    PWAdsCheckListBox.Items.AddStrings(OpenWADDialog.Files);
    SelectFromListBox(PWAdsCheckListBox, OpenWADDialog.Files);
    UpdateCurDir;
  end;
end;

procedure TForm1.OpenPK3ButtonClick(Sender: TObject);
begin
  if OpenPAKDialog.Execute then
  begin
    PaksCheckListBox.Items.AddStrings(OpenPAKDialog.Files);
    SelectFromListBox(PaksCheckListBox, OpenPAKDialog.Files);
    UpdateCurDir;
  end;
end;

procedure TForm1.Exit1Click(Sender: TObject);
begin
  Close;
end;

procedure TForm1.UpdateEasyStart;
var
  LI: integer;
  LIdx: integer;
  LItem: TListItem;
begin
  ListView1.Items.Clear;
  LIdx := 0;
  for LI := 0 to Ord(NUMGAMETYPES) - 1 do
  begin
    LItem := ListView1.Items.Insert(LIdx);
    LItem.Caption := TLauncherDefaultsRoutines.gameinfo[LIdx].description;
    LItem.ImageIndex := EngineImageIndex(TLauncherDefaultsRoutines.gameinfo[LIdx].gameengine);
    inc(LIdx);
  end;

end;

procedure TForm1.QuickConfigureEasyStart(AIdx: integer);
begin
  if (AIdx >= 0) and (AIdx < Ord(NUMGAMETYPES)) then
    if TGamePropertiesForm.GamePropertiesDialog(@TLauncherDefaultsRoutines.gameinfo[AIdx]) then
    begin
      ListView1.Items[AIdx].Caption := TLauncherDefaultsRoutines.gameinfo[AIdx].description;
      ListView1.Items[AIdx].ImageIndex := EngineImageIndex(TLauncherDefaultsRoutines.gameinfo[AIdx].gameengine);
    end;
end;

procedure TForm1.ListView1DblClick(Sender: TObject);
var
  LIdx: integer;
  LGi: Pgameinfo_t;
  LCmd: string;

  procedure AddCmd(const AText: string);
  begin
    if Pos(' ', AText) = 0 then
      LCmd := LCmd + ' ' + AText
    else
      LCmd := LCmd + ' "' + AText + '"';
  end;

begin
  if not Assigned(ListView1.Selected) then
    LIdx := -1
  else
    LIdx := ListView1.Selected.Index;
  if (LIdx >= 0) and (LIdx < Ord(NUMGAMETYPES)) then
  begin
    LGi := @TLauncherDefaultsRoutines.gameinfo[LIdx];
    if Ord(LGi.gameengine) < Ord(NUMGAMEENGINES) then
    begin
      LCmd := EngineExecutable(LGi.gameengine);

      if LGi.mainwad <> '' then
      begin
        AddCmd('-mainwad');
        AddCmd(LGi.mainwad);
      end;

      if LGi.pwad <> '' then
      begin
        AddCmd('-lfile');
        AddCmd(LGi.pwad);
      end;

      if LGi.extracmdline <> '' then
        LCmd := LCmd + ' ' + LGi.extracmdline;

      {$I-}
      ChDir(FBaseDir);
      ChDir(TLauncherDefaultsRoutines.gamepaths[Ord(LGi.gameengine)]);
      {$I+}

      LCmd := LCmd + GetCurrentOptionsCmd;

      RunCmd(LCmd);

      UpdateCurDir;
    end
    else
      QuickConfigureEasyStart(LIdx);
  end
  else
    MessageBox(Handle, 'Please select game/WAD', PChar(Application.Title), MB_OK or MB_ICONEXCLAMATION);
end;

procedure TForm1.UpdateFromListView;
var
  LIdx: integer;
begin
  LIdx := -1;
  if PageControl2.ActivePageIndex = 0 then
    if Assigned(ListView1.Selected) then
      LIdx := ListView1.Selected.Index;

  if LIdx <> -1 then
    if Ord(TLauncherDefaultsRoutines.gameinfo[LIdx].gameengine) < EngineRadioGroup.Items.Count then
      EngineRadioGroup.ItemIndex := Ord(TLauncherDefaultsRoutines.gameinfo[LIdx].gameengine);

end;

procedure TForm1.ListView1Change(Sender: TObject; AItem: TListItem;
  AChange: TItemChange);
begin
  UpdateFromListView;
  UpdateCurDir;
  UpdateWads;
end;

procedure TForm1.RetrieveNetworkComputersButtonClick(Sender: TObject);
begin
  Screen.Cursor := crHourGlass;
  try
    TLauncherSystemRoutines.I_GetNetComputeListWithOutLocal(NETComputersCheckListBox.Items);
    UpdateNetwork;
  finally
    Screen.Cursor := crDefault;
  end;
end;

procedure TForm1.ItemProperties1Click(Sender: TObject);
var
  LIdx: integer;
begin
  if Assigned(ListView1.Selected) then
  begin
    LIdx := ListView1.Selected.Index;
    if (LIdx >= 0) and (LIdx < Ord(NUMGAMETYPES)) then
    begin
      if TGamePropertiesForm.GamePropertiesDialog(@TLauncherDefaultsRoutines.gameinfo[LIdx]) then
      begin
        ListView1.Items[LIdx].Caption := TLauncherDefaultsRoutines.gameinfo[LIdx].description;
        ListView1.Items[LIdx].ImageIndex := EngineImageIndex(TLauncherDefaultsRoutines.gameinfo[LIdx].gameengine);
      end;
      exit;
    end;
  end;
  MessageBeep(0);
end;

procedure TForm1.PopupMenu1Popup(Sender: TObject);
var
  LIdx: integer;
begin
  if Assigned(ListView1.Selected) then
  begin
    LIdx := ListView1.Selected.Index;
    if (LIdx >= 0) and (LIdx < Ord(NUMGAMETYPES)) then
    begin
      ItemProperties1.Enabled := true;
      exit;
    end;
  end;
  ItemProperties1.Enabled := false;
end;

end.

