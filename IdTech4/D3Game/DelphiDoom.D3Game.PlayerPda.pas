{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the PDA and the objective system of the   }
{  player (idPlayer::objectiveSystem)                                          }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (TogglePDA, UpdatePDAInfo,    }
{  AddGuiPDAData, UpdateObjectiveInfo, GetPDA, GetVideo, the objective system  }
{  of Spawn, Save and Restore, the PDA part of idInventory: pdasViewed, selPDA, }
{  selVideo, selEMail, selAudio, pdaOpened in Save, Restore,                   }
{  GetPersistantData and RestoreInventory).                                    }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerPda;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.Scanner.IdDict, DelphiDoom.Decl.Intf, DelphiDoom.Decl.Pda,
  DelphiDoom.D3Game.HudGui.Intf, DelphiDoom.D3Game.HudGuis.Intf, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.D3Game.PlayerJournal, DelphiDoom.D3Game.PlayerItems;

type
  /// <summary>What the PDA asks of the player and of the engine</summary>
  TD3PlayerPdaLinks = record
    /// <summary>gameLocal.time</summary>
    Time: TFunc<Integer>;
    /// <summary>hud-&gt;State().GetString( "location" ); nil: empty</summary>
    Location: TFunc<AnsiString>;
    /// <summary>cvarSystem-&gt;GetCVarString( "ui_name" ); nil: empty</summary>
    PlayerName: TFunc<AnsiString>;
    /// <summary>common-&gt;GetLanguageDict()-&gt;GetString; nil: the text as it is</summary>
    LanguageString: TFunc<AnsiString, AnsiString>;
    /// <summary>The weaponN state of TogglePDA for a slot: 1 if the player has it and a def_weaponN, else 0</summary>
    WeaponState: TFunc<Integer, Integer>;
    /// <summary>ShowTip( text_infoTitle, text_noPDA, true ) of a player with no PDA; nil: nothing</summary>
    ShowNoPdaTip: TProc;
    /// <summary>The pdaPickupHide and videoPickupHide of the hud when the PDA opens; nil: nothing</summary>
    HidePdaPickups: TProc;
  end;

  /// <summary>
  ///   The objective system of the player (<c>guis/pda.gui</c>): open or closed, the lists of the PDAs, videos, audio
  ///   logs and e-mails of the journal and the items of the inventory written into its state, the selections and the
  ///   PDAs read kept by the inventory, and the sounds and the video of the selected entries. The journal and the
  ///   items are not owned. Without the gui (or before <c>Load</c>) nothing opens, as an objective system the
  ///   original cannot find.
  /// </summary>
  // stile-ok: S05 il record dei collegamenti della sola classe
  TD3PlayerPda = class
  strict private
    FJournal: TD3PlayerJournal;
    FItems: TD3PlayerItems;
    FLinks: TD3PlayerPdaLinks;
    FDecls: IDeclFinder;
    FGui: ID3HudGui;
    FGuiName: AnsiString;
    FOpen: Boolean;
    FPdasViewed: array[0..3] of Integer;
    FSelPda: Integer;
    FSelVideo: Integer;
    FSelAudio: Integer;
    FSelEmail: Integer;
    FPdaOpened: Boolean;
    FPdaAudio: AnsiString;
    FPdaVideo: AnsiString;
    FPdaVideoWave: AnsiString;
    FRedrawCount: Integer;
    function GetTime: Integer;
    function StateInt(const AName: AnsiString; const ADefault: Integer): Integer;
    function FindPda(const AName: AnsiString; const AMakeDefault: Boolean): IDeclPda;
    function FindDecl(const AType: Integer; const AName: AnsiString): IDecl;
    function LanguageString(const AText: AnsiString): AnsiString;
    function AddGuiPdaData(const AType: Integer; const AListName: AnsiString; const APda: IDeclPda): Integer;
    procedure WriteInventory;
    procedure UpdatePersonalPda;
    procedure UpdateOtherPda(const APda: IDeclPda; const AUpdateSelection: Boolean);
    procedure UpdateEmails(const APda: IDeclPda);
  public
    /// <summary>Over the journal and the items of the player (not owned)</summary>
    constructor Create(const AJournal: TD3PlayerJournal; const AItems: TD3PlayerItems;
      const ALinks: TD3PlayerPdaLinks);
    /// <summary>
    ///   The objective system of idPlayer::Spawn: <c>uiManager-&gt;FindGui( "guis/pda.gui", true, false, true )</c>,
    ///   closed; the declarations of the PDAs, videos, audio logs and e-mails (nil: no PDA is found)
    /// </summary>
    procedure Load(const AGuis: ID3HudGuis; const ADecls: IDeclFinder);
    /// <summary>idPlayer::GetPDA: the first PDA of the journal (a default one for a name with no declaration)</summary>
    function GetPda: IDeclPda;
    /// <summary>declManager-&gt;FindType( DECL_PDA, name ): a default one for a name with no declaration</summary>
    function FindPdaDecl(const AName: AnsiString): IDeclPda;
    /// <summary>common-&gt;GetLanguageDict()-&gt;GetString</summary>
    function LanguageText(const AText: AnsiString): AnsiString;
    /// <summary>
    ///   idPlayer::TogglePDA: with no PDA the tip; opening writes the items, the weapons, the selections of the
    ///   inventory, the PDA and the objectives into the gui and activates it; closing keeps the selections
    /// </summary>
    procedure Toggle;
    /// <summary>idPlayer::UpdatePDAInfo (the commands updatepda and updatepda2 of the gui)</summary>
    procedure UpdatePdaInfo(const AUpdateSelection: Boolean);
    /// <summary>idPlayer::UpdateObjectiveInfo: the three objectives of the journal into the gui</summary>
    procedure UpdateObjectiveInfo;
    /// <summary>
    ///   The objective system drawn by idPlayerView::SingleView in place of the scene and the hud (nothing without the
    ///   gui); counted in <c>RedrawCount</c>
    /// </summary>
    procedure Redraw(const ATime: Integer);
    /// <summary>The frames the objective system was drawn (not saved)</summary>
    property RedrawCount: Integer read FRedrawCount;
    /// <summary>
    ///   The PDA part of idInventory::GetPersistantData: <c>pdasViewed_N</c>, <c>selPDA</c>, <c>selVideo</c>,
    ///   <c>selEmail</c>, <c>selAudio</c>, <c>pdaOpened</c>
    /// </summary>
    procedure GetPersistantData(const ADict: TIdDict);
    /// <summary>The PDA part of idInventory::RestoreInventory</summary>
    procedure RestorePersistantData(const ADict: TIdDict);
    /// <summary>
    ///   The PDA part of idInventory::Save and idPlayer::Save: pdasViewed, the selections, pdaOpened, the gui
    ///   (WriteUserInterface), objectiveSystemOpen, pdaAudio, pdaVideo, pdaVideoWave
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c> into the gui of the player spawned again</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
    /// <summary>objectiveSystem (nil without the gui)</summary>
    property Gui: ID3HudGui read FGui;
    /// <summary>objectiveSystemOpen</summary>
    property IsOpen: Boolean read FOpen;
    /// <summary>The wave of the audio log selected (pdaAudio)</summary>
    property PdaAudio: AnsiString read FPdaAudio;
    /// <summary>The cinematic of the video selected (pdaVideo)</summary>
    property PdaVideo: AnsiString read FPdaVideo;
    /// <summary>The wave of the video selected (pdaVideoWave)</summary>
    property PdaVideoWave: AnsiString read FPdaVideoWave;
  end;

