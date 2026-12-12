{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - a button held by keys                       }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): kbutton_t,      }
{  IN_KeyDown, IN_KeyUp, CL_KeyState (cl_input.c).                             }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Input.KeyButton;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Intf;

type
  /// <summary>
  ///   kbutton_t: what a "+name" command presses and "-name" lets go. The first argument of the command is the number
  ///   of the key (two keys can hold a button at once); without it the command was typed by hand. The time of the
  ///   second argument is not used: a release counts half a frame, what the C does without a time
  /// </summary>
  TQ3KeyButton = class
  strict private
    const
      TYPED_BY_HAND = -1;
    var
      FArguments: IQ3CommandArguments;
      FPrint: IQ3HostConsole;
      FKeys: array[0..1] of Integer;
      FActive: Boolean;
      FPressed: Boolean;
      FReleases: Integer;
    function KeyArgument: Integer;
  public
    /// <summary>EArgumentNilException if one is nil</summary>
    constructor Create(const AArguments: IQ3CommandArguments; const APrint: IQ3HostConsole);
    /// <summary>IN_KeyDown: the "+name" command</summary>
    procedure Down;
    /// <summary>IN_KeyUp: the "-name" command</summary>
    procedure Up;
    /// <summary>b->active</summary>
    function IsActive: Boolean;
    /// <summary>b->wasPressed</summary>
    function WasPressed: Boolean;
    /// <summary>CL_KeyState: the fraction of the frame the button was down</summary>
    function State: Single;
    /// <summary>Forgets the presses and releases of the frame</summary>
    procedure NextFrame;
  end;

implementation

uses
  System.SysUtils;

resourcestring
  SThreeKeys = 'Three keys down for a button!';

{ TQ3KeyButton }

constructor TQ3KeyButton.Create(const AArguments: IQ3CommandArguments; const APrint: IQ3HostConsole);
begin
  inherited Create;
  if not Assigned(AArguments) then
    raise EArgumentNilException.Create('AArguments');
  if not Assigned(APrint) then
    raise EArgumentNilException.Create('APrint');
  FArguments := AArguments;
  FPrint := APrint;
end;

function TQ3KeyButton.KeyArgument: Integer;
var
  LText: AnsiString;
begin
  LText := FArguments.Argv(1);
  if LText = '' then
    Result := TYPED_BY_HAND
  else
    Result := StrToIntDef(string(LText), 0);
end;

procedure TQ3KeyButton.Down;
var
  LKey: Integer;
begin
  LKey := KeyArgument;
  // a repeating key
  if (LKey = FKeys[0]) or (LKey = FKeys[1]) then
    Exit;
  if FKeys[0] = 0 then
    FKeys[0] := LKey
  else if FKeys[1] = 0 then
    FKeys[1] := LKey
  else
  begin
    FPrint.Print(AnsiString(SThreeKeys + #10));
    Exit;
  end;
  if FActive then
    Exit;
  FActive := True;
  FPressed := True;
end;

procedure TQ3KeyButton.Up;
var
  LKey: Integer;
begin
  LKey := KeyArgument;
  // typed by hand: assumed to be for unsticking, all is let go
  if LKey = TYPED_BY_HAND then
  begin
    FKeys[0] := 0;
    FKeys[1] := 0;
    FActive := False;
    Exit;
  end;
  if FKeys[0] = LKey then
    FKeys[0] := 0
  else if FKeys[1] = LKey then
    FKeys[1] := 0
  else
    // a release without its press
    Exit;
  if (FKeys[0] <> 0) or (FKeys[1] <> 0) then
    Exit;
  FActive := False;
  Inc(FReleases);
end;

function TQ3KeyButton.IsActive: Boolean;
begin
  Result := FActive;
end;

function TQ3KeyButton.WasPressed: Boolean;
begin
  Result := FPressed;
end;

function TQ3KeyButton.State: Single;
begin
  if FActive or (FReleases > 1) then
    Result := 1
  else if FReleases = 1 then
    Result := 0.5
  else
    Result := 0;
end;

procedure TQ3KeyButton.NextFrame;
begin
  FPressed := False;
  FReleases := 0;
end;

end.
