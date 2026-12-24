{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the lines of the session of a run     }
{  with gui events                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.SessionReport;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Doom3.Engine, DelphiDoom.Doom3.ScriptedEvents;

type
  /// <summary>Writes one line of the report</summary>
  TD3ReportLine = reference to procedure(const AText: string);

  /// <summary>
  ///   What <c>Doom3 -headless -guievents</c> prints at the end: the state of the session, the commands the guis gave,
  ///   the events of the script, the sounds of the menus, what was drawn on the screen (by kind, with the gui model of
  ///   the last update) and the warnings of the guis of the session
  /// </summary>
  TD3SessionReport = class
  public
    /// <summary>The lines of the report of the engine and of the events (the engine may be shut down)</summary>
    class procedure Write(const AEngine: TD3Engine; const AEvents: TD3ScriptedEvents; const ALine: TD3ReportLine);
      static;
  end;

implementation

uses
  System.Math, DelphiDoom.D3Host.Session, DelphiDoom.Doom3.SessionScreen.Types, DelphiDoom.OpenGl.Recorder.Fnv;

const
  SSessionLine = 'session: %s, map %s, active gui %s, %d game frames, %d screen updates';
  SSkillLine = 'session skill: g_skill %d';
  SEventsLine = 'session events: %d events from the script at frame %d, %d clicks on windows not found%s';
  SCommandLine = 'session command of a gui: %s';
  SPlayLine = 'session sounds: %d menu sounds asked (last %s), the menu sound world %s';
  SScreenLine = 'session screen: %s: %d updates, %d quads; the last: %d quads, %d surfaces, %d vertexes, %d indexes, ' +
    '%d materials, digest %s';
  SWarningsLine = 'session gui warnings: %d (%d distinct)';
  SWarningLine = 'session gui warning: %s';
  SNone = 'none';
  // distinct warnings written after their count
  MAX_WARNING_LINES = 5;
  SStates: array[TD3SessionState] of string = ('idle', 'loading', 'in game');

class procedure TD3SessionReport.Write(const AEngine: TD3Engine; const AEvents: TD3ScriptedEvents;
  const ALine: TD3ReportLine);
var
  LMap: string;
  LGui: string;
  LCommand: AnsiString;
  LMissed: string;
  LWindow: AnsiString;
  LStats: TD3SessionScreenStats;
  LWarnings: TArray<string>;
  LIndex: Integer;
  LWorld: string;
begin
  LMap := string(AEngine.Session.MapName);
  if LMap = '' then
    LMap := SNone;
  LGui := string(AEngine.SessionMenu.ActiveGuiName);
  if LGui = '' then
    LGui := SNone;
  ALine(Format(SSessionLine, [SStates[AEngine.Session.Status], LMap, LGui, AEngine.Session.GameFrames,
    AEngine.Session.ScreenUpdates]));
  if Assigned(AEngine.Game) then
    ALine(Format(SSkillLine, [AEngine.Game.Game.GetPlayerSkill]));
  LMissed := '';
  for LWindow in AEvents.MissedClicks do
    LMissed := LMissed + ' ' + string(LWindow);
  if LMissed <> '' then
    LMissed := ':' + LMissed;
  ALine(Format(SEventsLine, [AEvents.Delivered, AEvents.Frame, Length(AEvents.MissedClicks), LMissed]));
  for LCommand in AEngine.SessionMenu.Commands do
    ALine(Format(SCommandLine, [string(LCommand)]));
  LWorld := 'is not playing';
  if AEngine.SessionSounds.MenuWorldPlaying then
    LWorld := 'is playing';
  ALine(Format(SPlayLine, [AEngine.SessionSounds.Played, string(AEngine.SessionSounds.LastShader), LWorld]));
  for LStats in AEngine.SessionGuis.Stats do
    ALine(Format(SScreenLine, [string(LStats.What), LStats.Frames, LStats.TotalQuads, LStats.Quads, LStats.Surfaces,
      LStats.Verts, LStats.Indexes, LStats.Materials, TGlFnv.ToHex(LStats.Digest)]));
  ALine(Format(SWarningsLine, [AEngine.SessionGuis.Log.WarningCount, AEngine.SessionGuis.Log.Warnings.Count]));
  // the main menu has some 60 windows bound to cvars of the engine that the guis do not see: the first ones only
  LWarnings := AEngine.SessionGuis.Log.Warnings.ToStringArray;
  for LIndex := 0 to Min(High(LWarnings), MAX_WARNING_LINES - 1) do
    ALine(Format(SWarningLine, [LWarnings[LIndex]]));
end;

end.