implementation

uses
  DelphiDoom.Decl.Types, DelphiDoom.Decl.Email, DelphiDoom.Decl.Video, DelphiDoom.Decl.Audio,
  DelphiDoom.Scanner.IdCNumbers, DelphiDoom.D3Game.GuiSave;

const
  SPdaGui = 'guis/pda.gui';
  MAX_PDAS = 64;
  MAX_PDA_ITEMS = 128;
  MAX_INVENTORY_ITEMS = 20;
  // MAX_WEAPONS of Player.h
  MAX_WEAPONS = 16;
  // the bits of pdasViewed
  MAX_VIEWED_PDAS = 128;
  S_COLOR_GRAY = '^8';
  SDefaultClearance = '#str_00066';
  SWelcome = 'sound/vo/video/welcome.tga';

constructor TD3PlayerPda.Create(const AJournal: TD3PlayerJournal; const AItems: TD3PlayerItems;
  const ALinks: TD3PlayerPdaLinks);
begin
  inherited Create;
  FJournal := AJournal;
  FItems := AItems;
  FLinks := ALinks;
end;

procedure TD3PlayerPda.Load(const AGuis: ID3HudGuis; const ADecls: IDeclFinder);
begin
  FDecls := ADecls;
  FGui := nil;
  FGuiName := '';
  if Assigned(AGuis) then
    FGui := AGuis.FindGui(SPdaGui, False, True);
  if Assigned(FGui) then
    FGuiName := SPdaGui;
  FOpen := False;
