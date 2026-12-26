{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - fakes of the guis of the hud }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FakeHudGuis;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.D3Game.HudGui.Intf, DelphiDoom.D3Game.HudGuis.Intf,
  DelphiDoom.D3Game.HudCVars.Intf;

type
  /// <summary>
  ///   A gui of the hud that writes every call as a line (the lines of the driver of the parity harness of the hud:
  ///   <c>STR</c>, <c>INT</c>, <c>BOOL</c>, <c>FLOAT</c> with the bits, <c>EVENT</c>, <c>STATECHANGED</c>,
  ///   <c>ACTIVATE</c>, <c>REDRAW</c>, <c>HANDLE</c> with the type and the two values of the event, each one after
  ///   the name of the gui) and keeps the state as text; not interactive unless the test says so, no commands
  /// </summary>
  TD3FakeHudGui = class(TInterfacedObject, ID3HudGui)
  strict private
    FName: string;
    FLines: TStrings;
    FState: TDictionary<AnsiString, AnsiString>;
    FInteractive: Boolean;
    FActivateCommands: AnsiString;
    FMoveCommands: AnsiString;
    FClickCommands: AnsiString;
    FUpdateVisuals: Boolean;
    procedure Add(const AText: string);
  public
    /// <summary>The lines go to ALines (not owned)</summary>
    constructor Create(const AName: string; const ALines: TStrings);
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure SetStateString(const AName, AValue: AnsiString);
    /// <inheritdoc/>
    procedure SetStateInt(const AName: AnsiString; const AValue: Integer);
    /// <inheritdoc/>
    procedure SetStateBool(const AName: AnsiString; const AValue: Boolean);
    /// <inheritdoc/>
    procedure SetStateFloat(const AName: AnsiString; const AValue: Single);
    /// <inheritdoc/>
    function GetStateString(const AName: AnsiString): AnsiString;
    /// <inheritdoc/>
    procedure HandleNamedEvent(const AEventName: AnsiString);
    /// <inheritdoc/>
    procedure StateChanged(const ATime: Integer);
    /// <inheritdoc/>
    function Activate(const AActivate: Boolean; const ATime: Integer): AnsiString;
    /// <inheritdoc/>
    function IsInteractive: Boolean;
    /// <inheritdoc/>
    function HandleEvent(const AEventType, AValue, AValue2, ATime: Integer; out AUpdateVisuals: Boolean): AnsiString;
    /// <inheritdoc/>
    procedure Trigger(const ATime: Integer);
    /// <inheritdoc/>
    procedure Redraw(const ATime: Integer);
    /// <summary>The state, its keys sorted, as the number of keys and each key and value (no line written)</summary>
    function SaveState: TBytes;
    /// <summary>The state of a <c>SaveState</c> in place of this one, and a line <c>RESTORE</c> with its keys</summary>
    function RestoreState(const AData: TBytes): Boolean;
    /// <summary>What IsInteractive answers</summary>
    property Interactive: Boolean read FInteractive write FInteractive;
    /// <summary>The commands of every Activate</summary>
    property ActivateCommands: AnsiString read FActivateCommands write FActivateCommands;
    /// <summary>The commands of every mouse move (SE_MOUSE)</summary>
    property MoveCommands: AnsiString read FMoveCommands write FMoveCommands;
    /// <summary>The commands of every key (SE_KEY: the buttons of the mouse)</summary>
    property ClickCommands: AnsiString read FClickCommands write FClickCommands;
    /// <summary>What HandleEvent gives as updateVisuals</summary>
    property UpdateVisuals: Boolean read FUpdateVisuals write FUpdateVisuals;
  end;

  /// <summary>
  ///   The guis of the hud for the tests: any name gives a fake that writes to the same lines (<c>FIND</c> lines for
  ///   every FindGui), except the names in <c>Missing</c>; a language table for the #str_ ids
  /// </summary>
  // stile-ok: S05 i finti della gui e del suo gestore si usano solo insieme
  TD3FakeHudGuis = class(TInterfacedObject, ID3HudGuis)
  strict private
    FLines: TStringList;
    FLanguage: TDictionary<AnsiString, AnsiString>;
    FMissing: TStringList;
  public
    /// <summary>No gui missing, an empty dictionary</summary>
    constructor Create;
    destructor Destroy; override;
    /// <inheritdoc/>
    function FindGui(const AName: AnsiString; const ANeedUnique, AForceNotUnique: Boolean): ID3HudGui;
    /// <inheritdoc/>
    function GetLanguageString(const AText: AnsiString): AnsiString;
    /// <summary>A text of the dictionary</summary>
    procedure AddString(const AId, AText: AnsiString);
    /// <summary>The lines written by the guis</summary>
    property Lines: TStringList read FLines;
    /// <summary>The names that cannot be read</summary>
    property Missing: TStringList read FMissing;
  end;

  /// <summary>The cvars of the hud with values set by the test</summary>
  // stile-ok: S05 i finti della gui e del suo gestore si usano solo insieme
  TD3FakeHudCVars = class(TInterfacedObject, ID3HudCVars)
  public
    /// <summary>g_showHud</summary>
    ShowHud: Boolean;
    /// <summary>g_showProjectilePct</summary>
    ShowProjectilePct: Integer;
    /// <summary>s_showLevelMeter</summary>
    ShowLevelMeter: Integer;
    /// <summary>g_showHud on, the other ones 0</summary>
    constructor Create;
    /// <inheritdoc/>
    function GetShowHud: Boolean;
    /// <inheritdoc/>
    function GetShowProjectilePct: Integer;
    /// <inheritdoc/>
    function GetShowLevelMeter: Integer;
  end;

