{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the journal of the player (PDA, HUD)      }
{                                                                              }
{  Reduced port of Doom 3 (id Software): game\Player.cpp (GivePDA, GiveEmail,  }
{  GiveVideo, GiveObjective, CompleteObjective, the tip and objective windows) }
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
unit DelphiDoom.D3Game.PlayerJournal;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.D3Game.PlayerJournal.Types;

type
  /// <summary>
  ///   What the player has read and been told: the tip and objective windows, the PDAs, emails, videos and security
  ///   clearances, the objectives. The HUD and the PDA screen are not drawn: only their state is kept, as with a HUD
  ///   that is there. The lists keep the order of insertion and do not repeat a name (case sensitive).
  /// </summary>
  TD3PlayerJournal = class
  strict private
    FTipVisible: Boolean;
    FTipTitle: AnsiString;
    FTipText: AnsiString;
    FObjectiveVisible: Boolean;
    FPrimaryObjective: AnsiString;
    FObjectives: TList<TD3ObjectiveInfo>;
    FPdas: TList<AnsiString>;
    FEmails: TList<AnsiString>;
    FVideos: TList<AnsiString>;
    FPdaSecurity: TList<AnsiString>;
    class procedure AddUnique(const AList: TList<AnsiString>; const AName: AnsiString); static;
    class procedure SaveList(const ASave: ID3SaveGame; const AList: TList<AnsiString>); static;
    class procedure RestoreList(const ARestore: ID3RestoreGame; const AList: TList<AnsiString>); static;
    class procedure PersistList(const ADict: TIdDict; const AList: TList<AnsiString>; const AKey: AnsiString); static;
    class procedure RestorePersistList(const ADict: TIdDict; const AList: TList<AnsiString>;
      const AKey: AnsiString); static;
  public
    /// <summary>An empty journal</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>idPlayer::ShowTip: nothing while a tip is up; false if nothing was shown</summary>
    function ShowTip(const ATitle, AText: AnsiString): Boolean;
    /// <summary>idPlayer::HideTip</summary>
    procedure HideTip;
    /// <summary>
    ///   idPlayer::GivePDA: the security of the item (none without an item), then the PDA (<c>personal</c> with no
    ///   name)
    /// </summary>
    procedure GivePda(const APdaName, ASecurityName: AnsiString; const AFromItem: Boolean = True);
    /// <summary>idPlayer::GiveEmail: nothing for an empty name</summary>
    procedure GiveEmail(const AEmailName: AnsiString);
    /// <summary>idPlayer::GiveVideo: nothing for an empty name</summary>
    procedure GiveVideo(const AVideoName: AnsiString);
    /// <summary>idPlayer::GiveObjective: shows the objective window</summary>
    procedure GiveObjective(const ATitle, AText, AScreenshot: AnsiString);
    /// <summary>idPlayer::CompleteObjective: takes away the first one with that title (no case)</summary>
    procedure CompleteObjective(const ATitle: AnsiString);
    /// <summary>idPlayer::HideObjective</summary>
    procedure HideObjective;
    /// <summary>A tip is up (idPlayer::IsTipVisible)</summary>
    property TipVisible: Boolean read FTipVisible;
    /// <summary>The title of the last tip</summary>
    property TipTitle: AnsiString read FTipTitle;
    /// <summary>The text of the last tip</summary>
    property TipText: AnsiString read FTipText;
    /// <summary>The objective window is up</summary>
    property ObjectiveVisible: Boolean read FObjectiveVisible;
    /// <summary>The text of the mission objective of the PDA (<c>missionobjective</c>)</summary>
    property PrimaryObjective: AnsiString read FPrimaryObjective write FPrimaryObjective;
    /// <summary>The objectives not completed yet</summary>
    property Objectives: TList<TD3ObjectiveInfo> read FObjectives;
    /// <summary>The PDAs; the player has a PDA if it is not empty</summary>
    property Pdas: TList<AnsiString> read FPdas;
    /// <summary>The emails</summary>
    property Emails: TList<AnsiString> read FEmails;
    /// <summary>The videos</summary>
    property Videos: TList<AnsiString> read FVideos;
    /// <summary>The security clearances</summary>
    property PdaSecurity: TList<AnsiString> read FPdaSecurity;
    /// <summary>
    ///   The journal part of idPlayer::Save and idInventory::Save: the tip and objective windows, the primary
    ///   objective, the objectives, the PDAs, emails, videos and security clearances
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
    /// <summary>
    ///   The lists of idInventory::GetPersistantData: <c>pda_N</c> and <c>pdas</c>, <c>video_N</c> and
    ///   <c>videos</c>, <c>email_N</c> and <c>emails</c> (the objectives and the clearances are not kept)
    /// </summary>
    procedure GetPersistantData(const ADict: TIdDict);
    /// <summary>The lists of idInventory::RestoreInventory (a name that is missing is <c>default</c>)</summary>
    procedure RestorePersistantData(const ADict: TIdDict);
  end;