end;

function TD3PlayerPda.GetTime: Integer;
begin
  Result := 0;
  if Assigned(FLinks.Time) then
    Result := FLinks.Time();
end;

function TD3PlayerPda.StateInt(const AName: AnsiString; const ADefault: Integer): Integer;
var
  LText: AnsiString;
begin
  // State().GetInt( name, default ): a state that is not there (here: empty) is the default
  LText := FGui.GetStateString(AName);
  if LText = '' then
    Exit(ADefault);
  Result := TIdCNumbers.Atoi(LText);
end;

function TD3PlayerPda.FindDecl(const AType: Integer; const AName: AnsiString): IDecl;
begin
  Result := nil;
  if Assigned(FDecls) then
    Result := FDecls.FindType(AType, AName, False);
end;

function TD3PlayerPda.FindPda(const AName: AnsiString; const AMakeDefault: Boolean): IDeclPda;
begin
  Result := nil;
  if Assigned(FDecls) then
    Supports(FDecls.FindType(DECL_PDA, AName, AMakeDefault), IDeclPda, Result);
end;

function TD3PlayerPda.LanguageString(const AText: AnsiString): AnsiString;
begin
  Result := AText;
  if Assigned(FLinks.LanguageString) then
    Result := FLinks.LanguageString(AText);
end;

function TD3PlayerPda.FindPdaDecl(const AName: AnsiString): IDeclPda;
begin
  Result := FindPda(AName, True);
end;

function TD3PlayerPda.LanguageText(const AText: AnsiString): AnsiString;
begin
  Result := LanguageString(AText);
end;

function TD3PlayerPda.GetPda: IDeclPda;
begin
  Result := nil;
  if FJournal.Pdas.Count > 0 then
    Result := FindPda(FJournal.Pdas[0], True);
end;

function TD3PlayerPda.AddGuiPdaData(const AType: Integer; const AListName: AnsiString;
  const APda: IDeclPda): Integer;
var
  LIndex: Integer;
  LWork: AnsiString;
  LEmail: IDeclEmail;
  LAudio: IDeclAudio;
  LVideo: IDeclVideo;
