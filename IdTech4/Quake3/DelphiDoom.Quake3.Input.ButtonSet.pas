{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the buttons of the movement                 }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): CL_InitInput    }
{  and the kbutton_t of cl_input.c.                                            }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Input.ButtonSet;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Intf, DelphiDoom.Quake3.Input.Intf,
  DelphiDoom.Quake3.Input.KeyButton;

type
  /// <summary>
  ///   The buttons of cl_input.c and the "+name" and "-name" commands that move them: +forward, +attack, +button0
  ///   to +button14, +mlook and the others. The commands are methods of objects of this set: it must live as long as
  ///   the console they are registered on
  /// </summary>
  TQ3ButtonSet = class(TInterfacedObject, IQ3ButtonState)
  strict private
    FButtons: array[TQ3Button] of TQ3KeyButton;
    procedure AddPair(const ACommands: IQ3CommandRegistry; const AName: AnsiString; AButton: TQ3Button);
  public
    /// <summary>EArgumentNilException if one is nil</summary>
    constructor Create(const AArguments: IQ3CommandArguments; const APrint: IQ3HostConsole);
    destructor Destroy; override;
    /// <summary>Cmd_AddCommand of every "+name" and "-name"</summary>
    procedure Register(const ACommands: IQ3CommandRegistry);
    /// <inheritdoc/>
    function IsActive(AButton: TQ3Button): Boolean;
    /// <inheritdoc/>
    function WasPressed(AButton: TQ3Button): Boolean;
    /// <inheritdoc/>
    function State(AButton: TQ3Button): Single;
    /// <inheritdoc/>
    procedure NextFrame;
  end;

implementation

uses
  System.SysUtils;

const
  MOVEMENT_NAMES: array[qbForward..qbMouseLook] of AnsiString = ('forward', 'back', 'moveleft', 'moveright', 'left',
    'right', 'lookup', 'lookdown', 'moveup', 'movedown', 'speed', 'strafe', 'mlook');

{ TQ3ButtonSet }

constructor TQ3ButtonSet.Create(const AArguments: IQ3CommandArguments; const APrint: IQ3HostConsole);
var
  LButton: TQ3Button;
begin
  inherited Create;
  for LButton := Low(TQ3Button) to High(TQ3Button) do
    FButtons[LButton] := TQ3KeyButton.Create(AArguments, APrint);
end;

destructor TQ3ButtonSet.Destroy;
var
  LButton: TQ3Button;
begin
  for LButton := Low(TQ3Button) to High(TQ3Button) do
    FButtons[LButton].Free;
  inherited Destroy;
end;

procedure TQ3ButtonSet.AddPair(const ACommands: IQ3CommandRegistry; const AName: AnsiString; AButton: TQ3Button);
begin
  ACommands.AddCommand('+' + AName, FButtons[AButton].Down);
  ACommands.AddCommand('-' + AName, FButtons[AButton].Up);
end;

procedure TQ3ButtonSet.Register(const ACommands: IQ3CommandRegistry);
var
  LButton: TQ3Button;
  LNumber: Integer;
begin
  if not Assigned(ACommands) then
    raise EArgumentNilException.Create('ACommands');
  for LButton := Low(MOVEMENT_NAMES) to High(MOVEMENT_NAMES) do
    AddPair(ACommands, MOVEMENT_NAMES[LButton], LButton);
  AddPair(ACommands, 'attack', qbButton0);
  for LNumber := 0 to Ord(High(TQ3Button)) - Ord(qbButton0) do
    AddPair(ACommands, AnsiString('button' + IntToStr(LNumber)), TQ3Button(Ord(qbButton0) + LNumber));
end;

function TQ3ButtonSet.IsActive(AButton: TQ3Button): Boolean;
begin
  Result := FButtons[AButton].IsActive;
end;

function TQ3ButtonSet.WasPressed(AButton: TQ3Button): Boolean;
begin
  Result := FButtons[AButton].WasPressed;
end;

function TQ3ButtonSet.State(AButton: TQ3Button): Single;
begin
  Result := FButtons[AButton].State;
end;

procedure TQ3ButtonSet.NextFrame;
var
  LButton: TQ3Button;
begin
  for LButton := Low(TQ3Button) to High(TQ3Button) do
    FButtons[LButton].NextFrame;
end;

end.