implementation

{ TD3FakeHudGui }

constructor TD3FakeHudGui.Create(const AName: string; const ALines: TStrings);
begin
  inherited Create;
  FName := AName;
  FLines := ALines;
  FState := TDictionary<AnsiString, AnsiString>.Create;
end;

destructor TD3FakeHudGui.Destroy;
begin
  FState.Free;
  inherited Destroy;
end;

procedure TD3FakeHudGui.Add(const AText: string);
begin
  FLines.Add(FName + ' ' + AText);
end;

procedure TD3FakeHudGui.SetStateString(const AName, AValue: AnsiString);
begin
  FState.AddOrSetValue(AName, AValue);
  Add(Format('STR %s "%s"', [string(AName), string(AValue)]));
end;

procedure TD3FakeHudGui.SetStateInt(const AName: AnsiString; const AValue: Integer);
begin
  FState.AddOrSetValue(AName, AnsiString(IntToStr(AValue)));
  Add(Format('INT %s %d', [string(AName), AValue]));
end;

procedure TD3FakeHudGui.SetStateBool(const AName: AnsiString; const AValue: Boolean);
begin
  FState.AddOrSetValue(AName, AnsiString(IntToStr(Ord(AValue))));
  Add(Format('BOOL %s %d', [string(AName), Ord(AValue)]));
end;

procedure TD3FakeHudGui.SetStateFloat(const AName: AnsiString; const AValue: Single);
var
  LValue: Single;
  LBits: Cardinal;
begin
  LValue := AValue;
  Move(LValue, LBits, SizeOf(LBits));
  FState.AddOrSetValue(AName, AnsiString(FloatToStr(AValue, TFormatSettings.Invariant)));
  Add(Format('FLOAT %s %.8X', [string(AName), LBits]));
end;

function TD3FakeHudGui.GetStateString(const AName: AnsiString): AnsiString;
begin
  if not FState.TryGetValue(AName, Result) then
    Result := '';
end;

procedure TD3FakeHudGui.HandleNamedEvent(const AEventName: AnsiString);
begin
  Add('EVENT ' + string(AEventName));
end;

procedure TD3FakeHudGui.StateChanged(const ATime: Integer);
begin
  Add(Format('STATECHANGED %d', [ATime]));
end;

function TD3FakeHudGui.Activate(const AActivate: Boolean; const ATime: Integer): AnsiString;
begin
  Add(Format('ACTIVATE %d %d', [Ord(AActivate), ATime]));
  Result := FActivateCommands;
end;

function TD3FakeHudGui.IsInteractive: Boolean;
begin
  Result := FInteractive;
end;

function TD3FakeHudGui.HandleEvent(const AEventType, AValue, AValue2, ATime: Integer;
  out AUpdateVisuals: Boolean): AnsiString;
const
  // SE_MOUSE of sysEvent_t
  MOUSE_EVENT = 3;
begin
  Add(Format('HANDLE %d %d %d %d', [AEventType, AValue, AValue2, ATime]));
  AUpdateVisuals := FUpdateVisuals;
  if AEventType = MOUSE_EVENT then
    Result := FMoveCommands
  else
    Result := FClickCommands;