begin
  Result := 0;
  case AType of
    DECL_EMAIL:
      begin
        Result := APda.GetNumEmails;
        for LIndex := 0 to Result - 1 do
        begin
          if Supports(APda.GetEmailByIndex(LIndex), IDeclEmail, LEmail) then
            LWork := LEmail.GetFrom + #9 + LEmail.GetSubject + #9 + LEmail.GetDate
          else
            LWork := AnsiString(Format('-'#9'Email %d not found'#9'-', [LIndex]));
          FGui.SetStateString(AnsiString(Format('%s_item_%d', [string(AListName), LIndex])), LWork);
        end;
      end;
    DECL_AUDIO:
      begin
        Result := APda.GetNumAudios;
        for LIndex := 0 to Result - 1 do
        begin
          if Supports(APda.GetAudioByIndex(LIndex), IDeclAudio, LAudio) then
            LWork := LAudio.GetAudioName
          else
            LWork := AnsiString(Format('Audio Log %d not found', [LIndex]));
          FGui.SetStateString(AnsiString(Format('%s_item_%d', [string(AListName), LIndex])), LWork);
        end;
      end;
    DECL_VIDEO:
      begin
        // the videos of the inventory, not those of the PDA
        Result := FJournal.Videos.Count;
        for LIndex := 0 to Result - 1 do
        begin
          if Supports(FindDecl(DECL_VIDEO, FJournal.Videos[LIndex]), IDeclVideo, LVideo) then
            LWork := LVideo.GetVideoName
          else
            LWork := AnsiString(Format('Video CD %s not found', [string(FJournal.Videos[LIndex])]));
          FGui.SetStateString(AnsiString(Format('%s_item_%d', [string(AListName), LIndex])), LWork);
        end;
      end;
  end;
end;

procedure TD3PlayerPda.UpdatePersonalPda;
var
  LSelection: Integer;
  LVideo: IDeclVideo;
begin
  if Assigned(FLinks.Location) then
    FGui.SetStateString('pda_location', FLinks.Location())
  else
    FGui.SetStateString('pda_location', '');
  if Assigned(FLinks.PlayerName) then
    FGui.SetStateString('pda_name', FLinks.PlayerName())
  else
    FGui.SetStateString('pda_name', '');
  AddGuiPdaData(DECL_VIDEO, 'listPDAVideo', nil);
  LSelection := StateInt('listPDAVideo_sel_0', 0);
  LVideo := nil;
  if (LSelection >= 0) and (LSelection < FJournal.Videos.Count) then
    Supports(FindDecl(DECL_VIDEO, FJournal.Videos[LSelection]), IDeclVideo, LVideo);
  if Assigned(LVideo) then
  begin
    FPdaVideo := LVideo.GetRoq;
    FPdaVideoWave := LVideo.GetWave;
    FGui.SetStateString('PDAVideoTitle', LVideo.GetVideoName);
    FGui.SetStateString('PDAVideoVid', LVideo.GetRoq);
    FGui.SetStateString('PDAVideoIcon', LVideo.GetPreview);
    FGui.SetStateString('PDAVideoInfo', LVideo.GetInfo);
  end
  else
  begin
    FGui.SetStateString('PDAVideoVid', SWelcome);
    FGui.SetStateString('PDAVideoIcon', SWelcome);
    FGui.SetStateString('PDAVideoTitle', '');
    FGui.SetStateString('PDAVideoInfo', '');
  end;
end;

procedure TD3PlayerPda.UpdateOtherPda(const APda: IDeclPda; const AUpdateSelection: Boolean);
var
  LSelection: Integer;
  LAudio: IDeclAudio;
begin
  if AUpdateSelection then
  begin
    FGui.HandleNamedEvent('playerPDANotActive');
    FGui.SetStateString('pda_personal', '0');
    FPdaOpened := True;
  end;
  FGui.SetStateString('pda_location', APda.GetPost);
  FGui.SetStateString('pda_name', APda.GetFullName);
  FGui.SetStateInt('audioLogCount', AddGuiPdaData(DECL_AUDIO, 'listPDAAudio', APda));
  LSelection := StateInt('listPDAAudio_sel_0', 0);
  LAudio := nil;
  if LSelection >= 0 then
    Supports(APda.GetAudioByIndex(LSelection), IDeclAudio, LAudio);
  if Assigned(LAudio) then
  begin
    FPdaAudio := LAudio.GetWave;
    FGui.SetStateString('PDAAudioTitle', LAudio.GetAudioName);
    FGui.SetStateString('PDAAudioIcon', LAudio.GetPreview);
    FGui.SetStateString('PDAAudioInfo', LAudio.GetInfo);
  end
  else
  begin
    FGui.SetStateString('PDAAudioIcon', SWelcome);
    // "PDAAutioTitle": the misspelled key of the original
    FGui.SetStateString('PDAAutioTitle', '');
    FGui.SetStateString('PDAAudioInfo', '');
  end;
end;

procedure TD3PlayerPda.UpdateEmails(const APda: IDeclPda);
var
  LName: AnsiString;
  LData: AnsiString;
  LCount: Integer;
  LSelection: Integer;
  LEmail: IDeclEmail;
begin
  LName := '';
  LData := '';
  LCount := APda.GetNumEmails;
  if LCount > 0 then
  begin
    AddGuiPdaData(DECL_EMAIL, 'listPDAEmail', APda);
    LSelection := StateInt('listPDAEmail_sel_0', -1);
    if (LSelection >= 0) and (LSelection < LCount) and Supports(APda.GetEmailByIndex(LSelection), IDeclEmail,
      LEmail) then
    begin
      LName := LEmail.GetSubject;
      LData := LEmail.GetBody;
    end;
  end;
  FGui.SetStateString('PDAEmailTitle', LName);
  FGui.SetStateString('PDAEmailText', LData);
end;

procedure TD3PlayerPda.UpdatePdaInfo(const AUpdateSelection: Boolean);
var
  LCurrent: Integer;
  LIndex: Integer;
  LListIndex: Integer;
  LPda: IDeclPda;
  LSecurity: AnsiString;
begin
  if not Assigned(FGui) then
    Exit;
  LCurrent := StateInt('listPDA_sel_0', 0);
  if LCurrent = -1 then
    LCurrent := 0;
  if AUpdateSelection then
  begin
    FGui.SetStateInt('listPDAVideo_sel_0', 0);
    FGui.SetStateInt('listPDAEmail_sel_0', 0);
    FGui.SetStateInt('listPDAAudio_sel_0', 0);
  end;
  if LCurrent > 0 then
    LCurrent := FJournal.Pdas.Count - LCurrent;
  // mark in the bit array that this pda has been read (the original does not check a negative index)
  if (LCurrent >= 0) and (LCurrent < MAX_VIEWED_PDAS) then
    FPdasViewed[LCurrent shr 5] := FPdasViewed[LCurrent shr 5] or (1 shl (LCurrent and 31));
  FPdaAudio := '';
  FPdaVideo := '';
  FPdaVideoWave := '';
  for LIndex := 0 to MAX_PDAS - 1 do
    FGui.SetStateString(AnsiString(Format('listPDA_item_%d', [LIndex])), '');
  for LIndex := 0 to MAX_PDA_ITEMS - 1 do
  begin
    FGui.SetStateString(AnsiString(Format('listPDAVideo_item_%d', [LIndex])), '');
    FGui.SetStateString(AnsiString(Format('listPDAAudio_item_%d', [LIndex])), '');
    FGui.SetStateString(AnsiString(Format('listPDAEmail_item_%d', [LIndex])), '');
    FGui.SetStateString(AnsiString(Format('listPDASecurity_item_%d', [LIndex])), '');
  end;
  for LIndex := 0 to FJournal.Pdas.Count - 1 do
  begin
    LPda := FindPda(FJournal.Pdas[LIndex], False);
    if not Assigned(LPda) then
      Continue;
    // special case for the first PDA
    if LIndex = 0 then
      LListIndex := 0
    else
      LListIndex := FJournal.Pdas.Count - LIndex;
    if (LIndex <> LCurrent) and (LIndex < MAX_VIEWED_PDAS) and
      ((FPdasViewed[LIndex shr 5] and (1 shl (LIndex and 31))) <> 0) then
      // this pda has been read already, mark in gray
      FGui.SetStateString(AnsiString(Format('listPDA_item_%d', [LListIndex])), S_COLOR_GRAY + LPda.GetPdaName)
    else
      FGui.SetStateString(AnsiString(Format('listPDA_item_%d', [LListIndex])), LPda.GetPdaName);
    LSecurity := LPda.GetSecurity;
    if (LIndex = LCurrent) or ((LCurrent = 0) and (LSecurity <> '')) then
    begin
      if LSecurity = '' then
        LSecurity := LanguageString(SDefaultClearance);
      FGui.SetStateString('PDASecurityClearance', LSecurity);
    end;
    if LIndex <> LCurrent then
      Continue;
    FGui.SetStateString('pda_icon', LPda.GetIcon);
    FGui.SetStateString('pda_id', LPda.GetID);
    FGui.SetStateString('pda_title', LPda.GetTitle);
    if LIndex = 0 then
    begin
      // selected, personal pda: the videos
      if AUpdateSelection or not FPdaOpened then
      begin
        FGui.HandleNamedEvent('playerPDAActive');
        FGui.SetStateString('pda_personal', '1');
        FPdaOpened := True;
      end;
      UpdatePersonalPda;
    end
    else
      // selected, non-personal pda: the audio logs
      UpdateOtherPda(LPda, AUpdateSelection);
    UpdateEmails(LPda);
  end;
  if StateInt('listPDA_sel_0', -1) = -1 then
    FGui.SetStateInt('listPDA_sel_0', 0);
  FGui.StateChanged(GetTime);
end;

procedure TD3PlayerPda.UpdateObjectiveInfo;
var
  LIndex: Integer;
begin
  if not Assigned(FGui) then
    Exit;
  FGui.SetStateString('objective1', '');
  FGui.SetStateString('objective2', '');
  FGui.SetStateString('objective3', '');
  for LIndex := 0 to FJournal.Objectives.Count - 1 do
  begin
    FGui.SetStateString(AnsiString(Format('objective%d', [LIndex + 1])), '1');
    FGui.SetStateString(AnsiString(Format('objectivetitle%d', [LIndex + 1])), FJournal.Objectives[LIndex].Title);
    FGui.SetStateString(AnsiString(Format('objectivetext%d', [LIndex + 1])), FJournal.Objectives[LIndex].Text);
    FGui.SetStateString(AnsiString(Format('objectiveshot%d', [LIndex + 1])),
      FJournal.Objectives[LIndex].Screenshot);
  end;
  FGui.StateChanged(GetTime);
end;

procedure TD3PlayerPda.Redraw(const ATime: Integer);
begin
  if not Assigned(FGui) then
    Exit;
  FGui.Redraw(ATime);
  Inc(FRedrawCount);
end;

procedure TD3PlayerPda.WriteInventory;
var
  LIndex: Integer;
  LItem: TIdDict;
  LMatch: Integer;
  LKeyValue: TIdKeyValue;
  LState: Integer;
begin
  FGui.SetStateInt('inv_count', FItems.Count);
  for LIndex := 0 to MAX_INVENTORY_ITEMS - 1 do
  begin
    FGui.SetStateString(AnsiString(Format('inv_name_%d', [LIndex])), '');
    FGui.SetStateString(AnsiString(Format('inv_icon_%d', [LIndex])), '');
    FGui.SetStateString(AnsiString(Format('inv_text_%d', [LIndex])), '');
  end;
  for LIndex := 0 to FItems.Count - 1 do
  begin
    LItem := FItems[LIndex];
    if LItem.GetBool('inv_pda') then
      Continue;
    FGui.SetStateString(AnsiString(Format('inv_name_%d', [LIndex])), LItem.GetString('inv_name'));
    FGui.SetStateString(AnsiString(Format('inv_icon_%d', [LIndex])), LItem.GetString('inv_icon'));
    FGui.SetStateString(AnsiString(Format('inv_text_%d', [LIndex])), LItem.GetString('inv_text'));
    LMatch := LItem.MatchPrefix('inv_id');
    if (LMatch >= 0) and LItem.TryGetKeyVal(LMatch, LKeyValue) then
      FGui.SetStateString(AnsiString(Format('inv_id_%d', [LIndex])), LKeyValue.Value);
  end;
  for LIndex := 0 to MAX_WEAPONS - 1 do
  begin
    LState := 0;
    if Assigned(FLinks.WeaponState) then
      LState := FLinks.WeaponState(LIndex);
    FGui.SetStateInt(AnsiString(Format('weapon%d', [LIndex])), LState);
  end;
end;

procedure TD3PlayerPda.Toggle;
begin
  if not Assigned(FGui) then
    Exit;
  if FJournal.Pdas.Count = 0 then
  begin
    if Assigned(FLinks.ShowNoPdaTip) then
      FLinks.ShowNoPdaTip();
    Exit;
  end;
  if not FOpen then
  begin
    WriteInventory;
    FGui.SetStateInt('listPDA_sel_0', FSelPda);
    FGui.SetStateInt('listPDAVideo_sel_0', FSelVideo);
    FGui.SetStateInt('listPDAAudio_sel_0', FSelAudio);
    FGui.SetStateInt('listPDAEmail_sel_0', FSelEmail);
    UpdatePdaInfo(False);
    UpdateObjectiveInfo;
    FGui.Activate(True, GetTime);
    if Assigned(FLinks.HidePdaPickups) then
      FLinks.HidePdaPickups();
  end
  else
  begin
    FSelPda := StateInt('listPDA_sel_0', 0);
    FSelVideo := StateInt('listPDAVideo_sel_0', 0);
    FSelAudio := StateInt('listPDAAudio_sel_0', 0);
    FSelEmail := StateInt('listPDAEmail_sel_0', 0);
    FGui.Activate(False, GetTime);
  end;
  FOpen := not FOpen;
end;

procedure TD3PlayerPda.GetPersistantData(const ADict: TIdDict);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FPdasViewed) do
    ADict.SetInt(AnsiString(Format('pdasViewed_%d', [LIndex])), FPdasViewed[LIndex]);
  ADict.SetInt('selPDA', FSelPda);
  ADict.SetInt('selVideo', FSelVideo);
  ADict.SetInt('selEmail', FSelEmail);
  ADict.SetInt('selAudio', FSelAudio);
  ADict.SetInt('pdaOpened', Ord(FPdaOpened));
end;

procedure TD3PlayerPda.RestorePersistantData(const ADict: TIdDict);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FPdasViewed) do
    FPdasViewed[LIndex] := ADict.GetInt(AnsiString(Format('pdasViewed_%d', [LIndex])));
  FSelPda := ADict.GetInt('selPDA');
  FSelEmail := ADict.GetInt('selEmail');
  FSelVideo := ADict.GetInt('selVideo');
  FSelAudio := ADict.GetInt('selAudio');
  FPdaOpened := ADict.GetBool('pdaOpened');