implementation

uses
  System.SysUtils, System.AnsiStrings;

const
  SPersonalPda = 'personal';
  // the default of RestoreInventory for a name that is missing
  SMissingName = 'default';
  SSaveCount = 'idPlayer::Restore: invalid number of entries in the journal (%d)';
  // a list longer than this is a damaged save
  MAX_SAVED_NAMES = 65536;

constructor TD3PlayerJournal.Create;
begin
  inherited Create;
  FObjectives := TList<TD3ObjectiveInfo>.Create;
  FPdas := TList<AnsiString>.Create;
  FEmails := TList<AnsiString>.Create;
  FVideos := TList<AnsiString>.Create;
  FPdaSecurity := TList<AnsiString>.Create;
end;

destructor TD3PlayerJournal.Destroy;
begin
  FPdaSecurity.Free;
  FVideos.Free;
  FEmails.Free;
  FPdas.Free;
  FObjectives.Free;
  inherited Destroy;
end;

class procedure TD3PlayerJournal.AddUnique(const AList: TList<AnsiString>; const AName: AnsiString);
begin
  if AList.IndexOf(AName) < 0 then
    AList.Add(AName);
end;

function TD3PlayerJournal.ShowTip(const ATitle, AText: AnsiString): Boolean;
begin
  if FTipVisible then
    Exit(False);
  FTipTitle := ATitle;
  FTipText := AText;
  FTipVisible := True;
  Result := True;
end;

procedure TD3PlayerJournal.HideTip;
begin
  FTipVisible := False;
end;

procedure TD3PlayerJournal.GivePda(const APdaName, ASecurityName: AnsiString; const AFromItem: Boolean);
begin
  if AFromItem then
    AddUnique(FPdaSecurity, ASecurityName);
  if Length(APdaName) = 0 then
    AddUnique(FPdas, SPersonalPda)
  else
    AddUnique(FPdas, APdaName);
end;

procedure TD3PlayerJournal.GiveEmail(const AEmailName: AnsiString);
begin
  if Length(AEmailName) > 0 then
    AddUnique(FEmails, AEmailName);
end;

procedure TD3PlayerJournal.GiveVideo(const AVideoName: AnsiString);
begin
  if Length(AVideoName) > 0 then
    AddUnique(FVideos, AVideoName);
end;

procedure TD3PlayerJournal.GiveObjective(const ATitle, AText, AScreenshot: AnsiString);
var
  LObjective: TD3ObjectiveInfo;
begin
  LObjective.Title := ATitle;
  LObjective.Text := AText;
  LObjective.Screenshot := AScreenshot;
  FObjectives.Add(LObjective);
  FObjectiveVisible := True;
end;

procedure TD3PlayerJournal.CompleteObjective(const ATitle: AnsiString);
var
  LIndex: Integer;
begin
  for LIndex := 0 to FObjectives.Count - 1 do
    if System.AnsiStrings.SameText(FObjectives[LIndex].Title, ATitle) then
    begin
      FObjectives.Delete(LIndex);
      Break;
    end;
  FObjectiveVisible := True;
end;

procedure TD3PlayerJournal.HideObjective;
begin
  FObjectiveVisible := False;
end;

