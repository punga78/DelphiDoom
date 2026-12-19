{******************************************************************************}
{                                                                              }
{  Greed32: the commands of the player read from a script, to play without     }
{  touching the keyboard                                                        }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.ScriptControls;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.Greed.Types,
  DelphiDoom.Greed.PlayerControl.Intf, DelphiDoom.Greed.CommandState, DelphiDoom.Greed.Mouse.Intf,
  DelphiDoom.Greed.ScriptMouseLine;

type
  /// <summary>
  ///   IGreedCommandSource from the lines of a script:
  ///     tic command down|up    a command of TGreedCommand without "gc" (north, fire, use, weapon2 ...) goes
  ///                            down or up at that tic; "space" is use and restart, "shift" is run and shift,
  ///                            "alt" is strafe and alt, as the keys of the original
  ///     tic type TEXT          the characters are typed, one for each reading (a secret code)
  ///     tic mouse DX DY        the mouse moves DX pixels to the right and DY down
  ///     tic mousebutton fire|use|north down|up   a button of the mouse (left, right, middle)
  ///   The lines of the mouse go to the mouse of the script (IGreedScriptMouse), which the mouse of the game reads
  ///   as its device.
  ///   Empty lines and the ones that start with # are skipped; the lines are served in the order of their tics. The game reads the controls on the odd tics: the
  ///   tic of a reading is counted here (the first reading is the tic 1, the next the tic 3 ...). With an inner
  ///   source (the keyboard) a command is pressed if the script or the inner source says so.
  ///   EGreedException with the number of the line if a line is not understood
  /// </summary>
  TGreedScriptControls = class(TInterfacedObject, IGreedCommandSource)
  strict private
    type
      TGreedCommandSet = set of TGreedCommand;
      TStep = record
        Tic: Integer;
        Commands: TGreedCommandSet;
        Down: Boolean;
        Text: string;
        IsMouse: Boolean;
        Mouse: TGreedScriptMouseLine;
      end;
    var
      FInner: IGreedCommandSource;
      FMouse: IGreedScriptMouse;
      FSteps: TList<TStep>;
      FNext: Integer;
      FReadings: Integer;
      FPressed: set of TGreedCommand;
      FTyping: string;
      FTypedInReading: Boolean;
    class function CommandsOf(const AName: string; out ACommands: TGreedCommandSet): Boolean; static;
    function GetTic: Integer;
  public
    /// <summary>AInner can be nil (the script alone); AMouse can be nil if the script has no lines for the mouse</summary>
    constructor Create(const AScript: TStrings; const AInner: IGreedCommandSource;
      const AMouse: IGreedScriptMouse = nil);
    destructor Destroy; override;
    /// <summary>Starts reading the controls of a new tic.</summary>
    procedure BeginReading;
    /// <summary>Tells whether a command is pressed.</summary>
    function IsPressed(ACommand: TGreedCommand): Boolean;
    /// <summary>Takes the next typed character, if any.</summary>
    function TakeTyped(out ACharacter: Char): Boolean;
    /// <summary>Tells whether a mouse button is pressed.</summary>
    function IsMousePressed(AButton: TGreedMouseButton): Boolean;
    /// <summary>Takes the accumulated mouse movement.</summary>
    procedure TakeMouseMove(out ADeltaX, ADeltaY: Integer);
    /// <summary>The tic of the last reading (0 before the first)</summary>
    property Tic: Integer read GetTic;
  end;

implementation

uses
  System.TypInfo;

resourcestring
  SScriptLine = 'Greed: line %d of the script of the commands is not "tic command down|up", "tic type TEXT", ' +
    '"tic mouse DX DY" or "tic mousebutton fire|use|north down|up": %s';
  SScriptNoMouse = 'Greed: line %d of the script of the commands is for the mouse and the script has no mouse: %s';

const
  WORD_TYPE = 'type';
  WORD_DOWN = 'down';
  WORD_UP = 'up';

{ TGreedScriptControls }

constructor TGreedScriptControls.Create(const AScript: TStrings; const AInner: IGreedCommandSource;
  const AMouse: IGreedScriptMouse);
var
  LIndex, LPosition: Integer;
  LLine: string;
  LWords: TArray<string>;
  LStep: TStep;