end;

procedure TD3PlayerPda.SaveTo(const ASave: ID3SaveGame);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FPdasViewed) do
    ASave.WriteInt(FPdasViewed[LIndex]);
  ASave.WriteInt(FSelPda);
  ASave.WriteInt(FSelVideo);
  ASave.WriteInt(FSelEmail);
  ASave.WriteInt(FSelAudio);
  ASave.WriteBool(FPdaOpened);
  TD3GuiSave.WriteUserInterface(ASave, FGui, FGuiName, False);
  ASave.WriteBool(FOpen);
  ASave.WriteString(FPdaAudio);
  ASave.WriteString(FPdaVideo);
  ASave.WriteString(FPdaVideoWave);
end;

procedure TD3PlayerPda.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FPdasViewed) do
    FPdasViewed[LIndex] := ARestore.ReadInt;
  FSelPda := ARestore.ReadInt;
  FSelVideo := ARestore.ReadInt;
  FSelEmail := ARestore.ReadInt;
  FSelAudio := ARestore.ReadInt;
  FPdaOpened := ARestore.ReadBool;
  TD3GuiSave.ReadUserInterface(ARestore, FGui, GetTime);
  FOpen := ARestore.ReadBool;
  FPdaAudio := ARestore.ReadString;
  FPdaVideo := ARestore.ReadString;
  FPdaVideoWave := ARestore.ReadString;
end;

end.