class procedure TD3PlayerJournal.SaveList(const ASave: ID3SaveGame; const AList: TList<AnsiString>);
var
  LName: AnsiString;
begin
  ASave.WriteInt(AList.Count);
  for LName in AList do
    ASave.WriteString(LName);
end;

class procedure TD3PlayerJournal.RestoreList(const ARestore: ID3RestoreGame; const AList: TList<AnsiString>);
var
  LCount: Integer;
  LIndex: Integer;
begin
  LCount := ARestore.ReadInt;
  if (LCount < 0) or (LCount > MAX_SAVED_NAMES) then
    ARestore.Error(AnsiString(Format(SSaveCount, [LCount])));
  AList.Clear;
  for LIndex := 1 to LCount do
    AList.Add(ARestore.ReadString);
end;

procedure TD3PlayerJournal.SaveTo(const ASave: ID3SaveGame);
var
  LObjective: TD3ObjectiveInfo;
begin
  ASave.WriteBool(FTipVisible);
  ASave.WriteString(FTipTitle);
  ASave.WriteString(FTipText);
  ASave.WriteBool(FObjectiveVisible);
  ASave.WriteString(FPrimaryObjective);
  ASave.WriteInt(FObjectives.Count);
  for LObjective in FObjectives do
  begin
    ASave.WriteString(LObjective.Title);
    ASave.WriteString(LObjective.Text);
    ASave.WriteString(LObjective.Screenshot);
  end;
  SaveList(ASave, FPdas);
  SaveList(ASave, FEmails);
  SaveList(ASave, FVideos);
  SaveList(ASave, FPdaSecurity);
end;

procedure TD3PlayerJournal.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LObjective: TD3ObjectiveInfo;
  LCount: Integer;
  LIndex: Integer;
begin
  FTipVisible := ARestore.ReadBool;
  FTipTitle := ARestore.ReadString;
  FTipText := ARestore.ReadString;
  FObjectiveVisible := ARestore.ReadBool;
  FPrimaryObjective := ARestore.ReadString;
  LCount := ARestore.ReadInt;
  if (LCount < 0) or (LCount > MAX_SAVED_NAMES) then
    ARestore.Error(AnsiString(Format(SSaveCount, [LCount])));
  FObjectives.Clear;
  for LIndex := 1 to LCount do
  begin
    LObjective.Title := ARestore.ReadString;
    LObjective.Text := ARestore.ReadString;
    LObjective.Screenshot := ARestore.ReadString;
    FObjectives.Add(LObjective);
  end;
  RestoreList(ARestore, FPdas);
  RestoreList(ARestore, FEmails);
  RestoreList(ARestore, FVideos);
  RestoreList(ARestore, FPdaSecurity);
end;

class procedure TD3PlayerJournal.PersistList(const ADict: TIdDict; const AList: TList<AnsiString>;
  const AKey: AnsiString);
var
  LIndex: Integer;
begin
  for LIndex := 0 to AList.Count - 1 do
    ADict.SetValue(AnsiString(Format('%s_%d', [string(AKey), LIndex])), AList[LIndex]);
  ADict.SetInt(AKey + 's', AList.Count);
end;

class procedure TD3PlayerJournal.RestorePersistList(const ADict: TIdDict; const AList: TList<AnsiString>;
  const AKey: AnsiString);
var
  LIndex: Integer;
begin
  AList.Clear;
  for LIndex := 0 to ADict.GetInt(AKey + 's') - 1 do
    AList.Add(ADict.GetString(AnsiString(Format('%s_%d', [string(AKey), LIndex])), SMissingName));
end;

procedure TD3PlayerJournal.GetPersistantData(const ADict: TIdDict);
begin
  PersistList(ADict, FPdas, 'pda');
  PersistList(ADict, FVideos, 'video');
  PersistList(ADict, FEmails, 'email');
end;

procedure TD3PlayerJournal.RestorePersistantData(const ADict: TIdDict);
begin
  RestorePersistList(ADict, FPdas, 'pda');
  RestorePersistList(ADict, FVideos, 'video');
  RestorePersistList(ADict, FEmails, 'email');
end;

end.