begin
  inherited Create;
  if not Assigned(AScript) then
    raise EArgumentNilException.Create('AScript');
  FInner := AInner;
  FMouse := AMouse;
  FSteps := TList<TStep>.Create;
  for LIndex := 0 to AScript.Count - 1 do
  begin
    LLine := Trim(AScript[LIndex]);
    if (LLine = '') or (LLine[1] = '#') then
      Continue;
    LWords := LLine.Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
    LStep := Default(TStep);
    if (Length(LWords) < 3) or not TryStrToInt(LWords[0], LStep.Tic) then
      raise EGreedException.CreateFmt(SScriptLine, [LIndex + 1, LLine]);
    if TGreedScriptMouseLine.IsMouseWord(LWords[1]) then
    begin
      if not TGreedScriptMouseLine.TryParse(LWords, LStep.Mouse) then
        raise EGreedException.CreateFmt(SScriptLine, [LIndex + 1, LLine]);
      if not Assigned(FMouse) then
        raise EGreedException.CreateFmt(SScriptNoMouse, [LIndex + 1, LLine]);
      LStep.IsMouse := True;
    end
    else if SameText(LWords[1], WORD_TYPE) then
      LStep.Text := UpperCase(LWords[2])
    else
    begin
      if not CommandsOf(LWords[1], LStep.Commands) then
        raise EGreedException.CreateFmt(SScriptLine, [LIndex + 1, LLine]);
      if SameText(LWords[2], WORD_DOWN) then
        LStep.Down := True
      else if not SameText(LWords[2], WORD_UP) then
        raise EGreedException.CreateFmt(SScriptLine, [LIndex + 1, LLine]);
    end;
    // the lines can be in any order of tics: a step goes after the last one that is not later than it
    LPosition := FSteps.Count;
    while (LPosition > 0) and (FSteps[LPosition - 1].Tic > LStep.Tic) do
      Dec(LPosition);
    FSteps.Insert(LPosition, LStep);
  end;
end;

destructor TGreedScriptControls.Destroy;
begin
  FSteps.Free;
  inherited Destroy;
end;

class function TGreedScriptControls.CommandsOf(const AName: string; out ACommands: TGreedCommandSet): Boolean;
var
  LValue: Integer;
begin
  ACommands := [];
  Result := True;
  if SameText(AName, 'space') then
    ACommands := [gcUse, gcRestart]
  else if SameText(AName, 'shift') then
    ACommands := [gcRun, gcShift]
  else if SameText(AName, 'alt') then
    ACommands := [gcStrafe, gcAlt]
  else
  begin
    LValue := GetEnumValue(TypeInfo(TGreedCommand), 'gc' + AName);
    Result := LValue >= 0;
    if Result then
      ACommands := [TGreedCommand(LValue)];
  end;
end;

function TGreedScriptControls.GetTic: Integer;
begin
  Result := FReadings * 2 - 1;
  if Result < 0 then
    Result := 0;
end;

procedure TGreedScriptControls.BeginReading;
var
  LStep: TStep;
  LTic: Integer;
begin
  Inc(FReadings);
  FTypedInReading := False;
  LTic := GetTic;
  // the steps are served in the order of the script: a step waits for the ones before it
  while (FNext < FSteps.Count) and (FSteps[FNext].Tic <= LTic) do
  begin
    LStep := FSteps[FNext];
    if LStep.IsMouse then
      LStep.Mouse.ApplyTo(FMouse)
    else if LStep.Text <> '' then
      FTyping := FTyping + LStep.Text
    else if LStep.Down then
      FPressed := FPressed + LStep.Commands
    else
      FPressed := FPressed - LStep.Commands;
    Inc(FNext);
  end;
  if Assigned(FInner) then
    FInner.BeginReading;
end;

function TGreedScriptControls.IsPressed(ACommand: TGreedCommand): Boolean;
begin
  Result := (ACommand in FPressed) or (Assigned(FInner) and FInner.IsPressed(ACommand));
end;

function TGreedScriptControls.TakeTyped(out ACharacter: Char): Boolean;
begin
  // one character of the script for each reading: the game takes one character a tic
  if (FTyping <> '') and not FTypedInReading then
  begin
    ACharacter := FTyping[1];
    Delete(FTyping, 1, 1);
    FTypedInReading := True;
    Exit(True);
  end;
  if Assigned(FInner) then
    Exit(FInner.TakeTyped(ACharacter));
  ACharacter := #0;
  Result := False;
end;

function TGreedScriptControls.IsMousePressed(AButton: TGreedMouseButton): Boolean;
begin
  Result := Assigned(FInner) and FInner.IsMousePressed(AButton);
end;

procedure TGreedScriptControls.TakeMouseMove(out ADeltaX, ADeltaY: Integer);
begin
  ADeltaX := 0;
  ADeltaY := 0;
  if Assigned(FInner) then
    FInner.TakeMouseMove(ADeltaX, ADeltaY);
end;

end.
