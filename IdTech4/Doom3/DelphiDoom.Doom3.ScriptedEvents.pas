{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the system events of a run without    }
{  a window, from a script                                                     }
{                                                                              }
{  Written for this repository (no C++ counterpart: Sys_GetEvent of a program  }
{  without devices). Licensed under the GNU General Public License, version 2  }
{  or later.                                                                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.ScriptedEvents;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.D3Host.Types, DelphiDoom.D3Host.Intf,
  DelphiDoom.Doom3.GuiWindowProbe.Intf, DelphiDoom.Doom3.ScriptedEvents.Types;

type
  /// <summary>The gui whose windows a click looks for (the active one); nil when there is none</summary>
  TD3GuiProbeSource = reference to function: ID3GuiWindowProbe;

  /// <summary>
  ///   Sys_GetEvent for <c>Doom3 -headless -guievents</c>: the entries of the script (<c>frame action</c>, separated by
  ///   <c>;</c>) give their events in the frame they name (<c>AdvanceFrame</c> before every frame), then the events of
  ///   the system. Actions: <c>key name 0|1</c>, <c>press name</c> (down and up), <c>mouse dx dy</c>, <c>char code</c>,
  ///   <c>click window</c> (the mouse moves to the center of the window of the active gui, then mouse 1 goes down and
  ///   up; a window that is not there is counted and nothing happens). Key names are those of the bind command
  /// </summary>
  TD3ScriptedEvents = class(TInterfacedObject, ID3EventSource)
  strict private
    FEntries: TArray<TD3ScriptedEventEntry>;
    FNext: Integer;
    FFrame: Integer;
    FSystem: ID3EventSource;
    FProbe: TD3GuiProbeSource;
    FPending: TQueue<TD3SysEvent>;
    FDelivered: Integer;
    FMissedClicks: TList<AnsiString>;
    procedure Release(const AEntry: TD3ScriptedEventEntry);
    function GetMissedClicks: TArray<AnsiString>;
  public
    /// <summary>The entries (sorted by frame) before the events of the system; <c>ASystem</c> nil: no other events</summary>
    constructor Create(const AEntries: TArray<TD3ScriptedEventEntry>; const ASystem: ID3EventSource = nil);
    destructor Destroy; override;
    /// <summary>Reads a script; false (with the reason) if it is not one</summary>
    class function TryParse(const AText: string; out AEntries: TArray<TD3ScriptedEventEntry>;
      out AError: string): Boolean; static;
    /// <summary>The gui of the clicks (nil to detach)</summary>
    procedure AttachProbe(const AProbe: TD3GuiProbeSource);
    /// <summary>The next frame starts: the entries of that frame are due</summary>
    procedure AdvanceFrame;
    /// <summary>The next event of the script that is due, or of the system</summary>
    function GetEvent: TD3SysEvent;
    /// <summary>Events given from the script</summary>
    property Delivered: Integer read FDelivered;
    /// <summary>The windows of the clicks that the active gui did not have</summary>
    property MissedClicks: TArray<AnsiString> read GetMissedClicks;
    /// <summary>The frame counted by AdvanceFrame</summary>
    property Frame: Integer read FFrame;
  end;

implementation

uses
  DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Host.KeyNames;

const
  SEmptyEntry = 'empty entry';
  SBadFrame = 'bad frame in "%s"';
  SBadAction = 'unknown action in "%s"';
  SBadArguments = 'bad arguments in "%s"';
  SBadKey = 'unknown key in "%s"';

function ParseKey(const AText: string; out AKey: Integer): Boolean;
begin
  if TryStrToInt(AText, AKey) then
    Exit(AKey >= 0);
  AKey := TD3KeyNames.StringToKeyNum(AnsiString(AText));
  Result := AKey >= 0;
end;

constructor TD3ScriptedEvents.Create(const AEntries: TArray<TD3ScriptedEventEntry>; const ASystem: ID3EventSource);
var
  LIndex: Integer;
  LPlace: Integer;
  LEntry: TD3ScriptedEventEntry;
begin
  inherited Create;
  FEntries := Copy(AEntries);
  // insertion sort: the entries of the same frame keep the order of the script (TArray.Sort is not stable)
  for LIndex := 1 to High(FEntries) do
  begin
    LEntry := FEntries[LIndex];
    LPlace := LIndex;
    while (LPlace > 0) and (FEntries[LPlace - 1].Frame > LEntry.Frame) do
    begin
      FEntries[LPlace] := FEntries[LPlace - 1];
      Dec(LPlace);
    end;
    FEntries[LPlace] := LEntry;
  end;
  FSystem := ASystem;
  FPending := TQueue<TD3SysEvent>.Create;
  FMissedClicks := TList<AnsiString>.Create;
end;

destructor TD3ScriptedEvents.Destroy;
begin
  FMissedClicks.Free;
  FPending.Free;
  inherited Destroy;
end;

class function TD3ScriptedEvents.TryParse(const AText: string; out AEntries: TArray<TD3ScriptedEventEntry>;
  out AError: string): Boolean;
var
  LItem: string;
  LWords: TArray<string>;
  LEntry: TD3ScriptedEventEntry;
  LList: TList<TD3ScriptedEventEntry>;
  LVerb: string;
begin
  AError := '';
  LList := TList<TD3ScriptedEventEntry>.Create;
  try
    for LItem in AText.Split([';']) do
    begin
      LWords := LItem.Trim.Split([' '], TStringSplitOptions.ExcludeEmpty);
      if Length(LWords) = 0 then
      begin
        AError := SEmptyEntry;
        Exit(False);
      end;
      LEntry := Default(TD3ScriptedEventEntry);
      if (Length(LWords) < 2) or not TryStrToInt(LWords[0], LEntry.Frame) or (LEntry.Frame < 1) then
      begin
        AError := Format(SBadFrame, [LItem]);
        Exit(False);
      end;
      LVerb := LowerCase(LWords[1]);
      if (LVerb = 'key') and (Length(LWords) = 4) then
      begin
        LEntry.Kind := sekKey;
        if not ParseKey(LWords[2], LEntry.Value) then
        begin
          AError := Format(SBadKey, [LItem]);
          Exit(False);
        end;
        if not TryStrToInt(LWords[3], LEntry.Value2) or not (LEntry.Value2 in [0, 1]) then
        begin
          AError := Format(SBadArguments, [LItem]);
          Exit(False);
        end;
      end
      else if (LVerb = 'press') and (Length(LWords) = 3) then
      begin
        LEntry.Kind := sekPress;
        if not ParseKey(LWords[2], LEntry.Value) then
        begin
          AError := Format(SBadKey, [LItem]);
          Exit(False);
        end;
      end
      else if (LVerb = 'mouse') and (Length(LWords) = 4) then
      begin
        LEntry.Kind := sekMouse;
        if not TryStrToInt(LWords[2], LEntry.Value) or not TryStrToInt(LWords[3], LEntry.Value2) then
        begin
          AError := Format(SBadArguments, [LItem]);
          Exit(False);
        end;
      end
      else if (LVerb = 'char') and (Length(LWords) = 3) then
      begin
        LEntry.Kind := sekChar;
        if not TryStrToInt(LWords[2], LEntry.Value) or (LEntry.Value < 0) or (LEntry.Value > 255) then
        begin
          AError := Format(SBadArguments, [LItem]);
          Exit(False);
        end;
      end
      else if (LVerb = 'click') and (Length(LWords) = 3) then
      begin
        LEntry.Kind := sekClick;
        LEntry.Window := AnsiString(LWords[2]);
      end
      else
      begin
        AError := Format(SBadAction, [LItem]);
        Exit(False);
      end;
      LList.Add(LEntry);
    end;
    AEntries := LList.ToArray;
    Result := True;
  finally
    LList.Free;
  end;
end;

procedure TD3ScriptedEvents.AttachProbe(const AProbe: TD3GuiProbeSource);
begin
  FProbe := AProbe;
end;

procedure TD3ScriptedEvents.AdvanceFrame;
begin
  Inc(FFrame);
end;

procedure TD3ScriptedEvents.Release(const AEntry: TD3ScriptedEventEntry);
var
  LProbe: ID3GuiWindowProbe;
  LCursorX, LCursorY: Single;
  LCenterX, LCenterY: Single;
begin
  case AEntry.Kind of
    sekKey:
      FPending.Enqueue(TD3SysEvent.Make(SE_KEY, AEntry.Value, AEntry.Value2));
    sekPress:
      begin
        FPending.Enqueue(TD3SysEvent.Make(SE_KEY, AEntry.Value, 1));
        FPending.Enqueue(TD3SysEvent.Make(SE_KEY, AEntry.Value, 0));
      end;
    sekMouse:
      FPending.Enqueue(TD3SysEvent.Make(SE_MOUSE, AEntry.Value, AEntry.Value2));
    sekChar:
      FPending.Enqueue(TD3SysEvent.Make(SE_CHAR, AEntry.Value, 0));
    sekClick:
      begin
        LProbe := nil;
        if Assigned(FProbe) then
          LProbe := FProbe();
        if not Assigned(LProbe) or not LProbe.TryWindowCenter(AEntry.Window, LCenterX, LCenterY) then
        begin
          FMissedClicks.Add(AEntry.Window);
          Exit;
        end;
        LProbe.GetCursor(LCursorX, LCursorY);
        FPending.Enqueue(TD3SysEvent.Make(SE_MOUSE, Round(LCenterX - LCursorX), Round(LCenterY - LCursorY)));
        FPending.Enqueue(TD3SysEvent.Make(SE_KEY, K_MOUSE1, 1));
        FPending.Enqueue(TD3SysEvent.Make(SE_KEY, K_MOUSE1, 0));
      end;
  end;
end;

function TD3ScriptedEvents.GetEvent: TD3SysEvent;
begin
  while (FPending.Count = 0) and (FNext < Length(FEntries)) and (FEntries[FNext].Frame <= FFrame) do
  begin
    Release(FEntries[FNext]);
    Inc(FNext);
  end;
  if FPending.Count > 0 then
  begin
    Inc(FDelivered);
    Exit(FPending.Dequeue);
  end;
  if Assigned(FSystem) then
    Result := FSystem.GetEvent
  else
    Result := TD3SysEvent.Make(SE_NONE, 0, 0);
end;

function TD3ScriptedEvents.GetMissedClicks: TArray<AnsiString>;
begin
  Result := FMissedClicks.ToArray;
end;

end.
