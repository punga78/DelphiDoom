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
  System.Generics.Collections, DelphiDoom.D3Game.PlayerJournal.Types;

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
  public
    /// <summary>An empty journal</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>idPlayer::ShowTip: nothing while a tip is up; false if nothing was shown</summary>
    function ShowTip(const ATitle, AText: AnsiString): Boolean;
    /// <summary>idPlayer::HideTip</summary>
    procedure HideTip;
    /// <summary>idPlayer::GivePDA: the security of the item, then the PDA (<c>personal</c> with no name)</summary>
    procedure GivePda(const APdaName, ASecurityName: AnsiString);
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
  end;

implementation

uses
  System.AnsiStrings;

const
  SPersonalPda = 'personal';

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

procedure TD3PlayerJournal.GivePda(const APdaName, ASecurityName: AnsiString);
begin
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

end.