end;

procedure TD3FakeHudGui.Trigger(const ATime: Integer);
begin
  Add(Format('TRIGGER %d', [ATime]));
end;

procedure TD3FakeHudGui.Redraw(const ATime: Integer);
begin
  Add(Format('REDRAW %d', [ATime]));
end;

function TD3FakeHudGui.SaveState: TBytes;
var
  LKeys: TArray<AnsiString>;
  LKey: AnsiString;
  LStream: TBytesStream;

  procedure WriteText(const AText: AnsiString);
  var
    LLength: Integer;
  begin
    LLength := Length(AText);
    LStream.WriteBuffer(LLength, SizeOf(LLength));
    if LLength > 0 then
      LStream.WriteBuffer(AText[1], LLength);
  end;

begin
  LKeys := FState.Keys.ToArray;
  TArray.Sort<AnsiString>(LKeys);
  LStream := TBytesStream.Create;
  try
    WriteText(AnsiString(IntToStr(Length(LKeys))));
    for LKey in LKeys do
    begin
      WriteText(LKey);
      WriteText(FState[LKey]);
    end;
    Result := Copy(LStream.Bytes, 0, LStream.Size);
  finally
    LStream.Free;
  end;
end;

function TD3FakeHudGui.RestoreState(const AData: TBytes): Boolean;
var
  LStream: TBytesStream;
  LCount, LIndex: Integer;
  LKey: AnsiString;

  function ReadText(out AText: AnsiString): Boolean;
  var
    LLength: Integer;
  begin
    AText := '';
    if LStream.Read(LLength, SizeOf(LLength)) <> SizeOf(LLength) then
      Exit(False);
    if (LLength < 0) or (LLength > LStream.Size - LStream.Position) then
      Exit(False);
    SetLength(AText, LLength);
    if LLength > 0 then
      LStream.ReadBuffer(AText[1], LLength);
    Result := True;
  end;

var
  LText, LValue: AnsiString;
begin
  LStream := TBytesStream.Create(AData);
  try
    if not ReadText(LText) then
      Exit(False);
    LCount := StrToIntDef(string(LText), -1);
    if LCount < 0 then
      Exit(False);
    FState.Clear;
    for LIndex := 1 to LCount do
    begin
      if not (ReadText(LKey) and ReadText(LValue)) then
        Exit(False);
      FState.AddOrSetValue(LKey, LValue);
    end;
    Add(Format('RESTORE %d', [LCount]));
    Result := LStream.Position = LStream.Size;
  finally
    LStream.Free;
  end;
end;

{ TD3FakeHudGuis }

constructor TD3FakeHudGuis.Create;
begin
  inherited Create;
  FLines := TStringList.Create;
  FMissing := TStringList.Create;
  FLanguage := TDictionary<AnsiString, AnsiString>.Create;
end;

destructor TD3FakeHudGuis.Destroy;
begin
  FLanguage.Free;
  FMissing.Free;
  FLines.Free;
  inherited Destroy;
end;

function TD3FakeHudGuis.FindGui(const AName: AnsiString; const ANeedUnique, AForceNotUnique: Boolean): ID3HudGui;
begin
  FLines.Add(Format('FIND %s %d %d', [string(AName), Ord(ANeedUnique), Ord(AForceNotUnique)]));
  if FMissing.IndexOf(string(AName)) >= 0 then
    Exit(nil);
  Result := TD3FakeHudGui.Create(string(AName), FLines);
end;

function TD3FakeHudGuis.GetLanguageString(const AText: AnsiString): AnsiString;
begin
  if not FLanguage.TryGetValue(AText, Result) then
    Result := AText;
end;

procedure TD3FakeHudGuis.AddString(const AId, AText: AnsiString);
begin
  FLanguage.AddOrSetValue(AId, AText);
end;

{ TD3FakeHudCVars }

constructor TD3FakeHudCVars.Create;
begin
  inherited Create;
  ShowHud := True;
end;

function TD3FakeHudCVars.GetShowHud: Boolean;
begin
  Result := ShowHud;
end;

function TD3FakeHudCVars.GetShowProjectilePct: Integer;
begin
  Result := ShowProjectilePct;
end;

function TD3FakeHudCVars.GetShowLevelMeter: Integer;
begin
  Result := ShowLevelMeter;
end;

end.
