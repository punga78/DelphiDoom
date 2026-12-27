{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - what the hud of the player shows      }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.HudSummary;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.D3Game.Local, DelphiDoom.D3Game.Player;

type
  /// <summary>
  ///   The lines of the summary of <c>Doom3 -headless</c> about the hud of the local player: the gui, how many frames
  ///   drew it and why the other ones did not, what the last redraw put into the gui model, the values of the state
  ///   the windows read (health, armor, stamina, ammo, weapons, icon, location), the text of the health readout and
  ///   the named events sent to it. Integers and strings only, so that Win32 and Win64 give the same lines
  /// </summary>
  TD3HudSummary = class sealed
  strict private
    class function PdaLines(const APlayer: TD3Player): TArray<string>; static;
  public
    /// <summary>
    ///   The lines; a single line <c>hud: none</c> without a local player with a hud. A player with a PDA has one
    ///   more line <c>pda:</c> (open or closed, the lists of the journal, what the objective system shows)
    /// </summary>
    class function Lines(const AGame: TD3GameLocal): TArray<string>; static;
  end;

implementation

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.PlayerPda,
  DelphiDoom.D3Game.PlayerHud, DelphiDoom.D3Game.PlayerHud.Types, DelphiDoom.D3Game.HudGui.Intf,
  DelphiDoom.Doom3.HudGuiAdapter, DelphiDoom.Doom3.HudGuis;

const
  // the readout of the health of hud.gui (text "gui::player_health")
  SHealthWindow = 'MPHealth';
  SNoHud = 'hud: none';
  SHudLine = 'hud: %s, drawn %d frames (cursor %d), not drawn %d (camera %d, no weapon %d, spectator %d, ' +
    'g_showHud %d); the last redraw sent %d quads, the gui model %d surfaces, %d vertexes, %d indexes; %d pickups ' +
    'shown, %d queued; %d gui warnings';
  SHudStateLine = 'hud shows: health %s, armor %s, stamina %s, heart rate %s, ammo ''%s'' of ''%s'' (clips ''%s''), ' +
    'weapon icon ''%s'', weapons %s, location ''%s''; window %s says ''%s''';
  SHudEventsLine = 'hud events: %s';
  SWeaponState = 'weapon%d';
  SPdaOpen = 'open';
  SPdaClosed = 'closed';
  SPdaNoGuiLine = 'pda: %s, %d pdas, no objective system';
  SPdaLine = 'pda: %s, %d pdas, %d videos, %d emails, %d objectives; the objective system drawn %d frames, shows ' +
    '''%s'' (personal ''%s''), clearance ''%s''';
  D3_HUD_SUMMARY_WEAPONS = 12;

class function TD3HudSummary.Lines(const AGame: TD3GameLocal): TArray<string>;
var
  LEntity: TD3Entity;
  LHud: TD3PlayerHud;
  LGui: ID3HudGui;
  LAdapter: TD3HudGuiAdapter;
  LCounts: TD3HudDrawCounts;
  LWeapons, LEvents, LWindowText: string;
  LSlot, LWarnings, LNotDrawn: Integer;
  LName: AnsiString;
  LSkip: TD3HudSkip;
  LModel: TArray<Integer>;
begin
  Result := [SNoHud];
  LEntity := AGame.GetLocalPlayer;
  if not (LEntity is TD3Player) then
    Exit;
  LHud := TD3Player(LEntity).Hud;
  if not Assigned(LHud) or not Assigned(LHud.Hud) then
    Exit;
  LGui := LHud.Hud;
  LAdapter := nil;
  if (LGui as TObject) is TD3HudGuiAdapter then
    LAdapter := TD3HudGuiAdapter(LGui as TObject);
  LWarnings := 0;
  if Assigned(AGame.HudGuis) and ((AGame.HudGuis as TObject) is TD3HudGuis) then
    LWarnings := TD3HudGuis(AGame.HudGuis as TObject).Log.WarningCount;
  LCounts := LHud.Counts;
  LNotDrawn := 0;
  for LSkip := Succ(Low(TD3HudSkip)) to High(TD3HudSkip) do
    Inc(LNotDrawn, LCounts.Skipped[LSkip]);
  LWeapons := '';
  for LSlot := 0 to D3_HUD_SUMMARY_WEAPONS - 1 do
    LWeapons := LWeapons + string(LGui.GetStateString(AnsiString(Format(SWeaponState, [LSlot]))));
  LEvents := '';
  for LName in LHud.EventNames do
  begin
    if LEvents <> '' then
      LEvents := LEvents + ', ';
    LEvents := LEvents + Format('%s x%d', [string(LName), LHud.EventCount(LName)]);
  end;
  LWindowText := '';
  if Assigned(LAdapter) then
    LWindowText := string(LAdapter.WindowText(SHealthWindow));
  LModel := [0, 0, 0, 0];
  if Assigned(LAdapter) then
    LModel := [LAdapter.LastQuads, LAdapter.LastSurfaces, LAdapter.LastVerts, LAdapter.LastIndexes];
  Result := [Format(SHudLine, [string(LHud.HudName), LCounts.Drawn, LCounts.CursorDrawn, LNotDrawn,
    LCounts.Skipped[hsCamera], LCounts.Skipped[hsNoWeapon], LCounts.Skipped[hsSpectating], LCounts.Skipped[hsHidden],
    LModel[0], LModel[1], LModel[2], LModel[3], LHud.ShownPickups, LHud.PickupCount, LWarnings])];
  Result := Result + [Format(SHudStateLine, [string(LGui.GetStateString('player_health')),
    string(LGui.GetStateString('player_armor')), string(LGui.GetStateString('player_stamina')),
    string(LGui.GetStateString('player_hr')), string(LGui.GetStateString('player_ammo')),
    string(LGui.GetStateString('player_totalammo')), string(LGui.GetStateString('player_clips')),
    string(LGui.GetStateString('weapicon')), LWeapons, string(LGui.GetStateString('location')), SHealthWindow,
    LWindowText])];
  Result := Result + [Format(SHudEventsLine, [LEvents])];
  Result := Result + PdaLines(TD3Player(LEntity));
end;

class function TD3HudSummary.PdaLines(const APlayer: TD3Player): TArray<string>;
var
  LPda: TD3PlayerPda;
  LState: string;
begin
  // a line only for a player with a PDA: the runs without one print what they printed before
  Result := [];
  LPda := APlayer.Pda;
  if APlayer.Journal.Pdas.Count = 0 then
    Exit;
  if LPda.IsOpen then
    LState := SPdaOpen
  else
    LState := SPdaClosed;
  if not Assigned(LPda.Gui) then
  begin
    Result := [Format(SPdaNoGuiLine, [LState, APlayer.Journal.Pdas.Count])];
    Exit;
  end;
  Result := [Format(SPdaLine, [LState, APlayer.Journal.Pdas.Count, APlayer.Journal.Videos.Count,
    APlayer.Journal.Emails.Count, APlayer.Journal.Objectives.Count, LPda.RedrawCount,
    string(LPda.Gui.GetStateString('listPDA_item_0')),
    string(LPda.Gui.GetStateString('pda_personal')), string(LPda.Gui.GetStateString('PDASecurityClearance'))])];
end;

end.
